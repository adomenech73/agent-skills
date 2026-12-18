# Changelog

## 2026-12-18

### Security

- Added explicit read-only defaults and operator confirmation gates to every skill.
- Removed pglogical broad administrative-role commands and schema-wide replication grants.
- Added a trust boundary around downloaded PostgreSQL logs.
- Hardened the RustFS smoke test to isolated, unique buckets and private temporary files.
- Pinned operational install examples and GitHub Actions dependencies.
- Added recursive local-link, supply-chain, credential-shape, and shell validation.

### Changed

- Expanded the pglogical skill with a generic, reversible Azure Flexible Server log-tracing workflow for permission and worker failures.

## 2026-12-17

### Added

- pglogical skill targeting the observed Azure extension version 2.4.6.
- Azure Flexible Server installation, provider/subscriber configuration, diagnostic workflow, least-privilege guidance, and deployment checklists.

## 2026-11-22

### Added

- RustFS skill targeting RustFS 1.0.6 with a validated standalone Kind workflow.

## 2026-11-21

### Added

- kind skill targeting kind 0.33.0.
- Granian skill targeting Granian 2.8.9.
- pgroll skill targeting pgroll 0.16.3.
- Repository source inventories, reference guides, reusable assets, and validation notes.
