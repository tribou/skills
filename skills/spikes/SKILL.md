---
name: spikes
description: A quick throwaway build to learn what the user wants or whether something works, offered during a brainstorm. Read by path from brainstorm-to-spec.
disable-model-invocation: true
---

# Spikes

Split out of superpowers brainstorming v7.

Agentic work is waterfall, but very, very fast. A quick throwaway build is often the cheapest way to learn what the user wants or whether something works. Offer one when it would help, and when running something could settle a choice faster than asking. When they just want to spike, get out of the way.

- A spike gets no tests or minimal ones, isn't bulletproof, and skips the build workflow and review.
- Build it outside the product code: a scratch folder or its own worktree and branch, named `spike-<topic>`.
- It stays labeled throwaway. Keeping what it produced is a new request that goes back through the spec.
- Bring what the spike taught you back into the conversation, and write the lesson into the spec in words. The spike's code doesn't travel with the spec.
- When the design has real branches worth comparing side by side, run the **arena** skill instead, so competing prototypes are judged against one rubric. Read it at `<skills>/arena/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it.
