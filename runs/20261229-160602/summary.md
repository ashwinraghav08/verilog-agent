# qwen3.5:9b  (run 20261229-160602)

n=1, attempts=3, temperature=0.8, top_p=0.95, max tokens=4096, thinking=off, history=latest

| problem | compile@1 | pass@1 | pass@3 | repair@3 feedback | repair@3 code | blind@3 |
|---|---|---|---|---|---|---|
| seq101 | 1/1 | 1/1 | needs n>=3 | 1/1 | 1/1 | 1/1 |
| **average** | 100% | 100% | - | 100% | 100% | 100% |

pass@3: 3 separate answers, no feedback. repair@3: first answer plus up to 2 retries.

- feedback vs code, same failed answers: only feedback solved 0, only code solved 0, exact paired p=1.000
- feedback vs blind, same failed answers: only feedback solved 0, only blind solved 0, exact paired p=1.000
- all attempts: 1 PASS
- fresh: 1 attempts, 1,124 tokens, 1 min
- 1 problems. The p-values describe these problems only, not Verilog in general.
