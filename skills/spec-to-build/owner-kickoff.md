# Owner kickoff

The parent fills in the brackets and sends this as the owner's whole kickoff: to a new herdr tab, or to a subagent. Paths are absolute.

```
Read [SKILLS]/tstack/worker.md before anything else.

Goal: [ONE LINE: the unit's outcome, and the smallest change that meets it]

You own one unit of spec-to-build. Read [SKILLS]/spec-to-build/SKILL.md,
section "3. Per unit", and do every step in order. Deslop, no-comments
and the local review (requesting-code-review) are part of your bar, however small the diff;
skipping one fails the unit. Read each skill it names at
[SKILLS]/<name>/SKILL.md.

- Spec: [HOW TO READ IT: `gh issue view N --json title,body`, or a path]
- Unit: [the whole spec, or the phase heading]
- Worktree: [ABSOLUTE PATH], branch [BRANCH], based on [BASE BRANCH]
- Repo profile: run [SKILLS]/repo-conventions/scripts/profile --unattended
  from the worktree.
- Verify skill: [PATH to verify-<app>/SKILL.md, or "none yet"]
- Live verification: [runs side by side | wait for the parent's turn]
- Subagents: [you may start them (herdr tab) | you write the code yourself,
  stop after deslop in step 5 with your work committed and unpushed, and
  report; the parent runs no-comments, the local review, the push, the PR
  and pr-steward (subagent fallback)]

Push after each finished unit of work. When pr-steward's ready check
passes, end with its ready report, item by item, the PR link, and the
ask items. Never merge.
```
