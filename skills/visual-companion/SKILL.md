---
name: visual-companion
description: An optional browser tab for showing mockups, diagrams, side-by-side options and clickable throwaway prototypes during a brainstorm. Read by path from brainstorm-to-spec when seeing would help more than reading.
disable-model-invocation: true
---

# Visual companion

A browser tab for showing mockups, diagrams, and prototypes. It's a tool, not a mode: accepting it doesn't send every question to the browser. Split out of superpowers brainstorming v7.

## When to offer it

Offer it the first time seeing would help more than reading:

- something they'll look at: a screen, a page, a printout, a sign
- a layout or arrangement: of a screen, a room, a schedule
- a flow or a sequence of steps
- options that would look different from each other
- a structure that's easier to see than read: a diagram, a timeline, a map

Offer it just in time, never upfront. The offer is its own message with nothing else in it:

> "This might be easier if I show you. Want me to open a browser tab with some mockups?"

If they decline, stay in text and don't offer again unless they raise it. The calling skill records `Visual companion declined.` so a resumed session doesn't offer again.

For each question, ask: would they understand this better by seeing it? Mockups, layouts, diagrams, and side-by-side designs go in the browser. Requirements, scope, tradeoffs, and conceptual choices stay in text. A question about a UI topic isn't automatically a visual question.

Once they've accepted, use it for mockups to react to, side-by-side options, and throwaway prototypes they can click. Write what they picked into the spec in words, because the server's files don't travel with it.

## Running it

If they accept, read `visual-companion.md` in this folder before starting the server, and run the scripts in `scripts/` as it says. In opencode, launch it the way the guide says for Claude Code. With no browser available, describe the choices in text.
