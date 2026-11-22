# Kind Source Coverage

This skill synthesizes every URL in the live sitemap as of 2026-11-21. The live sitemap contains 22 URLs, not 23 or 24.

Sitemap: https://kind.sigs.k8s.io/sitemap.xml

## Landing Pages

- [Homepage](https://kind.sigs.k8s.io/) — purpose, supported runtimes, installation, features, release baseline, and community.
- [Documentation index](https://kind.sigs.k8s.io/docs/) — sitemap entry; its fetched page exposed only the site footer, so guide coverage uses the substantive pages.

## User Guides

- [Quick Start](https://kind.sigs.k8s.io/docs/user/quick-start/) — install, lifecycle, kubeconfig, image loading, node-image builds, proxy, advanced config, and logs.
- [Configuration](https://kind.sigs.k8s.io/docs/user/configuration/) — v1alpha4 cluster/network/node settings, mounts, ports, and kubeadm patches.
- [Auditing](https://kind.sigs.k8s.io/docs/user/auditing/) — audit policy, control-plane/node mounts, static-pod arguments, and log verification.
- [Ingress](https://kind.sigs.k8s.io/docs/user/ingress/) — Cloud Provider KIND v0.9.0+ native ingress and Gateway support.
- [Known Issues](https://kind.sigs.k8s.io/docs/user/known-issues/) — retained-node diagnostics, runtime, OS, image, networking, and storage remedies.
- [LoadBalancer](https://kind.sigs.k8s.io/docs/user/loadbalancer/) — host-side provider process and Service verification.
- [Local Registry](https://kind.sigs.k8s.io/docs/user/local-registry/) — registry container, containerd aliases, discovery ConfigMap, and localhost namespaces.
- [Private Registries](https://kind.sigs.k8s.io/docs/user/private-registries/) — pull secrets, sideloading, mounted credentials, and certificate concerns.
- [Resources](https://kind.sigs.k8s.io/docs/user/resources/) — examples, CI references, tutorials, talks, and unsupported internals.
- [Rootless](https://kind.sigs.k8s.io/docs/user/rootless/) — runtimes, cgroup delegation, kernel modules, limits, networking, and restrictions.
- [Using WSL2](https://kind.sigs.k8s.io/docs/user/using-wsl2/) — Windows/WSL setup, container runtime, NodePort, and kernel caveats.
- [Working Offline](https://kind.sigs.k8s.io/docs/user/working-offline/) — node and workload image transfer, source builds, and HA image preparation.

## Contributing

- [1.0 Roadmap](https://kind.sigs.k8s.io/docs/contributing/1.0-roadmap/) — historical beta/GA goals and non-goals.
- [Getting Started](https://kind.sigs.k8s.io/docs/contributing/getting-started/) — CLA, community guidelines, issues, and enhancement discussion.
- [Development](https://kind.sigs.k8s.io/docs/contributing/development/) — builds, checks, base/node images, docs preview, and CI.
- [Project Scope](https://kind.sigs.k8s.io/docs/contributing/project-scope/) — historical priorities and scope boundaries.

## Design

- [Initial Design](https://kind.sigs.k8s.io/docs/design/initial/) — historical architecture and lifecycle, not a current implementation contract.
- [Base Image](https://kind.sigs.k8s.io/docs/design/base-image/) — release-matched image foundation and unsupported internals.
- [Node Image](https://kind.sigs.k8s.io/docs/design/node-image/) — release-matched Kubernetes node image and unsupported internals.
- [Principles](https://kind.sigs.k8s.io/docs/design/principles/) — hermeticity, automation, reuse, graceful degradation, and API conventions.

## Version-Sensitive Sources

- [Kind v0.33.0 release](https://github.com/kubernetes-sigs/kind/releases/tag/v0.33.0) — release date, Kubernetes node-image set, and pinned digests.
- [v0.33.0 v1alpha4 types](https://github.com/kubernetes-sigs/kind/blob/v0.33.0/pkg/apis/config/v1alpha4/types.go) — complete field inventory absent from the prose guide.
- [v0.33.0 load-balancer image constant](https://github.com/kubernetes-sigs/kind/blob/v0.33.0/pkg/cluster/internal/loadbalancer/const.go) — Envoy image for current offline HA preparation; older offline guide wording says HAProxy.

Kind documentation describes behavior around a release but may continue changing on the live site. For executable work, inspect the installed CLI and the matching release notes/types.
