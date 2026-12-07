---
name: deslop
description: A code cleanup pass over the branch's diff before commit. Removes defensive checks on trusted paths, casts that dodge the type checker, needless nesting and code that doesn't match its file, without changing behavior. Read by path from spec-to-build and the tstack playbooks, or type /deslop.
disable-model-invocation: true
---

# Deslop

Starts from cursor-team-kit's `deslop` (MIT; `LICENSE` in this folder).

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`.

## Scope

Only the lines the branch changed: `git diff <base>...HEAD`, where `<base>` is the merge base with trunk, plus uncommitted edits. Code outside the diff stays as it is, even when it has the same problems.

## Remove

- Defensive checks, `try`/`catch` blocks and fallbacks on trusted internal paths. Guards belong at system boundaries (the **boundary-discipline** principle skill).
- Casts to `any`, `as unknown as`, `@ts-ignore` and their equivalents in other languages, when they only dodge a type error. Fix the type instead.
- Deep nesting that early returns would flatten.
- Abstractions, wrappers and options with one caller and no second use in sight (the **laziness-protocol** and **subtract-before-you-add** principle skills).
- Code that doesn't match its file: naming, error handling, imports and structure that differ from the code around it (the **minimize-reader-load** principle skill).

Comments are not this skill's job. When the diff adds comments, run **no-comments** after this pass.

## Rules

- Keep behavior unchanged, unless fixing a clear bug. Name any bug fix in the summary.
- Make small, focused edits, not rewrites.
- Run the repo's tests and type checks after the pass. If one fails, undo the edit that broke it.
- Read the **repo-conventions** profile first when a repo rule might want the code that looks like slop (for example a required error wrapper). The repo's rules win.
- End with a summary of one to three sentences that names the files the diff touched and each edit you made, or, when you made none, why each changed hunk needed none.
