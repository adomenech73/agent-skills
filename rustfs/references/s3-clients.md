# RustFS S3 and CLI Clients

Sources: https://docs.rustfs.com/en/operations/rc; https://docs.rustfs.com/en/operations/status-check; https://docs.rustfs.com/en/integration/virtual

## Endpoint and Region

For local Kind:

```text
http://127.0.0.1:9000
```

Use SigV4 and an explicit region, usually `us-east-1`, unless the RustFS configuration changes it.

## Path-Style Addressing

Prefer path-style for local development:

```text
http://127.0.0.1:9000/bucket/object
```

Virtual-hosted style:

```text
http://bucket.rustfs.example.com/object
```

requires DNS, TLS if desired, and `RUSTFS_SERVER_DOMAINS`/chart `config.rustfs.domains`. Do not assume an SDK's automatic addressing mode works against localhost. Set SDK path-style/force-path-style explicitly and validate with the exact client version.

## AWS CLI

Use temporary environment variables:

```sh
export AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY"
export AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY"
export AWS_DEFAULT_REGION=us-east-1
aws configure set default.s3.addressing_style path
aws --endpoint-url http://127.0.0.1:9000 s3 mb s3://local-test
aws --endpoint-url http://127.0.0.1:9000 s3 cp ./file s3://local-test/file
aws --endpoint-url http://127.0.0.1:9000 s3 ls s3://local-test
```

The `aws configure` command can write user configuration. Use an isolated `AWS_CONFIG_FILE` in repeatable tests if avoiding host-profile changes.

## RustFS `rc`

`rc` handles S3 operations and RustFS admin APIs:

```sh
rc alias set local http://127.0.0.1:9000 "$RUSTFS_ACCESS_KEY" "$RUSTFS_SECRET_KEY"
rc ping local
rc ready local
rc admin info cluster local
rc bucket list local/
rc object list local/local-test
```

Alias configuration stores credentials in the client profile. Protect its filesystem permissions and avoid sharing it.

## Required Compatibility Test Matrix

Validate APIs the application actually uses:

- bucket create/list/delete;
- PutObject/GetObject/HeadObject;
- multipart thresholds and abort behavior;
- presigned URLs;
- copy and range requests;
- list prefix/delimiter semantics;
- versioning and delete markers;
- object lock and legal retention, if required;
- lifecycle transitions or expiration;
- encryption/KMS;
- IAM policy/user behavior;
- virtual-host/path addressing.

RustFS claims broad S3 compatibility, not identical behavior for every extension. MinIO API migration also does not make MinIO disk formats interchangeable. MinIO-on-disk compatibility is preview/feature-gated, and encrypted MinIO objects are not assumed readable; use S3 copy for migration.
