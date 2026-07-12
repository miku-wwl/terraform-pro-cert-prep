#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab_dir="$(cd "${script_dir}/.." && pwd)"
repo_root="$(cd "${lab_dir}/../.." && pwd)"
work_dir="${1:-${repo_root}/.work/60-debugging}"
fingerprint_file="${work_dir}/.baseline-resource-fingerprint"
plan_file="${work_dir}/.grade.tfplan"
local_tests="${work_dir}/.tfpro-tests"

[[ -f "${fingerprint_file}" ]] || {
  echo 'Missing baseline fingerprint; run setup instead of starting from a fresh state.' >&2
  exit 1
}

cleanup() {
  rm -f -- "${plan_file}"
  rm -rf -- "${local_tests}"
}
trap cleanup EXIT

terraform -chdir="${work_dir}" fmt -check -recursive
terraform -chdir="${work_dir}" init -input=false -lockfile=readonly
terraform -chdir="${work_dir}" validate

state_list="$(terraform -chdir="${work_dir}" state list)"
for address in \
  'local_file.manifest["api"]' \
  'local_file.manifest["worker"]' \
  'terraform_data.catalog'; do
  grep -Fqx "${address}" <<< "${state_list}" || {
    echo "Missing final state address: ${address}" >&2
    exit 1
  }
done
if grep -Eq '^local_file\.service' <<< "${state_list}"; then
  echo 'A historical local_file.service address remains in state.' >&2
  exit 1
fi

baseline_fingerprint="$(tr -d '\r\n' < "${fingerprint_file}")"
current_fingerprint="$(terraform -chdir="${work_dir}" output -raw resource_fingerprint)"
[[ "${current_fingerprint}" == "${baseline_fingerprint}" ]] || {
  echo 'One or more manifest resource IDs differ from the pre-failure baseline.' >&2
  exit 1
}

expected_api='{"name":"api","primary_owner":"platform","replicas":2}'
expected_worker='{"name":"worker","primary_owner":"operations","replicas":1}'
[[ -f "${work_dir}/generated/api.json" ]] || {
  echo 'Drift remains: generated/api.json does not exist.' >&2
  exit 1
}
[[ -f "${work_dir}/generated/worker.json" ]] || {
  echo 'Drift remains: generated/worker.json does not exist.' >&2
  exit 1
}
[[ "$(< "${work_dir}/generated/api.json")" == "${expected_api}" ]] || {
  echo 'Unexpected payload in generated/api.json.' >&2
  exit 1
}
[[ "$(< "${work_dir}/generated/worker.json")" == "${expected_worker}" ]] || {
  echo 'Unexpected payload in generated/worker.json.' >&2
  exit 1
}

set +e
terraform -chdir="${work_dir}" plan -input=false -detailed-exitcode -out="${plan_file}"
plan_exit=$?
set -e
[[ ${plan_exit} -eq 0 ]] || {
  echo "Final plan is not empty (detailed exit code ${plan_exit})." >&2
  exit 1
}

rm -rf -- "${local_tests}"
cp -R "${lab_dir}/tests" "${local_tests}"
terraform -chdir="${work_dir}" test -test-directory=.tfpro-tests

echo 'PASS: provider recovery, state migration, preserved IDs, drift repair, contract tests, and zero-change plan are valid.'

