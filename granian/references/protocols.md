# Granian Protocols and Interfaces

Sources: https://github.com/emmett-framework/granian/blob/master/docs/spec/RSGI.md; https://github.com/emmett-framework/granian; https://deepwiki.com/emmett-framework/granian/4-protocols-and-interfaces

## Capability Matrix

| Capability | ASGI | RSGI | WSGI |
|---|---:|---:|---:|
| Async Python application | Yes | Yes | No |
| HTTP/1 | Yes | Yes | Yes |
| HTTP/2 | Yes | Yes | No application-level support |
| WebSocket | Yes | Yes | No |
| Lifespan startup/shutdown | ASGI mode yes; `asginl` no | RSGI init/del hooks | Application/framework lifecycle |
| Message dictionaries | Yes | No | No |
| Native direct protocol methods | No | Yes | No |

Granian's `--http` setting controls transport support, but an application protocol must support the requested feature. A WSGI app is not a route to WebSockets or application-level HTTP/2.

## ASGI

ASGI uses `scope`, `receive`, and `send`:

- `scope` is a request/connection dictionary.
- `receive()` obtains incoming events.
- `send()` emits response and WebSocket events.
- Granian implements lifespan startup and shutdown with `--interface asgi`.
- `--interface asginl` deliberately bypasses lifespan.

Granian supports the ASGI pathsend extension for efficient file delivery. Prefer it over reading an entire large file into Python only when the framework/server integration actually emits the extension event.

ASGI extensions not implemented by Granian are a compatibility boundary; verify extensions required by framework or middleware before deployment.

## RSGI 1.6

RSGI is an async Rust Server Gateway Interface designed to keep lower-level networking and I/O in Rust rather than requiring Python to implement socket transport.

An application is called for a connection as:

```python
async def app(scope, protocol):
    ...
```

For HTTP, scope attributes include:

- `proto`, `rsgi_version`, `http_version`
- `server`, `client`, `scheme`
- `method`, `path`, `query_string`
- lower-cased `headers` with `get_all()`
- `authority` for HTTP/2 pseudo-header data

The HTTP protocol object supports:

- `await protocol()` or async iteration for request-body chunks;
- `client_disconnect()` for disconnect observation;
- `response_empty`, `response_str`, `response_bytes`;
- `response_file`, `response_file_range`;
- `response_stream`, whose transport has `send_bytes` and `send_str`.

For file responses, the application is responsible for correct file-related headers. A per-request HTTP scope lasts for the request even while the underlying keep-alive connection remains open.

For WebSockets:

```python
transport = await protocol.accept()
message = await transport.receive()
await transport.send_str("hello")
protocol.close(status=1000)
```

Incoming messages expose `kind` and `data`: `0` closed, `1` bytes, `2` string.

RSGI applications may expose:

- `__rsgi__` instead of `__call__` for protocol-specific dispatch;
- `__rsgi_init__(loop)` for startup;
- `__rsgi_del__(loop)` for cleanup.

RSGI intentionally does not preserve ASGI or WSGI interoperability. It is a separate application interface.

## WSGI

WSGI uses `environ` and `start_response`, and returns an iterable response. Granian wraps the synchronous response flow into its async runtime using blocking Python threads.

Implications:

- Requests execute under GIL constraints on normal builds.
- Blocking threads and backpressure control matter more than for ASGI/RSGI.
- Network/filesystem I/O may release the GIL; CPU/Python code generally does not.
- No WebSocket or WSGI application-level HTTP/2 mapping is provided.

## Selection Checklist

1. Choose ASGI unless the application was written specifically for RSGI or WSGI.
2. Verify startup/shutdown behavior if background resources must be opened and closed.
3. Verify WebSocket and HTTP mode needs.
4. Check framework middleware for unsupported ASGI extensions.
5. Measure the selected interface's Python/Rust boundary rather than assuming RSGI benchmark numbers apply to a framework.
