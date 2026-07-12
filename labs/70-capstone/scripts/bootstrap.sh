#!/usr/bin/env bash
set -eo pipefail

WORK_DIR="$1"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LAB_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$LAB_DIR/../.." && pwd)"
WORK_ROOT="$REPO_ROOT/.work"

case "$WORK_DIR" in
  "$WORK_ROOT"/*) ;;
  *) printf 'Refusing to create a capstone workspace outside %s\n' "$WORK_ROOT" >&2; exit 1 ;;
esac

RUN_ID="${TFPRO_RUN_ID:-$(date +%Y%m%d%H%M%S)-$$}"
ENDPOINT="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"
printf '%s' "$ENDPOINT" | grep -Eq '^https?://(localhost|127\.0\.0\.1|\[?::1\]?)(:|/|$)' || {
  printf 'The capstone bootstrap accepts only a loopback LocalStack endpoint.\n' >&2
  exit 1
}

mkdir -p "$WORK_DIR"
cp -R "$LAB_DIR/starter/." "$WORK_DIR/"
cp "$LAB_DIR/fixtures/rules.csv" "$WORK_DIR/rules.csv"
cp "$LAB_DIR/fixtures/rules-reordered.csv" "$WORK_DIR/rules-reordered.csv"
mkdir -p "$WORK_DIR/.fixture"
cp -R "$LAB_DIR/fixtures/base/." "$WORK_DIR/.fixture/"

for root in "$WORK_DIR/.fixture" "$WORK_DIR/network" "$WORK_DIR/app"; do
  printf '{"run_id":"%s","localstack_endpoint":"%s"}\n' "$RUN_ID" "$ENDPOINT" > "$root/lab.auto.tfvars.json"
done

export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"

cleanup_failed_setup() {
  if [ -f "$WORK_DIR/.fixture/terraform.tfstate" ]; then
    terraform -chdir="$WORK_DIR/.fixture" destroy -auto-approve -input=false >/dev/null 2>&1 || true
  fi
  rm -rf -- "$WORK_DIR"
}
trap cleanup_failed_setup ERR

terraform -chdir="$WORK_DIR/.fixture" init -input=false
terraform -chdir="$WORK_DIR/.fixture" apply -auto-approve -input=false
terraform -chdir="$WORK_DIR/network" init -input=false
terraform -chdir="$WORK_DIR/app" init -input=false

trap - ERR
printf 'Created capstone fixtures and starter workspace at %s\n' "$WORK_DIR"
printf 'The same-named central and decoy subnets are ready for data-source analysis.\n'
