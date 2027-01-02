---
name: principles-index
description: One line per principle-* skill saying when it applies. Read by path from tstack and any skill that applies principles.
disable-model-invocation: true
---

# Principles index

Each entry names when the principle applies. A skill that applies a principle reads that principle's leaf in full at `<skills>/principle-<name>/SKILL.md` (harness-map explains `<skills>`). In a reply, name each principle that changed a decision and the choice it changed, and cite only principles whose leaf you read this session.

Adapted from the Principles section of pstack's router skill (MIT; `LICENSE` in this folder).

## Core

- **laziness-protocol**: refactoring, sizing a diff, or tempted to add abstractions, layers or signal threading. Bias to deletion and the smallest change that solves the problem.
- **foundational-thinking**: before writing logic. Core types and data structures, scaffold-vs-feature order, what concurrent actors share.
- **redesign-from-first-principles**: fitting a new requirement into an existing design. Redesign as if it had been there from day one.
- **attack-the-premise**: two or more fixes that share one premise have failed the same gate. Write the premise down and test it before another fix.
- **subtract-before-you-add**: ordering an addition, refactor or rewrite. Remove dead weight first.
- **minimize-reader-load**: code that's hard to trace. Count layers and hidden state, collapse one-caller wrappers, shrink mutable scope.
- **outcome-oriented-execution**: planned rewrites and migrations with phase boundaries. Converge on the target, without throwaway compatibility states, except for public contracts.
- **experience-first**: product, UX or scope tradeoffs. User delight over implementation convenience.
- **exhaust-the-design-space**: a novel interaction or architecture with no precedent. Build 2-3 competing prototypes before committing.
- **build-the-lever**: any non-trivial work. Build the tool that does or proves it (codemod, script, generator) instead of working by hand.

## Architecture

- **model-the-domain**: stateful logic, or code that branches a lot or repeats a shape assumption across files. Encode the domain in a structure instead of scattered conditionals.
- **boundary-discipline**: validation, error handling or framework adapters. Guards at system boundaries, trusted internal types, pure business logic.
- **type-system-discipline**: designing types or a signature in a typed language. Make illegal states unrepresentable. TypeScript syntax lives in typescript-best-practices.
- **make-operations-idempotent**: commands, lifecycle steps or loops that run amid crashes and retries. Converge to the same end state.
- **migrate-callers-then-delete-legacy-apis**: a new internal API while old callers exist. Migrate and delete in one wave, except for public contracts.
- **separate-before-serializing-shared-state**: concurrent actors might write the same file, branch, key or object. Remove the sharing first.

## Verification

- **prove-it-works**: before declaring a task done. Verify against the real artifact, not a proxy.
- **fix-root-causes**: debugging. Trace the symptom to the first place the system went wrong and fix it there.
- **sequence-verifiable-units**: multi-step work and how commits and PRs stack. Small units that each end in a check.
- **test-behavior-not-implementation**: writing, changing or keeping a test. Assert what users of the code can observe.
- **explain-the-number**: before measuring, and before trusting, reporting or acting on a measured number. Find what limits it.

## Delegation

- **guard-the-context-window**: context filling up. Route bulk to subagents and keep summaries in the main thread.
- **never-block-on-the-human**: tempted to ask "should I do X?" on reversible work. Proceed, show the result, let the user correct.

## Meta

- **encode-lessons-in-structure**: writing the same instruction a second time. Encode it as a lint, flag, check or script instead.

## Close calls

- **laziness-protocol** caps diff size and avoids extra abstractions. **subtract-before-you-add** orders deletions ahead of additions. **minimize-reader-load** flattens layers and hidden state when tracing code.
- **foundational-thinking** settles core structures before writing logic. **model-the-domain** replaces scattered conditionals with a domain structure. **type-system-discipline** encodes invariants in static types.
- **prove-it-works** checks behavior on the real artifact. **explain-the-number** vets a measured metric and its limiter. **test-behavior-not-implementation** keeps tests tied to observable outcomes.
- **redesign-from-first-principles** reshapes a design for a new requirement. **attack-the-premise** tests a shared assumption after two fixes fail the same gate.
