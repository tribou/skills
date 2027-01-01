---
name: brainstorm-to-spec
description: Turn an idea into a spec a builder can work from unattended, saved after every answer so it resumes in any session or harness. Use when the user types /brainstorm-to-spec, with or without a spec number or path to resume.
disable-model-invocation: true
---

# Brainstorm to spec

A thin coordinating skill. It runs the leaves below in order and owns only persistence, the spec's shape, and the handover. The spec is the handoff: spec-to-build builds from it in a fresh session, with no plan in between.

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. harness-map maps every other action to your harness. Exact commands, body shapes and the state section are in `spec-lifecycle.md` in this folder.

## 1. Profile

Read the **repo-conventions** profile first. Its `spec` field says where the spec lives, and `mode` says personal or team.

- Personal repo: the spec is a GitHub issue titled `[DRAFT] <type(scope): summary>` until handover.
- Team repo: the draft stays private, in `~/.local/share/tstack/specs/<key>/<slug>.md` with `Status: draft`, whatever the final destination. Only the handover sends it to the team destination (the team repo's issues with their template, Linear, Jira, or a private issue in one of the user's own repos), with no `[DRAFT]` title.

This skill needs the user. In an unattended run (the unattended rule in repo-conventions), write the spec from the request with every choice marked as your call, put the open questions in `Next:`, save, and stop without handing over.

## 2. Entry

**No spec given.** Search for an existing draft first (`spec-lifecycle.md` has the searches). A plausible match: show it and ask whether to adopt it or start fresh. Never reuse or duplicate silently. Otherwise create the draft, ending in its `## Brainstorm state` section, before the first question.

**A spec given** (`#N`, a URL, or a path): load it and route by its state section, as `spec-lifecycle.md` says: resume a draft, start a revision of a handed-over spec, or adopt a placeholder.

If everything that matters is already in the request, write it as the spec, say so, and hand over. No questions.

## 3. Questions

Run the **grilling** skill, with these limits:

- At most 2 questions per round: the two where a wrong guess costs most. Each has your recommended answer, worded so "yes" accepts it. The cap never turns a question into a call. Every other question that passes grilling's test waits for a later round, and the message names it in one line, `Still to ask: <titles>`.
- Your calls go into the spec, each in the section it affects and marked as your call.
- The first message also tells the user they can skip the questions and have you write the spec now. If they do, write it from the request, mark your calls, add `Opted out of questions.`, and hand over with no builder check.
- Facts are your job. Look them up (the codebase, the user's files, the web) instead of asking.
- Play back each part as soon as you understand it, in about 200 words, marking guesses as guesses. Only what the user said goes in unmarked.

Bring in a leaf when it helps:

- **visual-companion** when seeing would help more than reading.
- **spikes** when a quick throwaway build would settle a choice faster than asking.
- **arena** when the design has real branches, so competing prototypes are judged against one rubric.

## 4. Save after every answer

As soon as each answer arrives, before anything else, so a hard stop at any moment owes nothing:

1. Fetch the current spec from its destination.
2. Rewrite it from that copy, never from memory: put the outcome, and any call you made this round, into the matching section.
3. Set `Next:` to the next round's open questions, verbatim, or to the next step (a playback, the builder check's questions, a handover step).
4. Save it back.

Save outcomes only: no Q&A logs, no quotes of the user, no decision history. Redo cheap work instead of saving it midway.

## 5. The spec's shape

`spec-lifecycle.md` has the template. Every spec has:

- Intent and why; goals, non-goals and anti-goals; constraints; how (the parts the user decided, as they decided them); and what is left to the builder.
- **A done check that can pass or fail**: the commands, screenshots or observations that prove it works.
- **No list of possible edge cases.** Listing them up front invents edge cases that don't exist and slows the work. Verification and code review find the real ones against real code.
- **No size labels.**
- **A phases section only when** its units can be verified on their own and are worth reviewing separately or building in parallel. Size alone is not a reason to split. Shipping together is a separate choice, because a stack can merge all at once. Each phase says what it changes, its done check, and which phases it depends on. A phase that depends on another becomes a stacked PR. An independent phase becomes its own PR linked to the parent spec.

If the request is really several independent projects, say so, agree on an order, and give each its own spec.

Write the spec through the **unslop** skill.

## 6. Builder check, then hand over

Run the **builder-check** skill on the finished spec (skip it for a spec with no open design, such as an opt-out). Then hand over:

- **Personal repo:** strip `[DRAFT]` from the title, reduce the state section to its handed-over form, and record this stage with the **agent-usage-audit** skill (`--stage brainstorm-to-spec --target issue:<N>`) when the profile's `audit` is on. A failed audit is reported, never a reason to stop.
- **Team repo:** write the spec to the team destination in the team's template, with no `[DRAFT]` title, no labels of yours and no state section. Set the private draft to `Status: final` and record the destination's link in it, because spec-to-build reads that private state to know the spec is final.

Then give the user the link, the list of your calls so they can check them, and one line: "Run `spec-to-build <spec>` in a fresh session." Stop. Changes come back through `/brainstorm-to-spec <spec>`.

## Resume and revision

- Never re-ask anything settled. A line marked as your guess stays a guess until the user confirms it.
- Act on `Next:`: re-ask a question verbatim, rebuild a playback from the spec, re-ask builder-check questions without rerunning the check, or redo a handover step.
- Honor the remember lines (`Opted out of questions.`, `Visual companion declined.`).
- A revision of a handed-over spec never re-adds `[DRAFT]`. It runs the questions scoped to what changed, a fresh builder check if the design changed, and a fresh handover.
