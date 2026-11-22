# RustFS Security

Sources: https://docs.rustfs.com/en/operations/credentials; https://docs.rustfs.com/en/operations/status-check; https://github.com/rustfs/rustfs/blob/main/SECURITY.md; https://github.com/rustfs/rustfs/blob/main/README.md

## Root Credentials

RustFS root credentials are:

```text
RUSTFS_ACCESS_KEY
RUSTFS_SECRET_KEY
```

The server can fall back to `rustfsadmin` / `rustfsadmin` if no values are configured, but the values are public and must not cross a network trust boundary. Use non-default values even locally if ports can be reached beyond loopback.

Access keys should be URL/SigV4-safe and must not contain `/`; uppercase letters and digits are recommended. Generate a separate high-entropy secret key.

## Kubernetes Secret Handling

Create a Secret before Helm:

```sh
kubectl -n rustfs create secret generic rustfs-credentials \
  --from-literal=RUSTFS_ACCESS_KEY="$RUSTFS_ACCESS_KEY" \
  --from-literal=RUSTFS_SECRET_KEY="$RUSTFS_SECRET_KEY"
```

Avoid `--set` secrets in Helm because process lists, CI logs, release storage, and shell history may capture them. Use Kubernetes Secret delivery or a secret-management controller.

File-based injection supports `RUSTFS_ACCESS_KEY_FILE` and `RUSTFS_SECRET_KEY_FILE`, but setting direct and file variants together is an error.

## Internode RPC

Port 9000 carries S3/admin traffic and authenticated internode RPC. Distributed nodes must use matching credentials and be able to reach one another.

Set one shared, independent `RUSTFS_RPC_SECRET` in every node's secret when:

- a distributed cluster needs explicit RPC auth independent of root credentials;
- root credentials are being rotated;
- a multi-node layout would otherwise derive auth from public/default credentials.

Do not expose 9000/9001 directly to untrusted clients.

## Credential Rotation

No online root-credential rotation API is documented:

1. Set the same explicit `RUSTFS_RPC_SECRET` on all nodes first.
2. Update the Secret or files on all nodes.
3. Restart one node/Pod at a time.
4. Wait for `/health/ready` before the next node.
5. Rotate all clients and aliases.
6. Verify the old credentials are rejected.

RustFS derives internode auth from the root pair when no RPC secret is set, so a rolling mixed-credential window can break peer auth.

## IAM

Reserve the root pair for bootstrap and administration. Create scoped users, service accounts, groups, policies, and application credentials for workloads. Test least-privilege policies through the same SDK and endpoint as the application.

## TLS and Proxies

- Local port-forward can remain plaintext because traffic stays between local client and kube-apiserver tunnel; do not translate that into a production precedent.
- Use native TLS or ingress/Gateway TLS for non-local deployments.
- Keep console access on trusted networks.
- Verify proxy forwarding and Host/S3 virtual-host behavior.
- mTLS internode support requires cert-manager or equivalent identity provisioning.

## Encryption and KMS

Production KMS support includes Vault and AWS backends. Local/static key backends are development-only. Plan key ownership, rotation, restore, and destruction separately from Helm Secret encryption.

## Outbound Calls and Webhooks

Private/container webhook origins must be explicitly allowlisted with the exact `scheme://host:port`. Disabling webhook TLS verification permits interception; prefer a configured private CA.

## Security Incident Boundary

Do not publish root keys, Kubeconfig tokens, TLS keys, IAM policies with secrets, audit data, or sensitive object names in GitHub issues. Redact logs and preserve a private reproduction.
