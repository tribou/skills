# Feature

You own the design. Plan, review, verify. Adapted from pstack's Feature playbook.

1. Read the **repo-conventions** profile. If the work has a spec, hand it to **spec-to-build** instead of this playbook.
2. Trace the affected code. Name the data shape first, with the **model-the-domain** principle skill. A change to stored data or a public contract goes through **data-migration**.
3. Pick the rung on the design ladder in this skill's SKILL.md. For shared code, write the caller's README first.
4. Write the throughput checkpoint as four todo items, keeping each with `n/a: <reason>` when it doesn't apply: blocking first steps; independent workstreams; shared mutable state (split it first, per the **separate-before-serializing-shared-state** principle skill); the smallest safe split, or why one worker is best.
5. Before writing code against a framework or library API, check the pinned version with **research**. Build test first where a cheap test path exists (**test-driven-development**). Hand code to a subagent per **subagent-rules** when the work splits, and to **arena** when the code admits several valid shapes. The agent that writes the code never reviews it.
6. Verify on the real surface with the repo's verify-\<app\> skill, or drive the surface by hand when there is none (**verification-before-completion**, the **prove-it-works** principle skill). Inconclusive or wrong-surface is not a pass.
7. Commit in small ordered units that each end in a check (the **sequence-verifiable-units** principle skill). Push after each.
8. If the design is contested, run **interrogate** before shipping.
9. Run `opening-a-pr.md`.

Reply: what you built, what you chose and why, the throughput checkpoint, open decisions.
