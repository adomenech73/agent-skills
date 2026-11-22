# Active pgroll Migration Rollback Checklist

- [ ] `pgroll status` shows an active, incomplete migration.
- [ ] The migration has not been completed.
- [ ] The old application still supports all writes arriving during the active phase.
- [ ] `down` expressions have been tested for every dual-write column.
- [ ] Current PostgreSQL errors, lock waits, trigger errors, and replication lag are captured.
- [ ] The rollback owner has accepted the database impact and incident scope.
- [ ] New-application traffic has been drained or redirected to the old version schema.
- [ ] `pgroll rollback` output is captured.
- [ ] The old version schema works for representative reads and writes.
- [ ] No temporary `_pgroll_*` columns, triggers, constraints, or version schema remains unexpectedly.
- [ ] Follow-up migration corrects the failed behavior rather than reusing the rolled-back history without review.
