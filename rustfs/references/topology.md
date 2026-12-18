# RustFS Topology Selection

Topology, pool addition, rebalance, decommission, Helm/Operator changes, and
PVC removal are operator-only. Require a verified cluster/release/namespace,
capacity and backup evidence, rendered configuration review, and separate
confirmation for each disruptive phase. Do not execute `rc admin` examples
automatically.

Sources: https://docs.rustfs.com/en/installation; https://docs.rustfs.com/en/installation/cloud-native; https://github.com/rustfs/rustfs/blob/1.0.6/README.md

## Deployment Shapes

| Shape | Nodes/disks | Fault domain | Use |
|---|---|---|---|
| SNSD | 1 node / 1 drive | No drive or node redundancy | Disposable local development and tests |
| SNMD | 1 node / multiple drives | Erasure coding can tolerate drive loss, not server loss | Small single-host deployments with backups |
| MNMD | Multiple nodes / multiple drives | Erasure coding can span drives and nodes, subject to geometry/placement | Production distributed storage |

SNSD cannot be expanded in place or appended as a server pool. To move it to a distributed topology, create a new cluster and migrate through S3, then validate all objects before cutover.

## Erasure Coding

RustFS spreads object data and parity over drives in an erasure set. Durability depends on:

- total drives and valid erasure-set width;
- parity selection;
- physical drive and node independence;
- placement across failure domains;
- quorum and network health.

Do not equate multiple Pods in one Kind node with separate failure domains. A single worker node failure loses every Pod and every Pod-local `emptyDir`.

The chart's examples show four-drive layouts allowing 0-2 parity and eight-drive layouts allowing 0-4. Select and verify a valid layout with the installed chart/server and RustFS's erasure-code calculator; do not infer a safe value from only capacity.

## Direct Helm Chart

Use the official chart `rustfs/rustfs` for a single, directly managed cluster.

- **Standalone:** Deployment, one Pod, one data path.
- **Distributed:** StatefulSets, at least two Pods; four Pods × four drives is the chart default topology.
- **Pools:** append-only StatefulSets that participate in the same logical cluster.

Vanilla Kind is most useful with standalone mode. Distributed Kind can test DNS, peer RPC, quorum, and API behavior, but its co-located Pods and ephemeral or local storage do not model production durability.

## Operator

Use the RustFS Operator when managing multiple tenants, CR-driven pools, reconciliation, and operator-owned lifecycle is worth the added controllers and CRDs.

The current chart baseline is Operator/Tenant 0.0.9. A Tenant represents one independent RustFS cluster and can contain multiple pools. The Tenant credentials Secret is mandatory for a multi-node cluster because the access/secret pair supplies or anchors internode authentication.

Install it only after:

- checking the selected Operator release's CRD and chart docs;
- planning a dynamic StorageClass/PVs;
- understanding STS TLS/certificate requirements;
- confirming RBAC and cluster policy permit CRDs and controllers.

For a single Kind development service, the direct chart is simpler and has fewer moving parts.

## Pool Expansion

Production pool changes are append-only:

1. Preserve the existing pool entry and endpoint geometry.
2. Append a new pool with a compatible erasure layout.
3. Upgrade through Helm/Operator and wait for full readiness.
4. Run `rc admin rebalance start <alias>`.
5. Verify pool membership, capacity, and object health.
6. Decommission the old pool through `rc admin` before considering removal.

Never reorder pool entries. Existing StatefulSet names and selectors derive from list position. Do not remove storage volumes or PVCs before data migration completes.
