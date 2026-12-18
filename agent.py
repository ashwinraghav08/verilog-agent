import re, csv, pathlib, subprocess, datetime
import requests

MODEL = "qwen3.5:9b"
OLLAMA = "http://localhost:11434/api/chat"
MAX_ATTEMPTS = 3

TASK = """Write a Verilog module with this exact interface:

module four_bit_counter (
    input  wire clk,
    input  wire rst,
    output reg [3:0] q_out
);

Behavior: on each rising edge of clk, q_out increments by 1.
When rst is high, q_out is set to 0 on the next rising edge (synchronous reset).

Output only the Verilog code. Do not include a testbench."""

FIX = ("That failed. Simulator output:\n\n{out}\n\n"
       "Fix the module. Keep the same interface. Output only Verilog code.")


def call_ollama(messages):
    r = requests.post(OLLAMA, json={
        "model": MODEL,
        "messages": messages,
        "stream": False,
        "options": {"temperature": 0.2},
    }, timeout=900)
    r.raise_for_status()
    return r.json()["message"]["content"]


def extract_verilog(text):
    m = re.search(r"```(?:verilog|systemverilog)?\s*(.*?)```", text, re.S)
    return (m.group(1) if m else text).strip()


def run_test():
    c = subprocess.run(
        ["iverilog", "-o", "dut.out", "counter.v", "tb_counter.v"],
        capture_output=True, text=True)
    if c.returncode != 0:
        return False, "COMPILE ERROR:\n" + c.stderr.strip()
    try:
        r = subprocess.run(["vvp", "dut.out"],
                           capture_output=True, text=True, timeout=30)
    except subprocess.TimeoutExpired:
        return False, "TIMEOUT: simulation did not finish"
    out = r.stdout.strip()
    return ("PASS" in out and "FAIL" not in out), out


def log(attempt, ok, output):
    new = not pathlib.Path("results.csv").exists()
    with open("results.csv", "a", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["timestamp", "model", "attempt", "result", "output"])
        w.writerow([datetime.datetime.now().isoformat(), MODEL, attempt,
                    "PASS" if ok else "FAIL", output[:300].replace("\n", " | ")])


def main():
    seed = pathlib.Path("counter.v")
    messages = [{"role": "user", "content": TASK}]

    if seed.exists():
        code = seed.read_text()
        ok, output = run_test()
        if ok:
            print("counter.v already passes - nothing to fix.")
            print("Put broken Verilog in counter.v to watch the repair loop.")
            return
        print("=== seeded with broken counter.v ===")
        print(output[:600])
        log(0, False, output)
        messages.append({"role": "assistant", "content": f"```verilog\n{code}```"})
        messages.append({"role": "user", "content": FIX.format(out=output)})

    for attempt in range(1, MAX_ATTEMPTS + 1):
        print(f"\n=== attempt {attempt}: asking {MODEL} ===")
        reply = call_ollama(messages)
        code = extract_verilog(reply)
        seed.write_text(code + "\n")
        print(code)

        ok, output = run_test()
        print("\n-->", "PASS" if ok else "FAIL")
        print(output[:600])
        log(attempt, ok, output)

        if ok:
            print(f"\nFixed on attempt {attempt}")
            return

        messages.append({"role": "assistant", "content": reply})
        messages.append({"role": "user", "content": FIX.format(out=output)})

    print(f"\nStill failing after {MAX_ATTEMPTS} attempts")


if __name__ == "__main__":
    main()
