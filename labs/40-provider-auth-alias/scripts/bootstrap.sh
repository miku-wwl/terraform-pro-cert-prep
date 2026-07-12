#!/usr/bin/env bash
set -euo pipefail

work_dir="${1:?usage: bootstrap.sh WORK_DIR}"
script_dir="$(cd "$(dirname "$0")" && pwd)"
lab_dir="$(cd "$script_dir/.." && pwd)"
starter_dir="$lab_dir/starter"
endpoint="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"
endpoint="${endpoint%/}"
run_id="${TFPRO_RUN_ID:-manual}"
safe_run_id="$(printf '%s' "$run_id" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]/-/g; s/^-*//; s/-*$//' | cut -c1-28)"
[ -n "$safe_run_id" ] || safe_run_id="manual"
name_prefix="tfpro-provider-$safe_run_id"

mkdir -p "$work_dir"
cp -R "$starter_dir/." "$work_dir/"

escaped_run_id="$(printf '%s' "$run_id" | sed 's/\\/\\\\/g; s/"/\\"/g')"
cat > "$work_dir/lab.auto.tfvars.json" <<EOF
{
  "name_prefix": "$name_prefix",
  "localstack_endpoint": "$endpoint",
  "recovery_provider_endpoint": "$endpoint",
  "primary_region": "us-east-1",
  "recovery_region": "us-west-2",
  "common_tags": {
    "managed_by": "terraform",
    "lab": "40-provider-auth-alias",
    "run_id": "$escaped_run_id"
  }
}
EOF

export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"

terraform -chdir="$work_dir" init -input=false
echo "Prepared broken provider starter in $work_dir"
echo "First diagnose the module providers mapping; then diagnose the recovery endpoint."
