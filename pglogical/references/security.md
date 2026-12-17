# Security and Privilege Boundaries

## Secret Handling

Provider DSNs contain credentials and must be treated as secrets. Store them in the approved secret manager and inject them only at subscription creation time. Avoid:

- command history containing passwords;
- checked-in `.env`, SQL, Terraform, or shell files;
- `show_subscription_status()` output copied without review;
- server logs and support bundles with DSNs;
- signed Azure log-download URLs;
- application database owner credentials reused for replication.

Rotate any credential exposed in troubleshooting output or chat.

## Role Design

Use a dedicated replication login on the provider. The role should be:

- `LOGIN`;
- `REPLICATION`;
- allowed to connect to only the source database;
- granted `SELECT` only on required source tables;
- granted metadata/schema access required by pglogical;
- not an application owner;
- not a human user;
- not a member of `azure_pg_admin` by default.

The provider and subscriber replication-related roles are distinct even if names match. Review each server independently.

## Azure Administrator Membership

`azure_pg_admin` is a broad Azure PostgreSQL administrative role. Giving it to a replication login expands its ability far beyond the one catalog function needed by pglogical.

The local incident showed that this membership allowed a stalled subscription to become `replicating`, but it did not establish that Azure supports the pattern or that it is safe for production.

The alternative of storing `postgres` credentials for a subscriber-local node would also have a high blast radius. Keeping a single restricted provider credential was the operational preference in the conversation, but it led to the Azure-owned function failure. Neither alternative should be accepted without a support-backed execution model.

Classify such a grant as:

- an explicitly approved experiment or temporary workaround;
- time-bounded;
- monitored;
- documented in the incident;
- removable;
- not evidence of a least-privilege design.

Escalate to Microsoft for a supported granular mechanism when Azure-owned objects prevent the required replication function grant.

Ask support to answer both:

- Can pglogical apply operations execute under a separately privileged subscriber identity while provider replication remains restricted?
- Is `pglogical.subscription_owner` the supported control, the subscriber local node DSN, another role/context mechanism, or none of the above on Azure?

Do not modify the system function owner or Azure-managed system catalogs.

## Write Isolation

For one-way replication, establish one application source of truth. Writes made directly to subscriber tables can:

- create conflicts;
- break sequence assumptions;
- make rollback/cutover state ambiguous;
- diverge without an obvious pglogical status failure.

Use database privileges and deployment controls to enforce the intended write path where possible.

## Diagnostic Logging

Enable downloadable server logs only long enough to capture a failure. Restrict local files, sanitize before sharing, and remove downloaded logs under the team's retention procedure. Diagnostic settings and Log Analytics exports can add cost and access scope; remove temporary settings when troubleshooting ends.

## Support Case

Ask support for a concrete supported permission model, not merely "how to enable pglogical." Include:

- pglogical/PostgreSQL version;
- exact denied function signature;
- function owner and ACL;
- `has_function_privilege` result;
- failing subscription role;
- whether `REPLICATION` and metadata/table grants were already present;
- sanitized worker/log evidence;
- security requirement that `azure_pg_admin` not be granted to a replication service account.
