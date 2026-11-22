# pgroll Migration Lifecycle

Sources: https://pgroll.com/docs/latest/getting-started; https://github.com/xataio/pgroll/blob/main/docs/concepts.md; https://github.com/xataio/pgroll/blob/main/docs/tutorial.md

## Expand/Contract Lifecycle

pgroll creates a compatibility window between old and new PostgreSQL schema versions.

1. **Initialize:** `pgroll init` installs internal state, functions, migration history, and DDL tracking in the pgroll state schema.
2. **Baseline or migrate:** Adopt an existing database with `baseline`, or apply a migration history to a fresh/pgroll-managed database.
3. **Start / expand:** pgroll performs additive physical changes, creates a new version schema of views, backfills shadow columns where required, and installs synchronization triggers.
4. **Active:** old and new applications coexist. Each connection selects its intended schema with `search_path`.
5. **Complete / contract:** old clients have drained; pgroll drops the old version schema, removes temporary columns/triggers, renames shadow objects, and performs final destructive work.
6. **Rollback:** while still active, drain new clients and run `rollback` to remove the new version. Rollback is not supported after completion.

Physical tables remain in the configured base schema. Version schemas contain views that map logical names and shapes to physical objects.

## Prerequisites

- PostgreSQL 14 or later.
- PostgreSQL 15+ when RLS must be enforced through pgroll versioned views.
- A pgroll CLI pinned to a reviewed release.
- A database role able to create and alter required schemas, tables, constraints, indexes, triggers, and functions.

PostgreSQL 14 cannot create pgroll's versioned views with `security_invoker = true`; table RLS is therefore not a safe security boundary through those views.

## Installation

```sh
brew tap xataio/pgroll
brew install pgroll

# or
go install github.com/xataio/pgroll@latest
```

Release binaries are available for Linux, macOS, and Windows. Source builds require Go 1.24+ in the inspected main branch. Prefer release binaries or a pinned source version over `latest` in production.

## Initialize

```sh
export PGROLL_PG_URL='postgres://user:password@host:5432/database?sslmode=require'
pgroll init
pgroll status
```

Use `--pgroll-schema` or `PGROLL_STATE_SCHEMA` to choose internal state storage. The same pgroll state schema can serve multiple target application schemas.

## Adopt an Existing Schema

```sh
pgroll baseline 000_existing_schema ./migrations --yes
```

Baseline:

- captures the existing target schema in pgroll state;
- writes an empty placeholder migration locally;
- resets the history boundary.

For reconstruction in other environments, manually populate the baseline migration with reviewed `raw SQL` from `pg_dump` or another authoritative schema export. A baseline placeholder alone is not a complete DDL recreation script.

Confirm `pgroll status` and preserve the placeholder in version control.

## First Migration

For an empty/new schema, a create-only initial migration has no old client contract to preserve:

```sh
pgroll validate migrations/001_create_users.yaml
pgroll start migrations/001_create_users.yaml --complete
```

For all later breaking migrations, separate start and complete:

```sh
pgroll start migrations/002_change_users.yaml
pgroll status
pgroll latest schema
# Deploy and verify the new application.
pgroll complete
```

## Start Readiness

Before `start`:

- validate file syntax and referenced objects;
- check that another migration is not active;
- test transformations on representative rows;
- estimate backfill size and duration;
- identify long transactions and blocking locks;
- set production-appropriate batch size/delay and `lock_timeout`;
- create an explicit rollback owner and gate.

The CLI's default DDL lock timeout is 500 ms. Short timeout values can cause retries rather than eliminating lock risk.

## Active-Phase Verification

Check all of these during the overlap:

- reads through old and new version schemas;
- inserts and updates through both versions;
- bidirectional transformation output;
- constraints and uniqueness/foreign-key behavior;
- connection pools reapplying `search_path`;
- scheduled jobs, migrations, reports, and ad hoc tools;
- table bloat, WAL, replication lag, trigger overhead, and latency.

Do not test only the base table, because it exposes physical transition columns and bypasses versioned views.

## Completion Gate

Run `complete` only when:

- no old application instances or jobs can connect;
- old schema rollback is no longer required;
- new writes satisfy the final physical constraints;
- the backfill and active migration have no errors;
- expected query plans and indexes remain valid.

Completion is irreversible through pgroll. It removes the old compatibility version.

## Active Rollback

```sh
pgroll status
# Confirm "In progress"; drain new clients.
pgroll rollback
```

Rollback removes the new version schema and compatibility machinery, returning users of the old schema to pre-start behavior. Test representative old-version reads/writes afterward.

Use [the rollback checklist](../assets/rollback-checklist.md) for production execution.
