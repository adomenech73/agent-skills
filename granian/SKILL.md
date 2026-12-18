---
name: granian
description: "Run and tune Granian, the Rust HTTP server for Python ASGI, RSGI, and WSGI apps. Use for Granian deployment, workers, TLS, proxies, metrics, or performance tuning."
license: BSD-3-Clause
compatibility: Requires Python 3.10 or newer and Granian 2.8.x. Some event loops and reload features require optional extras or platform support.
metadata:
  author: Community
  version: "2.8.9"
  release_date: "2026-12-18"
---

# Granian

Granian is a production-stable Rust HTTP server for Python applications. It uses Hyper/Tokio for HTTP and WebSocket I/O and PyO3 to connect the Rust runtime with Python ASGI/3, RSGI, or WSGI applications.

## Agent Execution Policy

Default to configuration review and foreground, loopback-only test guidance.
Launching a persistent server, installing packages, binding non-loopback ports,
changing TLS material, adding a process supervisor, or modifying host networking
is an operator action. Before execution, require the exact application target,
environment, address, port, working directory, and lifecycle owner to be
confirmed. Never bind to all interfaces or change a host sysctl without a
separate explicit approval and a documented network boundary.

## Start Here

1. Record the installed versions and protocol:

   ```sh
   python --version
   granian --version
   granian --help
   ```

2. Select the application interface explicitly. Granian's CLI default is RSGI, so existing frameworks usually require `--interface asgi`:

   ```sh
   granian --interface asgi --host 127.0.0.1 --port 8000 app.main:app
   ```

3. Verify readiness through the application's real health endpoint before adding worker, TLS, metrics, or proxy settings.

4. Tune from the actual workload:

   - Workers are Python interpreters/processes on the normal build.
   - Runtime threads handle Rust network I/O per worker.
   - Blocking threads execute synchronous Python; their usefulness differs sharply between WSGI and async interfaces.
   - Backpressure limits accepted connections, not individual requests.

5. Scale containers deliberately. The recommended starting point for containers is one worker per process/container, then horizontal scaling by the orchestrator.

## Quick Navigation

| Situation | Read |
|---|---|
| Install, launch an ASGI/RSGI/WSGI app, or use factories | [references/quickstart.md](references/quickstart.md) |
| Choose CLI flags, environment variables, extras, or programmatic API | [references/configuration.md](references/configuration.md) |
| Choose workers, threads, runtime mode, backlog, or backpressure | [references/concurrency.md](references/concurrency.md) |
| Configure TLS, forwarded headers, static files, logging, or metrics | [references/operations.md](references/operations.md) |
| Understand ASGI, RSGI, WSGI, HTTP, and WebSocket behavior | [references/protocols.md](references/protocols.md) |
| Diagnose startup, proxy, shutdown, reload, or performance issues | [references/troubleshooting.md](references/troubleshooting.md) |
| Build, test, or contribute to Granian | [references/development.md](references/development.md) |
| Audit source coverage and version-sensitive claims | [references/sources.md](references/sources.md) |

Use [assets/granian.production.env](assets/granian.production.env) as an environment-variable starting point. It defaults to loopback and must be adjusted deliberately for a container or proxy boundary.

## Core Recipes

### ASGI Framework

```sh
granian \
  --interface asgi \
  --host 127.0.0.1 \
  --port 8000 \
  --workers 1 \
  package.main:app
```

Use `asginl` only when intentionally omitting ASGI lifespan handling. Normal ASGI applications should use `asgi`, allowing Granian to deliver lifespan startup and shutdown.

### WSGI Application

```sh
granian \
  --interface wsgi \
  --host 127.0.0.1 \
  --port 8000 \
  --backpressure 32 \
  package.wsgi:application
```

WSGI has no native HTTP/2 or WebSocket application interface. Tune `--blocking-threads` only after measuring the application's I/O and GIL behavior; do not copy Gunicorn thread recommendations.

### Development Reload

```sh
python -m pip install 'granian[reload]==2.8.9'
granian --interface asgi --reload --reload-paths . package.main:app
```

Reload is a development feature. Use narrow watch paths and explicit ignore patterns for generated output.

### TLS

```sh
granian \
  --interface asgi \
  --ssl-certificate /run/secrets/tls.crt \
  --ssl-keyfile /run/secrets/tls.key \
  --ssl-protocol-min tls1.3 \
  package.main:app
```

The private key must be PKCS#8. Use `--ssl-ca` and `--ssl-client-verify` for mTLS, and keep secrets outside command-line output when possible.

## Decision Rules

- **Use ASGI for framework compatibility.** FastAPI, Starlette, and most Python async frameworks require `--interface asgi`.
- **Use RSGI for a Granian-native async app.** RSGI replaces ASGI's message dictionaries with protocol methods, but is not ASGI/WSGI-compatible by design.
- **Use WSGI only for synchronous apps.** It can benefit from concurrent blocking threads but remains subject to the Python GIL on normal builds.
- **Tune by bottleneck.** Increase runtime threads for high concurrent I/O or WebSocket/HTTP2 demand; set backpressure from application concurrency limits; benchmark WSGI blocking threads.
- **Keep defaults first.** Granian's runtime mode, thread pools, and protocol defaults are chosen automatically for broad workloads.
- **Trust forwarded headers narrowly.** Use Granian proxy wrappers with the exact proxy IPs or networks; never use `"*"` across an untrusted boundary.
- **Treat worker respawn as an operational feature.** Lifetime and RSS respawn can reset queued connections on older Linux kernels unless `tcp_migrate_req` is enabled.
- **Benchmark the target workload.** Published RPS figures do not predict application, CPU, proxy, database, or container behavior.

## Critical Prohibitions

- Do not omit `--interface asgi` when serving an ASGI framework; Granian defaults to RSGI.
- Do not copy Uvicorn/Gunicorn worker and thread counts into Granian.
- Do not treat `--backpressure` as a request-rate or body-size limit; it limits active connections at the accept loop.
- Do not expose the metrics endpoint publicly; bind it to loopback or a protected internal interface.
- Do not trust arbitrary `X-Forwarded-*` headers. Configure explicit trusted proxy hosts/networks.
- Do not use reload, process-name, dotenv, or non-default loop options without their extras.
- Do not use trio or gevent and expect supported execution.
- Do not claim HTTP/2 or WebSocket support for a WSGI application.
- Do not treat DeepWiki benchmark numbers or repository internals as stable API contracts.

## Definition of Done

- Granian, Python, platform, and optional extras are compatible and recorded.
- The explicit interface matches the application callable and expected lifespan behavior.
- The server binds to the intended address and passes a real application health request.
- Worker/backpressure values are workload-derived and fit CPU and downstream resource limits.
- TLS, proxies, static paths, logging, and metrics are least-privilege and verified.
- Graceful shutdown and worker replacement are tested in the target Linux/kernel/container environment.

## Links

- [GitHub](https://github.com/emmett-framework/granian)
- [PyPI](https://pypi.org/project/granian/)
- [DeepWiki](https://deepwiki.com/emmett-framework/granian)
