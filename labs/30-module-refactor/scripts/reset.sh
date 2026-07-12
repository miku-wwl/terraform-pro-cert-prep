#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab_dir="$(cd "${script_dir}/.." && pwd)"
repo_root="$(cd "${lab_dir}/../.." && pwd)"
work_dir="${1:-${repo_root}/.work/30-module-refactor}"

if [[ ! -d "${work_dir}" ]]; then
  echo "Nothing to reset at ${work_dir}."
  exit 0
fi

if [[ -f "${work_dir}/terraform.tfstate" ]]; then
  terraform -chdir="${work_dir}" destroy -auto-approve
fi

rm -rf -- "${work_dir}"
echo "Reset ${work_dir}."

