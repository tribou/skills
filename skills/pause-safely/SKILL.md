---
name: pause-safely
description: Stop cleanly on an explicit stop, leaving a wip commit and a resume note a cold-start agent can pick up from. Never runs on "keep going". Type /pause-safely; autopilot-full sends it to owners on stop.
disable-model-invocation: true
---

# Pause safely

Adapted from pstack's pause-safely playbook (MIT; `LICENSE` in this folder).

Run it only on an explicit stop: the user says stop, pause, or hold, or autopilot-full orders owners to stand down. "Keep going", "going to bed, keep going" and "don't stop" mean don't pause.

## Steps

1. **Stop at a safe point.** Finish the current step or back out of it. Start nothing new. Cancel any subagents you started, and tell any herdr tab you started to stop writing.
2. **Take no irreversible action to pause.** No new PR. No push unless the branch was already pushed, in which case push the wip commit so a replacement can find it.
3. **Commit unfinished edits** as one commit on the current branch, titled `wip: <what was in progress>`. If the tree doesn't build or tests fail, say so in one line of the commit body. With no edits, make no commit.
4. **Write the resume note** outside the conversation, at `~/.local/state/tstack/resume/<repo-name>-<branch>.md` (branch with `/` turned into `-`). Cover:
   - **Intent:** the goal and the smallest change that meets it.
   - **Progress:** what's done, and what's verified, with the commands or proof.
   - **Current state:** branch, worktree path, last commit, whether the tree is clean, open PR, and running processes.
   - **Next steps:** the first action on resume, then the rest.
   - **Key files.**
   - **Gotchas:** what bit you, and what not to redo.
   - The path of the show-me-your-work log, if one exists, instead of repeating it.

## Reply

Where you stopped, what's on disk (paths, no diffs) and what was only in your head, the commits you made and whether the tree is clean, the resume note's path, and the first action on resume. This is a pause, not a final report.
