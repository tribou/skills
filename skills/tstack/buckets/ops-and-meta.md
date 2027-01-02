# Ops and meta

Read selected leaves at `<skills>/<name>/SKILL.md` (where `<skills>` is the folder that holds `tstack`).

| Leaf | Trigger | Not for |
| --- | --- | --- |
| **pause-safely** | Stop cleanly on an explicit stop with a wip commit and a resume note | Resuming earlier work (`session-pickup`) or unattended "keep going" runs |
| **worktree-cleanup** | Audit `git worktree list` and prune clean, merged worktrees safely | Creating a worktree for new work (`using-git-worktrees`) |
| **show-me-your-work** | Keep an append-only TSV decision trail during long or unattended work and audit it | Short single-step tasks or session tool audits (`session-outline`) |
| **herdr** | Inspect or control Herdr panes, tabs, workspaces, or tabs running agents (`HERDR_ENV=1`) | Ordinary subagent delegation (`dispatching-parallel-agents`) |
| **wizard** | Generate an interactive bash wizard for steps only a human can perform (credentials, consoles) | Steps the agent can execute itself |
| **writing-skills** | Create, edit, or test skills in `skills/` using TDD pressure scenarios | Mining this chat for skill edits first (`reflect`) or capturing user habits (`automate-me`) |
| **reflect** | Mine the current session transcript for durable lessons and propose edits to existing skills | Creating a personal mode skill (`automate-me`) or hand-authoring a new skill (`writing-skills`) |
| **automate-me** | Draft or refresh a personal `-mode` skill capturing how the user works across recent transcripts | General repo skill edits (`reflect`, `writing-skills`) |

## Close calls

- `writing-skills` authors or tests any skill edit. `reflect` extracts lessons from the current session into existing skills. `automate-me` builds or updates a personal `-mode` skill.
- `pause-safely` writes the handoff note on stop. `session-pickup` resumes from it later.
