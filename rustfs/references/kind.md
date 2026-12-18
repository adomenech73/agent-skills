# RustFS on Kind

Sources: https://docs.rustfs.com/en/installation/cloud-native; https://github.com/rustfs/rustfs/tree/1.0.6/helm; https://docs.rustfs.com/en/operations/status-check

## Recommended Local Topology

Use the official Helm chart 1.0.6 with standalone mode:

- one Pod;
- one logical `/data` path;
- no PVC when the test is disposable;
- no Ingress;
- ClusterIP services;
- port-forward from `127.0.0.1`.

This is SNSD and has no erasure-code redundancy. Keep the data classification and lifecycle explicit.

## Install

The following commands mutate a cluster and Kubernetes objects. They are for a
human operator after the exact kubeconfig context, Kind cluster, namespace,
release, Secret owner, and disposable-storage classification have been
confirmed. Render and review the chart before installation.

```sh
kind create cluster --config assets/kind-cluster.yaml

secret_file="$(mktemp)"
chmod 600 "$secret_file"
trap 'rm -f "$secret_file"' EXIT
printf 'RUSTFS_ACCESS_KEY=%s\nRUSTFS_SECRET_KEY=%s\n' \
  "$RUSTFS_ACCESS_KEY" "$RUSTFS_SECRET_KEY" > "$secret_file"

kubectl create namespace rustfs
kubectl -n rustfs create secret generic rustfs-credentials \
  --from-env-file="$secret_file"

echo "6b8658b00e6520c2c483ec127efb4d3011e57666dd78080e6f37cc3c9048e730  rustfs-1.0.6.tgz" |
  sha256sum --check -

helm upgrade --install rustfs ./rustfs-1.0.6.tgz \
  --version 1.0.6 \
  --namespace rustfs \
  -f assets/kind-values.yaml \
  --wait --timeout 5m
```

The chart refuses empty/default credentials unless `secret.allowInsecureDefaults` is explicitly enabled. Prefer `secret.existingSecret`.

## Access

```sh
kubectl -n rustfs port-forward svc/rustfs-svc 9000:9000 9001:9001
```

- S3/admin endpoint: `http://127.0.0.1:9000`
- Console: `http://127.0.0.1:9001`
- Liveness: `GET :9000/health`
- Readiness: `GET :9000/health/ready`
- Console health: `GET :9001/rustfs/console/health`

Use only loopback forwarding for development. The chart's default Ingress is disabled in the bundled values because vanilla Kind does not include nginx by default.

## Disposable Data

The Kind values mount:

```yaml
extraVolumes:
  - name: data
    emptyDir: {}
extraVolumeMounts:
  - name: data
    mountPath: /data
```

The Pod can read/write under the non-root security context. The data disappears when the Pod is replaced, recreated, rescheduled, or deleted. Helm upgrades can therefore be destructive to development data.

## Persistent Local Data

Choose one of these deliberately:

1. Install a dynamic provisioner and use a real StorageClass.
2. Pre-provision a hostPath/local PV/PVC and reference it from standalone mode.
3. Mount a Kind-node path with `extraVolumes` and `hostPath`.

The official chart's `local-path` default is a K3s-era convenience, not a vanilla Kind guarantee. Inspect:

```sh
kubectl get storageclass
kubectl -n rustfs get pvc
kubectl -n rustfs describe pvc
```

For a Kind `hostPath`, the host path exists inside the node container, not necessarily on the workstation's visible filesystem. Add an `extraMounts` entry to the Kind cluster config when host persistence is needed, then mount the corresponding in-node path. Confirm UID/GID `10001:10001` write access.

Do not recursively change ownership of an unresolved or broad host directory.

## Validation

```sh
kubectl -n rustfs get deploy,pod,svc
kubectl -n rustfs describe pod -l app.kubernetes.io/name=rustfs
kubectl -n rustfs logs deployment/rustfs
kubectl -n rustfs rollout status deployment/rustfs
```

Then verify real object operations, not only health:

1. create a bucket;
2. upload a small object;
3. list and download it;
4. delete it;
5. confirm a policy/credential failure when using wrong credentials.

## Cleanup

Cleanup is not part of an automated diagnosis. Prepare separate operator plans:

1. Confirm the exact context, release, namespace, PVCs, object data, and
   whether a backup is required.
2. Uninstall the Helm release only after the user confirms that target.
3. Inventory retained PVCs and Secrets.
4. Delete a namespace or PVC only with a fresh, explicit confirmation of the
   associated data-loss consequence.

With PVCs, uninstall can retain storage. Namespace or PVC deletion can be
irreversible and must never be used as an inferred rollback.
