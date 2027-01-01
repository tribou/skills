---
name: data-migration
description: Use when changing a database schema, stored data, a serialized format, or a public API or other contract that old and new versions of code or clients read and write at the same time.
disable-model-invocation: true
---

# Data migration

Other skills named here sit beside this one. Read each at `<skills>/<name>/SKILL.md`, where `<skills>` is the folder that holds this skill's folder as the harness showed it, and "the **x** principle skill" is `principle-x`. harness-map maps every other action to your harness.

Adapted from juliusbrussee/caveman `migration` (Apache-2.0; `LICENSE` and `NOTICE` in this folder), changed and extended here. The worked example and the ordering rules are from addyosmani/agent-skills `deprecation-and-migration` (MIT; `LICENSE-addyosmani`). The database checklist is from affaan-m/ecc `database-migrations` (MIT; `LICENSE-ecc`). The rules for destructive steps are from riekelt/principal-engineer `operating-safely` (MIT).

Data is the one thing a code revert can't restore. Every step leaves old and new versions working against the same data, every step has a way back, and nothing destructive runs without its own approval.

Read **repo-conventions** first. Its unattended rule decides whether anyone is there to answer.

## Map it before editing

Write these down first:

- **Who reads and writes it:** services, background jobs, imports, admin tools, reports, other teams, installed apps, CLIs, third-party callers.
- **The shape now and the shape wanted.**
- **The compatibility window:** how long an old version keeps running. For a server rollout, until the last old instance drains. For installed mobile apps and distributed CLIs it is months: the contract step waits for the oldest client version still supported, not the next deploy. This is the public-contract exception in the **migrate-callers-then-delete-legacy-apis** principle skill.
- **Who owns each piece.**
- **For each step:** the forward path, the rollback path (or "none", said plainly), and what breaks if it runs out of order.

## Expand, migrate, verify, contract

Each step deploys and rolls back on its own. Renaming `name` to `full_name`:

1. **Expand.** Add `full_name`, nullable. Deploy. Old code ignores it.
2. **Dual-write.** Write both columns on every insert and update, in every path: jobs, imports, admin tools. Deploy.
3. **Backfill.** Copy `name` into `full_name` in batches, off the hot path. Make it safe to rerun and its progress visible: `WHERE full_name IS DISTINCT FROM name`, committed per batch (the **make-operations-idempotent** principle skill).
4. **Verify.** Count the rows that still differ. Go on only at zero.
5. **Switch reads** to `full_name`, still writing both. Deploy, and wait out the rollback window.
6. **Contract.** If `name` is `NOT NULL` with no default, drop that constraint first, or every insert that leaves `name` out fails. Then deploy the code that stops writing `name`. Drop the column in a separate, later deploy, once nothing reads it.

To move readers over gradually, switch them per caller behind a feature flag, keep the old interface as an adapter over the new code, or route a growing share of traffic to the new path and retire the old one at zero.

## Branch and PR

Unless the skill or playbook that sent you here opens the PR itself: start in a worktree on its own branch (**using-git-worktrees**), and finish with `<skills>/tstack/playbooks/opening-a-pr.md`, which runs the local review before the PR opens. Never commit to or push the default branch. Each stage that deploys on its own gets its own PR.

## Rules

- Additive changes go first: a nullable column, a new table, a new field, a new endpoint. Destructive changes go last, alone, in their own deploy, once nothing uses the old shape. Destructive means a drop, a narrowed type, deleted rows or a removed field.
- Every migration has a down path that has been run outside production, or says it is irreversible. In production, undo a step with a new forward migration.
- Backfill in batches, throttled. Build large indexes without blocking writes.
- Before applying a SQL migration, go through [references/database-checklist.md](references/database-checklist.md).
- **Destructive steps get their own approval, one at a time.** First state what it removes: the row count from a query, or the client versions it cuts off. Approval for the migration is not approval for its drop. Unattended default: don't run it; write it as an ask item.
- **Stop when the stage you were asked for passes.** Never run the contract step unasked, even when it's the obvious next one. Name it, with its gate, as the next step.

## Reply

The map, the stage reached and the proof it passed (the counts), the next stage and the gate before it, the rollback for each stage, and each destructive step waiting for approval with its row count or client versions, and the PR for each stage.
