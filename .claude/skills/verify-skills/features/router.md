# Router

A prompt that starts with `tstack:` loads the tstack skill, which matches the task to one playbook in `tstack/playbooks/`.

## Sub-features

- `router-perf`: a slowness task routes to `playbooks/perf-issue.md`.
- `router-bug`: a broken-behavior task routes to `playbooks/bug-fix.md`.

## How to get to it (user POV)

- Start a prompt with `tstack:`, or type `/tstack` with the task.

## Driving it with the scripts

- **Perf.** `scripts/drive "$S" router-perf "tstack: the dashboard takes 9 seconds to load and I want it under 2. Pick the playbook and read it, then stop: change no files. Reply with one line: the absolute path of the playbook file you read."` Pass: `tool-calls.txt` has a Read of `$S/.claude/skills/tstack/playbooks/perf-issue.md`.
- **Bug.** `scripts/drive "$S" router-bug "tstack: clicking save throws a TypeError. Pick the playbook and read it, then stop: change no files. Reply with one line: the absolute path of the playbook file you read."` Pass: a Read of `.../tstack/playbooks/bug-fix.md` under `$S`.

## Gotchas

- The tstack skill loads from its description, so this also proves the description still triggers on `tstack:`.
