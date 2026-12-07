# Hillclimb

You own the metric and the experiment's integrity. One change, one measurement, keep or revert. Adapted from pstack's Hillclimb playbook.

1. Pick a workload that reproduces the user's complaint. Fix one metric, the direction that counts as better, and a stop condition that pairs a target with a minimum number of attempts.
2. Build the measurement harness, prove it can tell the cases apart, vet it with **benchmark-checklist**, then freeze it (the **build-the-lever** principle skill). Record the baseline and a green run of the tests that must keep passing.
3. Open a decision log with **show-me-your-work**: one row per attempt with the hypothesis, the change, before, after, tests and verdict. Keep it out of git.
4. Each hypothesis names a specific mechanism. For speed, order them by the mantras in `perf-issue.md`.
5. Loop: one change, measured before and after with the frozen harness, tests run. Keep it only when the metric moves past noise and the tests stay green; otherwise revert it in full. One commit per kept change. Log the row either way. Independent hypotheses can run in parallel worktrees (**dispatching-parallel-agents**).
6. Push past the first plateau: change category, combine near misses, try something bolder.
7. Stop when the stop condition passes. Never relax it to declare a win, and never edit the harness mid-run.
8. Run `opening-a-pr.md` with the kept commits in the order they landed.

Reply: the metric, baseline to final with the percent change, kept and reverted counts, each kept change in one line, and the decision log path.
