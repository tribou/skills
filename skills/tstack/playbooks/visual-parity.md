# Visual parity

You own exact visual equivalence. The baseline screenshots are the spec, checked by image diff, not by eye. Adapted from pstack's Visual parity playbook.

1. Establish the baseline before any change: a harness that screenshots the current component in each state. No baseline, no parity claim.
2. Never edit the baseline or the harness, and never restructure a component, to make a diff pass. If the baseline looks wrong, record an ask item instead of changing it.
3. Migrate one component at a time. Shared pieces go first. Independent components can run in parallel worktrees (the **separate-before-serializing-shared-state** principle skill).
4. Verify each component by image diff on the real surface. A nonzero diff is a fail: find the pixel change and fix it.
5. Run `opening-a-pr.md` per component or per safe batch.

Reply: the components migrated, each one's diff result, the harness location, and what's left.
