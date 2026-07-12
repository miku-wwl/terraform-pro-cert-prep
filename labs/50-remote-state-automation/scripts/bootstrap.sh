#!/usr/bin/env bash
set -eo pipefail

work_dir="$1"
script_dir="$(cd "$(dirname "$0")" && pwd)"
lab_dir="$(cd "$script_dir/.." && pwd)"
endpoint="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"
raw_run_id="${TFPRO_RUN_ID:-manual-$$}"
run_id="$(printf '%s' "$raw_run_id" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g;s/^-*//;s/-*$//' | cut -c1-36)"

[ -n "$run_id" ] || { printf 'TFPRO_RUN_ID must contain a letter or digit\n' >&2; exit 1; }
[ ! -e "$work_dir" ] || { printf 'work directory exists: %s\n' "$work_dir" >&2; exit 1; }

bucket="tfpro-state-$run_id"
lock_table="tfpro-lock-$run_id"
lab_prefix="tfpro-remote-$run_id"
producer_key="runs/$run_id/network.tfstate"
consumer_key="runs/$run_id/application.tfstate"

mkdir -p "$work_dir"
cp -R "$lab_dir/starter/." "$work_dir/"

printf '{"aws_region":"us-east-1","localstack_endpoint":"%s","backend_bucket_name":"%s","lock_table_name":"%s"}\n' \
  "$endpoint" "$bucket" "$lock_table" > "$work_dir/backend-bootstrap/lab.auto.tfvars.json"
printf '{"aws_region":"us-east-1","localstack_endpoint":"%s","lab_prefix":"%s"}\n' \
  "$endpoint" "$lab_prefix" > "$work_dir/producer/lab.auto.tfvars.json"
printf '{"aws_region":"us-east-1","localstack_endpoint":"%s","lab_prefix":"%s","backend_bucket_name":"%s","lock_table_name":"%s","producer_state_key":"%s"}\n' \
  "$endpoint" "$lab_prefix" "$bucket" "$lock_table" "$producer_key" \
  > "$work_dir/consumer/lab.auto.tfvars.json"

write_backend_config() {
  path="$1"
  state_key="$2"
  printf 'bucket                      = "%s"\nkey                         = "%s"\nregion                      = "us-east-1"\ndynamodb_table              = "%s"\nendpoints = {\n  s3       = "%s"\n  dynamodb = "%s"\n}\nuse_path_style              = true\nskip_credentials_validation = true\nskip_metadata_api_check     = true\nskip_region_validation      = true\nskip_requesting_account_id  = true\n' \
    "$bucket" "$state_key" "$lock_table" "$endpoint" "$endpoint" > "$path"
}

write_backend_config "$work_dir/backend-producer.hcl" "$producer_key"
write_backend_config "$work_dir/backend-consumer.hcl" "$consumer_key"

printf '{"run_id":"%s","endpoint":"%s","backend_bucket_name":"%s","lock_table_name":"%s","producer_state_key":"%s","consumer_state_key":"%s"}\n' \
  "$run_id" "$endpoint" "$bucket" "$lock_table" "$producer_key" "$consumer_key" \
  > "$work_dir/lab.runtime.json"

printf 'Prepared starter roots for run %s\nNo infrastructure was created. Begin with backend-bootstrap.\n' "$run_id"
