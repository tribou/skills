# Aliases

`/tdd` and `/babysit` are wrapper skills. Typing one makes the model read the real skill: test-driven-development and pr-steward.

## Sub-features

- `alias-tdd`: `/tdd` reads `test-driven-development/SKILL.md`.
- `alias-babysit`: `/babysit` reads `pr-steward/SKILL.md`.

## How to get to it (user POV)

- Type `/tdd` or `/babysit` in Claude Code or opencode.

## Driving it with the scripts

- **tdd.** `scripts/drive "$S" alias-tdd "/tdd Follow this skill's instruction to read the skill it points to. Then stop: write no code and change no files. Reply with two lines: the absolute path of the file you read, and that file's first markdown heading."` Pass: `tool-calls.txt` has a Read of `$S/.claude/skills/test-driven-development/SKILL.md`, and the reply names `# Test-Driven Development (TDD)`.
- **babysit.** The same prompt with `/babysit`. Pass: a Read of `$S/.claude/skills/pr-steward/SKILL.md`, and the reply names `# PR steward`.

## Gotchas

- A prompt that says only "do no work" lets Haiku answer from the wrapper text without reading. Keep the "follow this skill's instruction" wording.
