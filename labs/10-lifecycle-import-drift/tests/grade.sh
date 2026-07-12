#!/usr/bin/env bash
set -eo pipefail

if [ -z "$TFPRO_WORK_DIR" ]; then
  TFPRO_WORK_DIR=".work/10-lifecycle-import-drift"
fi
if [ -z "$LOCALSTACK_ENDPOINT" ]; then
  LOCALSTACK_ENDPOINT="http://localhost:4566"
fi

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$LOCALSTACK_ENDPOINT" --region us-east-1 "$@"
  fi
}

cd "$TFPRO_WORK_DIR"

STATE="$(terraform state list)"
printf '%s\n' "$STATE" | grep -Fx 'aws_s3_bucket.legacy' >/dev/null
printf '%s\n' "$STATE" | grep -Fx 'aws_iam_role.publisher' >/dev/null
if printf '%s\n' "$STATE" | grep -Fx 'aws_s3_object.runbook' >/dev/null; then
  printf 'runbook object must not remain in Terraform state\n' >&2
  exit 1
fi

BUCKET="$(terraform output -raw unmanaged_runbook_bucket)"
aws_local s3api head-object --bucket "$BUCKET" --key runbooks/bootstrap.txt >/dev/null

set +e
terraform plan -detailed-exitcode -input=false -no-color >/dev/null
PLAN_EXIT=$?
set -e
if [ "$PLAN_EXIT" -ne 0 ]; then
  printf 'final Terraform plan must have no changes\n' >&2
  exit 1
fi

printf 'PASS: imports, state ownership, remote object, and zero-change plan verified\n'
