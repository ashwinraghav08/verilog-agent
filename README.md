# Verilog Self-Correcting Agent

A locally-hosted LLM writes Verilog RTL, an automated testbench grades it, and simulator
errors are fed back to the model for repair. Runs entirely offline on a 16 GB laptop.

## Why

Language models write plausible-looking hardware that is often subtly wrong. The hard part
is not generation, it is **verification** — having a judge whose verdict you can trust.
This project pairs a small local model with self-checking testbenches so correctness is
decided by simulation rather than by inspection.

## How it works

```
prompt model -> write counter.v -> iverilog + vvp -> read PASS/FAIL
                     ^                                      |
                     +-------- feed error text back ---------+
```

Division of labor:

| Component | Knows |
|---|---|
| `qwen3.5:9b` (via Ollama) | How to write Verilog, imperfectly |
| `tb_counter.v` | Exactly what correct behavior is |
| `agent.py` | Nothing about Verilog — moves strings, counts attempts, logs results |

Two failure modes are distinguished deliberately: compile errors (`iverilog` returns
nonzero) and functional mismatches (testbench prints `FAIL`). Different errors produce
different feedback. Retry cap is 3; failures are logged rather than hidden.

## Setup

```bash
brew install icarus-verilog
ollama pull qwen3.5:9b

python3 -m venv venv && source venv/bin/activate
pip install requests

python agent.py
```

If `counter.v` contains working Verilog, the agent reports that there is nothing to fix.
Put deliberately broken Verilog there to exercise the repair loop.

## Testbench design

- Maintains an **independent** reference counter rather than trusting the design
- Uses `!==` rather than `!=`: plain `!=` returns `x` when either operand is unknown, and
  `if (x)` is false, so a design emitting `x` would silently pass
- Releases reset between clock edges, never at a sampling instant
- Emits a single machine-readable `PASS` / `FAIL` line

### Known limitations

- An **asynchronous** reset implementation passes this testbench. Reset is asserted at
  t=0 and checked after the first edge; both sync and async read 0 by then. Catching this
  requires sampling before the first edge.
- Naming-convention bugs (for example `rst_n` wired active-high) are invisible to
  simulation entirely. That needs linting, not simulation.
- Currently one problem. Pass-rate numbers are not yet meaningful.

## Results

Every run appends to `results.csv`: timestamp, model, attempt number, verdict, output
excerpt.

Current state: seeded the agent with Verilog containing two planted bugs (reset to 1
instead of 0, increment by 2 instead of 1). The model read the testbench's MISMATCH output
and corrected both on the first repair attempt.

Not yet a result — one problem, one trial.

## Roadmap

1. Additional problems with their own self-checking testbenches: up/down counter, counter
   with enable, shift register, FSM, mux
2. Loop `agent.py` over a problem set rather than one hard-coded task
3. Report **pass@1 vs pass@3** across the set
4. Compare models (`qwen3.5:9b` vs `4b`) and reasoning on/off, on pass rate and latency
5. Add Verilator lint as a second check, to catch what simulation cannot
6. Benchmark against VerilogEval

## Environment

MacBook Air, 16 GB unified memory, Apple silicon. Measured `qwen3.5:9b` decode throughput
of 22.96 tok/s, which at roughly 5.2 GB of weights implies ~119 GB/s of memory bandwidth —
decode runs near full bandwidth utilization and is memory-bound, not compute-bound.
