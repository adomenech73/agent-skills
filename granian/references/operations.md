# Granian Operations

Sources: https://github.com/emmett-framework/granian/blob/master/README.md; https://github.com/emmett-framework/granian/blob/master/granian/utils/proxies.py; https://deepwiki.com/emmett-framework/granian/3-cli-and-configuration

## TLS and mTLS

```sh
granian \
  --interface asgi \
  --ssl-certificate /run/secrets/server.crt \
  --ssl-keyfile /run/secrets/server.key \
  --ssl-protocol-min tls1.3 \
  package.main:app
```

- The private key must be PKCS#8.
- `--ssl-protocol-min` accepts `tls1.2` or `tls1.3`.
- For mTLS, provide `--ssl-ca`, relevant CRLs, and `--ssl-client-verify`.
- If client verification is requested without a CA, Granian ignores verification and logs a warning; make this a deployment failure in configuration checks rather than relying on startup warning.
- Secrets are filesystem dependencies. Mount them read-only and avoid passing key contents on the command line.

TLS can be terminated by Granian or a reverse proxy. Configure exactly one authority for scheme/client information to avoid contradictory headers and state.

## Reverse Proxies and Forwarded Headers

Application protocols do not define trusted forwarded-header behavior. Granian provides wrappers:

```python
from granian.utils.proxies import (
    wrap_asgi_with_proxy_headers,
    wrap_wsgi_with_proxy_headers,
)

app = wrap_asgi_with_proxy_headers(app, trusted_hosts=[
    "10.0.0.10",
    "10.0.1.0/24",
    "fd00:10::/64",
])
```

The wrappers use `X-Forwarded-For` and `X-Forwarded-Proto`. They alter client address and scheme only when the direct peer is trusted.

- Default trusted host is loopback (`127.0.0.1`).
- Values can be IPs, CIDRs, or literal hostnames.
- `"*"` trusts every peer and effectively disables the security check.
- Ensure the reverse proxy replaces, rather than blindly appends, attacker-controlled forwarded headers.
- Do not expose Granian to untrusted direct clients while relying on forwarded scheme/client data.

## Static Files

```sh
granian \
  --interface asgi \
  --static-path-route /static \
  --static-path-mount ./public/static \
  --static-path-route /media \
  --static-path-mount ./public/media \
  package.main:app
```

- Every explicit route must have a corresponding mount.
- One mount without a route uses `/static`.
- `--static-path-dir-to-file index.html` enables that rewrite for all configured static locations.
- `--static-path-expires 86400` controls cache headers; zero disables expiration.
- Static requests are handled by Rust without calling the Python app.
- Confirm traversal protection, source directories, authorization, and cache policy in an integration test.

## Logging

Granian uses Python standard logging:

- `_granian`: runtime/server messages
- `granian.access`: access records

Use `--access-log` explicitly; it is disabled by default. Runtime logging is enabled at `info` by default.

`--log-config` accepts a Python logging dictionary encoded as JSON. Validate its structure before deployment. Granian's default access format includes timestamp, remote address, method, path, protocol, status, and duration.

Custom atom examples:

```text
%(time)s %(addr)s %(method)s %(path)s %(query_string)s
%(scheme)s %(protocol)s %(status)d %(dt_ms).3f
%(header{x-request-id})s
```

Never log raw authorization cookies or sensitive headers.

## Metrics

```sh
granian \
  --interface asgi \
  --metrics \
  --metrics-address 127.0.0.1 \
  --metrics-port 9090 \
  package.main:app
```

Metrics use the `granian_` prefix and include worker lifecycle, respawns, active/handled/error connections, requests, blocking threads/queue, and cumulative timing. Scope distinguishes global and worker metrics; worker metrics carry a worker label.

Scrape only from a trusted internal network or local sidecar. Metrics can reveal request rates, worker IDs, memory pressure, and lifecycle behavior.

## Environment and Files

`granian[dotenv]` enables `--env-files`. Keep secret values in the platform's secret mechanism where possible; dotenv files are convenient for development and static deployments, not a substitute for access controls.

Use an explicit `--pid-file` directory for service management and ensure the supervisor user can create and replace it.
