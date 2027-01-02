---
name: spec-to-build
description: "Use when building one or more finished specs unattended into ready PRs without merging. Not for draft ideas without a spec (use brainstorm-to-spec), unspec'd tasks (use tstack), or merging (use autopilot-full)."
disable-model-invocation: true
---

# Spec to build

Replaces the old two-skill flow (write a plan, then build it) with no plan step. The spec is the handoff: confidence comes from verification, screenshots and proof-backed review, not from a plan.

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness. Models come from **tstack-models**, and subagents follow **subagent-rules**.

This run is unattended (the unattended rule in **repo-conventions**). It never asks: it makes any choice it can undo, says what it chose and why, and writes open questions as ask items where the profile says (the **never-block-on-the-human** principle skill).

## Applicability check

Exit with `OUT_OF_DOMAIN: <reason>` before creating worktrees or run records if no finished spec exists or the spec is still a draft (route drafts to **brainstorm-to-spec** and unspec'd work to **tstack**).

## 1. Read the specs

1. Read the **repo-conventions** profile. Its `spec` field says where specs live: GitHub issues in personal repos (`spec-to-build #12 #15 #19`), or the private store, Linear or Jira in team repos.
2. Load each spec. A spec still being brainstormed (a `[DRAFT]` title, a `Status: draft` line, or a `Next:` line in its state section) is not built: report it and route it to `/brainstorm-to-spec`. In a team repo, the published spec carries no state, so also read its private draft in `~/.local/share/tstack/specs/<key>/` (the file whose `Destination:` line links to this spec, `<key>` being the profile key with `/` turned into `_`). Build it only when that draft says `Status: final` and has no `Next:` line. With no private draft, build from the published spec and say so.
3. Each spec is a unit. A spec's phases section splits it into more units, with the dependencies it names. The user never names a phase.
4. Write the run record (below) before starting any owner.

## 2. Coordinate

The parent coordinates and never writes product code.

- Start one owner per unblocked unit, each in its own worktree off trunk (**using-git-worktrees**).
- A dependent unit starts once the unit it depends on is verified, in a worktree branched from that unit's pushed, unmerged branch. Its PR is stacked on that branch.
- Check off phases in the spec as their PRs open.
- Judge each owner by what it did (commits, pushes, PR updates, ask items), never by its status text. Probe an owner that shows nothing new for 30 minutes past its expected run time. An owner that errors or can't start is replaced at once with a fresh one, given the brief, the branch and the stuck owner's last report.
- When the repo's verify-\<app\> skill says two instances can't run side by side (shared ports, data folders or build output), owners take turns running live verification. The parent hands out the turn.

**Phase owners.** When herdr is available (`HERDR_ENV=1`), each owner runs as a full session in a new named herdr tab, using the same agent kind as the parent, so it can start its own subagents. Follow the "Called by a tstack workflow" section of **herdr**. Otherwise each owner is a subagent that writes its own code and stops after deslop in step 5, with its work committed but not pushed. A subagent can't start subagents in Claude Code, so the parent runs the rest from the owner's worktree: **no-comments** (which starts its own subagent), the **requesting-code-review** reviewers and checkers, a fresh agent to fix what they confirm, then the push, the PR and **pr-steward**. In both cases the agent that writes the code never reviews it.

Every owner gets the kickoff in `owner-kickoff.md` in this folder, filled in. Its first line is `Read <skills>/tstack/worker.md before anything else.`

Review findings go back to the same owner when it runs in a herdr tab, because its worktree and context live there. In the subagent fallback they go to a fresh agent with the findings and the branch.

## 3. Per unit

The owner does every one of these, in order, however small the diff. `owner-kickoff.md` carries them to the owner. A skipped step is a failed unit, not a saving. In the subagent fallback, the owner stops after deslop and the parent runs the rest (section 2).

1. **Claim** the issue when the profile's `claim_issue` is true: assign yourself and comment that work started.
2. **Design** with **architect**. Run **interrogate** only when the design is contested.
3. **Build** test first wherever a cheap test path exists, for features and fixes alike (**test-driven-development**). Where a test would need fragile mocks or heavy setup, the closest real check stands in: the verify-\<app\> skill, a script, or a log assertion.
   - A **bug fix** commits the failing repro or test before the fix, so the history proves the fix.
   - A long unit keeps a decision log with **show-me-your-work**.
4. **Verify** with the repo's verify-\<app\> skill (tests plus screenshots or recordings), per **verification-before-completion**.
   - **No verify-\<app\> yet:** verify on the real surface without it, and add an ask item reminding the user to create one, unless the profile's `verify` is `never`.
   - **An out-of-date step** (the spec changed the surface it drives): adapt the step for this run, drive the real surface, record the proof, and add an ask item naming the drift for the next maintain-verification-skill pass. Leave verify-\<app\> unchanged.
   - A failing step on a surface the spec didn't touch is a bug, not drift.
5. **Clean** with **deslop**, then **no-comments**. Run each pass over `git diff <base>...HEAD` and show it: print the diff, then say what the pass changed, or why each changed hunk needed nothing. A pass claimed without reading the diff counts as skipped.
6. **Review locally** with **requesting-code-review**. Fix what it confirms, then re-verify. Plausible findings become ask items.
7. **Push** after each finished unit of work, so a replacement can pick up from the branch.
8. **Open the PR** only after local review passes. Write the title, body and commit messages through **technical-writing**. Use the repo's PR template when it has one. Open it ready or draft as the profile's `pr_open_as` says, link the spec (`Closes #N` for an issue), attach the proof, and put ask items where the profile's `ask_items` says. In a public repo, follow worker.md's public-repo rule: proof that names private repos or apps, local paths or emails stays local, and the PR says it is kept local.
9. **Hand the PR to pr-steward** in loop mode. The owner ends with pr-steward's ready report, item by item.

## 4. Finish

- When every unit's PR has a ready report, record this stage with **agent-usage-audit** (`--stage spec-to-build --target pr:<M>` for each PR) when the profile's `audit` is true. A failed audit is reported, never a reason to stop.
- Report to the user: each PR's link and ready report, the ask items, and the choices you made.
- spec-to-build never merges. Merging is **autopilot-full**'s job, and only the user starts it.

## Run record

Keep it at `~/.local/state/tstack/runs/<key>/<run-id>.md`, where `<key>` is the profile key with `/` turned into `_` and `<run-id>` is the start time (`YYYYMMDD-HHMM`). It lets a replacement parent, or autopilot-full's audit pass, find every owner. One row per unit:

| Unit | Spec | Depends on | Owner (herdr tab or subagent id) | Worktree | Branch | Expected run time | Last seen activity | PR | State |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

Update a row whenever its owner starts, pushes, opens a PR, reports or is replaced.

## Never

- Write a plan, in any form, including code written ahead in markdown.
- Edit verify-\<app\> in a product PR.
- Merge a PR.
