#!/usr/bin/env bash
set -eo pipefail

work_dir="$1"
script_dir="$(cd "$(dirname "$0")" && pwd)"
lab_dir="$(cd "$script_dir/.." && pwd)"
repo_root="$(cd "$lab_dir/../.." && pwd)"
work_full="$(cd "$(dirname "$work_dir")" && pwd)/$(basename "$work_dir")"

case "$work_full" in
  "$repo_root/.work"/*) ;;
  *) printf 'refusing reset outside repository .work: %s\n' "$work_dir" >&2; exit 1 ;;
esac

runtime_file="$work_dir/lab.runtime.json"
[ -f "$runtime_file" ] || { printf 'missing lab.runtime.json; refusing unscoped cleanup\n' >&2; exit 1; }

json_value() {
  sed -n "s/.*\"$2\":\"\([^\"]*\)\".*/\1/p" "$1"
}

endpoint="${LOCALSTACK_ENDPOINT:-$(json_value "$runtime_file" endpoint)}"
bucket="$(json_value "$runtime_file" backend_bucket_name)"
producer_key="$(json_value "$runtime_file" producer_state_key)"
consumer_key="$(json_value "$runtime_file" consumer_state_key)"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$endpoint" --region us-east-1 "$@"
  fi
}

state_object_exists() {
  aws_local s3api head-object --bucket "$bucket" --key "$1" >/dev/null 2>&1
}

install_solution_root() {
  name="$1"
  rm -f -- "$work_dir/$name"/*.tf
  cp "$lab_dir/solution/$name"/*.tf "$work_dir/$name/"
}

install_solution_root backend-bootstrap
install_solution_root producer
install_solution_root consumer

if state_object_exists "$consumer_key"; then
  terraform -chdir="$work_dir/consumer" init -reconfigure \
    -backend-config="$work_dir/backend-consumer.hcl" -input=false -no-color
  terraform -chdir="$work_dir/consumer" destroy -auto-approve -input=false -no-color
fi

if state_object_exists "$producer_key"; then
  terraform -chdir="$work_dir/producer" init -reconfigure \
    -backend-config="$work_dir/backend-producer.hcl" -input=false -no-color
  terraform -chdir="$work_dir/producer" destroy -auto-approve -input=false -no-color
elif [ -s "$work_dir/producer/terraform.tfstate" ]; then
  rm -f -- "$work_dir/producer/backend.tf"
  terraform -chdir="$work_dir/producer" init -reconfigure -input=false -no-color
  terraform -chdir="$work_dir/producer" destroy -auto-approve -input=false -no-color
fi

if [ -f "$work_dir/backend-bootstrap/terraform.tfstate" ]; then
  terraform -chdir="$work_dir/backend-bootstrap" init -input=false -no-color
  terraform -chdir="$work_dir/backend-bootstrap" destroy -auto-approve -input=false -no-color
fi

rm -rf -- "$work_dir"
printf 'Reset 50-remote-state-automation in order: consumer -> producer -> backend bootstrap\n'
