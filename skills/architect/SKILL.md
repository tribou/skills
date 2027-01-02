---
name: architect
description: "Use when a change crosses function or module boundaries, moves state ownership, or would lock in the wrong shape. Not for single-function edits or settled refactors (use safe-refactor)."
disable-model-invocation: true
---

# Architect

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

## Applicability check

Exit with `OUT_OF_DOMAIN: <reason>` before sketching or starting **arena** if the change stays inside one function or file with no interface, type, or ownership change, or if the target shape is already settled in a spec.

## Method

Before writing code, trace every system the change touches, then sketch two different shapes for it (types, signatures, module boundaries) and pick the one where each piece of state has one owner, each task has one way to do it, and callers need to know least. Redesign instead of patching if workarounds repeat.

For a large or contested design, run the **arena** skill instead of sketching alone.
