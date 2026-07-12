#!/usr/bin/env bash
set -euo pipefail

work_dir="${1:?usage: validate.sh WORK_DIR}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
lab_dir="$(cd "$script_dir/.." && pwd)"
endpoint="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"
endpoint="${endpoint%/}"
lockfile="$work_dir/.terraform.lock.hcl"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  elif command -v aws >/dev/null 2>&1; then
    aws --endpoint-url "$endpoint" --region us-east-1 "$@"
  else
    echo "Install AWS CLI or awslocal to run live-resource checks." >&2
    return 127
  fi
}

[ -f "$lockfile" ] || {
  echo "Missing .terraform.lock.hcl." >&2
  exit 1
}
grep -q 'registry.terraform.io/hashicorp/aws' "$lockfile"
grep -Eq 'version[[:space:]]*=[[:space:]]*"5\.100\.0"' "$lockfile"

if find "$work_dir" -path "$work_dir/.terraform" -prune -o -type f -name '*.tf' -print0 |
  xargs -0 grep -Eiq '^[[:space:]]*(access_key|secret_key|token)[[:space:]]*=|AKIA[0-9A-Z]{16}'; then
  echo "Hard-coded provider credentials are not allowed." >&2
  exit 1
fi

terraform -chdir="$work_dir" fmt -check -recursive
terraform -chdir="$work_dir" init -backend=false -input=false -lockfile=readonly
terraform -chdir="$work_dir" validate

addresses="$(terraform -chdir="$work_dir" state list)"
printf '%s\n' "$addresses" | grep -Fxq 'module.storage_pair.aws_s3_bucket.primary'
printf '%s\n' "$addresses" | grep -Fxq 'module.storage_pair.aws_s3_bucket.recovery'

state_json="$(terraform -chdir="$work_dir" state pull)"
printf '%s' "$state_json" | grep -Fq 'provider[\"registry.terraform.io/hashicorp/aws\"].recovery' || {
  echo "Recovery resources are not bound to the aliased provider in state." >&2
  exit 1
}

regions="$(terraform -chdir="$work_dir" output -json provider_regions)"
printf '%s' "$regions" | grep -Eq '"primary"[[:space:]]*:[[:space:]]*"us-east-1"'
printf '%s' "$regions" | grep -Eq '"recovery"[[:space:]]*:[[:space:]]*"us-west-2"'

accounts="$(terraform -chdir="$work_dir" output -json caller_accounts)"
printf '%s' "$accounts" | grep -Eq '"primary"[[:space:]]*:[[:space:]]*"[^"]+"'
printf '%s' "$accounts" | grep -Eq '"recovery"[[:space:]]*:[[:space:]]*"[^"]+"'

bucket_json="$(terraform -chdir="$work_dir" output -json bucket_names)"
primary_bucket="$(printf '%s' "$bucket_json" | tr ',' '\n' | sed -n 's/.*"primary":[[:space:]]*"\([^"]*\)".*/\1/p')"
recovery_bucket="$(printf '%s' "$bucket_json" | tr ',' '\n' | sed -n 's/.*"recovery":[[:space:]]*"\([^"]*\)".*/\1/p')"
[ -n "$primary_bucket" ] && [ -n "$recovery_bucket" ]

aws_local s3api head-bucket --bucket "$primary_bucket" >/dev/null
aws_local s3api head-bucket --bucket "$recovery_bucket" >/dev/null
primary_tags="$(aws_local s3api get-bucket-tagging --bucket "$primary_bucket" --output json)"
recovery_tags="$(aws_local s3api get-bucket-tagging --bucket "$recovery_bucket" --output json)"
printf '%s' "$primary_tags" | grep -Eq '"Key"[[:space:]]*:[[:space:]]*"role"[[:space:]]*,[[:space:]]*"Value"[[:space:]]*:[[:space:]]*"primary"'
printf '%s' "$recovery_tags" | grep -Eq '"Key"[[:space:]]*:[[:space:]]*"role"[[:space:]]*,[[:space:]]*"Value"[[:space:]]*:[[:space:]]*"recovery"'
printf '%s' "$primary_tags" | grep -q '40-provider-auth-alias'
printf '%s' "$recovery_tags" | grep -q '40-provider-auth-alias'

recovery_location="$(aws_local s3api get-bucket-location --bucket "$recovery_bucket" --query LocationConstraint --output text)"
[ "$recovery_location" = "us-west-2" ] || {
  echo "Recovery bucket is in $recovery_location, expected us-west-2." >&2
  exit 1
}

terraform -chdir="$work_dir" plan -detailed-exitcode -input=false -no-color >/dev/null

local_tests="$work_dir/.tfpro-tests"
rm -rf -- "$local_tests"
mkdir -p "$local_tests"
cp -R "$lab_dir/tests/." "$local_tests/"
trap 'rm -rf -- "$local_tests"' EXIT
terraform -chdir="$work_dir" test -test-directory=.tfpro-tests
rm -rf -- "$local_tests"
trap - EXIT

echo "PASS: provider aliases, environment auth, lockfile, state ownership, and live buckets verified"
