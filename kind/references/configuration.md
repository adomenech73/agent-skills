# Kind Configuration Reference

Sources: https://kind.sigs.k8s.io/docs/user/configuration/; https://kind.sigs.k8s.io/docs/user/auditing/; https://github.com/kubernetes-sigs/kind/blob/v0.33.0/pkg/apis/config/v1alpha4/types.go

## Contents

- [Configuration Rules](#configuration-rules)
- [Cluster Fields](#cluster-fields)
- [Networking Fields](#networking-fields)
- [Node Fields](#node-fields)
- [Kubeadm Patches](#kubeadm-patches)
- [API Auditing](#api-auditing)

## Configuration Rules

- Use `kind: Cluster` and `apiVersion: kind.x-k8s.io/v1alpha4`.
- Start with the smallest valid behavior change. CLI values generally override equivalent config values.
- The official prose configuration guide is intentionally incomplete. Consult the matching release's Go API type definition for undocumented v0.33.0 fields.
- Do not copy kubeadm patch examples across Kubernetes versions without checking their schema and accepted flags.

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: dev
nodes:
  - role: control-plane
  - role: worker
```

```sh
kind create cluster --config cluster.yaml
```

## Cluster Fields

| Field | Behavior and constraints |
|---|---|
| `kind`, `apiVersion` | Required resource identity and config version. |
| `name` | Cluster name; omitted defaults to `kind`. CLI name wins. |
| `nodes` | Ordered node list. Omitted defaults to one control-plane node. Multiple control planes get an external API-server load balancer. |
| `networking` | IP family, API endpoint, subnets, CNI, kube-proxy, and DNS search settings. |
| `featureGates` | Name-to-boolean map passed to Kubernetes components. Not all gates are tested. |
| `runtimeConfig` | String map rendered as API-server `--runtime-config`. |
| `kubeadmConfigPatches` | Inline kubeadm strategic merge patch strings. |
| `kubeadmConfigPatchesJSON6902` | RFC 6902 patches with `group`, `version`, `kind`, and `patch`. |
| `containerdConfigPatches` | Ordered TOML merge patches on every node; version-mismatched patches are skipped. |
| `containerdConfigPatchesJSON6902` | Ordered YAML/JSON RFC 6902 patches on every node; currently not version-aware. |

Cluster-level kubeadm patches run before node-level patches.

## Networking Fields

| Field | Guidance |
|---|---|
| `ipFamily` | `ipv4`, `ipv6`, or `dual`; default is `ipv4`. |
| `apiServerAddress` | Keep at `127.0.0.1` unless a narrowly scoped test requires another address. kind is not production-hardened. |
| `apiServerPort` | Random host port by default. `-1` delegates selection to the backend; the value can change after restart. |
| `podSubnet` | Choose a range that does not overlap host, VPN, or other cluster networks. Documented defaults: IPv4 `10.244.0.0/16`, IPv6 `fd00:10:244::/56`. |
| `serviceSubnet` | Choose a nonoverlapping service range. Documented defaults: IPv4 `10.96.0.0/16`, IPv6 `fd00:10:96::/112`. |
| `disableDefaultCNI` | Removes kindnetd. Install and verify another CNI; this is a limited-support power-user path. |
| `kubeProxyMode` | `iptables`, `ipvs`, `nftables` for Kubernetes 1.31+, or `none`. Default is `iptables`. |
| `dnsSearch` | Host search-domain inheritance applies when unset. |

IPv6 requires host IPv6 support. Docker Desktop/macOS or Windows needs an IPv4 loopback port forward for the API endpoint even for an IPv6 cluster. Dual stack requires kind 0.11+ and Kubernetes 1.20+.

## Node Fields

Each node supports:

- `role`: `control-plane` or `worker`
- `image`: release-compatible node image
- `labels`: node label map
- `extraMounts`
- `extraPortMappings`
- `kubeadmConfigPatches`
- `kubeadmConfigPatchesJSON6902`

Workers do not add compute capacity beyond the shared host and have limited isolation. Multiple nodes are for topology-dependent behavior, scheduling, rollout, and HA experimentation.

### Extra Mounts

```yaml
extraMounts:
  - hostPath: /path/on/host
    containerPath: /path/in/node
    readOnly: true
    selinuxRelabel: false
    propagation: None
```

`propagation` supports `None`, `HostToContainer`, and `Bidirectional`. Do not enable propagation reflexively; it affects mounts created beneath the mount and has Docker Desktop and filesystem limitations. On Docker Desktop, add host paths to file-sharing settings.

### Extra Port Mappings

```yaml
extraPortMappings:
  - containerPort: 30000
    hostPort: 8080
    listenAddress: "127.0.0.1"
    protocol: TCP
```

`protocol` supports `TCP`, `UDP`, and `SCTP`. Default listen address is `0.0.0.0`; prefer `127.0.0.1` for local-only access. Omitted host ports are random. `hostPort: -1` delegates to the backend and can change on restart.

For NodePort, the node `containerPort` must equal the Service `nodePort`; the host `hostPort` may differ.

## Kubeadm Patches

Supported kubeadm document kinds include:

- `InitConfiguration`
- `ClusterConfiguration`
- `KubeProxyConfiguration`
- `KubeletConfiguration`
- `JoinConfiguration`

```yaml
kubeadmConfigPatches:
  - |
    kind: ClusterConfiguration
    apiServer:
      extraArgs:
        audit-policy-file: /etc/kubernetes/audit/audit-policy.yaml
```

Kubelet configuration is read from the first node and used cluster-wide. Use `JoinConfiguration` for registration changes on an additional node. Mount any referenced host patch/config directory into the node before kubeadm uses it.

For fine-grained edits, use `kubeadmConfigPatchesJSON6902`; verify `group`, `version`, and `kind` against the Kubernetes version in the node image.

## API Auditing

Audit logging requires three links:

1. A host audit policy is mounted into each relevant control-plane node.
2. API-server arguments point to that mounted policy and to an audit log path.
3. API-server static-pod extra volumes make the policy read-only and the log directory writable.

The bundled [audit-policy.yaml](../assets/audit-policy.yaml) logs requests at `Metadata` level. [cluster.audit.yaml](../assets/cluster.audit.yaml) demonstrates the node and static-pod mounts. Prepare the host paths and copy the policy before creating the cluster:

```sh
mkdir -p /tmp/kind-audit/logs
cp assets/audit-policy.yaml /tmp/kind-audit/audit-policy.yaml
kind create cluster --config assets/cluster.audit.yaml --wait 5m
docker exec audit-control-plane \
  cat /var/log/kubernetes/kube-apiserver-audit.log
```

Change the `/tmp/kind-audit` path in production-like workflows when retention is required; the cluster is disposable and temporary directories may be cleared. File backends are shown here; webhook backends are also possible. Validate the kubeadm patch shape for the chosen Kubernetes version because the upstream example predates current releases.
