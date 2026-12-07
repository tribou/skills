---
name: autopilot-full
description: Run spec-to-build, then merge each PR that passes pr-steward's ready check at the exact head being merged, landing stacks bottom-up. The only skill that merges. Only the user starts it, by typing /autopilot-full with the specs.
disable-model-invocation: true
---

# Autopilot full

Adapted from pstack's autopilot-full and shipping playbooks (MIT; `LICENSE` in this folder). This is the one place an agent merges a PR. pstack's version never stacks; this one lands the stacks spec-to-build makes, so it carries the stack landing rules.

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. harness-map maps every other action to your harness.

The user starting this skill is the grant to merge. It covers only the PRs this run builds from the specs given. PRs outside the run, and any the user names as theirs, stop at ready.

## Start

1. Read the **repo-conventions** profile. In a team repo where `agents_may_merge` is false, run everything below but stop each PR at ready, and say so at the start.
2. **No verify-\<app\>:** warn at the start that the run lacks scripted proof and that looping before verification is trusted is risky, then run anyway with tests and screenshots.
3. Say at the start what repeats the audit pass (below). In opencode without herdr, say that silent stalls won't be caught between owner reports.
4. Run **spec-to-build** on the specs. Its run record (in `~/.local/state/tstack/runs/<key>/`) is this run's record too.

## Merge conditions

Merge a PR only when every one of these holds, checked right before the merge:

1. It passes **pr-steward**'s ready check at the exact head being merged. Green CI alone never counts.
2. Trunk was fetched just now. If trunk's changes could affect the patch (a conflict, a file both sides changed, a changed caller or dependency of the patch, or a change to which checks run), the branch is updated by merging trunk in, CI is green again, and it is re-verified.
3. No check was loosened to get green: no disabled or soft-failed check, no new allowlist entry, no raised budget. A loosened check found in the diff blocks the merge and becomes an ask item.
4. No approval the forge requires was bypassed. Never give or skip a required approval.
5. In a team repo, the profile says agents may merge.
6. The PR doesn't change the repo's verify-\<app\> skill (`gh pr diff <pr> --name-only`, checked against the profile's verify location). A PR that does stops at ready with an ask item, because verification changes only with the user.

Merge with the strategy the repo allows (`gh api repos/<owner>/<repo> --jq '{allow_merge_commit, allow_squash_merge, allow_rebase_merge}'`), preferring squash, then a merge commit: `gh pr merge <pr> --squash` (or `--merge`). Never `--admin`. Then read the PR back with `gh pr view <pr> --json state,mergedAt,baseRefName,mergeCommit`. A merge command can report success when it only queued the PR or armed auto-merge. A landed PR reads `MERGED` with trunk as its base.

## Landing a stack

From pstack's shipping playbook:

1. Land bottom-up, one PR at a time, starting from the lowest unmerged PR. Stop at the first PR that doesn't pass the ready check. The PRs above it wait.
2. On GitHub, a PR whose base is still its parent's branch merges into that branch, not trunk. Before merging the next PR, its base must be trunk: `gh pr edit <next> --base <trunk>`, then merge trunk into its branch (never rebase), push, and wait for CI and the ready check at the new head.
3. Read each PR back after merging: state, merge time, base branch.
4. A verdict covers one patch. When a branch moves, compare `git patch-id` at the verdict's head with the current head (`git diff <base>...<sha> | git patch-id --stable`) before trusting the old verdict. A different patch needs a fresh ready check.
5. Leave the stack alone while it lands. The only branch change is moving the next PR onto trunk.

## Audit pass

One pass, safe to run again and again, adapted from pstack's autopilot-full. Run it every hour until no delegated work is left:

1. Re-read this skill and fix gaps in the record, such as a PR update or an owner nobody logged.
2. Judge every owner by what it actually did (commits, pushes, PR updates, ask items), never by its status text. For a herdr tab, read its pane (`herdr pane read`); for a subagent, its last report and its branch.
3. An owner is stuck when it errors, can't start, shows nothing new past its expected run time, or hasn't pushed by the first pass. An owner waiting on the user is not stuck: surface its question.
4. Replace a stuck owner right away with a fresh one, given the brief, the branch and the stuck owner's last report. Update the run record.
5. Merge every PR that now meets the merge conditions, following the stack rules.
6. A pass that changed something ends with a short catch-up for the user (**ketchup**). A pass that changed nothing stays quiet.

**What repeats the pass:**

- Claude Code: the harness's loop command with a one-hour interval (`/loop 1h`).
- herdr in either harness: a named herdr pane running a shell loop that sleeps an hour, waits until the parent is idle (`herdr agent wait <parent> --until idle`), then prompts it to run the audit pass.
- opencode without herdr: nothing. The pass runs whenever an owner finishes or reports.

## Stand down on stop

When the user says stop, every owner gets an order to write nothing more, follows **pause-safely**, reports where it stands, and keeps its brief until the user releases it. No merge runs after a stop.

## Reply

Catch the user up with **ketchup**: each PR's state and ready report, what merged and how you confirmed it, stuck owners replaced, ask items, and links to each PR and the run record.
