#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${RUSTFS_ACCESS_KEY:-}" || -z "${RUSTFS_SECRET_KEY:-}" ]]; then
  echo "RUSTFS_ACCESS_KEY and RUSTFS_SECRET_KEY are required" >&2
  exit 1
fi

endpoint="${RUSTFS_ENDPOINT:-http://127.0.0.1:9000}"
bucket="${RUSTFS_TEST_BUCKET:-rustfs-kind-test}"
fixture="${RUSTFS_TEST_FILE:-/tmp/rustfs-kind-test.txt}"
config_file="${AWS_CONFIG_FILE:-/tmp/rustfs-aws-config.$$}"

cleanup() {
  rm -f "$fixture"
  if [[ "$config_file" == /tmp/rustfs-aws-config.* ]]; then
    rm -f "$config_file"
  fi
}
trap cleanup EXIT

curl -fsS "$endpoint/health"
curl -fsS "$endpoint/health/ready"

if ! command -v aws >/dev/null 2>&1; then
  echo "aws CLI is required for the S3 smoke test" >&2
  exit 1
fi

if [[ ! -f "$config_file" ]]; then
  touch "$config_file"
fi
AWS_CONFIG_FILE="$config_file" aws configure set default.s3.addressing_style path

printf 'RustFS Kind smoke test\n' > "$fixture"
AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3api head-bucket --bucket "$bucket" >/dev/null 2>&1 ||
AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3 mb "s3://$bucket"

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3 cp "$fixture" "s3://$bucket/hello.txt"

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3 cp "s3://$bucket/hello.txt" -

AWS_ACCESS_KEY_ID="$RUSTFS_ACCESS_KEY" \
AWS_SECRET_ACCESS_KEY="$RUSTFS_SECRET_KEY" \
AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}" \
AWS_CONFIG_FILE="$config_file" \
  aws --endpoint-url "$endpoint" s3 rm "s3://$bucket/hello.txt"

echo "RustFS health and S3 smoke test passed"
