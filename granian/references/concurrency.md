# Granian Workers and Concurrency

Sources: https://github.com/emmett-framework/granian/blob/master/README.md; https://deepwiki.com/emmett-framework/granian/5-runtime-and-concurrency; https://deepwiki.com/emmett-framework/granian/7-performance-and-benchmarks

## Execution Layers

Granian separates work into four concepts:

| Layer | Role | Scope |
|---|---|---|
| Workers | Python process/interpreter holding the application | Supervisor-wide; normally processes |
| Blocking threads | Execute Python code that may block | Per worker |
| Runtime threads | Rust/Tokio network I/O | Per worker |
| Runtime blocking threads | Rust blocking I/O, mainly filesystem operations | Per worker |

On the normal GIL build, `--workers` starts separate processes. In experimental free-threaded Python, workers are threads sharing one interpreter, and the application is loaded once.

## Starting Point

For an ASGI/RSGI service:

```sh
granian \
  --interface asgi \
  --workers 1 \
  --runtime-threads 1 \
  package.main:app
```

Leave blocking threads, runtime blocking threads, loop implementation, runtime mode, and backpressure at defaults initially. For containers, scale replicas rather than reproducing a Gunicorn worker formula.

On a conventional multi-core host, matching workers to CPU cores can be a starting point. It is not a universal rule, and containers with a CPU quota or orchestrator should usually run one worker and scale containers.

## Blocking Threads

- Async ASGI/RSGI usually uses one Python blocking thread because scheduling happens through the asyncio loop.
- WSGI requests use the blocking thread pool, so the configured maximum directly affects how many requests compete for the GIL.
- Threads are created on demand and shut down after the idle timeout.
- Low WSGI response times or CPU-heavy work can perform worse with excessive threads.
- Use backpressure to protect downstream and application concurrency before increasing WSGI threads.

If a WSGI app's request path is mostly pure CPU/Python with no I/O, high blocking-thread counts cannot overcome the GIL.

## Backpressure

`--backpressure` is a per-worker connection concurrency limiter. When active connections exceed the configured limit, Granian stops accepting into the next worker/application stage and leaves connections in the OS socket backlog.

This has two important effects:

- Keep-alive connections count even while idle; many long-lived reverse-proxy connections can exhaust the acceptance allowance.
- It limits connections, not HTTP requests. One keep-alive connection can carry many sequential requests.

Choose the value from the application's actual concurrent connection need and dependent-service pool:

- A synchronous app with no yielding I/O may gain nothing above a very small number.
- A WSGI app making external I/O may benefit up to its pool/latency limits.
- A database pool of 20 connections cannot safely back 200 concurrent application operations.

On Linux TCP bindings, each worker owns a socket, so total backlog can be `backlog * workers`. On UDS and other shared-listener platforms, backlog is global.

## Runtime Mode

Granian can run:

- `st`: N single-threaded Tokio runtimes
- `mt`: one multi-threaded Tokio runtime with N threads
- `auto`: selects a mode from the configuration

The README reports `st` often performs well with fewer processes and `mt` may scale better on larger CPU sets. Results depend on workload; keep `auto` unless benchmarks justify a forced mode.

Increase runtime threads for:

- a high count of concurrently open WebSockets;
- HTTP/2 multiplexing;
- substantial Rust-side network I/O.

Lower or carefully reduce runtime blocking threads only with file-I/O profiling. Defaults are appropriate for most services.

## Loops and Task Implementation

- `--loop auto` is the default.
- `uvloop` or `winloop` requires the corresponding extra and platform.
- `--task-impl rust` is experimental; do not adopt it as a default production change.
- Granian does not claim supported operation with trio or gevent.

## Load-Test Matrix

Change one dimension at a time and capture:

1. Throughput and p50/p95/p99 latency.
2. CPU per process/container and throttling.
3. RSS and allocation behavior.
4. GIL wait, blocking queue, active connections, and queue delay.
5. Database/queue connection saturation and downstream timeouts.
6. Graceful shutdown and worker-restart behavior.

Avoid adopting published benchmark RPS as a target. They measure Granian-specific synthetic apps and do not include the application, reverse proxy, TLS termination, database, or orchestrator.
