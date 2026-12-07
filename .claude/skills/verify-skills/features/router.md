# Router

A prompt that says tstack loads the tstack skill from its description. The skill matches the task to one playbook in `tstack/playbooks/`.

## Sub-features

- `router-perf`: a slowness task routes to `playbooks/perf-issue.md`.
- `router-bug`: a broken-behavior task routes to `playbooks/bug-fix.md`.
- `router-question`: a how-does-it-work question with no change wanted routes to `playbooks/investigation.md`.

## How to get to it (user POV)

- Start a prompt with `tstack:`, or type `/tstack` with the task.

## Driving it with the scripts

Every step passes only if `tool-calls.txt` has a `Skill` call for `tstack`, which proves the description loaded it.

- **Perf.** `scripts/drive "$S" router-perf "tstack: the dashboard takes 9 seconds to load and I want it under 2. Pick the playbook and read it, then stop: change no files. Reply with one line: the absolute path of the playbook file you read."` Pass: a Read of `$S/.claude/skills/tstack/playbooks/perf-issue.md`.
- **Bug.** `scripts/drive "$S" router-bug "tstack: clicking save throws a TypeError. Pick the playbook and read it, then stop: change no files. Reply with one line: the absolute path of the playbook file you read."` Pass: a Read of `$S/.claude/skills/tstack/playbooks/bug-fix.md`.
- **Question.** `scripts/drive "$S" router-question "tstack: how does the login redirect work? I want an explanation, no change. Pick the playbook and read it, then stop: change no files. Reply with one line: the absolute path of the playbook file you read."` Pass: a Read of `$S/.claude/skills/tstack/playbooks/investigation.md`.

## Gotchas

- The playbook Read alone doesn't prove the description works: a model could find the file by path. Check for the `Skill` call.
- `/tstack-help` is a separate skill that answers questions about tstack and never routes. See [help.md](help.md).
