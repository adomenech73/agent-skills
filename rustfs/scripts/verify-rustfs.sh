#!/usr/bin/env bash
set -euo pipefail
umask 077

usage() {
  echo "Usage: $0 --confirm-write http://127.0.0.1:9000" >&2
}

if [[ "${1:-}" != "--confirm-write" || $# -ne 2 ]]; then
  usage
  echo "Refusing S3 writes without an explicit endpoint confirmation." >&2
  exit 2
fi

endpoint="$2"
case "$endpoint" in
  http://127.0.0.1:*|http://localhost:*|https://127.0.0.1:*|https://localhost:*) ;;
  *) echo "Refusing non-loopback endpoint: $endpoint" >&2; exit 1 ;;
esac

if [[ -z "${RUSTFS_ACCESS_KEY:-}" || -z "${RUSTFS_SECRET_KEY:-}" ]]; then
  echo "RUSTFS_ACCESS_KEY and RUSTFS_SECRET_KEY are required" >&2
  exit 1
fi

if ! command -v aws >/dev/null 2>&1; then
  echo "aws CLI is required for the S3 smoke test" >&2
  exit 1
fi

workdir="$(mktemp -d "${TMPDIR:-/tmp}/rustfs-smoke.XXXXXX")"
fixture="$workdir/fixture.txt"
config_file="$workdir/aws-config"
test_id="$(date -u +%Y%m%d%H%M%S)-$$-$RANDOM"
bucket="rustfs-kind-smoke-$test_id"
object="smoke-$test_id.txt"
created_bucket=0
created_object=0

cleanup() {
  if [[ "$created_object" -eq 1 ]]; then
    AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
    AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
    AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
    AWS_CONFIG_FILE="$config_file" \
      aws --endpoint-url "$endpoint" s3api delete-object \
        --bucket "$bucket" --key "$object" >/dev/null 2>&1 || true
  fi
  if [[ "$created_bucket" -eq 1 ]]; then
    AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
    AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
    AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
    AWS_CONFIG_FILE="$config_file" \
      aws --endpoint-url "$endpoint" s3api delete-bucket \
        --bucket "$bucket" >/dev/null 2>&1 || true
  fi
  rm -rf -- "$workdir"
}
trap cleanup EXIT

curl -fsS "$endpoint/health" >/dev/null
curl -fsS "$endpoint/health/ready" >/dev/null

bucket_error="$workdir/head-bucket-error.txt"
if AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
   AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
   AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
   AWS_CONFIG_FILE="$config_file" \
   aws --endpoint-url "$endpoint" s3api head-bucket --bucket "$bucket" \
     >/dev/null 2>"$bucket_error"; then
  echo "Refusing to reuse existing bucket: $bucket" >&2
  exit 1
fi

if ! grep -qiE '404|not.?found|nosuchbucket' "$bucket_error"; then
  echo "Cannot prove the generated bucket is absent; aborting:" >&2
  cat "$bucket_error" >&2
  exit 1
fi

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws configure set default.s3.addressing_style path

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3api create-bucket --bucket "$bucket" >/dev/null
created_bucket=1

printf 'RustFS Kind smoke test %s\n' "$test_id" > "$fixture"

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3api put-object \
    --bucket "$bucket" --key "$object" --body "$fixture" >/dev/null
created_object=1

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3api get-object \
    --bucket "$bucket" --key "$object" "$workdir/downloaded.txt" >/dev/null

cmp -s "$fixture" "$workdir/downloaded.txt"
echo "RustFS health and isolated S3 smoke test passed"
