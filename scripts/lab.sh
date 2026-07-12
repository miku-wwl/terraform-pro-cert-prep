#!/usr/bin/env bash
set -eo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
labs_root="$repo_root/labs"
work_root="$repo_root/.work"

if [ -f "$repo_root/.env" ]; then
  set -a
  . "$repo_root/.env"
  set +a
fi

command_name="$1"
lab_id="$2"
force="$3"

usage() {
  echo "Usage: scripts/lab.sh doctor|list"
  echo "       scripts/lab.sh setup|grade|reset <lab-id> [--force]"
}

metadata_value() {
  sed -n "s/^$2:[[:space:]]*//p" "$1/lab.yaml" | head -n 1 | sed 's/^"//;s/"$//'
}

required_services() {
  awk '
    /^services:[[:space:]]*\[\][[:space:]]*$/ { exit }
    /^services:[[:space:]]*$/ { active=1; next }
    active && /^  - / { sub(/^  - /, ""); printf "%s ", $0; next }
    active && /^[^ ]/ { exit }
  ' "$1/lab.yaml"
}

get_lab_dir() {
  echo "$1" | grep -Eq '^[0-9]{2}-[a-z0-9][a-z0-9-]*$' || {
    echo "Invalid lab id: $1" >&2
    exit 2
  }
  path="$labs_root/$1"
  [ -f "$path/lab.yaml" ] || {
    echo "Unknown lab or missing lab.yaml: $1" >&2
    exit 2
  }
  echo "$path"
}

get_endpoint() {
  port="$LOCALSTACK_PORT"
  [ -n "$port" ] || port="4566"
  if [ -n "$LOCALSTACK_ENDPOINT" ]; then
    echo "$LOCALSTACK_ENDPOINT"
  else
    echo "http://localhost:$port"
  fi
}

assert_local_endpoint() {
  [ "$TFPRO_ALLOW_NONLOCAL_ENDPOINT" = "1" ] && return 0
  echo "$1" | grep -Eq '^https?://(localhost|127\.0\.0\.1|\[?::1\]?)(:|/|$)' || {
    echo "Refusing non-loopback endpoint: $1" >&2
    exit 1
  }
}

check_localstack() {
  endpoint="$1"
  shift
  assert_local_endpoint "$endpoint"
  health="$(curl -fsS --max-time 4 "$endpoint/_localstack/health")" || return 1
  for service in "$@"; do
    echo "$health" | grep -Eq "\"$service\"[[:space:]]*:[[:space:]]*\"(available|running)\"" || {
      echo "Missing or disabled LocalStack service: $service" >&2
      return 1
    }
  done
  echo "LocalStack is healthy at $endpoint"
}

set_lab_environment() {
  export TFPRO_WORK_DIR="$1"
  export TFPRO_RUN_ID="$2"
  export LOCALSTACK_ENDPOINT="$(get_endpoint)"
  [ -n "$AWS_ACCESS_KEY_ID" ] || export AWS_ACCESS_KEY_ID="test"
  [ -n "$AWS_SECRET_ACCESS_KEY" ] || export AWS_SECRET_ACCESS_KEY="test"
  [ -n "$AWS_DEFAULT_REGION" ] || export AWS_DEFAULT_REGION="us-east-1"
}

run_lab_script() {
  base="$1"
  name="$2"
  shift 2
  [ -f "$base/$name.sh" ] || return 1
  bash "$base/$name.sh" "$@"
}

safe_remove_work_dir() {
  candidate="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
  case "$candidate" in
    "$work_root"/*) rm -rf -- "$1" ;;
    *) echo "Refusing path outside .work: $1" >&2; exit 1 ;;
  esac
}

case "$command_name" in
  doctor)
    failed=0
    if command -v terraform >/dev/null 2>&1; then
      version="$(terraform version | head -n 1 | sed 's/^Terraform v//')"
      echo "$version" | grep -Eq '^1\.6\.' || {
        echo "FAIL: Terraform $version; exam track requires 1.6.x (pin: 1.6.6)"
        failed=1
      }
    else
      echo "FAIL: terraform is not in PATH"
      failed=1
    fi
    command -v docker >/dev/null 2>&1 || echo "WARN: Docker is unavailable; an external LocalStack endpoint is required."
    command -v curl >/dev/null 2>&1 || { echo "FAIL: curl is not in PATH"; failed=1; }
    if ! command -v awslocal >/dev/null 2>&1 && ! command -v aws >/dev/null 2>&1; then
      echo "FAIL: AWS CLI or awslocal is required by LocalStack fixtures and graders."
      failed=1
    fi
    services="$LOCALSTACK_SERVICES"
    [ -n "$services" ] || services="s3,iam,sts,ec2,dynamodb,sqs"
    service_words="$(echo "$services" | tr ',' ' ')"
    check_localstack "$(get_endpoint)" $service_words || failed=1
    [ "$failed" -eq 0 ] || exit 1
    echo "Doctor checks passed."
    ;;

  list)
    find "$labs_root" -mindepth 2 -maxdepth 2 -name lab.yaml -print | sort |
      while read -r metadata; do
        lab_dir="$(dirname "$metadata")"
        id="$(metadata_value "$lab_dir" id)"
        title="$(metadata_value "$lab_dir" title)"
        timebox="$(metadata_value "$lab_dir" timebox_minutes)"
        runtime="$(metadata_value "$lab_dir" runtime)"
        printf '%-32s %3sm  %-12s %s\n' "$id" "$timebox" "$runtime" "$title"
      done
    ;;

  setup)
    [ -n "$lab_id" ] || { usage; exit 2; }
    lab_dir="$(get_lab_dir "$lab_id")"
    work_dir="$work_root/$lab_id"
    [ ! -e "$work_dir" ] || { echo "Work directory exists; reset first: $work_dir" >&2; exit 1; }

    services="$(required_services "$lab_dir")"
    if [ -n "$services" ]; then
      check_localstack "$(get_endpoint)" $services || {
        echo "Start or configure LocalStack before setup." >&2
        exit 1
      }
    fi

    run_id="$TFPRO_RUN_ID"
    [ -n "$run_id" ] || run_id="$(date +%Y%m%d%H%M%S)-$$"
    set_lab_environment "$work_dir" "$run_id"

    if run_lab_script "$lab_dir/scripts" bootstrap "$work_dir"; then
      printf '%s' "$run_id" > "$work_dir/.tfpro-run-id"
    else
      [ -d "$lab_dir/starter" ] || { echo "Missing starter directory." >&2; exit 1; }
      mkdir -p "$work_dir"
      cp -R "$lab_dir/starter/." "$work_dir/"
      if [ -d "$lab_dir/fixtures" ]; then
        cp -R "$lab_dir/fixtures" "$work_dir/fixtures"
      fi
      printf '%s' "$run_id" > "$work_dir/.tfpro-run-id"
      run_lab_script "$lab_dir/fixtures" bootstrap || true
      if [ "$TFPRO_SKIP_INIT" != "1" ]; then
        terraform -chdir="$work_dir" init -input=false
      fi
    fi
    echo "Starter workspace created: $work_dir"
    echo "Run id: $run_id"
    ;;

  grade)
    [ -n "$lab_id" ] || { usage; exit 2; }
    lab_dir="$(get_lab_dir "$lab_id")"
    work_dir="$work_root/$lab_id"
    [ -d "$work_dir" ] || { echo "Run setup first." >&2; exit 1; }
    run_id="$(cat "$work_dir/.tfpro-run-id" 2>/dev/null)"
    [ -n "$run_id" ] || run_id="manual"
    set_lab_environment "$work_dir" "$run_id"

    run_lab_script "$lab_dir/scripts" validate "$work_dir" && exit 0
    run_lab_script "$lab_dir/tests" grade && exit 0
    terraform -chdir="$work_dir" fmt -check -recursive
    terraform -chdir="$work_dir" init -backend=false -input=false
    terraform -chdir="$work_dir" validate
    if [ -d "$lab_dir/tests" ]; then
      rm -rf -- "$work_dir/.tfpro-tests"
      cp -R "$lab_dir/tests" "$work_dir/.tfpro-tests"
      terraform -chdir="$work_dir" test -test-directory=.tfpro-tests
      rm -rf -- "$work_dir/.tfpro-tests"
    fi
    echo "PASS: generic checks passed for $lab_id"
    ;;

  reset)
    [ -n "$lab_id" ] || { usage; exit 2; }
    lab_dir="$(get_lab_dir "$lab_id")"
    work_dir="$work_root/$lab_id"
    [ -d "$work_dir" ] || { echo "Nothing to reset for $lab_id."; exit 0; }
    if [ "$force" != "--force" ]; then
      read -r -p "Destroy resources and remove only $work_dir? [y/N] " answer
      echo "$answer" | grep -Eiq '^y(es)?$' || { echo "Reset cancelled."; exit 0; }
    fi
    run_id="$(cat "$work_dir/.tfpro-run-id" 2>/dev/null)"
    [ -n "$run_id" ] || run_id="manual"
    set_lab_environment "$work_dir" "$run_id"
    run_lab_script "$lab_dir/scripts" reset "$work_dir" && exit 0
    run_lab_script "$lab_dir/fixtures" pre-reset || true
    [ ! -f "$work_dir/terraform.tfstate" ] || terraform -chdir="$work_dir" destroy -auto-approve -input=false
    run_lab_script "$lab_dir/fixtures" cleanup || true
    safe_remove_work_dir "$work_dir"
    echo "Reset $lab_id; starter and lock files were not touched."
    ;;

  *)
    usage
    exit 2
    ;;
esac
