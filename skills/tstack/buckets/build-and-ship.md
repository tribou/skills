# Build and ship

Read selected leaves at `<skills>/<name>/SKILL.md` (where `<skills>` is the folder that holds `tstack`).

| Leaf | Trigger | Not for |
| --- | --- | --- |
| **spec-to-build** | Build one or more finished specs in isolated worktrees through local review to ready PRs | Draft specs (`brainstorm-to-spec`), unspec'd work (`feature`), or merging PRs (user-only) |
| **test-driven-development** | Build a feature or fix test first where a cheap test path exists | Pure prose or doc edits (`technical-writing`) |
| **systematic-debugging** | Trace a bug, test failure, or unexpected behavior to its root cause before proposing a fix | Pure provenance questions (`why`) or performance tuning (`perf-issue`) |
| **safe-refactor** | Restructure code and prove callers see identical behavior when the target shape is settled | Deciding a new architecture (`architect`) or changing behavior (`feature`) |
| **dependency-upgrade** | Move a library, framework, runtime, or toolchain to a newer version | Schema or stored-data changes (`data-migration`) |
| **data-migration** | Change a database schema, stored data, serialized format, or shared public contract safely | Library version bumps (`dependency-upgrade`) or code-only refactors (`safe-refactor`) |
| **typescript-best-practices** | Reading, designing, or editing `.ts` or `.tsx` code | Non-TypeScript codebases |
| **dispatching-parallel-agents** | Fan out two or more independent tasks with no shared mutable state | Related bugs or coupled edits sharing files |
| **using-git-worktrees** | Create or verify an isolated git worktree before implementation work | Cleaning up old worktrees (`worktree-cleanup`) |
| **resolving-merge-conflicts** | Resolve an in-progress git merge or rebase conflict cleanly | Full PR follow-up across CI and threads (`pr-steward`) |
| **finishing-a-development-branch** | Decide how to hand off completed, passing branch work via PR | Ongoing PR maintenance (`pr-steward`) or merging PRs (user-only) |
| **pr-steward** | Follow an open PR through conflicts, review threads, and CI to its ready check | Local pre-PR review (`requesting-code-review`) or merging PRs (user-only) |

## Close calls

- `spec-to-build` runs finished specs end to end without merging. The `feature` playbook handles unspec'd work.
- `safe-refactor` executes a settled behavior-preserving move. The `refactor` playbook also decides what to reshape.
- `pr-steward` tends an already-open PR. `finishing-a-development-branch` hands off a finished local branch.
