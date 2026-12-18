# pgroll Source Coverage

Skill source baseline: 2026-11-21. Upstream release baseline: v0.16.3, published 2026-09-08. The documentation source checkout was main commit `448b29ba2215da4619d2eb8ee543957c6acfa95a` dated 2026-11-02.

## Requested Sources

- [pgroll GitHub repository](https://github.com/xataio/pgroll) — purpose, installation, lifecycle, features, examples, schema, CLI definition, code, and contribution.
- [Latest getting started docs](https://pgroll.com/docs/latest/getting-started) — official entry point and navigation.
- [Documentation sitemap](https://pgroll.com/docs/sitemap.xml) — published route inventory.

## Core Documentation

- [Getting started](https://github.com/xataio/pgroll/blob/v0.16.3/docs/getting-started.md)
- [Why use pgroll](https://github.com/xataio/pgroll/blob/v0.16.3/docs/why-use-pgroll.md)
- [Installation](https://github.com/xataio/pgroll/blob/v0.16.3/docs/install-pgroll.md)
- [Concepts](https://github.com/xataio/pgroll/blob/v0.16.3/docs/concepts.md)
- [Tutorial](https://github.com/xataio/pgroll/blob/v0.16.3/docs/tutorial.md)

## Guides

- [Client applications](https://github.com/xataio/pgroll/blob/v0.16.3/docs/guides/clientapps.mdx)
- [ORM integration](https://github.com/xataio/pgroll/blob/v0.16.3/docs/guides/orms.mdx)
- [Up and down transformations](https://github.com/xataio/pgroll/blob/v0.16.3/docs/guides/updown.mdx)

## CLI

The complete CLI section was ingested: root reference plus init, start, complete, rollback, validate, create, status, migrate, latest, latest-schema, latest-migration, latest-url, pull, convert, baseline, and update.

- [CLI reference](https://github.com/xataio/pgroll/tree/v0.16.3/docs/cli)
- [Generated CLI definition](https://github.com/xataio/pgroll/blob/v0.16.3/cli-definition.json)

## Operations

All 24 operation pages were ingested:

- add/alter/drop column;
- change type/default/comment;
- add/drop not-null, unique, check, foreign-key constraints;
- create/drop/rename table, column, constraint, and index;
- multi-column constraints;
- create table and constraint;
- raw SQL;
- deprecated replica identity and drop constraint.

- [Operations source](https://github.com/xataio/pgroll/tree/v0.16.3/docs/operations)
- [Migration JSON Schema](https://github.com/xataio/pgroll/blob/v0.16.3/schema.json)
- [Migration examples](https://github.com/xataio/pgroll/tree/v0.16.3/examples)

## Version-Sensitive Notes

The website's `/latest/` route and repository `main` can lead a released binary. Confirm:

- rename-column fields (`from`/`to`) against the pinned schema;
- complete command arity;
- migration/default formats;
- command success output and exit behavior;
- global version-schema flags;
- any documentation example that conflicts with `schema.json` or executable examples.

The skill deliberately uses the supplied implementation and schema to resolve such inconsistencies and flags raw-SQL, RLS, rollback, and release drift risks.
