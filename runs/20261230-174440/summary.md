# qwen3.5:9b  (run 20261230-174440)

n=5, attempts=3, temperature=0.8, top_p=0.95, max tokens=4096, thinking=off, history=latest

| problem | compile@1 | pass@1 | pass@3 | repair@3 feedback | repair@3 verilator | repair@3 code |
|---|---|---|---|---|---|---|
| counter | 5/5 | 5/5 | 100% | 5/5 | 5/5 | 5/5 |
| counter_en | 5/5 | 5/5 | 100% | 5/5 | 5/5 | 5/5 |
| shift_reg | 5/5 | 0/5 | 0% | 5/5 | 4/5 | 3/5 |
| seq101 | 1/5 | 0/5 | 0% | 1/5 | 2/5 | 1/5 |
| serial_rx | 1/5 | 0/5 | 0% | 1/5 | 1/5 | 1/5 |
| **average** | 68% | 40% | 40% | 68% | 68% | 60% |

pass@3: 3 separate answers, no feedback. repair@3: first answer plus up to 2 retries.

- feedback vs verilator, same failed answers: only feedback solved 1, only verilator solved 1, exact paired p=1.000
- feedback vs code, same failed answers: only feedback solved 3, only code solved 1, exact paired p=0.625
- all attempts: 40 COMPILE, 29 PASS, 31 WRONG
- fresh: 25 attempts, 15,554 tokens, 11 min
- feedback: 25 attempts, 51,843 tokens, 53 min
- verilator: 25 attempts, 37,211 tokens, 35 min
- code: 25 attempts, 41,538 tokens, 30 min
- 5 problems. The p-values describe these problems only, not Verilog in general.
