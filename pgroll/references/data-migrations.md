# pgroll Data Transformations and Backfills

Sources: https://github.com/xataio/pgroll/blob/v0.16.3/docs/guides/updown.mdx; https://github.com/xataio/pgroll/blob/v0.16.3/docs/tutorial.md; https://pgroll.com/docs/latest/operations/alter_column/change_type

## `up` and `down`

pgroll transformation expressions are not conventional one-time migration scripts.

- `up` converts old-shape values to new-shape values during backfill and writes through the old schema.
- `down` converts new-shape values back during writes through the new schema.
- pgroll embeds expressions in generated PostgreSQL trigger logic.
- Both execute for future writes for the active migration, not only existing rows.

Test:

- current rows;
- NULL and empty values;
- minimum/maximum type boundaries;
- duplicate or invalid candidates;
- concurrent writes to either schema;
- functions with volatility, randomness, time, or external dependencies;
- whether reverse conversion loses information.

## Expression Examples

### Preserve Value

```yaml
up: amount
down: amount
```

Safe only when type and constraints remain compatible.

### Change Type

```yaml
up: "salary::bigint"
down: "salary::numeric"
```

Confirm precision, overflow, casts, rounding, and PostgreSQL implicit/explicit conversion rules. Operational reversibility does not imply data-value reversibility.

### Populate Required Values

```yaml
up: "COALESCE(email, lower(name) || '@example.invalid')"
down: email
```

Avoid invented values without a domain policy. `email` uniqueness, format, and foreign-key constraints still need to hold for every generated value.

### Literal String

```yaml
up: "'New York'"
```

Defaults and expressions use SQL syntax. YAML/JSON quoting does not replace SQL string-literal quoting.

## Triggered Synchronization

For breaking column changes, pgroll may:

1. add `_pgroll_new_<column>`;
2. install checks/constraints suitable for the new shape;
3. mark rows needing backfill;
4. backfill existing rows in batches;
5. install/update triggers so writes to either schema synchronize the physical representations.

The exact physical names are implementation details. Do not let application code query them.

## Backfill Control

```sh
# Operator-only after validation, backup, and target confirmation:
pgroll start migration.yaml \
  --backfill-batch-size 500 \
  --backfill-batch-delay 100ms
```

Defaults are 1000 rows per batch and no delay. Choose values based on:

- table size and row width;
- write throughput and contention;
- WAL volume and replication lag;
- trigger and expression cost;
- lock waits and timeout/retry duration;
- available maintenance window;
- active compatibility duration.

Smaller batches reduce each unit of work but can increase total elapsed time and trigger overlap. Benchmark settings in the repository use different batch sizes and are not CLI defaults.

## Constraint Tightening

When adding NOT NULL, unique, check, or foreign-key constraints:

- `up` must make every existing row valid;
- old-version future writes must be transformed into valid new values;
- new-version future writes must be convertible back while satisfying old expectations;
- validate against duplicates, NULLs, missing references, and partition/replica behavior;
- monitor errors that abort trigger execution.

Before completion, constraints may include intermediate `NOT VALID` or shadow-column implementations. That does not reduce the requirement that transformed values be valid.

## Lossy Change Policy

If `up` loses information, define how rollback behaves:

- Is the dropped precision recoverable elsewhere?
- Should new writes be rejected rather than irreversibly rounded/truncated?
- Can old and new clients coexist without silent divergence?
- Is a separate archival/validation migration needed?

A trigger that runs both ways does not guarantee business-value reversibility.
