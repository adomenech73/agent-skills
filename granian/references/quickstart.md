# Granian Quick Start

Sources: https://github.com/emmett-framework/granian; https://pypi.org/project/granian/; https://deepwiki.com/emmett-framework/granian/3-cli-and-configuration

## Prerequisites

- Python 3.10 or newer.
- A wheel-compatible platform, or a source build toolchain with Rust and maturin.
- An application callable matching the selected server interface.

Install:

```sh
python -m pip install 'granian==2.8.9'
granian --version
```

Current PyPI baseline: 2.8.9. Pin an application dependency to a compatible minor/patch policy; bug and security fixes are normally offered for the latest minor version.

## Interface Selection

| Interface | Command | Application shape | Use |
|---|---|---|---|
| ASGI with lifespan | `--interface asgi` | `async def app(scope, receive, send)` | FastAPI, Starlette, and standard ASGI frameworks |
| ASGI without lifespan | `--interface asginl` | Same | Narrow use where lifespan startup/shutdown is intentionally omitted |
| RSGI | `--interface rsgi` | `async def app(scope, protocol)` | Granian-native async apps |
| WSGI | `--interface wsgi` | `def app(environ, start_response)` | Synchronous WSGI frameworks/apps |

Granian defaults to RSGI. Always pass the interface explicitly in operational commands and configs to prevent accidental protocol mismatch.

## ASGI

```python
async def app(scope, receive, send):
    assert scope["type"] == "http"
    await send({
        "type": "http.response.start",
        "status": 200,
        "headers": [(b"content-type", b"text/plain")],
    })
    await send({
        "type": "http.response.body",
        "body": b"Hello, world!",
    })
```

```sh
granian --interface asgi app:app
```

## RSGI

```python
async def app(scope, protocol):
    assert scope.proto == "http"
    protocol.response_str(
        status=200,
        headers=[("content-type", "text/plain")],
        body="Hello, world!",
    )
```

```sh
granian --interface rsgi app:app
```

RSGI 1.6 scope/protocol behavior is summarized in [protocols.md](protocols.md).

## WSGI

```python
def app(environ, start_response):
    start_response("200 OK", [("content-type", "text/plain")])
    return [b"Hello, world!"]
```

```sh
granian --interface wsgi app:app
```

## Target Loading

Targets use `module:attribute`, for example `package.web:app`. Use `--factory` when the target is a callable that constructs and returns the real application:

```sh
granian --interface asgi --factory package.main:create_app
```

`--working-dir` adjusts Python loading and the server's working context. Use an absolute application configuration when the process manager or orchestrator runs from an unrelated directory.

## Unix Domain Socket

```sh
granian \
  --interface asgi \
  --uds /run/myapp/granian.sock \
  --uds-permissions 0660 \
  package.main:app
```

The parent directory and process permissions must allow both Granian and the reverse proxy to use the socket. On platforms where Granian workers share a listener, backlog is global; on Linux TCP bindings, each worker has its own listener.

## Verification

```sh
granian --interface asgi --host 127.0.0.1 --port 8000 package.main:app
curl -fsS http://127.0.0.1:8000/health
```

Test startup, request routing, graceful shutdown, a slow/concurrent request path, static files if configured, and the actual container/proxy network path.
