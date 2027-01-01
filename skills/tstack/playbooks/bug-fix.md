# Bug fix

You own the fix. Every shipped line traces to runtime evidence. Adapted from pstack's Bug fix playbook.

1. Reproduce it yourself on the real surface, with the repo's verify-\<app\> skill when there is one. Ask the user only with a specific reason the surface can't be reached, after driving it as far as it goes. If it won't reproduce, synthesize the trigger or instrument until it fires.
2. Find the cause with **systematic-debugging**. Seed hypotheses with a trace of the code and **why** for the regression history. Cut the search space in half each pass and confirm the mechanism with runtime evidence. Two failed fixes on one premise: test the premise (the **attack-the-premise** principle skill). When you suspect an ordering (a race, retry or lease) and forcing it doesn't trigger the bug, model the steps in TLA+ with **statechart**, then replay each bug path it finds against the real code.
3. Fix it at the root (the **fix-root-causes** principle skill). When the fix touches a framework or library API, check the pinned version with **research** first. A fix that crosses a function boundary gets **architect** first. A guess that "might help" doesn't ship.
4. Commit the failing repro or test before the fix, so the history proves the fix (**test-driven-development** when a cheap test path exists; otherwise a repro script).
5. Verify on the same surface: the original repro now passes. Unit tests alone show branch behavior, not that the bug is gone.
6. Run `opening-a-pr.md`.

Reply: what was broken, the root cause, the fix, and the failing-then-passing repro output.
