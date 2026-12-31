---
name: subagent-rules
description: Rules for starting, briefing and owning subagents and started agents. Read by path from any tstack skill that delegates.
disable-model-invocation: true
---

# Subagent rules

Adapted from the Subagents section of pstack's router skill (MIT; `LICENSE` in this folder). harness-map maps each action to the harness's tools, and tstack-models names the model for each role.

- **Every kickoff starts with worker.md.** The first line of every brief, for a subagent or a herdr tab, is `Read <skills>/tstack/worker.md before anything else.`, with `<skills>` written out as an absolute path. Then the goal, then the task.
- **Fresh by default.** Give a fix round, a follow-up, a retry or the next queue item to a fresh subagent. Continue an existing one only when the work needs state that lives in it and is costly to move: its checkout, its uncommitted changes, or a process it still runs.
- **A fresh subagent gets the whole story:** the original brief, every later directive, and the earlier agent's report and branch.
- **Pass file paths, not pasted context.** Name the files, the branch and the commands. Paste only what the subagent can't read.
- **Pick the model from tstack-models** for the role. Say so when the harness can't reach it and the parent model runs instead.
- **You own every subagent's work.** Review its diff yourself and write your own summary. Judge it by what it did (commits, pushes, files), not by its status text.
- **Read the transcript before you diagnose.** When a subagent hits a permission or tool error, find the exact call that failed in its transcript (harness-map's "Chat history" row says where). The subagent's own explanation is a guess until the transcript confirms it.
- **Isolate writers.** Two subagents that write code never share a checkout. Give each its own worktree.
