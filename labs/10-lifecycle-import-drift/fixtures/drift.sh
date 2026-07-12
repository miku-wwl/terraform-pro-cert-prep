#!/usr/bin/env bash
set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
TFPRO_WORK_DIR="${TFPRO_WORK_DIR:-$REPO_ROOT/.work/10-lifecycle-import-drift}"
VARS_FILE="$TFPRO_WORK_DIR/lab.auto.tfvars.json"
[ -f "$VARS_FILE" ] || {
  printf 'Missing %s. Run the lab setup command first.\n' "$VARS_FILE" >&2
  exit 1
}

json_value() {
  sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$VARS_FILE" | head -n 1
}

LOCALSTACK_ENDPOINT="${LOCALSTACK_ENDPOINT:-$(json_value localstack_endpoint)}"

AWS_REGION="us-east-1"
BUCKET="$(json_value legacy_bucket_name)"
ROLE="$(json_value legacy_role_name)"

[ -n "$BUCKET" ] && [ -n "$ROLE" ] && [ -n "$LOCALSTACK_ENDPOINT" ] || {
  printf 'Fixture metadata in %s is incomplete.\n' "$VARS_FILE" >&2
  exit 1
}

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$LOCALSTACK_ENDPOINT" --region "$AWS_REGION" "$@"
  fi
}

aws_local s3api put-bucket-tagging \
  --bucket "$BUCKET" \
  --tagging 'TagSet=[{Key=managed_by,Value=manual-change},{Key=owner,Value=operations},{Key=lab,Value=10-lifecycle-import-drift}]'

aws_local iam update-role-description \
  --role-name "$ROLE" \
  --description "Changed outside Terraform." >/dev/null

printf 'Introduced drift on bucket %s and role %s\n' "$BUCKET" "$ROLE"
