"""Test how well an LLM writes Verilog, and whether simulator feedback helps it.

Follows .claude/skills/verilog-llm-benchmark/SKILL.md.

Stage A  Ask for n independent answers to each problem.     -> pass@1, pass@k
Stage B  From each failed answer, try again three ways:     -> repair@k
           feedback  sees its old code and the simulator output
           code      sees its old code, told only that it is wrong
           blind     sees only the original question
           verilator same as feedback, but compile errors come from Verilator, whose
                     syntax errors are clearer. Falls back to Icarus if Verilator
                     reports nothing. Optional; needs: brew install verilator

Examples:
  python benchmark.py --n 1 --only seq101        quick check
  python benchmark.py --n 5                      pilot
  python benchmark.py --n 20                     numbers worth reporting
  python benchmark.py --resume 20261230-101500  continue a stopped run
  python benchmark.py --model llama3.1:8b --n 5  a different model
"""
import argparse, csv, datetime, hashlib, json, os, pathlib, re, subprocess, sys, time, zlib
from math import comb
import requests

ARMS = ("feedback", "code", "blind", "verilator")

# name: (known-good design, testbench, behavior)
# The model sees the interface from the known-good design, never its body.
PROBLEMS = {
    "counter": ("counter_good.v", "tb_counter.v",
        "On each rising edge of clk, the output increments by 1, wrapping from 15 to 0.\n{reset}"),
    "counter_en": ("counter_en.v", "tb_counter_en.v",
        "On each rising edge of clk, the output increments by 1 if en is 1 and holds "
        "its value if en is 0. It wraps from 15 to 0.\n{reset} Reset has priority over en."),
    "updown": ("updown.v", "tb_updown.v",
        "4-bit up/down counter. On each rising edge of clk, q increments by 1 if up is 1 and "
        "decrements by 1 if up is 0. It wraps from 15 to 0 and from 0 to 15.\n{reset}"),
    "mux4": ("mux4.v", "tb_mux4.v",
        "4-to-1 multiplexer with no clock. y equals a when sel is 0, b when sel is 1, c when "
        "sel is 2 and d when sel is 3. y updates whenever any input changes."),
    "edge_detect": ("edge_detect.v", "tb_edge_detect.v",
        "Rising edge detector. Each rising edge of clk samples in. Right after each rising "
        "edge of clk, pulse is 1 if the newest sample is 1 and the sample before it was 0, "
        "and 0 otherwise. The first sample after reset is compared with 0.\n{reset}"),
    "counter10": ("counter10.v", "tb_counter10.v",
        "Decimal counter. On each rising edge of clk, q increments by 1, going from 9 back "
        "to 0.\n{reset}"),
    "parity": ("parity.v", "tb_parity.v",
        "Running parity. Each rising edge of clk samples one bit from in. Right after each "
        "rising edge, odd is 1 if the number of 1s sampled since reset is odd, and 0 if it "
        "is even.\n{reset}"),
    "stretch": ("stretch.v", "tb_stretch.v",
        "Pulse stretcher. Each rising edge of clk samples in. Right after each rising edge, "
        "out is 1 if in was 1 at that edge or at either of the two edges before it, and 0 "
        "otherwise. So a single 1 on in keeps out at 1 for three clock cycles.\n{reset} "
        "Samples taken before or during reset do not count."),
    "shift_load": ("shift_load.v", "tb_shift_load.v",
        "4-bit shift register with parallel load. On each rising edge of clk, if load is 1, q "
        "takes the value of d. Otherwise all bits move one position left (toward the MSB) and "
        "in becomes the new bit 0.\n{reset} Reset has priority over load."),
    "shift_reg": ("shift_reg.v", "tb_shift_reg.v",
        "4-bit shift register. On each rising edge of clk, all bits move one position "
        "left (toward the MSB) and in becomes the new bit 0.\n{reset}"),
    "seq101": ("seq101.v", "tb_seq101.v",
        "Detects the bit pattern 1, 0, 1. Each rising edge of clk samples one bit from in. "
        "Right after each rising edge, found is 1 if the last three sampled bits, oldest to "
        "newest, were 1, 0, 1, and 0 otherwise. Overlapping matches count, so 1, 0, 1, 0, 1 "
        "has two matches.\n{reset} Bits sampled before or during reset do not count."),
    "seq110": ("seq110.v", "tb_seq110.v",
        "Detects the bit pattern 1, 1, 0. Each rising edge of clk samples one bit from in. "
        "Right after each rising edge, found is 1 if the last three sampled bits, oldest to "
        "newest, were 1, 1, 0, and 0 otherwise.\n{reset} Bits sampled before or during reset "
        "do not count."),
    "serial_rx": ("serial_rx.v", "tb_serial_rx.v",
        "4-bit serial receiver. While idle, if start is 1 on a rising edge of clk, a "
        "message begins. The next 4 rising edges each sample one bit from in, most "
        "significant bit first. done is 0 until the 4th bit is sampled, goes to 1 right "
        "after that edge, stays 1 for exactly one clock cycle, then returns to 0 and the "
        "module is idle again. When done is 1, data holds the 4 received bits. data must "
        "not change after that until the next message, even if in changes.\n{reset}"),
}

PROMPT = """Write a Verilog module with this exact name and these exact ports:

{header}

Declare each output as wire or reg, whichever your code needs.

Behavior: {behavior}

Output only the Verilog code. Do not include a testbench."""

FIX = {
    "feedback": "That failed. Simulator output:\n\n{out}\n\n"
                "Fix the module. Keep the same name and ports. Output only Verilog code.",
    "code": "That code is wrong. "
            "Fix the module. Keep the same name and ports. Output only Verilog code.",
}


FIX["verilator"] = FIX["feedback"]   # same wording, so only the error text differs


# ---------- statistics ----------

def pass_at_k(n, c, k):
    """Chance that at least one of k answers passes, given c of n independent answers did."""
    return 1 - comb(n - c, k) / comb(n, k)


def paired_p(only_a, only_b):
    """Exact two-sided McNemar test on cases where exactly one arm passed."""
    n, m = only_a + only_b, min(only_a, only_b)
    return 1.0 if n == 0 else min(1.0, 2 * sum(comb(n, i) for i in range(m + 1)) / 2 ** n)


# ---------- the judge ----------

def simulate(design, testbench, out_file):
    """Returns (result, output). result is PASS, WRONG, COMPILE or TIMEOUT."""
    try:
        c = subprocess.run(["iverilog", "-g2012", "-o", str(out_file), str(design), testbench],
                           capture_output=True, text=True, timeout=30)
        if c.returncode != 0:
            return "COMPILE", "COMPILE ERROR:\n" + c.stderr.strip()
        r = subprocess.run(["vvp", str(out_file)], capture_output=True, text=True, timeout=30)
    except subprocess.TimeoutExpired:
        return "TIMEOUT", "TIMEOUT: simulation did not finish"
    out = r.stdout.strip()
    ok = "PASS" in out and "FAIL" not in out and "MISMATCH" not in out
    return ("PASS" if ok else "WRONG"), out


def verilator_errors(design):
    """Verilator's errors for a design, or None if it finds none. Never used for grading."""
    try:
        r = subprocess.run(["verilator", "--lint-only", "-Wno-lint", "-Wno-style", "-Wno-fatal",
                            str(design)], capture_output=True, text=True, timeout=30)
    except subprocess.TimeoutExpired:
        return None
    return "COMPILE ERROR:\n" + r.stderr.strip() if "%Error" in r.stderr else None


def shorten(out, first=10):
    """Keep the first mismatches, which matter most, and the summary."""
    lines = out.splitlines()
    return out if len(lines) <= first + 3 else "\n".join(lines[:first] + ["..."] + lines[-2:])


def build_prompt(design, behavior):
    m = re.search(r"^\s*module\b.*?\);", pathlib.Path(design).read_text(), re.S | re.M)
    header = re.sub(r"\s*//[^\n]*", "", m.group(0)).strip() if m else ""
    header = re.sub(r"\boutput\s+(?:wire|reg)\b", "output", header)   # the model must choose
    if header and "{reset}" not in behavior:   # no clock, so nothing to reset
        return PROMPT.format(header=header, behavior=behavior)
    r = re.search(r"\b(\w*(?:rst|reset)\w*)\b", header, re.I)
    if not r:
        sys.exit(f"Could not read the module header and reset port in {design}")
    level = 0 if r.group(1).lower().endswith("n") else 1
    reset = (f"When {r.group(1)} is {level}, the module resets to 0 on the next rising edge "
             "of clk (synchronous reset).")
    return PROMPT.format(header=header, behavior=behavior.format(reset=reset))


# ---------- the model (the only part that knows which LLM is being used) ----------

def ask(messages, cfg, seed):
    """Returns (reply, prompt tokens, output tokens, True if it hit the token limit)."""
    if cfg["api"] == "ollama":
        url, headers = cfg["url"] + "/api/chat", {}
        body = {"model": cfg["model"], "messages": messages, "stream": False,
                "think": cfg["think"],
                "options": {"temperature": cfg["temp"], "top_p": cfg["top_p"], "seed": seed,
                            "num_predict": cfg["max_tokens"],
                            "num_ctx": max(8192, cfg["max_tokens"] + 4000)}}
    else:   # any service with an OpenAI-style chat API; the key comes from the environment
        url = cfg["url"] + "/chat/completions"
        headers = {"Authorization": "Bearer " + os.environ.get("LLM_API_KEY", "")}
        body = {"model": cfg["model"], "messages": messages, "temperature": cfg["temp"],
                "top_p": cfg["top_p"], "max_tokens": cfg["max_tokens"]}
    try:
        r = requests.post(url, json=body, headers=headers, timeout=7200)
    except requests.ConnectionError:
        sys.exit("\nCan't reach the model. Is Ollama open? Use --resume to continue this run.")
    if r.status_code != 200:
        sys.exit(f"\nModel error {r.status_code}: {r.text[:300]}\nUse --resume to continue.")
    d = r.json()
    if cfg["api"] == "ollama":
        return (d["message"]["content"], d.get("prompt_eval_count", 0),
                d.get("eval_count", 0), d.get("done_reason") == "length")
    u, choice = d.get("usage") or {}, d["choices"][0]
    return (choice["message"]["content"] or "", u.get("prompt_tokens", 0),
            u.get("completion_tokens", 0), choice.get("finish_reason") == "length")


def extract_verilog(text):
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.S)
    blocks = [b for b in re.findall(r"```\w*\s*\n(.*?)```", text, re.S) if "module" in b]
    return (blocks[-1] if blocks else text).strip()


# ---------- record what was run ----------

def command(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=20).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def model_details(cfg):
    if cfg["api"] != "ollama":
        return {}
    try:
        models = requests.get(cfg["url"] + "/api/tags", timeout=10).json()["models"]
        m = next(m for m in models if m["name"] == cfg["model"])
        return {"digest": m.get("digest"), "details": m.get("details")}
    except (requests.RequestException, KeyError, ValueError, StopIteration):
        return {}


FIELDS = ["problem", "sample", "arm", "attempt", "result", "prompt_tokens", "output_tokens",
          "seconds", "seed", "file", "output"]


class Run:
    def __init__(self, cfg, folder):
        self.cfg, self.folder, self.log = cfg, folder, folder / "attempts.csv"
        self.rows = {}
        if self.log.exists():
            with self.log.open(newline="") as f:
                self.rows = {(r["problem"], int(r["sample"]), r["arm"], int(r["attempt"])): r
                             for r in csv.DictReader(f)}

    def attempt(self, problem, sample, arm, number, messages):
        """Ask, grade and log once. Work already in the log is reused, not repeated."""
        key, tb = (problem, sample, arm, number), PROBLEMS[problem][1]
        path = self.folder / f"{problem}_s{sample}_{arm}_{number}.v"
        if key in self.rows:
            result = self.rows[key]["result"]
            out = "" if result == "CUTOFF" else simulate(path, tb, self.folder / "dut.out")[1]
            return result, path.read_text(), out
        seed = zlib.crc32(f"{self.cfg['seed']}|{key}".encode()) & 0x7FFFFFFF
        start = time.time()
        reply, p_tok, o_tok, cut = ask(messages, self.cfg, seed)
        secs = time.time() - start
        code = extract_verilog(reply) + "\n"
        path.write_text(code)
        if cut:
            result, out = "CUTOFF", f"CUTOFF: hit the limit after {o_tok} tokens"
        else:
            result, out = simulate(path, tb, self.folder / "dut.out")
        row = dict(zip(FIELDS, [problem, sample, arm, number, result, p_tok, o_tok,
                                round(secs, 1), seed, path, out[:1000].replace("\n", " | ")]))
        new = not self.log.exists()
        with self.log.open("a", newline="") as f:
            w = csv.DictWriter(f, FIELDS)
            if new:
                w.writeheader()
            w.writerow(row)
        self.rows[key] = row
        print(f"  {problem:11} sample {sample:<3} {arm:9} try {number}: {result:8}"
              f"{secs:5.0f}s {o_tok:6} tokens", flush=True)
        return result, code, out


# ---------- report ----------

def report(run, names):
    cfg, k = run.cfg, run.cfg["attempts"]
    rows = run.rows
    get = lambda p, s, arm: [rows[(p, s, arm, a)]["result"] for a in range(1, k + 1)
                             if (p, s, arm, a) in rows]
    n = cfg["n"]
    lines = [f"# {cfg['model']}  (run {run.folder.name})", "",
             f"n={n}, attempts={k}, temperature={cfg['temp']}, top_p={cfg['top_p']}, "
             f"max tokens={cfg['max_tokens']}, thinking={'on' if cfg['think'] else 'off'}, "
             f"history={cfg['history']}", "",
             f"| problem | compile@1 | pass@1 | pass@{k} | " +
             " | ".join(f"blind@{k}" if a == "blind" else f"repair@{k} {a}" for a in cfg["arms"]) + " |",
             "|---" * (4 + len(cfg["arms"])) + "|"]
    totals = {}
    wins = {a: set() for a in cfg["arms"]}   # failed samples that this arm then solved
    for p in names:
        first = {s: get(p, s, "fresh")[0] for s in range(1, n + 1)}
        c = sum(r == "PASS" for r in first.values())
        built = sum(r in ("PASS", "WRONG", "TIMEOUT") for r in first.values())
        vals = [(built / n, f"{built}/{n}"), (c / n, f"{c}/{n}")]
        vals.append((pass_at_k(n, c, k), f"{pass_at_k(n, c, k):.0%}") if n >= k else (None, "needs n>=" + str(k)))
        for a in cfg["arms"]:
            won = {(p, s) for s in first if "PASS" in get(p, s, a)}
            wins[a] |= won
            vals.append(((c + len(won)) / n, f"{c + len(won)}/{n}"))
        for i, (v, _) in enumerate(vals):
            totals.setdefault(i, []).append(v)
        lines.append(f"| {p} | " + " | ".join(t for _, t in vals) + " |")
    avg = ["-" if None in v else f"{sum(v) / len(v):.0%}" for v in totals.values()]
    lines += ["| **average** | " + " | ".join(avg) + " |", "",
              f"pass@{k}: {k} separate answers, no feedback. "
              f"repair@{k}: first answer plus up to {k - 1} retries.", ""]
    if "feedback" in wins:
        for other in cfg["arms"]:
            if other != "feedback":
                a, b = len(wins["feedback"] - wins[other]), len(wins[other] - wins["feedback"])
                lines.append(f"- feedback vs {other}, same failed answers: only feedback solved {a}, "
                             f"only {other} solved {b}, exact paired p={paired_p(a, b):.3f}")
    counts = {}
    for r in rows.values():
        counts[r["result"]] = counts.get(r["result"], 0) + 1
    lines.append("- all attempts: " + ", ".join(f"{v} {r}" for r, v in sorted(counts.items())))
    for arm in ("fresh",) + tuple(cfg["arms"]):
        rs = [r for r in rows.values() if r["arm"] == arm]
        if rs:
            tok = sum(int(r["prompt_tokens"]) + int(r["output_tokens"]) for r in rs)
            lines.append(f"- {arm}: {len(rs)} attempts, {tok:,} tokens, "
                         f"{sum(float(r['seconds']) for r in rs) / 60:.0f} min")
    cut = counts.get("CUTOFF", 0)
    if cut > 0.05 * len(rows):
        lines.append(f"- WARNING: {cut} of {len(rows)} attempts hit the token limit. "
                     "Raise --max-tokens and rerun.")
    lines.append(f"- {len(names)} problems. The p-values describe these problems only, "
                 "not Verilog in general.")
    text = "\n".join(lines)
    (run.folder / "summary.md").write_text(text + "\n")
    print("\n" + text + f"\n\nSaved in {run.folder}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--n", type=int, default=5, help="independent answers per problem")
    p.add_argument("--attempts", type=int, default=3, help="total tries, the k in pass@k")
    p.add_argument("--only", nargs="+", choices=PROBLEMS)
    p.add_argument("--arms", nargs="*", choices=ARMS, default=["feedback", "code", "blind"])
    p.add_argument("--history", choices=("latest", "full"), default="latest",
                   help="retries see only the latest code, or every earlier try")
    p.add_argument("--model", default="qwen3.5:9b")
    p.add_argument("--api", choices=("ollama", "openai"), default="ollama")
    p.add_argument("--url", help="server address; required for --api openai")
    p.add_argument("--think", action="store_true")
    p.add_argument("--temp", type=float, default=0.8)
    p.add_argument("--top-p", type=float, default=0.95)
    p.add_argument("--max-tokens", type=int)
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--resume", metavar="RUN", help="continue a run, with its original settings")
    args = p.parse_args()

    if args.resume:
        folder = pathlib.Path("runs") / args.resume
        if not (folder / "settings.json").exists():
            sys.exit(f"No run called {args.resume}")
        saved = json.loads((folder / "settings.json").read_text())
        cfg, names = saved["config"], saved["problems"]
    else:
        if args.n < 1 or args.attempts < 1:
            sys.exit("--n and --attempts must be at least 1")
        if args.api == "openai" and not args.url:
            sys.exit("--api openai needs --url")
        if args.api == "openai" and args.think:
            sys.exit("--think only works with Ollama")
        cfg = {"api": args.api, "url": (args.url or "http://localhost:11434").rstrip("/"),
               "model": args.model, "think": args.think, "temp": args.temp, "top_p": args.top_p,
               "max_tokens": args.max_tokens or (16000 if args.think else 4096), "seed": args.seed,
               "n": args.n, "attempts": args.attempts, "arms": args.arms, "history": args.history}
        names = args.only or list(PROBLEMS)
        folder = pathlib.Path("runs") / datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
        folder.mkdir(parents=True)

    if "verilator" in cfg["arms"] and not command("verilator", "--version"):
        sys.exit("The verilator arm needs Verilator. Install it with: brew install verilator")

    # Check the judge before judging the model.
    prompts, hashes = {}, {}
    for name in names:
        design, tb, behavior = PROBLEMS[name]
        for f in (design, tb):
            if not pathlib.Path(f).exists():
                sys.exit(f"Missing file: {f}")
        result, out = simulate(design, tb, folder / "check.out")
        if result != "PASS":
            sys.exit(f"{design} does not pass {tb}:\n{out[:600]}")
        prompts[name] = build_prompt(design, behavior)
        hashes[name] = hashlib.sha256((prompts[name] + pathlib.Path(tb).read_text()).encode()).hexdigest()[:12]
    if args.resume:
        if hashes != saved["problem_hashes"]:
            sys.exit("A prompt or testbench changed since this run started. Start a new run instead.")
    else:
        (folder / "settings.json").write_text(json.dumps({
            "config": cfg, "problems": names, "problem_hashes": hashes, "prompts": prompts,
            "started": datetime.datetime.now().isoformat(timespec="seconds"),
            "model_details": model_details(cfg), "git_commit": command("git", "rev-parse", "HEAD"),
            "uncommitted_changes": bool(command("git", "status", "--porcelain", "--untracked-files=no")),
            "verilator": command("verilator", "--version"),
            "iverilog": command("iverilog", "-V").split("\n")[0],
            "ollama": command("ollama", "--version")}, indent=2) + "\n")
    print(f"Known-good designs all pass. Run {folder.name}. "
          f"If it stops: python {sys.argv[0]} --resume {folder.name}\n")

    run = Run(cfg, folder)
    for name in names:
        question = {"role": "user", "content": prompts[name]}
        # Stage A: always collect all n, even after a pass, or pass@k is wrong.
        fresh = {s: run.attempt(name, s, "fresh", 1, [question]) for s in range(1, cfg["n"] + 1)}
        # Stage B: every arm starts from the same failed answers.
        for s, first in fresh.items():
            if first[0] in ("PASS", "CUTOFF"):   # a cutoff has no finished code to repair
                continue
            for arm in cfg["arms"]:
                history, (result, code, out) = [], first
                last_file = folder / f"{name}_s{s}_fresh_1.v"
                for number in range(2, cfg["attempts"] + 1):
                    messages = [question]
                    if arm == "verilator" and result == "COMPILE":
                        out = verilator_errors(last_file) or out
                    if arm != "blind":
                        turn = [{"role": "assistant", "content": f"```verilog\n{code}```"},
                                {"role": "user", "content": FIX[arm].format(out=shorten(out))}]
                        history = history + turn if cfg["history"] == "full" else turn
                        messages += history
                    result, code, out = run.attempt(name, s, arm, number, messages)
                    last_file = folder / f"{name}_s{s}_{arm}_{number}.v"
                    if result in ("PASS", "CUTOFF"):
                        break
    report(run, names)


if __name__ == "__main__":
    main()
