---
name: safe-refactor
description: Use when restructuring code without changing what it does, such as extracting, renaming, moving, splitting or merging modules, or consolidating duplicates, and the result must be provably equivalent.
disable-model-invocation: true
---

# Safe refactor

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Adapted from juliusbrussee/caveman `safe-refactor` (Apache-2.0; `LICENSE` and `NOTICE` in this folder), changed and extended here. The language-neutral rules are from samber/cc-skills-golang `golang-refactoring` (MIT).

The structure changes and nothing a caller can observe does. The same proof runs before the first edit and after the last, and every state in between builds and passes it. The Refactor playbook in **tstack** decides what to reshape; this skill is how to move the code.

## Before the first edit

1. **Name what must stay the same.** Return values, errors, ordering, side effects (including mutation of inputs, logging and I/O), public names and compatibility. Changing anything on that list is out of scope unless the user scoped it in.
2. **Find where the change reaches** with **blast-radius**: callers, plus what a symbol search misses, such as reflection, serialized field names, templates, config keys and other languages reading the same data.
3. **Check coverage where the change reaches**, not the repo's overall number. Where it's thin, write characterization tests that pin what the code does today through its public interface (the **test-behavior-not-implementation** principle skill). Their expected values are today's outputs, quirks included, because keeping them is the requirement. Commit them alone, green against the old code.
4. **Run the proof and record it:** the exact commands and their results. This is the before.

## Moving

- Move one boundary at a time: one module, one ownership move or one signature per step.
- Prefer tool edits to hand edits: an LSP or IDE rename, extract or move; a codemod; a rewrite tool such as `ast-grep`, `comby`, `jscodeshift` or `gofmt -r`. When the same edit repeats across many sites, run or write a rewrite tool (the **build-the-lever** principle skill). After a tool rename, search for the old name in strings, serialized fields, templates and config, which the tool can't see.
- Every intermediate state builds and passes the proof. Commit at each green step (the **sequence-verifiable-units** principle skill).
- When a step goes red, revert to the last green commit and retry in a smaller step. Don't patch forward from a state you no longer trust.
- Keep feature changes, bug fixes, and new dependencies or config out of the refactor. A quirk you'd like to fix, such as loose equality or a mutated input, stays as it is. Report it as a separate change for after the refactor lands. A commit is structural or behavioral, never both.

## Done

Run the same proof, with the same commands. Stop when it matches the before and the asked-for structure is in place.

## Reply

What must stay the same, the characterization tests added, the proof commands with their before and after results, the commits in order, and each quirk or bug left in place for a separate change.
