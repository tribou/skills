# Spec lifecycle: commands and shapes

Run every `gh` command from inside the repo so `gh` infers the target from the git remote. Never pass `--repo`. Write body files in a scratch folder.

## GitHub issue (personal repos)

```bash
# look for an existing draft before creating one
gh issue list --state open --search "<keywords>"
gh issue list --search "[DRAFT] in:title"

# create the draft before the first question
gh issue create --title "[DRAFT] <type(scope): summary>" --body-file <scratch>/body.md

# load to route or resume, and fetch the current body before each rewrite
gh issue view N --json title,body,comments
gh issue view N --json body --jq .body > <scratch>/body.md

# save after every answer
gh issue edit N --body-file <scratch>/body.md

# handover: strip [DRAFT]
gh issue edit N --title "<type(scope): summary>"
```

The title follows the repo's commit convention: `type(scope): summary`.

## Private draft (team repos)

The draft lives at `~/.local/share/tstack/specs/<key>/<slug>.md`, where `<key>` is the repo-conventions profile key with `/` turned into `_`. Look for an existing draft with `ls -t` in that folder before creating one. The file starts with two lines:

```markdown
Status: draft
Destination: <the team destination from the profile; at handover, the link to the published spec>
```

At handover, publish the spec body (without the state section) to the destination in the team's template, then set `Status: final` and put the link in `Destination:`.

## Routing a given spec

| The spec has | Route |
| --- | --- |
| `[DRAFT]` (or `Status: draft`) and a `## Brainstorm state` section | Resume |
| `[DRAFT]` and no state section | Add a state section, keeping the body, then resume at the first question |
| no `[DRAFT]` (or `Status: final`) and a state section | Revision. A `Next:` line means one is in progress: resume it |
| no `[DRAFT]` and no state section | A placeholder. On adopt, add `[DRAFT]`, fold its body into the spec, add a state section, and start the questions |

An older draft from brainstorming-to-issue is read the same way. Its `Size:` line is dropped, and a `## Brainstorm log` is converted: every `[x]` answer goes into the spec sections, the first unchecked item becomes `Next:`, and the log is deleted.

## Body shape

```markdown
## Intent and why
## Goals, non-goals, anti-goals
## Done check
<commands, screenshots or observations that pass or fail>
## Constraints
## How: the parts the user decided
## Left to the builder
## Phases
<only when the units can be verified on their own and are worth reviewing separately or building in parallel. For each phase: what it changes, its done check, and which phases it depends on>

## Brainstorm state
```

A new draft starts from the raw idea, with every section empty or one line.

## `## Brainstorm state`, always the last section

While drafting:

```markdown
## Brainstorm state
Next: <exactly what waits on the user: the next round's questions (verbatim, numbered), a playback check (which part), the builder check's questions (verbatim, numbered), or a handover step>
<zero or more remember lines, only when true:>
Opted out of questions.
Visual companion declined.
Builder check: ran on this version. Questions for the user: <numbered, verbatim, removed once answered>
```

After handover there is no `Next:` line, and in a team destination there is no state section at all. A personal spec ends with:

```markdown
## Brainstorm state
Handoff: run `spec-to-build #N` in a fresh session.
```

A revision in progress uses the drafting form until its fresh handover.

## Limits

- Never compress, drop or paraphrase recorded content. If a body nears GitHub's 65,536-character limit, ask the user how to split it.
