---
name: session-pickup
description: "Use when resuming one specific pause-safely note, earlier chat, or pushed branch without redoing finished work. Not for broad topic mining across recent chats (use recall) or only this chat (use ketchup)."
disable-model-invocation: true
---

# Session pickup

Adapted from pstack's session-pickup playbook (MIT; `LICENSE` in this folder).

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`.

## Steps

1. **Find the earlier record**, in this order:
   - a resume note: the path given, or `~/.local/state/tstack/resume/<repo-name>-<branch>.md` for the current repo and branch;
   - an earlier chat, through **recall** (Claude Code or opencode history), with **session-outline** for a long one;
   - a pushed branch: `git log`, its PR, and any show-me-your-work log it names.
   Read a long transcript in a subagent and keep only the reduced timeline here (the **guard-the-context-window** principle skill).
2. **Treat the record as reliable.** It is the input, not a claim to re-derive. Don't re-run its repro or redo finished work.
3. **Rebuild the state:** the branch and worktree (`git worktree list`), what landed (`git log`, `git diff` against the base), the open PR and its checks, the open items and the decisions made. A `wip:` commit is unfinished work to continue, not something to redo.
4. **Name the resume point:** what's done, what's left, and the first action.
5. **Check inherited claims on the real app** before relying on them (the **prove-it-works** principle skill): run the verification the record says passed, once, against the current head. A passing self-report in the record is not proof. If a claim fails, say so and fix from there.
6. **Route the rest.** Work from a spec goes back to **spec-to-build**, an open PR to **pr-steward**, and anything else to the matching playbook in **tstack**. This skill ends here.

## Reply

Where the earlier run stopped, what you inherited and what you redid (ideally nothing), which inherited claims you checked and how, the resume point, and where the work was routed.
