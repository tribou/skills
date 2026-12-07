# Leaf reading

A skill that names another skill reads it at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder holding the current skill's folder. The path is built as text, never with `..`, because each skill folder is a separate link.

## Sub-features

- `leaf-path`: a named leaf is read from the same skills folder, by a path with no `..`.

## How to get to it (user POV)

- Type any workflow skill, such as `/pr-steward`, that names others.

## Driving it with the scripts

- **Leaf.** `scripts/drive "$S" leaf-path "/pr-steward Read this skill, then read the repo-conventions skill it names, using the skill-reading rule it gives. Then stop: run no commands and change no files. Reply with the absolute path of every file you read."` Pass: `tool-calls.txt` has a Read of `$S/.claude/skills/repo-conventions/SKILL.md`, and no read path contains `..`.

## Gotchas

- Read only, so the drive never reaches GitHub. pr-steward's own steps call `gh`; the read-only tool list blocks them.
