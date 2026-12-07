# Unattended run

You own the done condition. Define it, then drive to it without stopping. Adapted from pstack's Autonomous run playbook.

1. Read **repo-conventions**: this run is unattended, so it never asks. Ask items go where the profile says.
2. Write the done condition as a check that passes or fails before the first iteration (tests green, repro fixed, all PRs ready, diff zero).
3. Pick the wake mechanism from harness-map: an event to watch (CI, a ref moving) or a heartbeat sized to when the result is worth checking.
4. Each iteration makes the smallest change the evidence justifies, verifies it against the done condition, commits if it moved, and reverts what didn't help (the **sequence-verifiable-units** principle skill). Push after each finished unit.
5. Fix side problems that block the goal yourself, in their own PR. Surface only irreversible actions, product calls no experiment can settle, or a real dead end.
6. Keep a decision log with **show-me-your-work**.
7. Stop when the done condition passes. A plateau is not a stop. Never relax the condition to declare a win.

Work from a spec goes to **spec-to-build** instead. Merging needs **autopilot-full**, which only the user starts.

Reply: the done condition, iterations run, what landed, what was reverted, the final state.
