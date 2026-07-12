#!/usr/bin/env bash
set -eo pipefail

if [ -z "$LOCALSTACK_ENDPOINT" ]; then
  LOCALSTACK_ENDPOINT="http://localhost:4566"
fi
if [ -z "$TFPRO_RUN_ID" ]; then
  TFPRO_RUN_ID="manual"
fi

AWS_REGION="us-east-1"
BUCKET="tfpro-lifecycle-$TFPRO_RUN_ID"
ROLE="tfpro-lifecycle-$TFPRO_RUN_ID-publisher"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$LOCALSTACK_ENDPOINT" --region "$AWS_REGION" "$@"
  fi
}

aws_local s3api delete-object --bucket "$BUCKET" --key runbooks/bootstrap.txt >/dev/null 2>&1 || true
aws_local s3api delete-bucket --bucket "$BUCKET" >/dev/null 2>&1 || true
aws_local iam delete-role --role-name "$ROLE" >/dev/null 2>&1 || true

printf 'Cleaned fixture bucket %s and role %s\n' "$BUCKET" "$ROLE"

