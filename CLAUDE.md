# verilog-agent

A small research project: how well do LLMs write Verilog, and does simulator feedback help them fix it?

**Before running, changing or analyzing anything here, read `.claude/skills/verilog-llm-benchmark/SKILL.md` and follow it.** It defines the metrics, protocol, testbench rules and what not to do.

- Main script: `benchmark.py`. Quick check: `python benchmark.py --n 1 --only seq101`
- `bench1.py` and `agent.py` are earlier versions. Do not add features to them.
- Never show the skill, good designs or testbenches to the model being tested.
- Do not edit or delete anything in `runs/`. It is the raw data.
- Needs `iverilog`, Python with `requests`, and Ollama running for local models.
