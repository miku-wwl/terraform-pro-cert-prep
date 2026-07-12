#!/usr/bin/env bash
set -eo pipefail

if [ -z "$LOCALSTACK_ENDPOINT" ]; then
  LOCALSTACK_ENDPOINT="http://localhost:4566"
fi
if [ -z "$TFPRO_RUN_ID" ]; then
  TFPRO_RUN_ID="manual"
fi
if [ -z "$TFPRO_WORK_DIR" ]; then
  TFPRO_WORK_DIR=".work/10-lifecycle-import-drift"
fi

AWS_REGION="us-east-1"
BUCKET="tfpro-lifecycle-$TFPRO_RUN_ID"
ROLE="tfpro-lifecycle-$TFPRO_RUN_ID-publisher"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$LOCALSTACK_ENDPOINT" --region "$AWS_REGION" "$@"
  fi
}

if ! aws_local s3api head-bucket --bucket "$BUCKET" >/dev/null 2>&1; then
  aws_local s3api create-bucket --bucket "$BUCKET" >/dev/null
fi

aws_local s3api put-bucket-tagging \
  --bucket "$BUCKET" \
  --tagging 'TagSet=[{Key=managed_by,Value=terraform},{Key=owner,Value=platform},{Key=lab,Value=10-lifecycle-import-drift}]'

aws_local s3api put-object \
  --bucket "$BUCKET" \
  --key runbooks/bootstrap.txt \
  --body "$SCRIPT_DIR/runbook.txt" \
  --content-type text/plain >/dev/null

if ! aws_local iam get-role --role-name "$ROLE" >/dev/null 2>&1; then
  aws_local iam create-role \
    --role-name "$ROLE" \
    --description "Publishes legacy deployment metadata." \
    --assume-role-policy-document "file://$SCRIPT_DIR/trust-policy.json" >/dev/null
fi

aws_local iam tag-role \
  --role-name "$ROLE" \
  --tags Key=managed_by,Value=terraform Key=owner,Value=platform Key=lab,Value=10-lifecycle-import-drift

printf '{"legacy_bucket_name":"%s","legacy_role_name":"%s","localstack_endpoint":"%s"}\n' \
  "$BUCKET" "$ROLE" "$LOCALSTACK_ENDPOINT" \
  > "$TFPRO_WORK_DIR/lab.auto.tfvars.json"

printf 'Created fixture bucket %s and role %s\n' "$BUCKET" "$ROLE"
