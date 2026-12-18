# pgroll Operation Reference

Sources: https://pgroll.com/docs/latest/operations; https://github.com/xataio/pgroll/tree/v0.16.3/docs/operations; https://github.com/xataio/pgroll/blob/v0.16.3/schema.json

All examples below are entries within a migration's `operations` list. YAML and JSON map to the same schema.

Operation files describe database changes but do not authorize execution.
Before applying one, compare it with an approved schema change, review its
`up`/`down`, validate it against a target-like database, and confirm the exact
server/database/schema. Drops, raw SQL, replica-identity changes, and
`onComplete` operations require separate explicit approval because completion
is irreversible through pgroll.

```yaml
version_schema: optional_custom_version
operations:
  - ...
```

Validate with the pinned release's schema and a target-like database. Some prose examples in older docs are inconsistent with `schema.json`; the executable shapes below follow the inspected implementation.

## Contents

- [Tables and Columns](#tables-and-columns)
- [Alter Column](#alter-column)
- [Constraints](#constraints)
- [Indexes](#indexes)
- [Raw SQL and Replica Identity](#raw-sql-and-replica-identity)

## Tables and Columns

### Create Table

```yaml
create_table:
  name: items
  comment: Product catalog
  columns:
    - {name: id, type: serial, pk: true}
    - {name: title, type: text}
    - name: owner_id
      type: bigint
      references:
        name: items_owner_fk
        table: users
        column: id
  constraints:
    - name: items_title_unique
      type: unique
      columns: [title]
```

Column supports `comment`, `nullable`, `pk`, `unique`, `default`, `check`, `references`, and `generated`. Generated expression and identity settings cannot both be used. Constraint types include `unique`, `check`, `primary_key`, `foreign_key`, and `exclude`. Declare a primary key at either column or table level, not both.

### Add Column

```yaml
add_column:
  table: items
  column:
    name: state
    type: text
    nullable: false
  up: "'new'"
```

`up` supplies the new column for existing rows and rows written through the old version. It may be omitted for nullable/defaulted and serial columns. A volatile default requires `up` equal to the default so pgroll can backfill without a table-rewriting `ACCESS EXCLUSIVE` lock; the default is installed at completion.

Adding primary-key or generated columns to an existing table is unsupported in the inspected implementation.

### Rename

```yaml
rename_column:
  table: items
  from: title
  to: name
```

```yaml
rename_table:
  from: items
  to: products
```

Use `from` and `to`; the older rename-column prose may show incompatible field names.

### Drop

```yaml
drop_column:
  table: items
  column: legacy_code
  down: "'unknown'"
```

```yaml
drop_table:
  name: obsolete_items
```

Drops become physical at completion. `down` provides values needed by old-version writes while the compatibility window is active.

## Alter Column

`alter_column` can change type, default, comment, nullability, or add check/unique/foreign-key behavior. The current schema requires `table`, `column`, `up`, and `down`.

```yaml
alter_column:
  table: items
  column: quantity
  type: integer
  up: "quantity::integer"
  down: "quantity::text"
```

Other examples:

```yaml
alter_column:
  table: items
  column: status
  default: "'draft'"       # null drops a default
  comment: "Workflow state" # null removes a comment
  up: status
  down: status
```

```yaml
alter_column:
  table: users
  column: email
  nullable: false
  up: "COALESCE(email, lower(name) || '@example.invalid')"
  down: email
```

```yaml
alter_column:
  table: items
  column: sku
  unique:
    name: items_sku_unique
  up: sku
  down: sku
```

```yaml
alter_column:
  table: items
  column: owner_id
  references:
    name: items_owner_fk
    table: users
    column: id
    on_delete: NO ACTION
  up: owner_id
  down: owner_id
```

Multiple properties may be represented together, but use a change that is semantically explainable. Every transformed existing/future value must satisfy every added constraint.

## Constraints

### Create Multi-Column Constraint

```yaml
create_constraint:
  table: tickets
  name: unique_seller_zip
  type: unique
  columns: [seller, zip]
  up:
    seller: seller
    zip: zip
  down:
    seller: seller
    zip: zip
```

Supported types:

- `unique`
- `check` with `check: "SQL predicate"`
- `primary_key`
- `foreign_key` with `references: {table, columns, ...}`

Provide expressions for exactly every constrained column. Identity expressions are safe only if current/future values satisfy the constraint already.

### Drop Multi-Column Constraint

```yaml
drop_multicolumn_constraint:
  table: tickets
  name: unique_seller_zip
  up:
    seller: seller
    zip: zip
  down:
    seller: seller
    zip: zip
```

Supported drops cover check, foreign-key, and unique constraints. The older singular `drop_constraint` operation is deprecated.

### Rename Constraint

```yaml
rename_constraint:
  table: tickets
  from: old_name
  to: new_name
```

The physical rename occurs during completion.

## Indexes

```yaml
create_index:
  table: items
  name: items_title_idx
  columns:
    - column: title
      sort: ASC
      # collate, nulls, opclass are optional
  method: btree
  unique: false
  predicate: "title IS NOT NULL"
  storage_parameters: "fillfactor = 70"
```

Supported methods: btree, hash, gist, spgist, gin, brin. The implementation builds indexes concurrently, but validate uniqueness and inspect invalid indexes after failure.

```yaml
drop_index:
  name: items_title_idx
```

No standalone rename-index operation is present in the inspected operation registry.

## Raw SQL and Replica Identity

Raw SQL is an escape hatch:

```yaml
sql:
  up: "CREATE TYPE mood AS ENUM ('ok', 'good')"
  down: "DROP TYPE IF EXISTS mood"
```

pgroll cannot guarantee lock safety, compatibility, or reversibility for raw SQL. By default, raw SQL must be the only operation in a migration. `down` must be idempotent because cleanup may run after `up` fails.

To execute SQL on complete:

```yaml
sql:
  up: "SELECT 1"
  onComplete: true
```

`onComplete` cannot be combined with `down`; completion has no pgroll rollback.

The deprecated `set_replica_identity` operation affects the underlying table at start, so both schema versions see it. Prefer a separately reviewed raw SQL migration if replica identity must change.
