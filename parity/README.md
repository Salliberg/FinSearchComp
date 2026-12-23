# Parity harness for the Harbor adapter

Upstream answers each question with one model call plus a search tool provided by an
internal gateway, which cannot be run outside it. For parity with the
[Harbor adapter](https://github.com/harbor-framework/adapters/tree/main/src/finsearchcomp),
both sides run the same CLI agent (Claude Code, same version) on the same instruction
and are graded by the same judge. Only the harness differs.

| File | Role |
| --- | --- |
| `Dockerfile` | Agent image: `python:3.12-slim` + Claude Code 2.1.329 (change with `--build-arg CLAUDE_CODE_VERSION=...`) |
| `instruction.md` | The Harbor task instruction: upstream prompt plus where to write the answer |
| `run_agent.py` | Runs the agent per question in Docker, writes `chat.json` in `chat.py`'s format |
| `score.py` | Summarises `eval.py` output with the Harbor verifier's rules |

Grading uses `finsearchcomp/eval/eval.py` with the same prompts and scoring rules. Its
changes are limited to parsing the judge reply, counting accuracy (see the upstream
issue), a `--workers` option for parallel judging, and routing a judge name with a `/`
(e.g. `openai/gpt-5.4`) through LiteLLM (`models/litellm_api.py`).

## Run

```bash
pip install -r finsearchcomp/requirements.txt litellm
docker build -t finsearchcomp-parity-claude --build-arg CLAUDE_CODE_VERSION=2.1.329 parity

export ANTHROPIC_API_KEY=...   # agent; add other variables with --pass-env
export OPENAI_API_KEY=...      # judge

python parity/run_agent.py --model claude-haiku-5-5 --tiers t2,t3 --out parity/runs/run1 --workers 6
PYTHONPATH=. python finsearchcomp/eval/eval.py --model_name openai/gpt-5.4 --workers 6 \
  --input parity/runs/run1/chat.json --output parity/runs/run1/eval.json
python parity/score.py parity/runs/run1/eval.json
```

The parity subset is the 33 tasks in the adapter's `parity_task_ids.txt`; pass it with
`--task-ids <file>`. The runner explicitly passes `--disallowedTools WebSearch`
to match the historical parity tool set. Both sides used WebFetch and Bash; native
WebSearch was unavailable.

`run_agent.py` skips tasks that already have a response, so an interrupted run can be
resumed with the same command. Use `--tiers`, `--task-ids` or `--limit` for a subset.

Run T1 on the same UTC day as the Harbor side: `eval.py` refreshes its market
snapshots when they are not from today.

Difference from Harbor's claude-code agent: with a custom `ANTHROPIC_BASE_URL`, Harbor
also sets `ANTHROPIC_DEFAULT_*_MODEL` and `CLAUDE_CODE_SUBAGENT_MODEL` to the agent
model. This runner sets only `ANTHROPIC_MODEL`. Parity ran without a custom base URL,
so both sides used the same model for every call.

## Evidence

`artifacts/finsearchcomp-parity-evidence.tar.gz` contains the sanitized Harbor and
original-side run outputs, task-level trajectories, judge outputs, rewards, the
391-task oracle summary, and the 33-task judge sanity results. It now includes
`chat.json` and `eval.json` for all three original-side runs. The initial
agent-phase log for original run 3 was not retained; its complete answers and
judge outputs are included. `artifacts/harbor-image.Dockerfile` is the Dockerfile
used for the preinstalled Harbor agent image, and `artifacts/run-config.json`
records the agent and judge versions. The adjacent `.sha256` file verifies the
archive. Container files, caches, credentials, account identifiers, usernames,
and private provider names are excluded.
