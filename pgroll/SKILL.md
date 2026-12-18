---
name: pgroll
description: "Design and run zero-downtime, reversible PostgreSQL schema migrations with pgroll. Use for pgroll CLI, versioned schemas, backfills, rollout, rollback, or migration safety."
license: Apache-2.0
compatibility: Requires PostgreSQL 14 or newer and a pgroll v0.16.x CLI. PostgreSQL 14 has a documented versioned-view RLS limitation.
metadata:
  author: Community
  version: "0.16.3"
  release_date: "2026-12-18"
---

# pgroll

pgroll applies PostgreSQL schema changes as two-phase expand/contract migrations. It can keep old and new schema versions usable simultaneously by exposing versioned views and synchronizing affected data, enabling application rollout before contract and instant rollback while the migration is active.

## Agent Execution Policy

Default to read-only planning, migration review, and `validate`/`status`
inspection. Every command that changes pgroll state or the database is an
operator action and must not run automatically. Before `init`, `baseline`,
`start`, `migrate`, `complete`, `rollback`, or raw SQL, require a confirmed
server, database, schema, pgroll state schema, application environment, reviewed
migration hash, and recovery/backup evidence. `complete` permanently drops
compatibility state and cannot be undone through pgroll; it always requires a
fresh, explicit confirmation after old-client drain evidence. Never run
`--yes`, `--complete`, or `--skip-validation` on the user's behalf.

## Start Here

1. Verify compatibility and connection:

   ```sh
   pgroll --version
   pgroll status
   ```

   Prefer a version-pinned CLI. pgroll supports PostgreSQL 14+, but PostgreSQL 14 versioned views cannot use `security_invoker`; avoid pgroll there when RLS is required.

2. Initialize state once:

   ```sh
   export PGROLL_PG_URL='postgres://...'
   # Operator-only after target and recovery evidence are confirmed:
   pgroll init
   ```

   For an existing populated schema, establish a baseline before applying migrations:

   ```sh
   # Operator-only after reviewing the baseline destination and history:
   pgroll baseline 000_existing_schema ./migrations
   ```

3. Author a declarative YAML or JSON migration. Default to explicit `up` and `down` expressions for any operation that changes data semantics.

4. Validate, start, deploy the new application, then complete:

   ```sh
   pgroll validate migrations/002_make_email_required.yaml
   pgroll start migrations/002_make_email_required.yaml \
     --backfill-batch-size 1000 \
     --backfill-batch-delay 100ms
   pgroll latest schema
   # Deploy the new app using that version schema's search_path.
   # Operator-only irreversible action; requires fresh explicit confirmation:
   pgroll complete
   ```

5. If the migration is still active and the new rollout fails, rollback before completing:

   ```sh
   # Operator-only while the migration is confirmed active:
   pgroll rollback
   ```

## Mental Model

- **Start / expand:** additive physical changes, new columns, backfills, views, and synchronization triggers make the new schema usable while preserving the old one.
- **Active migration:** old and new applications can run concurrently, each with its own version schema in `search_path`.
- **Complete / contract:** old compatibility objects are removed and physical schema names become final.
- **Rollback:** valid only during the active migration. Remove the new version and restore the old exposed schema.

Applications must connect through the intended version schema. With the default `search_path` of the base schema, clients bypass versioned views and can access internal physical columns.

## Quick Navigation

| Situation | Read |
|---|---|
| Install, initialize, baseline, or run the first migration | [references/lifecycle.md](references/lifecycle.md) |
| Choose a rollout, search path, ORM, or CI/CD integration | [references/application-rollout.md](references/application-rollout.md) |
| Write pgroll YAML/JSON operations | [references/operations.md](references/operations.md) |
| Write safe `up`/`down` expressions and backfills | [references/data-migrations.md](references/data-migrations.md) |
| Use CLI commands, flags, directory migration, or history | [references/cli.md](references/cli.md) |
| Diagnose validation, locking, backfill, rollback, or RLS issues | [references/troubleshooting.md](references/troubleshooting.md) |
| Build, test, benchmark, or contribute to pgroll | [references/development.md](references/development.md) |
| Audit the source pages used | [references/sources.md](references/sources.md) |

Reusable assets:

- [assets/create-users.yaml](assets/create-users.yaml)
- [assets/add-required-column.yaml](assets/add-required-column.yaml)
- [assets/rename-column.yaml](assets/rename-column.yaml)
- [assets/rollback-checklist.md](assets/rollback-checklist.md)

## Safe Migration Workflow

1. Capture the current `pgroll status`, database version, schema, CLI version, and relevant table volume.
2. Validate the migration and its semantic reversibility.
3. For data changes, prove both `up` and `down` preserve all values and satisfy new constraints.
4. Select a lock timeout and backfill batch size/delay for the production workload.
5. Start and monitor PostgreSQL locks, trigger overhead, I/O, replication lag, errors, and backfill progress.
6. Read the exact new version schema from `latest schema` or start output.
7. Deploy the new application with that `search_path`; keep old and new versions active.
8. Exercise writes from both versions and verify trigger synchronization.
9. Confirm no old application or migration schema dependency remains.
10. Complete, then recheck constraints, query plans, and final physical schema.

## Decision Rules

- **Use declarative operations first.** They let pgroll plan lock-safe expansion and generate compatibility views.
- **Use raw SQL only as an escape hatch.** pgroll cannot guarantee raw SQL is lock-safe or reversible.
- **Use `expect-one` for controlled rollout.** Prevent `migrate` from consuming several outstanding migrations and removing older version schemas unexpectedly.
- **Separate first deployment from completion.** Complete only after old clients have drained.
- **Treat `up` and `down` as runtime data logic.** They execute on existing rows and future writes through both schemas.
- **Batch large backfills.** Smaller batches and deliberate delay reduce impact but lengthen the active window.
- **Prefer `latest schema --local` in pre-deploy config generation.** Query the database form when deployment must reflect applied state.

## Critical Prohibitions

- Do not complete while old clients still depend on the previous version schema.
- Do not assume `rollback` works after `complete`.
- Do not skip `baseline` when adopting pgroll over a populated existing schema.
- Do not use raw SQL `down` without idempotent cleanup such as `IF EXISTS`.
- Do not combine an ordinary raw SQL operation with declarative operations unless it is intentionally deferred with supported `onComplete` behavior.
- Do not set `search_path` for only one pooled connection; configure every connection/session.
- Do not use PostgreSQL 14 with pgroll versioned views when row-level security is required.
- Do not store database URLs or credentials in migration files or command output.
- Do not use the base physical schema as evidence that old and new version behavior is correct.

## Definition of Done

- The migration validates against the pinned pgroll version and database.
- Start remains safe under production lock and backfill limits.
- Both old and new applications read/write correctly during the active phase.
- The exact version schema is propagated to new application connections.
- Old clients are drained before completion.
- Completion removes old schema objects and synchronization machinery as expected.
- Rollback has been tested only while the migration remains active.

## Links

- [Documentation](https://pgroll.com/docs/latest/getting-started)
- [Releases](https://github.com/xataio/pgroll/releases)
- [GitHub](https://github.com/xataio/pgroll)
