---
name: no-comments
description: "Use when a branch diff adds or modifies code comments, lint suppressions, or workaround notes before commit. Not for structural code cleanup (use deslop) or prose edits (use unslop)."
disable-model-invocation: true
---

# No comments

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Spawn Comment Sicko. Act on accepted findings.

First read the profile from the **repo-conventions** skill. When its `comments` field is `follow the repo`, the repo's own comment rules override Comment Sicko's keep list.

Defer to Comment Sicko's fresh perspective.

## Applicability check

Exit with `OUT_OF_DOMAIN: <reason>` before spawning Comment Sicko if the scoped diff adds or edits no code comments, lint ignores, or type suppressions.

## Scope

Use the caller's files or diff. Otherwise use the current diff against the base branch, default `main`, including the working tree.

## Steps

1. Start a general subagent whose brief opens with `Read <skills>/comment-sicko/SKILL.md and become Comment Sicko.`, with `<skills>` written out as an absolute path, then the scope. Use the `judgment and prose` row of **tstack-models** and follow the **subagent-rules** skill. Do not restate its rules.
2. Inspect its report and diff. Reject application-code edits, scope escapes, exception-protected deletions, misstated `MUST KILL` reasons, and flags that treat kept intentional code as guilty. Reshape flags on our-code surprises stay actionable. Do not restore those comments. A keep survives only with proof it is about something we cannot change. Audit missed scoped lint and TypeScript suppressions. Correctness or safety suppressions stay actionable `MUST KILL`s. Restore deletions only with exact exceptions and scoped proof. Before accepting thin `IMPORTANT` or `do not remove` kills or keeps, trace their symbol or run the **why** skill on it. If a kill is ambiguous, do not restore. If a keep is refuted or still ambiguous, delete it. Revert and rerun one rejected report with the failure named. Reject a second, report it open, and fail this skill.
3. Fix trivial accepted flags directly by deleting a dead path, dropping a parameter, or using the real API. If any fix needs a shape, run the **architect** skill once for the accepted set and surrounding code. Stop at the sketch. Architect shapes. Step 4 implements.
4. Implement the smallest root-cause fix in scope. Remove every named workaround. If the root cause is out of scope, land the smallest in-scope fix and report the rest open. The **principle-fix-root-causes** and **principle-redesign-from-first-principles** skills guide intent only. Neither authorizes widening the fence nor fixing instances outside it. Never bolt on symptom guards.
5. Constraint comments say `do not remove`, `do not change wording`, or `talk to X before changing`. Leave keeps about things we cannot change. Offer the cheapest in-scope type, runtime, test, or CI lint. Wait for approval in an attended run. In an unattended run (the unattended rule in **repo-conventions**), the default is to encode it when the check is cheap, sits inside the scope, and fails on a real violation, and otherwise to delete the comment and record the constraint as an ask item. If approved, encode then delete. Otherwise delete, report the constraint open, and sketch out-of-scope work.
6. Report the deletion count, restored comments, reruns, architect sketch, fixes, encoding offers, encodings, unenforced constraints, and other open work.
