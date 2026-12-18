# Granian Configuration

Sources: https://github.com/emmett-framework/granian/blob/v2.8.9/README.md; https://github.com/emmett-framework/granian/blob/v2.8.9/granian/cli.py; https://deepwiki.com/emmett-framework/granian/3-cli-and-configuration

## Contents

- [Configuration Sources](#configuration-sources)
- [Optional Dependencies](#optional-dependencies)
- [Network and Protocol](#network-and-protocol)
- [HTTP Tuning](#http-tuning)
- [Lifecycle and Observability](#lifecycle-and-observability)
- [Python API](#python-api)

## Configuration Sources

The installed binary is authoritative:

```sh
granian --help
```

Every CLI option has a `GRANIAN_...` environment variable. Examples:

| CLI | Environment |
|---|---|
| `--host 0.0.0.0` | `GRANIAN_HOST=0.0.0.0` |
| `--interface asgi` | `GRANIAN_INTERFACE=asgi` |
| `--workers 2` | `GRANIAN_WORKERS=2` |
| `--log-level warning` | `GRANIAN_LOG_LEVEL=warning` |
| `--metrics` | `GRANIAN_METRICS_ENABLED=true` |

Use CLI flags for visible process-manager commands and environment variables for containerized deployment. Avoid duplicating contradictory values across both.

Durations accept seconds or compound units: `30s`, `5m`, `2h`, `1d`, or `1h30m`. A bare number is seconds. Millisecond options explicitly say so; do not add a duration suffix to integer-millisecond values.

## Optional Dependencies

```sh
python -m pip install 'granian[dotenv,pname,reload,uvloop]==2.8.9'
```

| Extra | Capability |
|---|---|
| `dotenv` | `--env-files` |
| `pname` | Custom process name |
| `reload` | File watching and reload |
| `rloop` | rloop event loop on supported Unix-like platforms |
| `uvloop` | uvloop on non-Windows CPython |
| `winloop` | winloop on Windows CPython |
| `all` | dotenv, pname, and reload—not every platform event loop |

Event-loop extras are mutually dependent on the target platform and implementation. Use `auto` unless profiling shows a reason to force a loop.

## Network and Protocol

- `--host` defaults to `127.0.0.1`; `--port` defaults to 8000.
- Prefer a Unix Domain Socket for same-host reverse proxying when supported.
- `--http auto|1|2` selects HTTP mode. The application must still use an interface that supports the feature.
- WebSockets are enabled by default and only apply to ASGI/RSGI.
- `--url-path-prefix` adjusts the application mount prefix.
- `--backlog` defaults to 1024, with a minimum of 128.
- `--uds-permissions` accepts an octal value.
- A selected UDS replaces the TCP binding for serving.

Expose `0.0.0.0` only at an intentional network boundary. In containers, bind broadly inside the container and restrict exposure with the runtime/network policy.

## HTTP Tuning

Defaults are generally sufficient. Tune only with packet traces, load tests, or documented platform limits.

### HTTP/1

- `--http1-buffer-size`
- `--http1-header-read-timeout` in milliseconds
- `--http1-keep-alive`
- `--http1-pipeline-flush` is experimental

### HTTP/2

- Adaptive flow-control window
- Initial connection and stream window sizes
- Keep-alive interval and timeout
- Maximum concurrent streams
- Maximum frame, header, and send-buffer sizes

Increasing one window or concurrency limit can amplify memory and downstream pressure. Measure queue depth, latency distribution, memory, and cancellation behavior after changing it.

## Lifecycle and Observability

- `--respawn-failed-workers` restarts unexpectedly failed workers.
- `--workers-lifetime` rotates workers after a minimum 60-second duration.
- `--workers-max-rss` rotates a worker above the selected MiB threshold.
- `--rss-sample-interval` and `--rss-samples` control memory monitoring.
- `--workers-kill-timeout` gives workers time to stop before a forced kill.
- `--pid-file` records the supervisor PID.
- `--process-name` requires the `pname` extra.
- `--metrics` exposes Prometheus metrics on 127.0.0.1:9090 by default.

On Linux with multiple workers and TCP respawn, queue preservation requires kernel 5.14+ and `net.ipv4.tcp_migrate_req=1`; otherwise queued connections may be dropped. Do not change this host sysctl without authorization.

## Python API

```python
from granian import Granian

server = Granian(
    "package.main:app",
    interface="asgi",
    address="127.0.0.1",
    port=8000,
    workers=1,
)
server.serve()
```

The `Granian` class supports startup, reload, and shutdown hooks:

```python
def on_reload():
    print("reloading")

server.on_reload(on_reload)
```

An experimental embeddable server is available in `granian.server.embed.Server`. It:

- accepts the application object rather than an import string;
- runs one worker as asyncio tasks over an existing event loop;
- supports async ASGI/RSGI only, not WSGI;
- provides async `serve()`, plus `stop()` and `reload()`.

Use the embed API only when the project must own the event loop and lifecycle.
