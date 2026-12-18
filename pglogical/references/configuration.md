# Provider and Subscriber Configuration

## Topology Model

The investigated pattern was one-way logical replication:

```text
provider server / source database
    |
    | pglogical replication set + replication slot
    v
subscriber server / target database
```

Use distinct node and subscription names that identify environment and direction. Do not use the same subscription name in unrelated recovery or rerun scripts without first inspecting existing state.

The observed incident ran PostgreSQL 15 and pglogical 2.4.6 on Azure Database for PostgreSQL Flexible Server.

## Provider Role

Roles are server-local; identical role names on provider and subscriber are independent principals.

Example shape on the provider:

```sql
CREATE ROLE replication_login
  WITH LOGIN REPLICATION;

GRANT CONNECT ON DATABASE source_db TO replication_login;
GRANT USAGE ON SCHEMA public TO replication_login;
GRANT SELECT ON TABLE public.approved_table_1 TO replication_login;
GRANT SELECT ON TABLE public.approved_table_2 TO replication_login;
GRANT USAGE ON SCHEMA pglogical TO replication_login;
GRANT SELECT ON TABLE pglogical.node TO replication_login;
GRANT SELECT ON TABLE pglogical.replication_set TO replication_login;
GRANT SELECT ON TABLE pglogical.replication_set_table TO replication_login;
```

Create or rotate the role credential out of band through the approved secret
manager; do not add a password clause to this SQL. Replace the table placeholders
only from an approved replication inventory and verify that every grant matches
that inventory. Do not grant schema-wide `ALL TABLES`. Future tables require an
explicit migration-time grant reviewed with the table addition.

On the subscriber, use the role under which the subscription is created as a carefully controlled operational identity. It must be able to create and apply the pglogical state required by the chosen Azure-supported model. See [Security](security.md) for the Azure-owned function failure.

The pglogical model has distinct pieces:

- the provider DSN, used to stream provider changes;
- the subscriber local node DSN;
- subscriber background-worker execution and ownership context.

Do not assume the role embedded in all three is interchangeable. In the conversation, the same restricted replication role was used in the local subscriber context. Using the `postgres` administrator for that local DSN was discussed to separate provider and subscriber privileges, but it was not implemented or proven to be the supported fix. Similarly, `pglogical.subscription_owner` was observed as an empty value; the conversation did not validate changing it.

## Provider Node and Replication Set

Run in the source database:

```sql
SELECT pglogical.create_node(
  node_name := 'source_node',
  dsn := 'host=SOURCE_HOST port=5432 dbname=source_db user=NODE_USER sslmode=require'
);

SELECT pglogical.replication_set_add_table(
  'default',
  'public.approved_table_1'
);

SELECT pglogical.replication_set_add_table(
  'default',
  'public.approved_table_2'
);
```

Supply the node DSN through an approved runtime mechanism if its client context requires credentials. Verify tables have replication identity/primary-key characteristics suitable for updates and deletes.

Inspect selection and compare it to the approved inventory:

```sql
SELECT *
FROM pglogical.replication_set;

SELECT *
FROM pglogical.replication_set_table;
```

Do not continue if a table is missing from the inventory or an unapproved table
is present.

## Subscriber Schema

When structure synchronization is disabled, create the subscriber schema before the subscription.

Recommended shape:

```bash
pg_dump \
  --schema-only \
  --no-owner \
  --no-privileges \
  --exclude-schema=pglogical \
  "$SOURCE_DSN" > subscriber-schema.sql
```

Before import:

1. Review the dump for database-specific ownership, privileged extensions, event triggers, and unsupported objects.
2. Create required source extensions separately; the observed application required `pg_trgm`.
3. Ensure those extensions are in the subscriber's Azure extension allowlist.
4. Create `pglogical` directly on the subscriber; do not import its schema from the provider.
5. Import the reviewed schema into an empty or intentionally prepared target.

`pg_dump --schema-only` does not copy database roles, role memberships, database settings, extension binaries, or non-schema operational state.

## Subscriber Node and Subscription

Run in the subscriber database:

```sql
SELECT pglogical.create_node(
  node_name := 'target_node',
  dsn := 'host=TARGET_HOST port=5432 dbname=target_db user=NODE_USER sslmode=require'
);

SELECT pglogical.create_subscription(
  subscription_name := 'source_to_target',
  provider_dsn := 'host=SOURCE_HOST port=5432 dbname=source_db user=replication_login sslmode=require',
  replication_sets := ARRAY['default'],
  synchronize_structure := false,
  synchronize_data := true
);
```

The DSN must receive its password securely at execution time. Do not copy the example into a checked-in migration.

Choose synchronization mode intentionally:

- `synchronize_structure := false` means the subscriber schema must already exist.
- `synchronize_data := true` means initial table copy is expected; monitor it and avoid uncoordinated writes to target tables.
- If a prior subscription failed after partial state creation, inspect and remove it deliberately before retrying rather than repeatedly creating duplicates.

## Validation

Require all of the following:

```sql
SELECT subscription_name, status, provider_node, slot_name
FROM pglogical.show_subscription_status();

SELECT *
FROM pglogical.local_sync_status;
```

On the provider:

```sql
SELECT slot_name, plugin, slot_type, active
FROM pg_replication_slots
WHERE slot_name = 'EXPECTED_SLOT';
```

Then perform controlled insert, update, and delete tests on representative source tables. Verify:

- subscriber row values and timestamps;
- no duplicate or conflicting writes;
- provider slot advances;
- WAL remains within the retention/storage envelope;
- subscriber background workers persist;
- no repeated initialization or worker-exit messages appear in logs.

## Recreating a Failed Subscription

Preserve evidence first:

1. Capture redacted subscription and synchronization status.
2. Capture provider slot/process state.
3. Download and sanitize subscriber logs.
4. Record schema, role, function ACL, and network evidence.
5. Confirm there are no active writes or external consumers on the subscriber.
6. Build an operator confirmation plan naming the exact subscription,
   subscriber database, provider slot, and recovery point. Do not run the
   following removal commands automatically:

   ```sql
   SELECT pglogical.alter_subscription_disable('source_to_target', true);
   SELECT pglogical.drop_subscription('source_to_target');
   ```

   The second argument to `alter_subscription_disable` is the pglogical immediate/force behavior for the affected version; confirm its signature in the target extension before running it.

7. Verify the old subscription and synchronization state are absent:

   ```sql
   SELECT sub_name
   FROM pglogical.subscription;

   SELECT *
   FROM pglogical.local_sync_status;
   ```

8. Recreate only after the root cause and required schema/privilege state are corrected.
9. Observe `initializing` and then `replicating`; do not stop at the second status value.

Never delete pglogical metadata tables manually as the first repair.
