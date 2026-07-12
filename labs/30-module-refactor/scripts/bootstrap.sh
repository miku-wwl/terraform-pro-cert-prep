#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab_dir="$(cd "${script_dir}/.." && pwd)"
repo_root="$(cd "${lab_dir}/../.." && pwd)"
work_dir="${1:-${repo_root}/.work/30-module-refactor}"

if [[ -f "${work_dir}/.baseline-service-file-ids.json" ]]; then
  echo "Baseline already exists at ${work_dir}; leaving the candidate unchanged."
  exit 0
fi

if [[ -d "${work_dir}" ]] && [[ -n "$(find "${work_dir}" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
  echo "Refusing to overwrite non-empty work directory: ${work_dir}" >&2
  exit 1
fi

mkdir -p "${work_dir}"
cp -R "${lab_dir}/starter/." "${work_dir}/"

terraform -chdir="${work_dir}" init
terraform -chdir="${work_dir}" apply -auto-approve
terraform -chdir="${work_dir}" output -json service_file_ids > "${work_dir}/.baseline-service-file-ids.json"

echo "Monolith baseline applied in ${work_dir}."
echo "Keep this state and refactor the configuration in place."

