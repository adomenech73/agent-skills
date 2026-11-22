# Kind RustFS Storage Decision

- [ ] The test data is safe to lose when the Pod is replaced.
- [ ] The deployment uses standalone SNSD, not a topology that claims erasure-coded redundancy.
- [ ] An `emptyDir` at `/data` is used for disposable development.
- [ ] For Pod-restart durability, a reviewed PVC/StorageClass or node-backed path has been selected.
- [ ] The storage identity is writable by RustFS UID/GID `10001:10001`.
- [ ] No host path will be recursively re-owned outside a specifically resolved directory.
- [ ] PVC retention, backup, and cleanup behavior are documented before uninstall.
- [ ] Expanding SNSD is not planned; a new deployment and S3 migration will be used instead.
