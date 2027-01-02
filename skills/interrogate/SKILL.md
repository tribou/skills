---
name: interrogate
description: "Use when you want adversarial multi-model review to try to break a change or contested design with proven repros. Not for routine diff rule checks (use requesting-code-review) or outside-diff impact (use blast-radius)."
disable-model-invocation: true
---

# Interrogate

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Adversaries try to break a change or a design. A finding survives only when a run proves it. Report the findings. Do not apply fixes.

## Applicability check

Exit with `OUT_OF_DOMAIN: <reason>` before creating worktrees or starting adversaries if there is no concrete diff, behavior change, or design artifact with verifiable failure modes to attack.

## Frame

The scope is what the user names. Otherwise it is the branch diff from its merge base with the base branch, through the working tree. State the intent with the **in-your-own-words** skill, from the user's message, the commits, and the PR description. When the intent is unclear, ask the user in an attended run. In an unattended run (the unattended rule in the **repo-conventions** skill), state your best reading and go on.

## Fan out

Run Phase A steps 3 and 4 and Phase B of the **arena** skill, with four changes. Read the `interrogate reviewers` row of **tstack-models** in place of `arena runners`. Copy the scope's uncommitted changes into each worktree. Start each adversary as a general subagent, never a read-only explorer, because it runs repros. In place of the arena task and rationale, give each adversary the scope, the intent, and this brief:

> Break this change. Prove each finding with a run against the real code, such as a failing test, a repro script, or command output that shows the wrong behavior. For a design or plan, run a prototype or probe the current tree. Keep repros in your own worktree. Report each finding with a title, the exact command, the output it printed, and the output the intent requires. Leave out anything you did not run. That covers style, naming, structure, and risks that need a future change to matter. No findings is a valid result.

## Verify

Verify each finding per arena Phase F by rerunning its command. Keep a finding when the output shows the failure and the failure breaks the intent. Drop the rest. Merge findings that share a root cause.

Skip arena Phases C, D, and E. Adversaries find different failures, so the verdict keeps every verified finding, not one adversary's list.

## Output

- **Intent**: the restatement.
- **Findings**: for each verified finding, the command, its output, how it breaks the intent, and the adversaries that found it. Say "no verified findings" when none survive.
- **Dropped**: for each adversary, the count of dropped findings and why.
