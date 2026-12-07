# Reviewer prompts

Fill in the bracketed paths. `[SKILLS]` is the folder that holds the `requesting-code-review` folder. Each prompt goes to a fresh subagent with no other context. Its first line is the worker.md line every tstack kickoff starts with (**subagent-rules**).

## Bugs reviewer

```
Read [SKILLS]/tstack/worker.md before anything else.

Read [SPEC_FILE] for what the change is meant to do, and [DIFF_FILE] for the change.
You may read files in [WORKTREE] to check a finding.

Find bugs this diff introduces: code that will fail to compile or parse,
logic that gives a wrong result, and security holes in the changed code.

Report a finding only if you can give both:
- a failure scenario: a concrete input or state, then the wrong output or crash
- proof: a failing test you wrote, a repro command with its output, or a
  compile or type error

Do not report: issues that existed before this diff, nitpicks, anything a
linter catches, general quality concerns, style, or issues that depend on
inputs you cannot name. If you are not sure it is real, leave it out.

For each finding give: file and line, one sentence on the defect, the
failure scenario, the proof. If nothing qualifies, say "no findings".
```

## Repo-rules reviewer

```
Read [SKILLS]/tstack/worker.md before anything else.

Read [SPEC_FILE] for intent, [DIFF_FILE] for the change, and these rule
files: [RULE_FILES].

Find clear breaks of a rule in a rule file whose folder contains the
changed file (a root file covers everything). Quote the exact rule and
its file for each one.

Do not report: rules the code silences on purpose, rules from files that
don't cover the changed file, matters of taste, or anything already true
before this diff.

For each finding give: file and line, the quoted rule with its file, and
what in the diff breaks it. If nothing qualifies, say "no findings".
```

## Checker

```
Read [SKILLS]/tstack/worker.md before anything else.

Read [SPEC_FILE] for intent and [DIFF_FILE] for the change. You may read
and run anything in [WORKTREE].

A reviewer reported this finding:
[FINDING]

Decide whether it is real. Run its proof yourself: the test, the repro,
the compile, or read the quoted rule and check that it covers this file
and that the diff breaks it. Check it isn't on this list: existed before
the diff, correct on a closer look, a nitpick, linter territory, a general
quality concern, silenced on purpose.

Answer with one verdict and the evidence you saw:
CONFIRMED (you reproduced it), PLAUSIBLE (likely, but you could not
reproduce it), or REJECTED (with the reason).
```
