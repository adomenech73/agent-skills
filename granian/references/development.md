# Granian Development and Architecture

Sources: https://github.com/emmett-framework/granian; https://github.com/emmett-framework/granian/blob/v2.8.9/CONTRIBUTING.md; https://deepwiki.com/emmett-framework/granian/2-architecture; https://deepwiki.com/emmett-framework/granian/6-building-and-deployment; https://deepwiki.com/emmett-framework/granian/8-testing

## Architecture

Granian is a hybrid Python/Rust server:

1. Python config, target loading, supervision, logging, and monitoring live in `granian/`.
2. A PyO3 module named `_granian` bridges Python and Rust.
3. Rust workers use Hyper and Tokio for HTTP/network I/O.
4. Protocol adapters convert transport events to ASGI, RSGI, or WSGI application calls.
5. Callback scheduling drives Python coroutines on the selected asyncio-compatible event loop.
6. Blocking Python execution is isolated in dedicated thread pools.

Granian's request path therefore does not use the typical Python HTTP parser/application stack. Avoid architecture assumptions copied from Gunicorn, Uvicorn, or Hypercorn.

## Build

Granian uses maturin to compile the Rust extension into Python wheels:

```sh
make build-dev
```

Core toolchain:

- latest stable Rust;
- updated `uv`;
- maturin build backend;
- PyO3 bindings;
- Cargo for Rust dependencies.

The package installs the `granian` Python package, the `granian._granian` extension, and the `granian` CLI entry point. Wheels are built for Linux, macOS, Windows, CPython, PyPy, and experimental free-threaded Python combinations.

Allocator and release details can vary by platform and build features; do not assume jemalloc/mimalloc behavior from host Python alone.

## Local Checks

```sh
make format
make lint
make build-dev
make test
```

Add tests for behavior changes and ensure each new test fails without the patch. Update relevant docs in the same patch. The complete matrix is expected to run in CI across platforms and Python implementations.

Granian's pytest suite spawns actual servers in subprocesses and exercises HTTP clients, protocol behavior, TLS, static files, threading modes, and feature paths. Keep tests integration-oriented enough to cross the Python/Rust boundary.

## Contribution Workflow

1. Open an issue for discussion if none exists; usage questions belong in Discussions.
2. Choose an unassigned issue without a linked PR, or discuss a new scoped change.
3. Build the development environment with `make build-dev`.
4. Create a focused branch and commit incremental work.
5. Run formatting, linting, and tests.
6. Document user-visible behavior and configuration.
7. Include the issue number in the PR description, using `closes #123` where applicable.

Bug reports should include a minimal reproduction, expected versus actual behavior, full traceback/panic, Granian/Python/OS/architecture versions, and the async loop implementation.

## Compatibility Boundaries

Do not introduce operational guidance based only on internal code names:

- `_granian`, workers, callbacks, schedulers, and runtime structures are implementation details;
- only documented CLI, Python API, interfaces, and RSGI spec are stable user contracts;
- DeepWiki maps architecture to a specific indexed commit and should be cross-checked against current code;
- benchmark results are environment- and commit-specific.

Granian is production-stable, uses semantic versions, and supports Python 3.10+. Bug and security fixes generally target the latest minor release.
