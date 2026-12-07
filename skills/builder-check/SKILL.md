---
name: builder-check
description: Before a spec is handed over, a fresh subagent reads it as the builder would and reports only the questions a wrong guess would make costly. Read by path from brainstorm-to-spec.
disable-model-invocation: true
---

# Builder check

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Split out of superpowers brainstorming v7. Run it once the written spec exists and before you hand it over.

1. Start a fresh general subagent (see harness-map) with the prompt in `builder-check-prompt.md` in this folder. Fill in `[SKILLS]` (the folder that holds this skill's folder), the domain, and how to read the spec: for a GitHub issue, "Read issue #N with `gh issue view N --json title,body`"; for a file, its absolute path. The subagent gets the spec only, never this conversation.
2. When you tell the user you're writing the spec up, say a reviewer will read it first and you may come back once with a few questions. Don't hand over until the check is back.
3. Sort what the builder asks into three piles:
   - **Answered already** by the conversation or the project: put the answer in the spec.
   - **Minor:** a sensible builder could settle it without changing what gets built. Settle it yourself and mark it in the spec as your call.
   - **Theirs:** only the user can answer it, and the answer changes what gets built.
4. Bring the "theirs" pile in one message, most important first. Update the spec with the answers. That's the only round of questions the check produces.
5. Record the result in the spec's state section, `Builder check: ran on this version. Questions for the user: <numbered>`, and remove each question once answered. A changed spec gets a fresh check.

Without a subagent tool, read the spec as that builder yourself.
