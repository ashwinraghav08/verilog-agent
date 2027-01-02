# verilog-agent

Can a small local LLM write correct Verilog, and does simulator feedback help it fix its own mistakes?

The model writes a circuit. A self-checking testbench simulates it and decides whether it is right. When it fails, the model gets another chance under different conditions, so the effect of the feedback can be measured. Everything runs offline on a 16 GB MacBook Air.

**Status: pilot results only.** Small samples, a few small circuits, one model.

## What I'm testing

Every failed answer is retried in separate arms that start from the same broken code:

| Arm | Sees its old code | What it is told |
|---|---|---|
| `feedback` | yes | the Icarus Verilog compile error or testbench mismatches |
| `verilator` | yes | same, but compile errors come from Verilator |
| `code` | yes | only that the code is wrong |
| `blind` | no | the original question again |

Comparing `feedback` with `code` separates the effect of the error message from the effect of seeing the old code again.

- **pass@1**: chance that one fresh answer is correct
- **pass@3**: chance that at least one of 3 independent fresh answers is correct, with no feedback
- **repair@3**: correct within 3 tries, where tries 2 and 3 are repairs

## Pilot results

`qwen3.5:9b`, thinking off, temperature 0.8, top_p 0.95, 5 fresh answers per problem, up to 3 tries. Raw data: [`runs/20261230-174440`](runs/20261230-174440).

| Problem | pass@1 | repair@3 `feedback` | repair@3 `verilator` | repair@3 `code` |
|---|---|---|---|---|
| Counter | 5/5 | 5/5 | 5/5 | 5/5 |
| Counter with enable | 5/5 | 5/5 | 5/5 | 5/5 |
| Shift register | 0/5 | 5/5 | 4/5 | 3/5 |
| `101` sequence detector | 0/5 | 1/5 | 2/5 | 1/5 |
| Serial receiver | 0/5 | 1/5 | 1/5 | 1/5 |

What I take from it so far:

- **Repair helped.** On the three harder problems, 0 of 15 fresh answers passed. Repair fixed 7 of 15 with feedback.
- **The error message may not be the main reason.** Only saying "that code is wrong" fixed 5 of 15. The gap between 7 and 5 is well within chance.
- **Clearer compile errors did not help here.** I expected Verilator's messages to beat Icarus's. They tied, 7 to 7.

### Second pilot

Same settings, 8 problems, and a prompt that allowed `wire` or `reg` outputs. Raw data: [`runs/20261231-142955`](runs/20261231-142955).

| Problem | pass@1 | repair@3 `feedback` | repair@3 `verilator` | repair@3 `code` |
|---|---|---|---|---|
| Two counters, up/down counter, 4:1 mux | 5/5 each | 5/5 each | 5/5 each | 5/5 each |
| Shift register | 2/5 | 4/5 | 5/5 | 5/5 |
| Edge detector | 0/5 | 4/5 | 5/5 | 3/5 |
| `101` sequence detector | 0/5 | 1/5 | 1/5 | 2/5 |
| Serial receiver | 0/5 | 0/5 | 0/5 | 0/5 |

Of the 17 failures that were retried, `feedback` fixed 7, `verilator` 9 and `code` 8. Again no clear difference: being told only that the code is wrong did about as well as seeing the error.

These numbers are too small to be conclusions. They decide what to test next.

### Example: one bug, one fix

From an earlier run: the first answer for the shift register never shifts, because it keeps the wrong three bits:

```verilog
q <= {q[3:1], in};   // first answer
```

The testbench reported:

```
MISMATCH at 36000: in=0 expected 0010, got 0000
```

The next answer fixed it:

```verilog
q <= {q[2:0], in};   // after feedback
```

### Mistakes in my own setup

Reading the failures showed that some were caused by the test, not the model:

- **Token limit.** With thinking on, the model spent all 10,000 tokens reasoning and returned no code, which was logged as a compile error. These are now labelled `CUTOFF`.
- **Unfair prompt.** The prompt fixed outputs as `wire` and said to keep the interface. 31 of 40 compile failures in the pilot assigned a `wire` inside an `always` block. Allowing `wire` or `reg` in words did not help, because the model kept copying `output wire` from the prompt. Newer runs leave the type out, so the model has to choose.
- **Old language rules.** Icarus was run with its default language version, which rejected 5 answers in the second pilot that are legal SystemVerilog. Regrading with `-g2012` changed those from compile errors to wrong answers and changed no passes. Newer runs use `-g2012`.

Because of these changes, runs should not be mixed across versions of the prompt.

## Run it

```bash
brew install icarus-verilog verilator
ollama pull qwen3.5:9b
python3 -m venv venv && source venv/bin/activate
pip install requests

python benchmark.py --n 1 --only seq101                      # quick check
python benchmark.py --n 5 --arms feedback verilator code     # pilot
python benchmark.py --model llama3.1:8b --n 5                # another model
```

Each run saves its settings, every generated file, a log of all attempts and a summary in `runs/`. A stopped run continues with `--resume <run id>`.

## Problems

Counter, counter with enable, up/down counter, 4:1 mux, mod-10 counter, running parity, edge detector, pulse stretcher, shift register, shift register with load, `101` and `110` sequence detectors, 4-bit serial receiver.

Each has a known-good design and a testbench that works out the expected answer a different way from the design. Each testbench was also checked against deliberately broken designs. Testbenches compare with `!==`, so unknown (`x`) outputs fail.

## Limits

- Five trials per problem and only a handful of small problems, so nothing here generalizes to Verilog as a whole.
- PASS means no bug that the testbench looks for. The testbenches do not catch asynchronous reset, even though the prompts ask for synchronous.
- The problems are common textbook circuits, so the model has probably seen similar code in training.

## Next

1. Run 20 fresh answers on all 13 problems
2. Test whether more tries or a short plan helps on the serial receiver
3. Repeat with other models, and run VerilogEval for comparison with published work

## Repo guide

- `benchmark.py`: the current benchmark
- `bench.py`, `bench1.py`, `agent.py`: earlier versions, kept for reference with their results
- `*_bad.v`: deliberately broken designs used to check the testbenches
- `CLAUDE.md` and `.claude/skills/`: the protocol that AI tools follow when working on this repo

I'm learning Verilog through this project and used Claude to help write the code, testbenches and documentation.
