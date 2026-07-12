#!/usr/bin/env bash
set -eo pipefail

WORK_DIR="$1"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LAB_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$LAB_DIR/../.." && pwd)"
WORK_ROOT="$REPO_ROOT/.work"

case "$WORK_DIR" in
  "$WORK_ROOT"/*) ;;
  *) printf 'Refusing to reset a path outside %s\n' "$WORK_ROOT" >&2; exit 1 ;;
esac

RUN_ID="$(cat "$WORK_DIR/.tfpro-run-id")"
ENDPOINT="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$ENDPOINT" --region us-east-1 "$@"
  fi
}

destroy_root() {
  root="$1"
  [ -f "$root/terraform.tfstate" ] || return 0
  terraform -chdir="$root" destroy -auto-approve -input=false
}

app_clean=1
network_clean=1
destroy_root "$WORK_DIR/app" || app_clean=0
destroy_root "$WORK_DIR/network" || network_clean=0

if [ "$app_clean" -eq 0 ] || [ "$network_clean" -eq 0 ]; then
  printf 'Candidate destroy failed; using scoped LocalStack cleanup.\n' >&2
  bucket="tfpro-capstone-$RUN_ID"
  name="tfpro-capstone-$RUN_ID"
  aws_local s3 rm "s3://$bucket" --recursive >/dev/null 2>&1 || true
  aws_local s3api delete-bucket --bucket "$bucket" >/dev/null 2>&1 || true
  aws_local iam remove-role-from-instance-profile --instance-profile-name "$name" --role-name "$name" >/dev/null 2>&1 || true
  aws_local iam delete-instance-profile --instance-profile-name "$name" >/dev/null 2>&1 || true
  aws_local iam delete-role --role-name "$name" >/dev/null 2>&1 || true
  group_ids="$(aws_local ec2 describe-security-groups \
    --filters "Name=group-name,Values=$name" \
    --query 'SecurityGroups[].GroupId' --output text 2>/dev/null || true)"
  for group_id in $group_ids; do
    aws_local ec2 delete-security-group --group-id "$group_id" >/dev/null 2>&1 || true
  done
fi

if [ -f "$WORK_DIR/.fixture/terraform.tfstate" ]; then
  terraform -chdir="$WORK_DIR/.fixture" destroy -auto-approve -input=false || {
    printf 'Fixture cleanup failed; workspace preserved at %s\n' "$WORK_DIR" >&2
    exit 1
  }
fi

rm -rf -- "$WORK_DIR"
printf 'Reset 70-capstone in application -> network -> fixture order.\n'
