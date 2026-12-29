"""Benchmark a local LLM on several Verilog problems.

For each problem and trial:
  1. Attempt 1: ask the model with no hints.             -> pass@1
  2. If it failed, continue from that same failure two ways:
       feedback: show it the simulator output and ask for a fix
       blind:    ask the original question again, no hints
     Each gets the remaining attempts (--attempts sets the total, default 3).
Comparing feedback with blind shows if the error messages actually help.
"""
import argparse, csv, datetime, pathlib, re, subprocess, sys, time
import requests

OLLAMA = "http://localhost:11434/api/chat"
RESULTS = pathlib.Path("bench_results.csv")

# name: (known-good design, testbench, behavior)
# The interface is copied from the known-good design. The model never sees its body.
PROBLEMS = {
    "counter": ("counter_good.v", "tb_counter.v",
        "On each rising edge of clk, the output increments by 1, wrapping from 15 to 0.\n{reset}"),
    "counter_en": ("counter_en.v", "tb_counter_en.v",
        "On each rising edge of clk, the output increments by 1 if en is 1 and holds "
        "its value if en is 0. It wraps from 15 to 0.\n{reset} Reset has priority over en."),
    "shift_reg": ("shift_reg.v", "tb_shift_reg.v",
        "4-bit shift register. On each rising edge of clk, all bits move one position "
        "left (toward the MSB) and in becomes the new bit 0.\n{reset}"),
    "seq101": ("seq101.v", "tb_seq101.v",
        "Detects the bit pattern 1, 0, 1. Each rising edge of clk samples one bit from in. "
        "Right after each rising edge, found is 1 if the last three sampled bits, oldest to "
        "newest, were 1, 0, 1, and 0 otherwise. Overlapping matches count, so 1, 0, 1, 0, 1 "
        "has two matches.\n{reset} Bits sampled before or during reset do not count."),
    "serial_rx": ("serial_rx.v", "tb_serial_rx.v",
        "4-bit serial receiver. While idle, if start is 1 on a rising edge of clk, a "
        "message begins. The next 4 rising edges each sample one bit from in, most "
        "significant bit first. done is 0 until the 4th bit is sampled, goes to 1 right "
        "after that edge, stays 1 for exactly one clock cycle, then returns to 0 and the "
        "module is idle again. When done is 1, data holds the 4 received bits. data must "
        "not change after that until the next message, even if in changes.\n{reset}"),
}

PROMPT = """Write a Verilog module with this exact interface:

{header}

Behavior: {behavior}

Output only the Verilog code. Do not include a testbench."""

FIX = ("That failed. Simulator output:\n\n{out}\n\n"
       "Fix the module. Keep the same interface. Output only Verilog code.")


def build_prompt(design, behavior):
    text = pathlib.Path(design).read_text()
    m = re.search(r"^\s*module\b.*?\);", text, re.S | re.M)
    if m is None:
        sys.exit(f"Could not find the module header in {design}")
    header = re.sub(r"\s*//[^\n]*", "", m.group(0)).strip()
    r = re.search(r"\b(\w*(?:rst|reset)\w*)\b", header, re.I)
    if r is None:
        sys.exit(f"Could not find a reset port in {design}")
    name = r.group(1)
    level = 0 if name.lower().endswith("n") else 1
    reset = (f"When {name} is {level}, the module resets to 0 on the next rising edge "
             f"of clk (synchronous reset).")
    return PROMPT.format(header=header, behavior=behavior.format(reset=reset))


def simulate(design, testbench, out_file):
    """Returns (kind, output). kind is PASS, COMPILE, WRONG or TIMEOUT."""
    try:
        c = subprocess.run(["iverilog", "-o", str(out_file), str(design), testbench],
                           capture_output=True, text=True, timeout=30)
        if c.returncode != 0:
            return "COMPILE", "COMPILE ERROR:\n" + c.stderr.strip()
        r = subprocess.run(["vvp", str(out_file)], capture_output=True, text=True, timeout=30)
    except subprocess.TimeoutExpired:
        return "TIMEOUT", "TIMEOUT: simulation did not finish"
    out = r.stdout.strip()
    ok = "PASS" in out and "FAIL" not in out and "MISMATCH" not in out
    return ("PASS" if ok else "WRONG"), out


def shorten(out, first=10):
    """The first mismatches matter most, so keep those plus the summary."""
    lines = out.splitlines()
    if len(lines) <= first + 3:
        return out
    return "\n".join(lines[:first] + ["..."] + lines[-2:])


def ask(messages, args, seed):
    """Returns (reply, tokens written, True if it hit the token limit)."""
    limit = args.max_tokens or (10000 if args.think else 2048)
    body = {"model": args.model, "messages": messages, "stream": False,
            "think": args.think,
            "options": {"temperature": args.temp, "seed": seed,
                        "num_ctx": max(8192, limit + 2000 * args.attempts),
                        "num_predict": limit}}
    try:
        r = requests.post(OLLAMA, json=body, timeout=7200)
    except requests.ConnectionError:
        sys.exit("Can't reach Ollama. Open the Ollama app or run: ollama serve")
    if r.status_code != 200:
        sys.exit(f"Ollama error {r.status_code}: {r.text[:300]}")
    d = r.json()
    return d["message"]["content"], d.get("eval_count", 0), d.get("done_reason") == "length"


def extract_verilog(text):
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.S)
    blocks = [b for b in re.findall(r"```\w*\s*\n(.*?)```", text, re.S) if "module" in b]
    return (blocks[-1] if blocks else text).strip()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--model", default="qwen3.5:9b")
    p.add_argument("--trials", type=int, default=5)
    p.add_argument("--attempts", type=int, default=3, help="total tries per trial")
    p.add_argument("--temp", type=float, default=0.6)
    p.add_argument("--think", action="store_true", help="let the model reason first (slow)")
    p.add_argument("--max-tokens", type=int, help="limit per attempt, thinking included")
    p.add_argument("--only", choices=PROBLEMS, help="run a single problem")
    args = p.parse_args()
    names = [args.only] if args.only else list(PROBLEMS)

    run_id = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    folder = pathlib.Path("runs") / run_id
    folder.mkdir(parents=True)

    # Before testing the model, make sure each testbench passes its known-good design.
    prompts = {}
    for name in names:
        design, tb, behavior = PROBLEMS[name]
        for f in (design, tb):
            if not pathlib.Path(f).exists():
                sys.exit(f"Missing file: {f}")
        kind, out = simulate(design, tb, folder / "check.out")
        if kind != "PASS":
            sys.exit(f"{design} does not pass {tb}:\n{out[:600]}")
        prompts[name] = build_prompt(design, behavior)
        (folder / f"{name}_prompt.txt").write_text(prompts[name])
    print("Known-good designs all pass. Starting.\n")

    def attempt(name, trial, mode, n, messages):
        start = time.time()
        seed = trial * 100 + n + (50 if mode == "blind" else 0)
        reply, tokens, cut = ask(messages, args, seed)
        secs = time.time() - start
        path = folder / f"{name}_t{trial}_{mode}_{n}.v"
        path.write_text(extract_verilog(reply) + "\n")
        if cut:   # ran out of tokens, so there is no finished code to grade
            kind, out = "CUTOFF", f"CUTOFF: hit the limit after {tokens} tokens"
        else:
            kind, out = simulate(path, PROBLEMS[name][1], folder / "dut.out")
        print(f"  {name:11} trial {trial}  {mode:8} attempt {n}: {kind:8} {secs:5.0f}s {tokens:6} tokens", flush=True)
        new = not RESULTS.exists()
        with RESULTS.open("a", newline="") as f:
            w = csv.writer(f)
            if new:
                w.writerow(["run", "model", "think", "temp", "problem", "trial", "mode",
                            "attempt", "result", "seconds", "file", "output"])
            w.writerow([run_id, args.model, args.think, args.temp, name, trial, mode, n,
                        kind, round(secs, 1), path, out[:300].replace("\n", " | ")])
        return kind, reply, out

    score = {n: {"first": 0, "feedback": 0, "blind": 0} for n in names}
    cutoffs = 0
    # how many trials got at least as far as code that compiles
    compiled = {n: {"first": 0, "feedback": 0, "blind": 0} for n in names}
    for name in names:
        question = {"role": "user", "content": prompts[name]}
        for trial in range(1, args.trials + 1):
            kind, reply, out = attempt(name, trial, "first", 1, [question])
            started = kind in ("PASS", "WRONG", "TIMEOUT")
            if started:
                for k in compiled[name]:
                    compiled[name][k] += 1
            if kind == "PASS":
                for k in score[name]:
                    score[name][k] += 1
                continue
            if kind == "CUTOFF":   # counts as a fail; nothing to give feedback on
                cutoffs += 1
                continue
            for mode in ("feedback", "blind"):
                messages, last, last_out, counted = [question], reply, out, started
                for n in range(2, args.attempts + 1):
                    if mode == "feedback":
                        messages = messages + [
                            {"role": "assistant", "content": last},
                            {"role": "user", "content": FIX.format(out=shorten(last_out))}]
                    kind, last, last_out = attempt(name, trial, mode, n, messages)
                    if kind == "CUTOFF":
                        cutoffs += 1
                        break
                    if kind != "COMPILE" and not counted:
                        compiled[name][mode] += 1
                        counted = True
                    if kind == "PASS":
                        score[name][mode] += 1
                        break

    t = args.trials
    print(f"\n{args.model}  think={args.think}  temp={args.temp}  trials={t}  attempts={args.attempts}")
    for title, table in (("PASSED", score), ("COMPILED (or better)", compiled)):
        print(f"\n{title}")
        print(f"{'problem':12}{'1st try':>10}{'+ feedback':>13}{'+ blind':>10}")
        for name in names:
            row = table[name]
            print(f"{name:12}" + "".join(f"{str(row[k]) + '/' + str(t):>{w}}"
                  for k, w in (("first", 10), ("feedback", 13), ("blind", 10))))
    if cutoffs:
        print(f"\nWARNING: {cutoffs} attempt(s) hit the token limit. Those are not real Verilog failures.")
    print(f"\nLog: {RESULTS}   Generated code: {folder}")


if __name__ == "__main__":
    main()
