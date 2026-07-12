#!/usr/bin/env bash
set -eo pipefail

if [ -z "$LOCALSTACK_ENDPOINT" ]; then
  LOCALSTACK_ENDPOINT="http://localhost:4566"
fi
if [ -z "$TFPRO_RUN_ID" ]; then
  TFPRO_RUN_ID="manual"
fi

BUCKET="tfpro-lifecycle-$TFPRO_RUN_ID"

if command -v awslocal >/dev/null 2>&1; then
  awslocal s3api delete-object --bucket "$BUCKET" --key runbooks/bootstrap.txt >/dev/null 2>&1 || true
else
  aws --endpoint-url "$LOCALSTACK_ENDPOINT" --region us-east-1 \
    s3api delete-object --bucket "$BUCKET" --key runbooks/bootstrap.txt >/dev/null 2>&1 || true
fi

