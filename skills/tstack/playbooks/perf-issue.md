# Perf issue

You own the measurement story. Tie every fix to a measurement. Adapted from pstack's Perf issue playbook.

1. Capture a baseline on the real surface before changing anything. Vet it, and every later number, with **benchmark-checklist** and the **explain-the-number** principle skill.
2. Trace the code to ground hypotheses. Try the performance mantras in order, and stop at the first that meets the target:
   1. Don't do it.
   2. Do it, but don't do it again.
   3. Do it less.
   4. Do it later.
   5. Do it when they're not looking.
   6. Do it concurrently.
   7. Do it cheaper.
3. A fix that crosses a function boundary gets **architect** first. Verify each attempt before the next (the **sequence-verifiable-units** principle skill), and capture a post-fix measurement.
4. Compare the artifacts, not impressions. Inconclusive or wrong-surface is not a pass.
5. Cite the measurement in the PR. Run `opening-a-pr.md`.

For sustained improvement of a metric, use `hillclimb.md`.

Reply: the baseline, the post-fix number, the change, and the artifact path.
