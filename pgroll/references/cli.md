# pgroll CLI Reference

Sources: https://pgroll.com/docs/latest/cli; https://github.com/xataio/pgroll/blob/v0.16.3/cli-definition.json; https://github.com/xataio/pgroll/tree/v0.16.3/docs/cli

Use `pgroll <command> --help` for the installed release. The latest documented upstream baseline is v0.16.3.

## Global Configuration

| Flag | Environment | Default |
|---|---|---|
| `--postgres-url` | `PGROLL_PG_URL` | local connection URL |
| `--schema` | `PGROLL_SCHEMA` | `public` |
| `--pgroll-schema` | `PGROLL_STATE_SCHEMA` | `pgroll` |
| `--lock-timeout` | `PGROLL_LOCK_TIMEOUT` | 500 ms |
| `--role` | `PGROLL_ROLE` | unset |
| `--use-version-schema` | `PGROLL_USE_VERSION_SCHEMA` | true |
| `--verbose` | `PGROLL_VERBOSE` | false |

CLI flags override environment variables. Keep PostgreSQL URLs secret and redact command output.

## Core Commands

`create`, `validate`, `status`, `latest`, and help are planning/inspection
operations. `init`, `baseline`, `start`, `migrate`, `complete`, `rollback`, and
raw SQL can change persistent database state and require the confirmation gate
defined in `SKILL.md`.

Examples below are command references for a human operator; do not run the
mutating commands automatically.

```sh
# Read-only/planning:
pgroll validate migration.yaml
pgroll status
pgroll latest schema

# Operator-confirmed mutations:
pgroll create --name add_customer_region
pgroll create --empty --name 001_initial_schema --json
pgroll init
pgroll baseline 000_existing_schema ./migrations
pgroll start migration.yaml
pgroll rollback
```

- `create` opens interactive construction unless `--empty` is selected.
- Generated migrations still require semantic review.
- `start --complete` and `start --skip-validation` are intentionally omitted
  from this runbook. Start and validate must be separate reviewed steps;
  completion must never be combined with start.
- `complete` and `rollback` operate on the active migration in the configured schema; `complete` takes no migration file in current docs.

## Directory Workflow

```sh
pgroll migrate ./migrations
pgroll migrate ./migrations --expect-one
```

`migrate`:

- finds supported YAML/JSON files;
- sorts filenames lexically;
- compares filenames/order with database history;
- completes intermediate migrations;
- leaves the final migration active. Do not combine this runbook with
  auto-completion.

Use zero-padded, monotonically sorted migration filenames. `--expect-one` prevents a command from applying multiple outstanding files.

The repository example `.ledger` is not a general runtime ordering mechanism in the inspected source. Do not rely on it unless a specific release documents ledger control.

If existing tables have no pgroll history, baseline first.

## Latest and Inspection

```sh
pgroll latest schema
pgroll latest migration
pgroll latest url "$PGROLL_PG_URL"
pgroll latest schema --local ./migrations
```

`latest url` adds search-path configuration to a connection URL and therefore returns a secret-bearing value. Avoid CI log output.

`status` returns:

- `No migrations`
- `In progress`
- `Complete`

Assert status plus expected version after automation. A zero exit code alone has historically not proved that a migration ran when already active or baseline-needed messages were emitted.

## History and Conversion

```sh
pgroll pull ./migrations
pgroll pull ./migrations --json
pgroll convert old.sql > migration.yaml
pgroll convert old.sql --json > migration.json
pgroll update ./migrations
```

- `pull` writes history missing from the target directory; baseline bounds what is retrieved.
- `convert` accepts a file or stdin, but emits transformations that may contain TODOs and does not aggregate all related SQL.
- `update` rewrites old migration formats after schema-format changes; review the diff and validate output.

## Backfill Flags

Both `start` and `migrate` support:

```text
--backfill-batch-size   default 1000
--backfill-batch-delay  default 0s; accepts ms/s/m/h/d-style durations
```

Run-time delay values and PostgreSQL duration semantics should be checked with installed `--help` because examples and release sources can drift.
