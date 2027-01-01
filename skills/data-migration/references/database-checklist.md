# Database migration checklist

Adapted from affaan-m/ecc `skills/database-migrations` (MIT; `LICENSE-ecc` in the folder above). Its per-ORM sections are left out; read the ORM's own docs for the pinned version with the **research** skill. The examples are PostgreSQL. Other engines have their own lock and online-DDL rules, so check them the same way.

Go through each item before applying a migration.

## Locks

- Know the lock each statement takes and how long it holds it. In PostgreSQL, most `ALTER TABLE` forms take `ACCESS EXCLUSIVE`, which blocks reads and writes until the transaction ends, even when no rewrite happens. A few take weaker locks: `VALIDATE CONSTRAINT` takes `SHARE UPDATE EXCLUSIVE`, so adding a constraint `NOT VALID` (a brief `ACCESS EXCLUSIVE` lock, no scan) and validating it later avoids blocking writes during the scan.
- Set `lock_timeout` (for example `SET LOCAL lock_timeout = '2s'`) so a statement waiting behind a long transaction fails fast instead of queueing every query behind it. Retry it later. `SET LOCAL` does nothing outside a transaction block, so for a `CONCURRENTLY` statement use `SET lock_timeout` on the same session.
- Keep DDL transactions short.
- Adding a column with a volatile default, such as `clock_timestamp()`, rewrites the table. A nullable column, or a constant default on PostgreSQL 11 or later, doesn't.
- A `NOT NULL` column with no default fails on a populated table. Add it nullable and backfill it. Then add `CHECK (col IS NOT NULL) NOT VALID`, run `VALIDATE CONSTRAINT`, run `SET NOT NULL`, and drop the check, each in its own transaction. On PostgreSQL 12 or later, the validated check lets `SET NOT NULL` skip its full-table scan, which otherwise blocks reads and writes.

## Indexes

- Build an index on a live table with `CREATE INDEX CONCURRENTLY`. A plain `CREATE INDEX` blocks writes for the whole build.
- `CONCURRENTLY` can't run inside a transaction block. Most migration tools need a flag or a separate migration file for it.
- A `CONCURRENTLY` build that fails or times out can leave an invalid index behind. Before a retry, check `pg_index.indisvalid` and remove an invalid one with `DROP INDEX CONCURRENTLY`. Don't retry with `IF NOT EXISTS`: it skips the build and reports success.

## Backfills

- Update in bounded key ranges or batches, committing each one. Never run one `UPDATE` over the whole table.
- Copy the row's current value inside the `UPDATE`, rather than reading it into the app and writing back a stale copy.
- Throttle between batches, and watch replication lag.

## Migration files

- Schema changes and data changes go in separate migrations.
- A migration that has run in any shared environment is never edited. Fix it with a new migration.
- Production rolls forward: undo a bad migration with a new forward migration, not by running `down` in production.
- Test against production-sized data. A migration that takes milliseconds on 100 rows can lock a table for minutes on 10 million.
