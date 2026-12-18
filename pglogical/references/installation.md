# Azure Installation and Server Preparation

All commands in this document that change Azure or PostgreSQL state are
operator-confirmed runbook steps. Do not execute them from the skill
automatically. Confirm the exact Azure subscription, resource group, server,
database, maintenance window, backup state, and original parameter values
before any change. Capture a restore plan for every static setting.

## 1. Establish the Baseline

Run for the provider and subscriber separately:

```bash
az postgres flexible-server list \
  --resource-group "$RESOURCE_GROUP" \
  --output table

az postgres flexible-server parameter list \
  --resource-group "$RESOURCE_GROUP" \
  --server-name "$SERVER"
```

Record:

- PostgreSQL major and Azure maintenance version;
- current `azure.extensions`;
- current `shared_preload_libraries`;
- `wal_level`;
- `max_worker_processes`;
- `max_replication_slots`;
- `max_wal_senders`;
- `max_logical_replication_workers`;
- pending restart state;
- outbound and inbound network path between the subscriber and provider.

Do not assume the same values are present on both servers.

## 2. Allow the Extension

Merge `pglogical` into the existing allowlist:

Require explicit approval for this server-parameter mutation and preview the
old and proposed complete value first.

```bash
az postgres flexible-server parameter set \
  --resource-group "$RESOURCE_GROUP" \
  --server-name "$SERVER" \
  --name azure.extensions \
  --value "$EXISTING_EXTENSIONS,pglogical"
```

Avoid duplicates and avoid replacing a comma-separated list with only `pglogical`.

## 3. Load the Shared Library

Merge `pglogical` into `shared_preload_libraries`:

This is a static server setting and can affect unrelated extensions. Require a
reviewed before/after value and an approved restart window.

```bash
az postgres flexible-server parameter set \
  --resource-group "$RESOURCE_GROUP" \
  --server-name "$SERVER" \
  --name shared_preload_libraries \
  --value "$EXISTING_PRELOAD_LIBRARIES,pglogical"
```

Set `wal_level` to `logical`. Review worker and slot limits before the rollout. The investigated environment used:

```text
wal_level=logical
max_worker_processes=16
max_replication_slots=10
max_wal_senders=10
max_logical_replication_workers=4
```

Those values are evidence, not universal sizing. Reserve enough workers for the managed server, subscriptions, maintenance, and other extensions.

## 4. Restart and Verify

`shared_preload_libraries` requires a server restart. A restart is an
operator-only change and must not be attempted during unapproved availability
windows:

```bash
az postgres flexible-server restart \
  --resource-group "$RESOURCE_GROUP" \
  --name "$SERVER"
```

Connect to the intended database and run:

```sql
SHOW shared_preload_libraries;
SHOW wal_level;
SHOW max_worker_processes;
SHOW max_replication_slots;
SHOW max_wal_senders;
SHOW max_logical_replication_workers;
SHOW azure.extensions;
```

Proceed only when the active values match the approved plan.

## 5. Install in Each Database

`CREATE EXTENSION` is database-local:

```sql
CREATE EXTENSION IF NOT EXISTS pglogical;

SELECT extname, extversion
FROM pg_extension
WHERE extname = 'pglogical';
```

Azure can list an extension in `azure.extensions` while the extension is not installed in a particular database. Check `pg_extension`, not only the allowlist.

## 6. Confirm Network Connectivity

The subscriber must reach the provider host and PostgreSQL port through the approved VNet/private endpoint, DNS, and firewall path. Test DNS, TCP, TLS, authentication, and the provider replication role separately.

A successful ordinary SQL connection is necessary but does not prove that logical replication can connect. Test with an approved replication-protocol client or the actual subscription and capture the exact protocol error.

## Common Installation Failures

| Symptom | Likely cause | Next check |
|---|---|---|
| `CREATE EXTENSION pglogical` rejected | Extension absent from `azure.extensions` or server/database mismatch | Compare active parameter and target database |
| Library/worker background behavior missing | Not preloaded or server not restarted | `SHOW shared_preload_libraries` and pending restart |
| No provider slot after subscription | Subscriber cannot authenticate/connect, role lacks `REPLICATION`, or initialization failed earlier | Subscriber logs and protocol connectivity |
| Custom extension install attempted | Azure does not allow arbitrary extension binaries | Select an Azure-supported extension instead |
| Insufficient workers/slots | Server-wide capacity is not sized for existing subscriptions | Inventory all slots, workers, and extension use before increasing limits |
