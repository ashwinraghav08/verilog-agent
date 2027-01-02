---
name: "verilog-llm-benchmark"
description: "Use for the verilog-agent project: running or changing benchmark.py, adding Verilog problems or testbenches, pass@1, pass@3 or repair@3, comparing LLMs, reading results, or writing the README."
---

# Verilog LLM benchmark (verilog-agent)

A small research project. An LLM writes Verilog, Icarus Verilog simulates it against a self-checking testbench, and failures can be sent back for repair. Qwen runs locally through Ollama today. The long-term goal is to run the same test on many LLMs.

## Research questions

1. How often does a model write correct Verilog on its own? (pass@1, pass@3)
2. Does simulator feedback beat simply trying again? (repair@3 vs pass@3)
3. Is it the error message that helps, or just seeing the old code again?
4. Do the answers hold across models?

Tie every change to one of these. If it answers none of them, it is probably scope creep.

## Metrics: use these names exactly

| Name | Meaning |
|---|---|
| **pass@1** | Chance that one fresh answer passes |
| **pass@3** | Chance that at least one of 3 *independent* fresh answers passes. No feedback. |
| **repair@3** | Chance of passing within 3 total attempts when attempts 2 and 3 see feedback |
| **compile@1** | Chance that one fresh answer at least compiles |

The literature reserves pass@k for independent samples, so calling the feedback loop "pass@3" would mislead a reader who knows the field. pass@3 and repair@3 both use 3 generations, which makes them the fair pair to compare.

Estimate pass@k from n independent samples per problem, c of which passed, then average over problems:

```python
from math import comb

def pass_at_k(n, c, k):
    """n = independent samples, c = how many passed. Needs n >= k."""
    return 1 - comb(n - c, k) / comb(n, k)

def paired_p(only_a, only_b):
    """Exact two-sided McNemar test on trials where exactly one arm passed."""
    n, m = only_a + only_b, min(only_a, only_b)
    return 1.0 if n == 0 else min(1.0, 2 * sum(comb(n, i) for i in range(m + 1)) / 2**n)
```

Example: 8 of 20 pass, so pass@1 = 40% and pass@3 = 81%. Do not use 1-(1-p)^3 with the measured p; it is biased low.

## Protocol

**Stage A, fresh samples.** For every problem, collect a fixed n of independent answers. Do not stop early when one passes, or c/n is wrong. Use n=5 to pilot and n=20 for anything reported.

**Stage B, repair.** Start from the failed answers in Stage A. From each failure, branch into arms that get the same number of extra attempts:

| Arm | Sees question | Sees its old code | Sees simulator output |
|---|---|---|---|
| blind | yes | no | no |
| code-only | yes | yes, told only that it is wrong | no |
| feedback | yes | yes | yes |
| verilator (optional) | yes | yes | yes, but compile errors come from Verilator |

The verilator arm uses the same wording as feedback and is still graded by Icarus, so the only difference is how clear the compile error is. When Verilator reports no error, which happened in 24 of 88 past compile failures (mostly assigning a wire in `always`), the Icarus message is used instead.

feedback vs blind asks whether repair beats retrying. feedback vs code-only isolates the error message. Without code-only, a gain cannot be credited to the simulator.

**Default settings.** Pick once, then freeze for the whole comparison:
- Same prompt, temperature, top_p, token limit and attempt count for every arm and model. Set top_p explicitly.
- VerilogEval v2 samples at temperature 0.8, top_p 0.95, n=20. `benchmark.py` uses these by default. The first pilot used 0.6 and a vaguer serial_rx error message, so never mix its data with newer runs.
- Feedback history: send only the latest code and its output ("succinct"). AutoChip found this more reliable than the full history, and it uses fewer tokens. Treat full history as an ablation.

## Workflow

1. **Write down the question, the settings and what would count as a yes** before running.
2. **Check the judge.** Each good design must pass its testbench, and at least one deliberately broken design must fail it.
3. **Smoke test** with one problem and one trial. Read the generated code by eye.
4. **Pilot** at n=5. Look for CUTOFF, all-same results, or prompts the model misreads.
5. **Freeze** code, prompts, testbenches and settings in a git commit. Record the hash.
6. **Full run** at n=20, overnight with `caffeinate -i`, plugged in, lid open. Estimate the time first from seconds per attempt, and say it is an estimate.
7. **Read failures** before writing conclusions. Name the bug, not just the count.
8. **Report** with the template below.

## Testbench rules

- Compute the expected answer a different way from the design, so both cannot share a bug.
- Compare with `!==`, so unknown (x) outputs fail.
- Change inputs on the falling edge and check just after the rising edge.
- Cover reset at the start and mid-run, wraparound or overlap, and random inputs with a fixed seed.
- Print one clear PASS or FAIL line.
- Every MISMATCH line should show inputs, expected value and actual value for *every* checked output. Vague messages are a hidden variable: they make feedback look weaker than it is.
- State reset type in the prompt, and test for it if it is required. Otherwise async reset silently passes a sync-reset problem.
- If a testbench or prompt changes, every model must be rerun on that problem.

## Result labels

| Label | Meaning | Counts as fail? |
|---|---|---|
| PASS | all checks correct | no |
| WRONG | compiled, wrong behavior | yes |
| COMPILE | iverilog rejected it | yes |
| TIMEOUT | simulation never finished | yes |
| CUTOFF | ran out of tokens | yes, but always report the count separately |

Report COMPILE vs WRONG, not only pass or fail. Syntax and behavior are different skills, and progress from one to the other is a finding. If more than about 5% of attempts are CUTOFF, raise the limit for all arms and rerun.

Useful bug categories so far: bit-slice (`{q[3:1], in}` never shifts), missing `begin`/`end` in a case item, assigning a wire in `always`, off-by-one count, state with no exit, output one clock late.

## Log for every attempt

run id, git commit, model name and digest (`ollama list`), quantization, Ollama and iverilog versions, thinking on or off, temperature, top_p, seed, token limit, problem, trial, arm, attempt, result, prompt tokens, output tokens, seconds, code path, simulator output.

Keep raw logs and generated code. Never overwrite or hand-edit a result; if a label is corrected, keep a backup and note why.

## Comparing LLMs

- Change only the model. Same problems, prompts, settings and n.
- Record exact version, size and quantization. "Qwen" is not a model name; `qwen3.5:9b` plus its digest is.
- Test thinking on and off as separate entries, with thinking tokens included in the cost. Give both a limit high enough to finish.
- Report cost next to accuracy: tokens and seconds per solved problem. Repair costs extra prompt tokens, so equal attempts is not equal cost.
- Keep the model call behind one function, so a new provider is one adapter and not a new script. For hosted models, never commit API keys, and log the date because versions change.
- Check that code extraction works for each model's output style. A formatting miss is not a Verilog failure.
- Prefer original problems as well as public ones. Public benchmarks are likely in training data, so a high score may be memory.

## Statistics

- Show counts with percentages: 4/5, not just 80%.
- Trials on one problem are related, so 100 trials on 5 problems is not 100 independent facts. The number of *problems* limits how far a claim reaches.
- Compare arms on the same starting failures using `paired_p`. That supports a claim about these problems only.
- For claims about Verilog in general, use at least 15 problems, and bootstrap by resampling problems.
- Fixed seeds help debugging but do not guarantee identical output, and rerunning the same seeds is not new data.

## Do not

- Show this file, the good designs or the testbenches to the model being tested. That leaks answers and ruins the result.
- Call the feedback loop pass@3.
- Stop sampling early, then report pass@1 from what is left.
- Tune prompts or testbenches on a problem, then report that same run.
- Change two things at once.
- Drop bad trials, cutoffs or problems after seeing results without saying so.
- Trust a 0% or 100% before reading the raw output. An all-COMPILE thinking run here was really empty files from a token limit.
- Claim "PASS means correct". It means no bug this testbench looks for.
- Generalize from two problems.
- Run generated code from unknown models outside a container or VM. Verilog system tasks can touch files.

## Where the project stands (Dec 29, 2026)

Pilot data only: `qwen3.5:9b`, thinking off, temperature 0.6, 5 trials.

| Problem | first try | feedback | blind | attempts |
|---|---|---|---|---|
| counter | 5/5 | 5/5 | 5/5 | 3 |
| counter_en | 5/5 | 5/5 | 5/5 | 3 |
| shift_reg | 0/5 | 4/5 | 0/5 | 3 |
| serial_rx | 0/5 | 3/5 | 0/5 | 5 |
| seq101 | 0/5 | 0/5 | 1/5 | 5 |

On seq101, feedback got stuck repeating a compile error (one trial of five ever compiled) while blind retries compiled in all five. Working theory: specific errors help, vague ones like `syntax error` can trap the model. Check `bench_results.csv` and `runs/*/summary.md` for anything newer.

**`benchmark.py` pilot, run 20261230-174440** (n=5, temperature 0.8, old prompt that fixed `output wire`). Fresh tries passed 10/10 on the counters and 0/15 on shift_reg, seq101 and serial_rx. Of those 15 failures, feedback fixed 7, verilator 7 and code-only 5, which is within noise. 31 of 40 compile failures assigned a wire in `always`, partly invited by the prompt, so the next prompt allowed `wire` or `reg`.

**Second pilot, run 20261231-142955** (n=5, 8 problems). Four problems passed 20/20 fresh. Of 17 retried failures, feedback fixed 7, verilator 9 and code-only 8, so there is still no measured benefit from the error message. The model kept copying `output wire`, so prompts now show outputs without a type. Icarus now runs with `-g2012`; regrading both pilots with it changed 5 labels from COMPILE to WRONG and no passes. Do not mix runs from before and after a prompt or grading change.

**Scripts.** `benchmark.py` implements this protocol: fixed n fresh samples, then the feedback, code and blind arms. It saves settings, model digest, git commit, tokens and a summary in `runs/<id>/`, and can `--resume`. `bench1.py` is the older pilot script, kept as a record; to reproduce the pilot, check out commit `c3609d5`, since a testbench message changed later. It cannot measure pass@3. `agent.py` is the original one-problem demo.

**Known gaps:**
1. Testbenches do not catch async reset, although the prompts ask for sync reset.
2. 13 problems. counter, counter_en, updown and mux4 are too easy to separate the arms, and serial_rx rarely passes. counter10, parity, stretch, shift_load and seq110 were added to fill the middle; their difficulty is not measured yet.
3. Generated code runs directly on the laptop, not in a container.
4. Hosted models (`--api openai`) have only been tested against a fake server.

**Roadmap:** quick n=2 check of the new problems, then n=20 on all 13, grow to 15 or more problems with more of medium difficulty (debouncer, FIFO, arbiter), run qwen3.5:9b at n=20, add a second and third model, then run VerilogEval v2 for comparison with published work. Later experiments: a short plan before coding, clearer error messages, Verilator lint as feedback.

## Working on this repo

The author is learning Verilog through this project. Explain new logic in plain words with a small trace table before running it, and say plainly when a mistake was in the script or testbench and not the model.

## Report template

1. Question, and the answer in one sentence
2. Setup: model and digest, settings, problems, n, commit
3. Table: pass@1, pass@3, repair@3, compile@1, with counts
4. Feedback vs blind vs code-only, with the paired test
5. One worked example: buggy line, simulator message, fix
6. Failure types and CUTOFF count
7. Limits: number of problems, testbench coverage, possible training-data overlap
8. What AI tools helped build

## Papers behind these rules

- pass@k and its unbiased estimator: Chen et al. 2021, arXiv 2107.03374
- VerilogEval v2, n=20 and failure classes: Pinckney et al., arXiv 2408.11053
- Simulator feedback, succinct vs full context: AutoChip, arXiv 2311.04887
- Repair vs resampling at equal cost: Olausson et al., arXiv 2306.09896
- Specification-only baseline and reset semantics: "What Do RTL Repair Benchmarks Actually Measure?", arXiv 2610.28595
- Benchmark contamination: VeriContaminated, arXiv 2503.13572
- Error bars, clustering and paired comparisons: Miller 2024, arXiv 2411.00640