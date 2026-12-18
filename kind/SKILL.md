---
name: kind
description: "Run and troubleshoot local Kubernetes clusters with kind. Use for kind clusters, node images, registries, ingress, rootless, WSL2, offline, or CI workflows."
license: Apache-2.0
compatibility: Requires kind v0.33.0 or a compatible release, kubectl for cluster examples, and a working Docker, Podman, or nerdctl runtime.
metadata:
  author: Community
  version: "0.33.0"
  release_date: "2026-12-18"
---

# kind

kind runs disposable, conformant Kubernetes clusters whose nodes are containers. Use it for Kubernetes testing, local development, and CI—not as a production hosting platform. Each extra node tests topology and scheduling but consumes the same host resources and does not add VM-level isolation.

## Agent Execution Policy

Default to read-only inspection and command planning. Creating or deleting a
cluster, applying workloads, loading images, changing kubeconfig, starting a
provider process, opening host ports, and changing runtime or host settings are
operator actions. Before a mutation, require the exact cluster name, runtime,
kubeconfig/context, port, and host to be shown and confirmed by the user. Obtain
separate confirmation for deletion, runtime pruning, firewall policy, daemon
configuration, kernel modules/sysctls, WSL/Windows features, or security-policy
changes. The examples in this skill must not be executed against an ambiguous or
shared host.

## Start Here

1. Identify the installed versions:

   ```sh
   kind version
   kubectl version
   docker info   # or podman info / nerdctl info
   ```

2. Name the cluster and pin its node image to the chosen kind release. The v0.33.0 default is:

   ```text
   kindest/node:v1.37.0@sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5
   ```

   Other compatible images are listed in the matching [kind release notes](https://github.com/kubernetes-sigs/kind/releases/tag/v0.33.0).

3. Prefer a versioned config:

   ```yaml
   kind: Cluster
   apiVersion: kind.x-k8s.io/v1alpha4
   name: dev
   nodes:
     - role: control-plane
     - role: worker
   ```

   ```sh
   kind create cluster --config cluster.yaml --wait 5m
   kubectl cluster-info --context kind-dev
   ```

4. Validate the intended boundary: workloads, ports, image delivery, persistence, and required runtime privileges. Keep the API server on loopback unless a documented test genuinely requires host or network exposure.

5. Preserve evidence before cleanup when creation fails:

   ```sh
   kind create cluster --name dev --retain
   kind export logs --name dev ./kind-logs
   ```

## Quick Navigation

| Situation | Read |
|---|---|
| Install, create, inspect, delete, build, proxy, or export logs | [references/lifecycle.md](references/lifecycle.md) |
| Configure cluster, nodes, networking, mounts, patches, or API auditing | [references/configuration.md](references/configuration.md) |
| Expose NodePort, Ingress, LoadBalancer, or host ports | [references/networking.md](references/networking.md) |
| Load images, use local/private registries, or prepare offline operation | [references/images-registries.md](references/images-registries.md) |
| Use rootless Docker/Podman/nerdctl, WSL2, or restricted hosts | [references/platforms.md](references/platforms.md) |
| Diagnose runtime, image, networking, storage, or OS failures | [references/troubleshooting.md](references/troubleshooting.md) |
| Understand kind architecture or contribute code/docs/images | [references/development.md](references/development.md) |
| Audit which official pages informed this skill | [references/sources.md](references/sources.md) |

Copy-ready configs are under `assets/`:

- `cluster.multi-node.yaml`: one control plane and two workers
- `cluster.ha.yaml`: three control planes and one worker
- `cluster.ingress-ready.yaml`: single node with labeled ingress node and ports 80/443
- `audit-policy.yaml` and `cluster.audit.yaml`: API-server audit logging example

## Core Workflows

### Build and Run a Local Application

```sh
docker build -t my-app:dev-123 .
kind create cluster --name dev --wait 5m
kind load docker-image my-app:dev-123 --name dev
kubectl --context kind-dev apply -f deployment.yaml
kubectl --context kind-dev rollout status deployment/my-app
```

Use a unique tag and `imagePullPolicy: IfNotPresent` or `Never`. `:latest` and omitted tags default to `Always`, which can hide sideloading mistakes and trigger unwanted pulls.

### Reproduce CI Locally

- Use stable, explicitly pinned kind and node-image versions.
- Create a uniquely named cluster and fail with logs on setup errors.
- Export kubeconfig to an isolated file when parallel jobs must not merge configuration.
- Load prebuilt workload images or run a local registry; preload the HA load-balancer image if using multiple control-plane nodes offline.
- Always delete with `--name`; cleanup is idempotent.

### Add Configuration Safely

Start from the smallest config that changes behavior. For cluster-wide networking or API options, edit `networking`; for scheduler or registration behavior, prefer version-matched kubeadm patches; for images and host devices, edit the affected node only. Consult [references/configuration.md](references/configuration.md) before combining CNI, kube-proxy, network-family, or host-port changes.

### Diagnose a Failure

1. Capture the exact kind and runtime versions.
2. Reproduce with `--retain` and export logs.
3. Match the symptom in [references/troubleshooting.md](references/troubleshooting.md).
4. Distinguish container-runtime failures, kubeadm/component failures, image delivery, networking, and host-kernel limitations.
5. Validate a targeted remedy; do not weaken host security or prune shared resources without authorization.

## Decision Rules

- **Choose a version by release compatibility.** Node images are contracts supplied with a kind release, not stable generic images.
- **Choose rootless only with host preparation.** Confirm cgroup v2 and delegation before debugging Kubernetes symptoms.
- **Choose a registry for repeated builds.** Sideload a few images; use a local registry for a larger iteration loop. Keep host and in-cluster image references distinct.
- **Choose port mappings for host access.** On Docker Desktop and WSL paths, do not assume host-to-node-IP routing.
- **Choose Cloud Provider KIND for LoadBalancer/Ingress when v0.9.0+ is acceptable.** It is a separate host process and must reach the container runtime.
- **Choose explicit subnets when host routes overlap.** Never knowingly overlap pod/service networks with host, VPN, or another kind network.
- **Choose disposal over in-place upgrade.** kind clusters are designed to be recreated.

## Critical Prohibitions

- Do not expose the kind API server publicly or recommend kind as production infrastructure.
- Do not use mutable or unqualified node-image tags in reproducible CI; pin the release-specific digest.
- Do not infer stable behavior from node container internals. Base/node image implementation details are unsupported interfaces.
- Do not expect extra nodes to provide isolation or more compute capacity.
- Do not disable the default CNI without installing and validating a replacement.
- Do not use `localhost` inside a pod when the intended endpoint is a registry on the host.
- Do not run destructive runtime cleanup, host firewall changes, sysctls, daemon configuration changes, or SELinux/AppArmor weakening without inspection and authorization.
- Do not treat historical design, roadmap, and scope documents as a current feature matrix.

## Definition of Done

- The selected kind and node-image versions are compatible and recorded.
- The cluster has the requested node topology and reaches the expected readiness state.
- Kubectl targets the explicit `kind-<name>` context or isolated kubeconfig.
- Workload images, registry routing, and pull policies are verified.
- Required host/network exposure uses the narrowest practical address and port.
- Failure diagnosis includes retained nodes or exported logs where creation failed.
- Cleanup is explicit, named, and idempotent.

## Links

- [Documentation](https://kind.sigs.k8s.io/docs/)
- [Releases](https://github.com/kubernetes-sigs/kind/releases)
- [GitHub](https://github.com/kubernetes-sigs/kind)
