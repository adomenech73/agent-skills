# Source Coverage and Provenance

Skill baseline: `2026-12-17`
Observed platform: Azure Database for PostgreSQL Flexible Server 15
Observed pglogical extension version: `2.4.6`

## User-Supplied Conversation Sources

- `Download conversation history (.md).md`
- `previous Markdown file.md`
- Requested Microsoft Copilot shared-conversation URL.

Both local Markdown exports contained the same detailed reconstruction. They covered:

- Azure extension allowlisting and preloading;
- pglogical provider/subscriber configuration;
- replication roles and privileges;
- schema-only bootstrap and required application extensions;
- slot, subscription, synchronization, process, and log diagnostics;
- an initialization failure caused by denial of
  `pg_replication_origin_session_setup`;
- Azure-owned function ACL evidence;
- the temporary `azure_pg_admin` membership workaround;
- the requirement to seek a supported least-privilege solution;
- credential and diagnostic-log redaction.

The authenticated Chrome conversation was also inspected on 2026-12-17. It confirmed:

- the PostgreSQL 15 / pglogical 2.4.6 pairing;
- the exact failing SQL call into
  `pg_catalog.pg_replication_origin_session_setup`;
- the `azuresu` ownership and ACL;
- a warning instead of an effective direct `GRANT`;
- an investigated but unvalidated `pglogical.subscription_owner` path;
- an investigated but unimplemented administrator subscriber-local DSN;
- the decision to disable/drop/recreate the nonrecoverable subscription;
- the successful status transition `initializing` to `replicating`;
- that the grant was intentionally considered a spike workaround, not a durable least-privilege design.

The browser conversation and the two local exports corroborated each other. The local files describe themselves as reconstructions, so this skill does not present them as a byte-for-byte transcript. The authenticated page's visible rendered messages were used to refine the operational details, not to import credentials or project-specific identifiers into reusable assets.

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
