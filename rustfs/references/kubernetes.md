# RustFS Helm and Kubernetes Configuration

Sources: https://docs.rustfs.com/en/installation/cloud-native; https://github.com/rustfs/rustfs/tree/1.0.6/helm/rustfs; https://charts.rustfs.com/

## Chart Baseline

```sh
echo "6b8658b00e6520c2c483ec127efb4d3011e57666dd78080e6f37cc3c9048e730  rustfs-1.0.6.tgz" |
  sha256sum --check -
helm show values ./rustfs-1.0.6.tgz
```

Pin chart and image for this skill baseline. The reviewed chart archive checksum
is recorded above; the bundled values render the RustFS image by digest because
chart 1.0.6 does not expose a dedicated `digest` field. Render and inspect
changes before applying:

```sh
helm template rustfs ./rustfs-1.0.6.tgz \
  --namespace rustfs \
  -f assets/kind-values.yaml
```

## Mode Selection

```yaml
mode:
  standalone:
    enabled: true
  distributed:
    enabled: false
```

Only one mode should be active. Standalone rejects the idea of node-level redundancy and renders one Deployment replica. Distributed renders StatefulSets and requires `replicaCount >= 2`.

## Credentials

```yaml
secret:
  existingSecret: rustfs-credentials
```

The Secret must contain:

```text
RUSTFS_ACCESS_KEY
RUSTFS_SECRET_KEY
```

Using an existing Secret bypasses the chart's credential rendering checks, so validate both values and their length/non-default status externally. Direct `secret.rustfs.*` values are rendered and should only be used when the values delivery path is secret-safe; they still risk Helm command/process history.

## Storage

### Disposable emptyDir

```yaml
storageclass:
  dataStorageSize: ""
  logStorageSize: ""
config:
  rustfs:
    obs_log_directory: ""
extraVolumes:
  - name: data
    emptyDir: {}
extraVolumeMounts:
  - name: data
    mountPath: /data
```

### PVC

Set `storageclass.name` and sizes only after confirming a provisioner. PVC size applies per drive in distributed mode; the default four-by-four topology can therefore request 16 data PVCs plus log PVCs.

For standalone, `mode.standalone.existingClaim.dataClaim` and `logsClaim` can reuse existing PVCs.

### Immutable StatefulSet Fields

Kubernetes forbids changing a StatefulSet's `volumeClaimTemplates` and selector in place. `drivesPerNode`, pool order, and storage claim shape can trigger replacement requirements. Preserve data with a reviewed orphan/recreate/migration procedure; do not delete StatefulSets/PVCs as an ordinary Helm upgrade tactic.

## Services and Exposure

Default ports:

- 9000: S3, admin API, and distributed RPC
- 9001: console

Use `ClusterIP` for Kind and port-forward. Only configure NodePort, LoadBalancer, Ingress, or Gateway when the host/network boundary is understood.

```yaml
service:
  type: ClusterIP
ingress:
  enabled: false
```

The chart enables ingress by default with nginx and example hostnames. Disable it unless the controller, DNS, TLS, and route semantics are configured.

## Health Probes

- Liveness: `/health`
- Readiness: `/health/ready`
- Console: `/rustfs/console/health`

Readiness is the safe rollout gate. It checks dependencies and, for distributed deployments, storage/peer state rather than process existence alone.

## Workload Security

The chart's normal security baseline:

```yaml
podSecurityContext:
  runAsUser: 10001
  runAsGroup: 10001
  fsGroup: 10001
containerSecurityContext:
  runAsNonRoot: true
  readOnlyRootFilesystem: true
  allowPrivilegeEscalation: false
  capabilities:
    drop: [ALL]
```

Preserve these controls. Fix PVC/hostPath ownership at the exact mount rather than granting root or broad privileges to the RustFS container.

Set resource requests/limits explicitly for the local machine and production environment. The chart leaves resources empty by default.

## Scheduling and Availability

- Standalone Kind: disable pod anti-affinity.
- Distributed: preserve anti-affinity across independent Kubernetes nodes.
- Enable PDB and topology spread only after confirming multiple schedulable failure domains.
- `minReadySeconds` protects rolling distributed updates from peer/DNS transition windows.

## TLS

- Ingress/Gateway TLS terminates public traffic at the proxy.
- Native `tls.enabled` mounts a Kubernetes TLS Secret into RustFS.
- `mtls.enabled` is inter-pod mTLS and requires cert-manager-managed identities.

TLS termination and native TLS are separate concerns. Avoid double configuration without an explicit endpoint plan.
