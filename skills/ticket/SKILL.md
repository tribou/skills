---
name: ticket
description: Use when writing, rewriting or tightening a ticket, issue, bug report, investigation or project brief that a team will read, whether it starts from a rough request, a long brainstorm or an existing issue.
disable-model-invocation: true
---

# Ticket

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it. harness-map maps every other action to your harness.

> Give the team enough context to understand the problem, enough bounds to make good trade-offs, and enough checkable criteria to know when it's done, then leave room for the team to solve it.

Write for people on both product and engineering. A junior PM and a junior engineer should each be able to read every section and explain it back. Aim for dense and easy to read, not short: every line carries something the reader needs, in plain words.

## 1. Find the problem

Requests often arrive as a solution ("add Redis caching"). Work back to the problem and who it hurts ("account history is slow"). The title names the outcome, not the mechanism.

A mechanism the request names (a library, a storage choice, "make a hook") is a proposal. Keep it only when the requester says it is required or already decided. Otherwise cut it and list it under `Dropped:`.

## 2. Sort what you have

| You have | It goes in |
| --- | --- |
| Why the work matters, and for whom | Problem |
| The state after it ships | Outcome |
| A behavior that separates done from not done | Acceptance |
| A limit, or a non-goal that stops scope creep | Bounds |
| A choice you'd send the PR back for if it were done another way | Bounds, or Acceptance when someone can observe it |
| Links to other issues, PRs, docs, designs, or a write-up of earlier findings. Never the issue being rewritten | References |
| A gap the reader needs to know about | `Unknown: <the gap>`, in its section |
| How the team builds it: file layout, function names, the mechanism | Leave out. The team decides |
| Facts about the code that go stale: file paths, line counts, how the code works inside today | Leave out |
| Team-wide done items: tests, lint, CI, docs, review | Leave out |
| Anything you inferred, guessed or worked out yourself | Leave out |

Never invent the reason for the work, evidence, reproduction steps, numbers or edge cases. When the request never says what problem it solves, Problem reads `Unknown: why this is wanted.`

Leave out claims about how the code behaves today, even when the source states them as fact ("X loads too late"). They go stale, and a builder treats them as orders. When the claim is the problem itself, describe what a person sees instead.

Use everyday words. When a term is needed, say what it means the first time. Keep a name exactly as written only when the reader types or sees it: a command, a flag, a setting, an error message.

## 3. Pick the type and write it

Leave out any section with nothing in it.

Problem and Outcome are one or two sentences each, in every type that has them. A reader should get the point before the first scroll. When there is more to say, move it: each separate failure or case becomes an Acceptance item, history and earlier findings become a link in References, and the rest is cut.

Acceptance is a numbered list in every type that has it, with Proof as the last item. Merge items that check the same situation, such as the same command, screen or input, into one item when the merged item stays one or two sentences. Keep items about different situations apart. Never nest a list inside an item.

Write each acceptance item as who does what and what they see. Status codes, field names and internal states go only in the proof, when someone checks them. A guard for a neighboring flow names that flow the way its user knows it ("an admin saving a member's details in the portal"), not the screen or code path. When the source gives only a request, file or function name for the flow and doesn't say who uses it, the whole item is `An existing flow keeps working as before. Unknown: who uses this flow`, and a request name goes in the proof.

When the source leaves open which of two results is wanted, such as fix it or document it, don't write acceptance for both. That answer changes what gets built, so ask. With no one to ask, write `Unknown: whether <A> or <B>` and give acceptance only for what holds either way.

**Task** (the default):

```markdown
# <Verb + outcome>

## Problem
<One or two sentences: what is wrong or missing, and for whom.>

## Outcome
<One or two sentences: what is true after it ships.>

## Acceptance
1. <Behavior someone can check, that passes or fails>
2. Proof: <what to show: command output, a screenshot, a recording, a before and after number>

## Bounds
- <Limit or non-goal>

## References
- <Links that help>
```

**Bug:** Observed, Expected, Reproduction, Acceptance with Proof, Bounds, References. Reproduction holds only steps the reporter wrote out, or a run you did. Never build steps from an error message or a description. With no such steps, leave the section out.

**Investigation:** Question, Why now, Timebox, Deliverable. Timebox only when someone gave one. Done is the answer or the decision, not the build.

**Tiny task:** the title and `Done when <observable condition>.`

**Project brief**, only for work that still needs shaping before anyone can build it, where several tickets would share one problem: Problem, Appetite (how much time the work is worth, only when someone said), Outcome, Approach (a rough direction, not steps), Risks, No-gos. Write the brief first. Write its tickets only after the requester accepts its shape.

No type has Decisions, Implementation notes, Summary, Requirements, Definition of Done, error tables or checkboxes.

One ticket is one outcome. A short list of related fixes that are already clear stays one ticket. A large request that needs shaping becomes a project brief, never a set of unlinked tickets. Never split by layer (database, API, UI, tests).

## 4. Edit, then check

Cut the title restated in the body, repeated intent, generic background, and anything a link already carries.

Every answer must be yes:

- Could a junior PM and a junior engineer each explain every section?
- Are Problem and Outcome one or two sentences each?
- Can each acceptance item pass or fail without guessing the implementation?
- Is Acceptance a numbered list, with items about the same situation merged?
- Does the Proof item say what to show?
- Do the bounds stop the likeliest scope creep?
- Is every "how" left one you'd reject in review?
- Is it free of code facts that go stale, and of anything inferred or guessed?
- Does a `Dropped:` line list everything the requester named that the ticket cut?

Write the final text through **unslop**.

## 5. Return

Ask the requester only when the answer changes what gets built or for whom. Otherwise write `Unknown:` and keep going.

Return the ticket, then a `Dropped:` line naming each thing the requester asked for that the ticket cut, with the reason, so they can push back. Leave the line out only when nothing was cut. File it only when asked, where the **repo-conventions** profile says specs live. When that is Jira, follow section 6.

When the source settles a choice that is costly to reverse, such as a public API, a data format or a security boundary, say an ADR is warranted and offer to write one with **adr**. Don't write both without asking.

## 6. Save a Jira description

Follow these steps in order every time you create or update a Jira description, even for a one-word edit. To create an issue, start at step 2 and skip step 3.

1. Fetch the issue.
2. Write the whole description as markdown in your own draft, including the parts you aren't changing. Write every link as `[text](url)`. Jira stores its own markup and returns that, and sending it back breaks headings, lists and links. Never send back the text Jira returned. Retype each part:

   | Jira returns | Send |
   | --- | --- |
   | `h2. Title` | `## Title` |
   | `# item` | `1. item` |
   | `* item` | `- item` |
   | `*bold*` | `**bold**` |
   | `{{code}}` | `` `code` `` |
   | `[text\|url]` | `[text](url)` |

3. With the draft finished, fetch the issue again and compare it with the copy you drafted from. A person may have changed it while you wrote. Read the result before you save, so never put this fetch and the save in one command. Add anything they changed to the draft.
4. Send the whole draft, never only the part that changed.
5. Fetch the issue once more and check that every heading, list and link was stored as one. Jira's own markup in this copy is expected. If something is stored wrong, fix the draft and repeat from step 3.
