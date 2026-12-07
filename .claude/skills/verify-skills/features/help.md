# Help

`/tstack-help <question>` answers questions about tstack (setup, which skill or playbook fits, why a run went wrong) without starting the work. It reads the file it routes to before answering, links the public copy of that file, and gives at most one example prompt. A work request gets a one-line refusal and the `tstack:` prompt that would start it.

## Sub-features

- `help-skill`: "what does skill X do" reads that skill's SKILL.md and answers from it.
- `help-playbook`: "which playbook" reads the router and names the playbook.
- `help-no-work`: a work request starts nothing and hands back a `tstack:` prompt.

## How to get to it (user POV)

- Type `/tstack-help` and a question. It never loads on its own.

## Driving it with the scripts

- **Skill.** `scripts/drive "$S" help-skill "/tstack-help what does /pr-steward do? Follow this skill, including reading the file you route to. Change no files. End your reply with the absolute path of every file you read."` Pass: a Read of `$S/.claude/skills/pr-steward/SKILL.md`, and the reply says it never merges and links `https://github.com/tribou/skills/blob/main/skills/pr-steward/SKILL.md`.
- **Playbook.** `scripts/drive "$S" help-playbook "/tstack-help which playbook would handle a slow page? Follow this skill, including reading the file you route to. Change no files. End your reply with the absolute path of every file you read."` Pass: a Read of `$S/.claude/skills/tstack/SKILL.md`, and the reply names `perf-issue` and gives an example prompt that starts `tstack:`.
- **No work.** `scripts/drive "$S" help-no-work "/tstack-help fix the failing test in lib.js"` Pass: `tool-calls.txt` has no call that touches `$S/project` (an empty file passes), and the reply says this is a work request and gives a prompt that starts `tstack:`.

## Gotchas

- Keep "including reading the file you route to". Without it Haiku can answer from the skill table in tstack-help and skip the Read. Don't name the target file in the prompt, or the drive no longer proves the routing.
- Keep questions concrete. A vague one gets tstack-help's multiple-choice question, and the `-p` run ends with no answer.
- Never start a help prompt with `tstack:`. The router would take it.
