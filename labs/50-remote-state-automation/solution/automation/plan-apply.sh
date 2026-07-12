#!/usr/bin/env bash
set -eo pipefail

root_name="$1"
mode="$2"

case "$root_name" in
  producer|consumer) ;;
  *) printf 'usage: %s producer|consumer [--apply]\n' "$0" >&2; exit 2 ;;
esac

if [ "$mode" = "--apply" ] && [ "$TFPRO_APPROVE" != "apply" ]; then
  printf 'refusing apply: set TFPRO_APPROVE=apply to approve this saved plan\n' >&2
  exit 1
fi

script_dir="$(cd "$(dirname "$0")" && pwd)"
workspace="$(cd "$script_dir/.." && pwd)"
root_dir="$workspace/$root_name"
backend_config="$workspace/backend-$root_name.hcl"
artifact_dir="$workspace/artifacts"
plan_path="$artifact_dir/$root_name.tfplan"
json_path="$artifact_dir/$root_name.json"

mkdir -p "$artifact_dir"

terraform -chdir="$root_dir" init -reconfigure \
  -backend-config="$backend_config" -input=false -no-color

set +e
terraform -chdir="$root_dir" plan -detailed-exitcode -input=false -no-color \
  -out="$plan_path"
plan_exit=$?
set -e

if [ "$plan_exit" -ne 0 ] && [ "$plan_exit" -ne 2 ]; then
  printf 'terraform plan failed with exit code %s\n' "$plan_exit" >&2
  exit "$plan_exit"
fi

terraform -chdir="$root_dir" show -json "$plan_path" > "$json_path"

if [ "$mode" = "--apply" ]; then
  terraform -chdir="$root_dir" apply -input=false -no-color "$plan_path"
fi

printf 'Plan exit code: %s\nSaved plan: %s\nJSON plan: %s\n' \
  "$plan_exit" "$plan_path" "$json_path"
