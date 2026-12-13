---
name: adr
description: Use when recording a technical decision that has been made, or is up for approval, and would be costly to reverse, such as an API, data format, storage, security or architecture choice.
disable-model-invocation: true
---

# ADR

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. harness-map maps every other action to your harness.

An architecture decision record (ADR) says why a lasting choice was made, so a later reader can keep it or overturn it on purpose. A ticket says what must happen now. The code and the PR say how. Link between them, and don't copy one into another.

Write for people on both product and engineering. A junior PM and a junior engineer should each be able to read every section and explain it back. Aim for dense and easy to read, not short.

## 1. Check that it earns an ADR

Write one when the choice is made or is up for approval, and undoing it later would be costly: a public API, a data or file format, where data is stored, a security boundary, a dependency much of the code relies on, or how the system's parts divide the work.

Don't write one for a choice that is cheap to undo or stays inside one place, such as a rename, a refactor or a library swap behind one function. Say it doesn't need an ADR, in one sentence with the reason, and stop. The PR description is enough.

A question that is still open isn't a decision. Send it to **ticket** as an investigation.

## 2. Use only what the source gives

Never invent the reasons, the alternatives, the facts behind them, the consequences or a date. Each of those comes from the requester or the source, or it isn't there.

When a section has nothing from the source, keep the heading and write `Unknown: <what is missing>`. A reader of an ADR needs to know a reason was never recorded, because that changes how freely they can overturn it. This is the one place an empty section stays.

Context is a snapshot of the decision date. Facts as of that date belong in it, such as a version, a preview status or a limit. Leave out code facts the reader doesn't need to follow the choice, such as file paths, line counts and function names.

Use everyday words. When a term is needed, say what it means the first time.

## 3. Write it

```markdown
# <The decision, stated as a choice: "Use X for Y, not Z">

Status: <Proposed | Accepted (YYYY-MM-DD) | Superseded by <link>>

## Context
<The problem and the facts that forced a choice, as of the decision date.>

## Decision
<What was chosen, in plain words: "We use X for Y.">

## Consequences
- <What gets easier, what gets harder, and what the choice assumes>
- Revisit when <the condition the source gave>

## Alternatives
- <Each option the source says was considered, and why it lost>
```

- **Status.** `Accepted` with the date when the source says it was decided. `Proposed` when it still needs approval. With no date given, write `Accepted (Unknown: date)`.
- **Decision** says what was chosen at the level a reviewer would hold a PR to. Steps, commands, file names and the order of work belong in the ticket or the PR. Cut them, and list them under `Dropped:`.
- **Consequences** include the downsides. An assumption the decision rests on goes here, since a reader checks it first when deciding whether to overturn. Keep the revisit condition only when the source gave one.
- **Alternatives** lists only options the source says were weighed. One sentence each on why it lost. No comparison tables.
- **Supersede, don't rewrite.** When a new ADR replaces an old one, the new one links the old in Context, and the old one's Status line changes to `Superseded by <link>`. Nothing else in the old one changes.

## 4. Edit, then check

Cut the triage story, the order the questions were asked in, requirement numbers and test scenarios. A reader needs where the decision landed, not how the meeting went.

Every answer must be yes:

- Could a junior PM and a junior engineer each explain every section?
- Does every reason, alternative and consequence come from the source?
- Does Decision say what was chosen, with no steps or commands?
- Does a `Dropped:` line list everything from the source that the ADR cut?

Write the final text through **unslop**.

## 5. Return

Return the ADR, the path it would be saved at, then the `Dropped:` line. Leave the line out when nothing was cut. The path is the repo's existing ADR folder, such as `docs/adr/` or `docs/decisions/`, following its numbering and naming. Otherwise it's `docs/adr/NNNN-<short-title>.md`, numbered after the highest existing one.

Write the file only when asked. Never commit, push or open a PR. Say the file is uncommitted. A ticket that the decision constrains links the file's path.
