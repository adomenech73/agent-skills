# RustFS Operations, Upgrades, and Lifecycle

Sources: https://docs.rustfs.com/en/operations/upgrade; https://docs.rustfs.com/en/operations/upgrade/kubernetes; https://docs.rustfs.com/en/operations/scaling; https://docs.rustfs.com/en/operations/status-check

## Routine Health

```sh
curl -fsS http://127.0.0.1:9000/health
curl -sS http://127.0.0.1:9000/health/ready | jq
rc ping local
rc ready local
rc admin info cluster local --json
```

Liveness says the process is up. Readiness checks storage, IAM, peer/lock quorum, and KMS where configured. Inspect readiness details rather than restarting blindly on 503.

## Helm Upgrade

1. Record `helm history`, `helm get values`, release namespace, chart/server versions, and storage layout.
2. Read the exact server release and chart notes.
3. Back up configuration, IAM/KMS metadata, and object data through the supported policy.
4. Verify the cluster is ready and has sufficient fault-domain capacity.
5. Render a reviewed diff:

   ```sh
   helm upgrade rustfs rustfs/rustfs \
     --version 1.0.6 \
     --namespace rustfs \
     -f values.yaml \
     --dry-run --debug
   ```

6. Present the exact rendered diff and obtain approval. Upgrade and wait only
   under that operator-confirmed plan:

   ```sh
   helm upgrade rustfs rustfs/rustfs \
     --version 1.0.6 \
     --namespace rustfs \
     -f values.yaml \
     --wait --timeout 10m
   ```

7. Wait for every distributed Pod to return ready before allowing the next disruptive event.
8. Run object and admin health checks.

Helm rollback is not safe if the target binary cannot read the resulting on-disk/config format. Treat rollback as release-specific after compatibility review.

## PVC Retention

StatefulSet volume claim templates often retain PVCs after Helm uninstall. This may preserve data for reinstall, but it can also block name changes or unexpectedly reattach stale storage.

Before uninstall:

- inventory PVCs and reclaim policies;
- confirm backup/migration state;
- explicitly decide retain or delete;
- never run namespace/PVC deletion as an automatic rollback.

## Scaling

Pool additions, rebalance, decommission, and removal change the object-storage
service and can redistribute or expose data to loss if interrupted. Each phase
requires a separate operator confirmation after capacity, backup, and quorum
evidence has been reviewed. Do not execute the `rc admin` examples
automatically.

Scale capacity by adding a compatible pool:

1. Describe the current pool exactly.
2. Append a new pool entry; do not reorder.
3. Keep a valid matching erasure geometry and independent failure domains.
4. Upgrade chart/operator.
5. Wait for all Pods and quorum.
6. Run `rc admin rebalance start <alias>`.
7. Verify capacity, health, and data.

For decommission:

1. confirm sufficient remaining capacity;
2. start the documented `rc admin` decommission workflow;
3. wait for data movement and validation;
4. remove the pool only after the operator/chart reports safe removal;
5. retain/review PVC cleanup separately.

## Backups and Restore

RustFS being durable is not the same as having a backup. Plan:

- object-level S3 copies to another failure domain;
- IAM/policy/config export where supported;
- KMS key and rotation recovery;
- restore-time endpoint, addressing, and credential tests;
- representative checksum/object verification.

For local development, explicitly accept that `emptyDir` data is disposable.

## Observability

The chart can configure OTLP endpoint export. Monitor:

- `/health/ready`;
- active/offline peers and drives;
- storage used/available;
- healing/scanner progress;
- S3 errors and latency;
- KMS/IAM readiness;
- WAL/storage I/O, CPU, memory, and replication/rebalance activity.

Do not expose console or metrics-like endpoints beyond trusted networks.
