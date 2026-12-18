# pgroll Development and Benchmarks

Sources: https://github.com/xataio/pgroll; https://github.com/xataio/pgroll/blob/v0.16.3/README.md; https://github.com/xataio/pgroll/blob/v0.16.3/Makefile

## Project Structure

- `cmd/`: CLI commands
- `pkg/`: migration operations, execution, schema handling
- `internal/`: internal helpers
- `docs/`: source for the pgroll website
- `examples/`: executable YAML migration sequence
- `schema.json`: migration JSON Schema
- `cli-definition.json`: generated CLI reference source

pgroll is a Go project that produces a single cross-platform binary.

## Development Workflow

```sh
go build
make lint
make test
make generate
make examples
```

The repository source installation requires Go 1.24+ in the inspected main branch. Add or update tests for behavior changes, regenerate code/schema/docs where applicable, and exercise examples against an appropriate PostgreSQL instance.

Contribution flow:

1. Check open issues/discussions.
2. Open an issue for a bug, question, or feature.
3. Fork and create a focused branch.
4. Implement with tests.
5. Run lint and test targets.
6. Submit a pull request.

## Benchmarks

The repository benchmarks backfill throughput, trigger write amplification, and schema-read performance across supported PostgreSQL versions and multiple row counts. Benchmark defaults are not migration CLI defaults.

For a production change, benchmark:

- prior and proposed schema;
- realistic row width and distribution;
- real `up`/`down` function cost;
- old/new write ratio;
- batch size/delay combinations;
- WAL, replication, locks, latency, CPU, I/O, and bloat.

Do not treat aggregate repository RPS/rows-per-second as an expected application target.

## Release and Versioning

Latest release observed: v0.16.3, published 2026-09-08. Documentation on `main` may include newer behavior than the released binary. For deployment:

- pin a release tag;
- use the release's CLI help and `schema.json`;
- avoid silently combining latest docs with an older binary;
- verify command output shapes in automation.

If source behavior corrects an inconsistency in prose docs, document the tested release rather than assuming `main` behavior applies.
