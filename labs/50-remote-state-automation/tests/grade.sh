#!/usr/bin/env bash
set -eo pipefail

work_dir="${TFPRO_WORK_DIR:-.work/50-remote-state-automation}"
work_dir="$(cd "$work_dir" && pwd)"
runtime_file="$work_dir/lab.runtime.json"

json_value() {
  sed -n "s/.*\"$2\":\"\([^\"]*\)\".*/\1/p" "$1"
}

endpoint="${LOCALSTACK_ENDPOINT:-$(json_value "$runtime_file" endpoint)}"
bucket="$(json_value "$runtime_file" backend_bucket_name)"
lock_table="$(json_value "$runtime_file" lock_table_name)"
producer_key="$(json_value "$runtime_file" producer_state_key)"
consumer_key="$(json_value "$runtime_file" consumer_state_key)"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$endpoint" --region us-east-1 "$@"
  fi
}

assert_exact_state() {
  root="$1"
  expected="$2"
  actual="$(terraform -chdir="$root" state list | grep -Ev '^data\.' | sort)"
  [ "$actual" = "$expected" ] || {
    printf 'unexpected state ownership in %s\nexpected:\n%s\nactual:\n%s\n' \
      "$root" "$expected" "$actual" >&2
    exit 1
  }
}

for backend_file in "$work_dir/backend-producer.hcl" "$work_dir/backend-consumer.hcl"; do
  if grep -Eiq '(access_key|secret_key|AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY)' "$backend_file"; then
    printf 'backend configuration contains credentials: %s\n' "$backend_file" >&2
    exit 1
  fi
done

bootstrap="$work_dir/backend-bootstrap"
producer="$work_dir/producer"
consumer="$work_dir/consumer"

terraform -chdir="$bootstrap" init -input=false -no-color >/dev/null
terraform -chdir="$bootstrap" validate -no-color >/dev/null
[ -f "$bootstrap/terraform.tfstate" ] || {
  printf 'backend-bootstrap must retain local terraform.tfstate\n' >&2
  exit 1
}
assert_exact_state "$bootstrap" "$(printf '%s\n' aws_dynamodb_table.locks aws_s3_bucket.state aws_s3_bucket_versioning.state | sort)"

key_name="$(aws_local dynamodb describe-table --table-name "$lock_table" --query 'Table.KeySchema[0].AttributeName' --output text)"
[ "$key_name" = "LockID" ] || { printf 'lock table partition key must be LockID\n' >&2; exit 1; }
versioning="$(aws_local s3api get-bucket-versioning --bucket "$bucket" --query Status --output text)"
[ "$versioning" = "Enabled" ] || { printf 'backend bucket versioning must be enabled\n' >&2; exit 1; }

terraform -chdir="$producer" init -reconfigure \
  -backend-config="$work_dir/backend-producer.hcl" -input=false -no-color >/dev/null
terraform -chdir="$producer" validate -no-color >/dev/null
assert_exact_state "$producer" "$(printf '%s\n' aws_security_group.base aws_subnet.application aws_vpc.network | sort)"
terraform -chdir="$producer" plan -detailed-exitcode -input=false -no-color >/dev/null

terraform -chdir="$consumer" init -reconfigure \
  -backend-config="$work_dir/backend-consumer.hcl" -input=false -no-color >/dev/null
terraform -chdir="$consumer" validate -no-color >/dev/null
assert_exact_state "$consumer" "$(printf '%s\n' aws_security_group.application aws_security_group_rule.from_base | sort)"
terraform -chdir="$consumer" plan -detailed-exitcode -input=false -no-color >/dev/null

aws_local s3api head-object --bucket "$bucket" --key "$producer_key" >/dev/null
aws_local s3api head-object --bucket "$bucket" --key "$consumer_key" >/dev/null
[ "$producer_key" != "$consumer_key" ] || { printf 'state keys must be distinct\n' >&2; exit 1; }

network_contract="$(terraform -chdir="$producer" output -json network_contract)"
application_contract="$(terraform -chdir="$consumer" output -json application_contract)"
network_subnet="$(printf '%s' "$network_contract" | sed -n 's/.*"application_subnet_id":"\([^"]*\)".*/\1/p')"
consumer_subnet="$(printf '%s' "$application_contract" | sed -n 's/.*"subnet_id":"\([^"]*\)".*/\1/p')"
[ -n "$network_subnet" ] && [ "$consumer_subnet" = "$network_subnet" ] || {
  printf 'consumer did not use the producer subnet contract\n' >&2
  exit 1
}

bash "$work_dir/automation/plan-apply.sh" consumer >/dev/null
[ -f "$work_dir/artifacts/consumer.tfplan" ] || { printf 'saved plan is missing\n' >&2; exit 1; }
grep -q '"format_version"' "$work_dir/artifacts/consumer.json" || {
  printf 'JSON plan is missing or invalid\n' >&2
  exit 1
}

lock_id="$bucket/$producer_key"
lock_item="$work_dir/.tfpro-lock-item.json"
lock_key="$work_dir/.tfpro-lock-key.json"
lock_info='{\"ID\":\"00000000-0000-0000-0000-000000000050\",\"Operation\":\"OperationTypePlan\",\"Who\":\"tfpro-grader\",\"Version\":\"1.6.6\",\"Created\":\"2026-01-01T00:00:00Z\",\"Path\":\"'"$lock_id"'\"}'
printf '{"LockID":{"S":"%s"},"Info":{"S":"%s"}}\n' "$lock_id" "$lock_info" > "$lock_item"
printf '{"LockID":{"S":"%s"}}\n' "$lock_id" > "$lock_key"

lock_inserted=0
cleanup_lock() {
  if [ "$lock_inserted" -eq 1 ]; then
    aws_local dynamodb delete-item --table-name "$lock_table" --key "file://$lock_key" >/dev/null || true
  fi
  rm -f -- "$lock_item" "$lock_key"
}
trap cleanup_lock EXIT INT TERM

aws_local dynamodb put-item --table-name "$lock_table" --item "file://$lock_item" \
  --condition-expression 'attribute_not_exists(LockID)' >/dev/null
lock_inserted=1

set +e
terraform -chdir="$producer" plan -lock-timeout=0s -input=false -no-color >/dev/null 2>&1
lock_plan_exit=$?
set -e
[ "$lock_plan_exit" -ne 0 ] || {
  printf 'producer plan unexpectedly acquired a contended state lock\n' >&2
  exit 1
}

cleanup_lock
lock_inserted=0
trap - EXIT INT TERM
terraform -chdir="$producer" plan -detailed-exitcode -input=false -no-color >/dev/null

printf 'PASS: remote migration, ownership, DynamoDB locking, saved-plan automation, and zero-change plans verified\n'
