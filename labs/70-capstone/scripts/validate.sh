#!/usr/bin/env bash
set -eo pipefail

WORK_DIR="$1"
NETWORK="$WORK_DIR/network"
APP="$WORK_DIR/app"
FIXTURE="$WORK_DIR/.fixture"
RUN_ID="$(cat "$WORK_DIR/.tfpro-run-id")"
ENDPOINT="${LOCALSTACK_ENDPOINT:-http://localhost:4566}"

aws_local() {
  if command -v awslocal >/dev/null 2>&1; then
    awslocal "$@"
  else
    aws --endpoint-url "$ENDPOINT" --region us-east-1 "$@"
  fi
}

for root in "$NETWORK" "$APP"; do
  terraform -chdir="$root" fmt -check -recursive
  terraform -chdir="$root" init -input=false >/dev/null
  terraform -chdir="$root" validate >/dev/null
done

NETWORK_STATE="$(terraform -chdir="$NETWORK" state list)"
APP_STATE="$(terraform -chdir="$APP" state list)"

for address in \
  'aws_security_group.application' \
  'aws_vpc_security_group_ingress_rule.this["https"]' \
  'aws_vpc_security_group_ingress_rule.this["metrics"]'; do
  printf '%s\n' "$NETWORK_STATE" | grep -Fx "$address" >/dev/null || {
    printf 'Missing required network address %s\n' "$address" >&2
    exit 1
  }
done
if printf '%s\n' "$NETWORK_STATE" | grep -Eq 'legacy-admin|\["00[0-9]"\]'; then
  printf 'Network state contains a disabled rule or positional rule address.\n' >&2
  exit 1
fi
if printf '%s\n' "$NETWORK_STATE" | grep -Eq '^module\.application\.'; then
  printf 'Application resources must not be owned by network state.\n' >&2
  exit 1
fi
if printf '%s\n' "$APP_STATE" | grep -Eq '^aws_(security_group|vpc_security_group_ingress_rule)'; then
  printf 'Network resources must not be owned by application state.\n' >&2
  exit 1
fi
for kind in aws_iam_role aws_iam_instance_profile aws_s3_bucket aws_s3_object; do
  printf '%s\n' "$APP_STATE" | grep -Eq "^module\\.application\\.${kind}\\." || {
    printf 'Application module is missing a managed %s resource.\n' "$kind" >&2
    exit 1
  }
done
if printf '%s\n' "$APP_STATE" | grep -F 'terraform_data.placeholder' >/dev/null; then
  printf 'The starter placeholder must be removed.\n' >&2
  exit 1
fi

FIXTURE_VPC="$(terraform -chdir="$FIXTURE" output -raw central_vpc_id)"
FIXTURE_SUBNET="$(terraform -chdir="$FIXTURE" output -raw central_subnet_id)"
DECOY_SUBNET="$(terraform -chdir="$FIXTURE" output -raw decoy_subnet_id)"
CANDIDATE_VPC="$(terraform -chdir="$NETWORK" output -raw vpc_id)"
CANDIDATE_SUBNET="$(terraform -chdir="$NETWORK" output -raw subnet_id)"
[ "$CANDIDATE_VPC" = "$FIXTURE_VPC" ] || { printf 'The central fixture VPC was not selected.\n' >&2; exit 1; }
[ "$CANDIDATE_SUBNET" = "$FIXTURE_SUBNET" ] && [ "$CANDIDATE_SUBNET" != "$DECOY_SUBNET" ] || {
  printf 'The central fixture subnet was not selected.\n' >&2
  exit 1
}

BUCKET="tfpro-capstone-$RUN_ID"
aws_local s3api head-object --bucket "$BUCKET" --key deployment/network.json >/dev/null
managed_by_tag="$(aws_local s3api get-bucket-tagging --bucket "$BUCKET" \
  --query "TagSet[?Key=='managed_by'].Value | [0]" --output text)"
[ "$managed_by_tag" = "terraform" ] || {
    printf 'The remote application bucket is missing its Terraform ownership tag.\n' >&2
    exit 1
  }

zero_plan() {
  root="$1"
  shift
  set +e
  terraform -chdir="$root" plan -detailed-exitcode -input=false -no-color "$@" >/dev/null
  code=$?
  set -e
  [ "$code" -eq 0 ] || {
    printf 'Expected a zero-change plan in %s; detailed exit code was %s.\n' "$root" "$code" >&2
    exit 1
  }
}

zero_plan "$NETWORK"
zero_plan "$NETWORK" -var=rules_file=../rules-reordered.csv
zero_plan "$APP"

printf 'PASS: exact fixture selection, state ownership, remote resources, stable CSV addresses, and zero-change plans verified\n'
