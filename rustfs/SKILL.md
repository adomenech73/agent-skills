---
name: rustfs
description: "Deploy and operate RustFS S3-compatible object storage, with a Kind-focused local development workflow. Use for RustFS, Helm, Kubernetes, S3, credentials, storage, or upgrades."
license: Apache-2.0
compatibility: Requires RustFS 1.0.6 or a compatible release, a working Kind/Kubernetes cluster, Helm 3, kubectl, and curl.
metadata:
  author: Community
  version: "1.0.6"
  release_date: "2026-12-18"
---

# RustFS

RustFS is an Apache-2.0-licensed, S3-compatible distributed object-storage system. In a local Kind cluster, use a single-node single-drive (SNSD) deployment for application development and integration testing. It has no data redundancy and must remain non-production unless backups and explicit storage durability are supplied.

## Agent Execution Policy

Treat every `kind`, `kubectl`, Helm, `rc`, and S3 write command as an
operator action, not an instruction the agent may run automatically. Default to
inspection and plan generation. Before proposing execution of any state change,
identify the exact kubeconfig context, cluster, namespace, release, endpoint,
bucket, and storage class, then require the user to confirm that target. Use
render/dry-run output where available and obtain separate confirmation for
installation, upgrades, Secret changes, pool changes, rebalance, decommission,
uninstall, namespace deletion, PVC deletion, or object deletion. Never infer
authorization from ownership of the repository or credentials.

## Kind Quick Start

The recommended local path uses the official Helm chart in standalone mode, an existing Kubernetes Secret, and an ephemeral `emptyDir` at `/data`.

This is an operator runbook. Do not execute the state-changing steps until the
target Kind context and disposable-data boundary have been confirmed.

1. Verify the cluster and chart repository:

   ```sh
   kind get clusters
   kubectl version
   helm version
   # Use a reviewed, checksum-verified local chart archive.
   test "$(sha256sum ./rustfs-1.0.6.tgz | cut -d' ' -f1)" = \
     "6b8658b00e6520c2c483ec127efb4d3011e57666dd78080e6f37cc3c9048e730"
   helm show chart ./rustfs-1.0.6.tgz
   ```

2. Create credentials outside Helm values:

   ```sh
   export RUSTFS_ACCESS_KEY="$(openssl rand -hex 12 | tr '[:lower:]' '[:upper:]')"
   export RUSTFS_SECRET_KEY="$(openssl rand -hex 32)"

   secret_file="$(mktemp)"
   chmod 600 "$secret_file"
   trap 'rm -f "$secret_file"' EXIT
   printf 'RUSTFS_ACCESS_KEY=%s\nRUSTFS_SECRET_KEY=%s\n' \
     "$RUSTFS_ACCESS_KEY" "$RUSTFS_SECRET_KEY" > "$secret_file"

   kubectl create namespace rustfs
   kubectl -n rustfs create secret generic rustfs-credentials \
     --from-env-file="$secret_file"
   ```

   The access key must not contain `/`. The values are examples; use unique local credentials and never commit them.

3. Install the bundled Kind values:

   ```sh
   helm upgrade --install rustfs ./rustfs-1.0.6.tgz \
     --version 1.0.6 \
     --namespace rustfs \
     -f assets/kind-values.yaml \
     --wait --timeout 5m
   ```

4. Validate the service:

   ```sh
   kubectl -n rustfs get pods,svc,pvc
   kubectl -n rustfs rollout status deployment/rustfs
   kubectl -n rustfs port-forward svc/rustfs-svc 9000:9000 9001:9001
   ```

5. From another shell:

   ```sh
   curl -fsS http://127.0.0.1:9000/health
   curl -fsS http://127.0.0.1:9000/health/ready
   ```

6. Test S3 behavior with path-style addressing:

   ```sh
   AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
   AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
   AWS_DEFAULT_REGION=us-east-1 \
   aws --endpoint-url http://127.0.0.1:9000 \
     s3api create-bucket --bucket local-test

   AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
   AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
   AWS_DEFAULT_REGION=us-east-1 \
   aws --endpoint-url http://127.0.0.1:9000 \
     s3 cp ./README.md s3://local-test/README.md
   ```

## Why Standalone for Kind

Vanilla Kind does not include a dynamic `local-path` StorageClass by default, while the RustFS chart defaults to distributed mode, multiple PVCs, required anti-affinity, and ingress. The bundled values remove those unrelated production assumptions:

- one standalone Deployment and one server;
- `ClusterIP` services on ports 9000 and 9001;
- no Ingress;
- no PVC requirement;
- `emptyDir` mounted at `/data`;
- logs to stdout;
- non-root `10001:10001`, dropped capabilities, and read-only root filesystem;
- health probes from the official chart.

The Pod's data is lost when the Pod is replaced. Use the persistent Kind path only when the test actually needs restart durability.

## Quick Navigation

| Situation | Read |
|---|---|
| Deploy or debug RustFS on Kind | [references/kind.md](references/kind.md) |
| Choose SNSD, SNMD, MNMD, Helm, or Operator topology | [references/topology.md](references/topology.md) |
| Configure the chart, storage, ports, ingress, TLS, probes, and security | [references/kubernetes.md](references/kubernetes.md) |
| Use S3 SDKs, AWS CLI, path-style addressing, or RustFS `rc` | [references/s3-clients.md](references/s3-clients.md) |
| Manage credentials, IAM, KMS, TLS, and network exposure | [references/security.md](references/security.md) |
| Upgrade, scale pools, decommission, backup, or rollback | [references/operations.md](references/operations.md) |
| Diagnose Pod, PVC, health, permission, DNS, quorum, or client errors | [references/troubleshooting.md](references/troubleshooting.md) |
| Audit official sources and release assumptions | [references/sources.md](references/sources.md) |

Assets:

- [kind-values.yaml](assets/kind-values.yaml): disposable SNSD Helm values
- [kind-cluster.yaml](assets/kind-cluster.yaml): minimal Kind cluster config
- [verify-rustfs.sh](scripts/verify-rustfs.sh): confirmed loopback-only health and isolated S3 smoke test
- [kind-storage-checklist.md](assets/kind-storage-checklist.md): durability decision checklist

## Decision Rules

- **Start with SNSD on Kind.** It is enough to test application integration and S3 behavior; do not mistake it for an HA or durable datastore.
- **Use Secrets for root credentials.** Never place access/secret keys in Helm values, command history, images, or source control.
- **Use port-forward by default.** Ingress is unnecessary for localhost-only development and expands attack surface.
- **Use path-style S3 requests unless virtual-hosted domains are configured.** RustFS needs `RUSTFS_SERVER_DOMAINS` or equivalent chart configuration for domain-based virtual hosting.
- **Use the chart for direct Kind deployment.** Use the Operator for environments that genuinely need declarative multi-tenant or multi-pool lifecycle management.
- **Do not convert SNSD to distributed in place.** Create a new deployment and migrate objects through S3.
- **Preserve PVCs during upgrades.** Helm does not automatically delete StatefulSet-created PVCs, but uninstalling with explicit PVC deletion is destructive.
- **Wait for readiness per node on distributed rolling changes.** `/health` only proves process liveness; `/health/ready` covers storage, IAM, and peer/quorum dependencies.

## Critical Prohibitions

- Do not expose ports 9000 or 9001 publicly with known default credentials.
- Do not use `secret.allowInsecureDefaults: true` outside a fully isolated disposable local environment.
- Do not store the root access/secret pair in `values.yaml`.
- Do not treat `emptyDir` as durable storage or backups.
- Do not deploy chart-distributed mode on a single Kind node without reviewing anti-affinity, quorum, drive geometry, and PVC placement.
- Do not change an existing StatefulSet's `drivesPerNode` or PVC template in place; those fields can require orphan/recreate or reinstall with migration.
- Do not add or remove/reorder Helm server pools casually; pools are append-only and require decommission/rebalance procedures.
- Do not trust “RustFS is S3-compatible” as a substitute for testing required APIs, SDK addressing, encryption, IAM, and lifecycle behavior.

## Definition of Done

- RustFS chart and image versions are pinned and recorded.
- The Secret exists before Helm install and is not committed.
- The Pod is Ready and both S3 and readiness probes pass.
- A bucket, upload, download, list, and delete smoke test succeeds through the same endpoint used by the application.
- Data durability is explicitly classified as disposable or backed by a reviewed persistent volume.
- Local access is limited to loopback/port-forward.
- Upgrade and uninstall steps account for retained PVCs and backups.

## Links

- [RustFS](https://rustfs.com/)
- [Documentation](https://docs.rustfs.com/en/installation/cloud-native)
- [GitHub](https://github.com/rustfs/rustfs)
- [Releases](https://github.com/rustfs/rustfs/releases)
