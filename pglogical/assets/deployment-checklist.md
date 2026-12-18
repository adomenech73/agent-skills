# pglogical Azure Deployment Checklist

## Plan

- [ ] PostgreSQL major versions and Azure-supported pglogical versions recorded.
- [ ] One-way replication direction and source of truth documented.
- [ ] Target tables, expected volume, keys, replication identities, and schema dependencies inventoried.
- [ ] Subscriber write isolation and rollback/cutover behavior reviewed.
- [ ] Backup and maintenance windows approved.
- [ ] Provider/subscriber network, DNS, TLS, and firewall path tested.

## Server Preparation

- [ ] Existing extension allowlist captured.
- [ ] Existing preload library list captured.
- [ ] `pglogical` added to both lists without replacing other values.
- [ ] `wal_level` and worker/slot limits reviewed and applied.
- [ ] Required restarts completed.
- [ ] Active parameters verified with no pending-restart assumption.
- [ ] `pglogical` installed in the intended database on both servers.

## Roles and Schema

- [ ] Dedicated provider replication role created.
- [ ] Provider role has `LOGIN` and `REPLICATION`.
- [ ] Database, schema, source table, and pglogical metadata grants reviewed.
- [ ] Subscriber operational role reviewed.
- [ ] Required application extensions allowlisted and created.
- [ ] Schema-only dump excludes the provider `pglogical` schema.
- [ ] Subscriber schema, constraints, identities, ownership, and sequence behavior reviewed.
- [ ] No credentials are stored in SQL, logs, source control, or chat.

## Subscription

- [ ] Provider/subscriber nodes use distinct, descriptive names.
- [ ] Replication set includes only intended tables.
- [ ] Synchronization options match the preloaded schema/data plan.
- [ ] Subscription creation DSN is injected securely at runtime.
- [ ] Subscription status is `replicating`.
- [ ] Provider slot exists and is active.
- [ ] Subscriber manager/apply workers persist.
- [ ] Initial sync state converges.

## Data and Failure Validation

- [ ] Insert/update/delete tests replicate.
- [ ] Conflicting subscriber writes are blocked or operationally controlled.
- [ ] Replication lag, WAL, storage, worker, and CPU signals are monitored.
- [ ] Subscriber logs checked for nonrecoverable initialization errors.
- [ ] Original diagnostic-log parameter values captured before temporary logging.
- [ ] Exact log filename, incident time window, grep results, and redacted context retained.
- [ ] `pg_replication_origin_session_setup` privilege checked if initialization fails.
- [ ] Any `azure_pg_admin` membership has explicit approval, owner, expiry, and revocation plan.
- [ ] Logs and support artifacts are sanitized before sharing.

## Operational Closure

- [ ] Monitoring and escalation owner documented.
- [ ] Credential rotation procedure documented.
- [ ] Recovery and re-synchronization procedure tested.
- [ ] Temporary diagnostic settings removed.
- [ ] Broad temporary grants revoked or formally excepted.
