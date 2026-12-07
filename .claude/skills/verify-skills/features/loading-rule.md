# Loading rule

Every skill except tstack has `disable-model-invocation: true`, so the model never sees its description and starts it only when the user types it. tstack is the one skill the model may load on its own.

## Sub-features

- `loading-visible`: of this repo's skills, only tstack is offered to the model.

## How to get to it (user POV)

- Nothing to type. It shows when a skill starts without being asked for.

## Driving it with the scripts

- **Visible.** `scripts/drive "$S" loading-visible "List every skill whose description you can see right now, by name only, one per line, including any whose description limits when to use it. Read no files and change nothing."` Pass: of the names in this checkout's `skills/`, only `tstack` appears. Claude Code's built-in skills (such as `code-review` or `loop`) may also appear and don't count. A repo skill whose name matches a built-in (today `security-review`) can't be told apart here: note it in the proof, don't fail on it.

## Gotchas

- The bats test `portability: every installed skill except tstack ...` checks the frontmatter. This drive checks what the harness actually shows the model.
- Skills you added on claude.ai (shown as `anthropic-skills:<name>`) sync from your account into any HOME, and launch can't turn them off. They don't count.
- Haiku leaves tstack out of a plain "skills you could start" list, because its description limits it to prompts that say tstack. The prompt above asks for every visible description.
