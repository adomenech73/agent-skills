# pgroll Application Rollout

Sources: https://github.com/xataio/pgroll/blob/v0.16.3/docs/guides/clientapps.mdx; https://github.com/xataio/pgroll/blob/v0.16.3/docs/guides/orms.mdx; https://github.com/xataio/pgroll/blob/v0.16.3/docs/cli/complete.mdx

## Version Schema Selection

pgroll names a version schema from the base schema and migration version:

```text
<base-schema>_<version-schema>
```

For base schema `public` and migration filename `002_add_bio.yaml`, the common result is:

```text
public_002_add_bio
```

`version_schema` in the migration root overrides the version portion. The filename-derived behavior is what `latest schema` should be used to confirm.

## Configure Every Connection

Set `search_path` at connection creation, not just once on a pooled `db` object.

### psycopg

```python
psycopg.connect(
    database_url,
    options="-c search_path=public_002_add_bio",
)
```

### Node.js pg

```js
await pool.query("SET search_path TO public_002_add_bio");
```

For pools, run the setting through connection initialization/after-connect hooks so every physical connection receives it. If the driver supports URL or DSN connection options, prefer that per-connection mechanism.

### Go

```go
searchPath := "public_002_add_bio"
_, err = db.ExecContext(ctx,
    "SET search_path = "+pq.QuoteIdentifier(searchPath))
```

The quoted identifier must be applied when each pooled connection starts, not assumed inherited.

Treat schema names as identifier values and quote them; do not build them from untrusted strings.

## Rollout Pattern

1. Start the migration.
2. Obtain the exact version schema:

   ```sh
   pgroll latest schema
   ```

3. Deploy the new application with that schema.
4. Keep old applications on the prior schema.
5. Test reads and writes from both versions.
6. Drain old traffic, including workers and scheduled jobs.
7. Complete.
8. Optionally verify the same application against the latest schema after completion.

`pgroll latest schema --local ./migrations` derives a schema name from local migration files before applying them, useful for CI configuration generation. `latest schema` without `--local` reflects database state.

## What Happens Without a Version Schema

If a client does not set `search_path`, PostgreSQL defaults to the base schema (`public`). That bypasses versioned views and accesses physical tables and temporary pgroll columns directly. This can produce invalid assumptions and undermine old/new compatibility.

Avoid schema qualification that hardcodes `public.table`; versioned schema access requires unqualified identifiers to resolve through `search_path`.

## ORM Integration

pgroll can convert SQL emitted by ORMs:

```sh
orm-migration-tool generate-sql | pgroll convert > migrations/NN_change.yaml
pgroll convert migrations.sql --json
```

This is translation assistance, not a safe automatic migration pipeline. After conversion:

- remove transaction wrapper `BEGIN`/`COMMIT` statements;
- replace generated `TODO` transformation expressions;
- provide domain-correct `up` and `down`;
- consolidate unnecessary standalone constraint operations;
- review every raw SQL fallback;
- validate against the prior database state;
- test the ORM through both old and new version schemas.

Some converters cannot represent expression indexes, INCLUDE fields, tablespaces, temporary/unlogged/partitioned table creation, or other SQL forms. A failed conversion is not evidence the PostgreSQL feature is unsupported; it may need manual pgroll operations or reviewed raw SQL.

## CI/CD Gates

Recommended deployment gates:

1. Pin pgroll, PostgreSQL, and migration directory version.
2. Run `pgroll validate` against a database restored to the prior schema state.
3. Assert `status` and expected latest version after start.
4. Start the new app on the exact new version schema.
5. Run concurrent old/new read-write tests.
6. Test active rollback.
7. Promote only after start/backfill and health checks succeed.
8. Complete from a separate gate after old instances drain.

Do not infer command success from exit status alone. Some inspected main-branch paths can print a nonfatal baseline-needed or already-active message; assert status and schema explicitly.

## Connection URL Helper

```sh
pgroll latest url "$PGROLL_PG_URL" --local ./migrations
```

This appends the versioned search path to a URL. The result is a credential-bearing secret; avoid logging it.
