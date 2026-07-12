#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab_dir="$(cd "${script_dir}/.." && pwd)"
repo_root="$(cd "${lab_dir}/../.." && pwd)"
work_dir="${1:-${repo_root}/.work/30-module-refactor}"
baseline_file="${work_dir}/.baseline-service-file-ids.json"

[[ -f "${baseline_file}" ]] || { echo "Missing baseline ID file; run bootstrap first." >&2; exit 1; }

terraform -chdir="${work_dir}" fmt -check -recursive
terraform -chdir="${work_dir}" init -lockfile=readonly
terraform -chdir="${work_dir}" validate

state_list="$(terraform -chdir="${work_dir}" state list)"
for address in \
  'module.service_manifests["api"].local_file.this' \
  'module.service_manifests["ui"].local_file.this' \
  'module.service_manifests["worker"].local_file.this'; do
  grep -Fqx "${address}" <<<"${state_list}" || { echo "Missing state address: ${address}" >&2; exit 1; }
done

if grep -Eq '^local_file\.(api|ui|worker)$' <<<"${state_list}"; then
  echo "A legacy root resource address still exists in state." >&2
  exit 1
fi

current_ids="$(mktemp)"
plan_file="${work_dir}/.grade.tfplan"
local_tests="${work_dir}/.tfpro-tests"
trap 'rm -f "${current_ids}" "${plan_file}"; rm -rf -- "${local_tests}"' EXIT
terraform -chdir="${work_dir}" output -json service_file_ids > "${current_ids}"
cmp -s "${baseline_file}" "${current_ids}" || { echo "One or more resource IDs changed." >&2; exit 1; }

set +e
terraform -chdir="${work_dir}" plan -detailed-exitcode -out="${plan_file}"
plan_exit=$?
set -e
[[ ${plan_exit} -eq 0 ]] || { echo "Final plan is not empty (exit ${plan_exit})." >&2; exit 1; }

rm -rf -- "${local_tests}"
cp -R "${lab_dir}/tests" "${local_tests}"
terraform -chdir="${work_dir}" test -test-directory=.tfpro-tests
echo "PASS: module addresses, IDs, v2 contract, and zero-change plan are valid."
