# qwen3.5:9b  (run 20261231-142955)

n=5, attempts=3, temperature=0.8, top_p=0.95, max tokens=4096, thinking=off, history=latest

| problem | compile@1 | pass@1 | pass@3 | repair@3 feedback | repair@3 verilator | repair@3 code |
|---|---|---|---|---|---|---|
| counter | 5/5 | 5/5 | 100% | 5/5 | 5/5 | 5/5 |
| counter_en | 5/5 | 5/5 | 100% | 5/5 | 5/5 | 5/5 |
| updown | 5/5 | 5/5 | 100% | 5/5 | 5/5 | 5/5 |
| mux4 | 5/5 | 5/5 | 100% | 5/5 | 5/5 | 5/5 |
| edge_detect | 1/5 | 0/5 | 0% | 4/5 | 5/5 | 3/5 |
| shift_reg | 5/5 | 2/5 | 90% | 4/5 | 5/5 | 5/5 |
| seq101 | 2/5 | 0/5 | 0% | 1/5 | 1/5 | 2/5 |
| serial_rx | 0/5 | 0/5 | 0% | 0/5 | 0/5 | 0/5 |
| **average** | 70% | 55% | 61% | 72% | 78% | 75% |

pass@3: 3 separate answers, no feedback. repair@3: first answer plus up to 2 retries.

- feedback vs verilator, same failed answers: only feedback solved 0, only verilator solved 2, exact paired p=0.500
- feedback vs code, same failed answers: only feedback solved 1, only code solved 2, exact paired p=1.000
- all attempts: 46 COMPILE, 3 CUTOFF, 46 PASS, 26 WRONG
- fresh: 40 attempts, 23,436 tokens, 15 min
- feedback: 28 attempts, 50,440 tokens, 22 min
- verilator: 26 attempts, 40,207 tokens, 13 min
- code: 27 attempts, 36,714 tokens, 16 min
- 8 problems. The p-values describe these problems only, not Verilog in general.
