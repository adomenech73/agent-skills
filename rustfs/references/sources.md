# RustFS Source Coverage

Skill update: 2026-11-22. Server and direct Helm chart baseline: 1.0.6. Operator/Tenant chart baseline: 0.0.9.

## Requested Sources

- [RustFS homepage](https://rustfs.com/) — product position, S3 compatibility, release context, cloud-native claims.
- [RustFS GitHub](https://github.com/rustfs/rustfs) — source, README, architecture, security, Helm, deployment and operational docs.
- [Cloud-native feature page](https://rustfs.org/features/cloud-native/) — Kubernetes-native/multi-cloud architecture intent.

## Official Deployment Sources

- [Installation index](https://docs.rustfs.com/en/installation)
- [Kubernetes/Helm installation](https://docs.rustfs.com/en/installation/cloud-native)
- [Server download and topology guide](https://rustfs.com/download/server/)
- [Official Helm repository](https://charts.rustfs.com/)
- [Published 1.0.6 chart](https://charts.rustfs.com/rustfs-1.0.6.tgz)
- [In-tree Helm chart](https://github.com/rustfs/rustfs/tree/1.0.6/helm/rustfs)
- [Operator guide](https://docs.rustfs.com/en/installation/cloud-native/operator)
- [Operator charts](https://operator.rustfs.com/)
- [Operator Kubernetes walkthrough](https://rustfs.com/blog/deploy-and-scale-object-storage-on-kubernetes-with-the-rustfs-operator/)

## Operations and Security Sources

- [Credentials](https://docs.rustfs.com/en/operations/credentials)
- [Status and health](https://docs.rustfs.com/en/operations/status-check)
- [CLI `rc`](https://docs.rustfs.com/en/operations/rc)
- [Upgrade](https://docs.rustfs.com/en/operations/upgrade)
- [Kubernetes upgrade](https://docs.rustfs.com/en/operations/upgrade/kubernetes)
- [Scaling](https://docs.rustfs.com/en/operations/scaling)
- [Pre-installation checklists](https://docs.rustfs.com/en/installation/requirement/checklists)
- [Troubleshooting](https://docs.rustfs.com/en/troubleshooting)
- [Repository security policy](https://github.com/rustfs/rustfs/blob/1.0.6/SECURITY.md)

## Current Release Evidence

- [RustFS 1.0.6 release](https://github.com/rustfs/rustfs/releases/tag/1.0.6)
- [RustFS 1.0.6 Helm chart metadata](https://charts.rustfs.com/index.yaml)
- [Operator 0.0.9 release](https://github.com/rustfs/operator/releases/tag/0.0.9)

The repository `main` branch and tagged source chart metadata may lag or differ from the published Helm chart package. Pin and inspect the chart from `charts.rustfs.com` before deployment. Operator release/docs wording has also changed independently; pin the 0.0.9 chart and verify release-specific CRDs.

## Known Boundaries

- Broad S3 compatibility requires workload-specific testing.
- MinIO on-disk compatibility is preview/feature-gated; encrypted MinIO objects are not assumed portable.
- SNSD cannot expand in place.
- Marketing throughput or scale claims are not deployment sizing guarantees.
