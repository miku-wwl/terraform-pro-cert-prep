#!/usr/bin/env bash
set -euo pipefail

work_dir="${1:?usage: reset.sh WORK_DIR}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/../../.." && pwd)"
work_root="$repo_root/.work"
endpoint="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"
endpoint="${endpoint%/}"

case "$(cd "$(dirname "$work_dir")" && pwd)/$(basename "$work_dir")" in
  "$work_root"/*) ;;
  *) echo "Refusing to reset a path outside $work_root" >&2; exit 1 ;;
esac

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$endpoint" --region us-east-1 "$@"
  fi
}

name_prefix=""
if [ -f "$work_dir/lab.auto.tfvars.json" ]; then
  name_prefix="$(tr ',' '\n' < "$work_dir/lab.auto.tfvars.json" |
    sed -n 's/.*"name_prefix"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
fi

destroyed=0
if [ -f "$work_dir/terraform.tfstate" ]; then
  if TF_VAR_troubleshooting_endpoint="$endpoint" terraform -chdir="$work_dir" destroy -auto-approve -input=false; then
    destroyed=1
  else
    echo "Terraform destroy failed; using the lab-scoped S3 cleanup fallback." >&2
  fi
fi

if [ "$destroyed" -eq 0 ] && [ -n "$name_prefix" ]; then
  aws_local s3api delete-bucket --bucket "$name_prefix-primary" >/dev/null 2>&1 || true
  aws_local s3api delete-bucket --bucket "$name_prefix-recovery" >/dev/null 2>&1 || true
fi

rm -rf -- "$work_dir"
echo "Reset 40-provider-auth-alias without touching any other lab workspace."
