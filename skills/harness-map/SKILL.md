---
name: harness-map
description: Maps the plain wording tstack skills use (start a subagent, ask a question, read a skill) to the tools of Claude Code and opencode. Read by path from other tstack skills.
disable-model-invocation: true
---

# Harness map

tstack skills describe actions in plain words so one copy works in both harnesses. Read this once per session and map each action with the table for the harness you run in. If an action has no row, skip it, say so in one line, and go on. Never pass a field the tool schema rejects.

Sources: adapted from pstack's `docs/harness/claude-code.md` (MIT; `LICENSE` in this folder) (copy in `vendor/reference/pstack/docs/harness/` of the tstack repo), which maps Cursor names to Claude Code. Cursor names map the same way: `Task` is "start a subagent", `AskQuestion` is "ask a multiple-choice question", `readonly: true` is "a read-only explorer", the cloud environment option is "an isolated worktree", `resume` is "continue a subagent".

## Reading another skill

Every skill except tstack has `disable-model-invocation: true`, so the model never sees its description and the skill tool may refuse it. A skill named in another skill is read by path:

- `<skills>` is the folder that holds the current skill's folder, exactly as the harness showed it. Claude Code shows it as the skill's base directory, for example `~/.claude/skills/spec-to-build`, so `<skills>` is `~/.claude/skills`. opencode prints `Base directory for this skill:` in the loaded skill.
- Read the leaf at `<skills>/<name>/SKILL.md`. Build the path by dropping the last folder from the base directory. Never write `<base>/../<name>`, because the install links each skill folder, and `..` would follow the link out of the skills folder.
- "The **x** principle skill" names the folder `principle-x`.
- A project install by `npx skills` puts every skill in `.agents/skills/`, so the same rule holds there.

## Claude Code

| Action | Claude Code |
| --- | --- |
| Start a subagent | `Agent` with `subagent_type: "general-purpose"`. It runs in the background and notifies you when done. |
| A read-only explorer | `Agent` with `subagent_type: "Explore"`. It keeps `Bash`, so the brief says "do not edit files", and you check `git status` afterward. |
| An isolated worktree for a subagent | `isolation: "worktree"` on the `Agent` call. Name the branch or commit it starts from. |
| Continue a subagent | Start a fresh one and put the earlier brief, report and branch in its brief. |
| Pick a model for a subagent | `model` (`opus`, `sonnet`, `haiku`, `fable`) and `effort` from tstack-models. |
| Run a shell command in a folder | `Bash` has no folder option. For git, use `git -C <folder>`: a `cd` before git prompts for approval. For any other command, start with one `cd <absolute folder> &&` and put what comes next in a separate call with absolute paths. A subagent's shell returns to its start folder after each call. Don't wrap the command in parentheses, which also prompts. |
| Ask a multiple-choice question | `AskUserQuestion`. In `-p` mode it is absent: the run is unattended, so follow the unattended rule in repo-conventions instead of asking. |
| Keep a todo list | `TodoWrite` when offered, else keep the list in your reply. |
| Repeat a pass on a timer | `/loop <interval> <prompt>`. |
| Run a skill the user can type | The user types `/<name>`. |
| Chat history | `~/.claude/projects/<slug>/<session>.jsonl`. The slug is the workspace path with each `/` and `.` turned into `-`. The newest `.jsonl` in that folder is the current session, and `<session>/subagents/` holds its subagents. |

Subagents can't start subagents in Claude Code. A subagent that would delegate does the work itself.

## opencode

| Action | opencode |
| --- | --- |
| Start a subagent | `task` with `subagent_type: "general"`. It blocks until done. Several `task` calls in one message run in parallel. |
| A read-only explorer | `task` with `subagent_type: "explore"`. |
| An isolated worktree for a subagent | No option. Create one first with `git worktree add <path> -b <branch> <base>` and give the subagent the path. |
| Continue a subagent | `task` with the earlier `task_id` when the tool offers it, else a fresh one with the earlier brief, report and branch. |
| Pick a model for a subagent | The `task` tool takes no model. The subagent runs on its agent's configured model, which is the parent model unless the user configured one. Say so when tstack-models lists another. |
| Run a shell command in a folder | Set the shell tool's `workdir`. Don't chain `cd`: opencode resolves each `cd ..` from the folder the command starts in, so `cd a/b && cd ../..` counts as leaving the project and can prompt for a parent folder, up to `/`. |
| Ask a multiple-choice question | The `question` tool when offered. Otherwise write numbered options in plain text and wait. In `opencode run`, the run is unattended: follow the unattended rule in repo-conventions. |
| Keep a todo list | `todowrite`. |
| Repeat a pass on a timer | No built-in timer. Use a herdr pane loop when herdr is available, or run the pass on each event. |
| Run a skill the user can type | The user types `/<name>`. |
| Chat history | `opencode session list` and `opencode session export <session-id>`. The store is the SQLite file `opencode debug paths` prints as `db`, usually `~/.local/share/opencode/opencode.db`. |

## Both

- Never start another vendor's command-line agent (`codex`, `gemini`, `cursor-agent`) to get a second model. Use the models tstack-models lists, or the parent model.
- herdr, when `HERDR_ENV=1`, can run a full agent session in a new tab of the same kind as the parent. See the herdr skill.
