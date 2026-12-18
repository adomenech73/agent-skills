# Source Coverage and Provenance

Skill baseline: `2026-12-17`
Observed platform: Azure Database for PostgreSQL Flexible Server 15
Observed pglogical extension version: `2.4.6`

## Incident Evidence

The skill preserves reviewed operational observations from a PostgreSQL 15
and pglogical 2.4.6 Azure Flexible Server investigation. The maintained skill
intentionally excludes private conversation exports, signed URLs, credentials,
and project identifiers. The observations recorded here are:

- the PostgreSQL 15 / pglogical 2.4.6 pairing;
- the exact failing SQL call into
  `pg_catalog.pg_replication_origin_session_setup`;
- the `azuresu` ownership and ACL;
- a warning instead of an effective direct `GRANT`;
- an investigated but unvalidated `pglogical.subscription_owner` path;
- an investigated but unimplemented administrator subscriber-local DSN;
- the need to plan disable/drop/recreate for a nonrecoverable subscription;
- the successful status transition `initializing` to `replicating`;
- that broad administrator-role membership is not a durable least-privilege design.

These are bounded incident observations, not evidence that the Azure-managed
permission model is identical across regions or future service releases.

## Official Azure References

- [Extension considerations](https://learn.microsoft.com/azure/postgresql/extensions/concepts-extensions-considerations)
- [Allow extensions](https://learn.microsoft.com/azure/postgresql/extensions/how-to-allow-extensions)
- [Load libraries](https://learn.microsoft.com/azure/postgresql/extensions/how-to-load-libraries)
- [Create extensions](https://learn.microsoft.com/azure/postgresql/extensions/how-to-create-extensions)

## pglogical Reference

- [pglogical repository](https://github.com/2ndQuadrant/pglogical)
- [pglogical REL2_4_6 tag](https://github.com/2ndQuadrant/pglogical/tree/REL2_4_6)

## Version and Platform Caveats

Azure controls the extension versions available for each PostgreSQL major version. Before using this skill:

1. Query `azure.extensions` and `pg_extension` on the actual server.
2. Confirm the documented Azure-supported version.
3. Treat `2.4.6` as the observed version from the supplied incident, not a promise for every Azure region or PostgreSQL major version.
4. Revalidate Azure-owned catalog object names and ACLs because managed-service internals can change.
5. Reconfirm role/ACL findings against the target region and server rather than assuming the observed workaround is portable.
