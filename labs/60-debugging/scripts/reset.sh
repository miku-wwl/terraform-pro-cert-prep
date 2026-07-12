#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab_dir="$(cd "${script_dir}/.." && pwd)"
repo_root="$(cd "${lab_dir}/../.." && pwd)"
work_dir="${1:-${repo_root}/.work/60-debugging}"

if [[ ! -d "${work_dir}" ]]; then
  echo 'Nothing to reset for 60-debugging.'
  exit 0
fi

work_dir="$(cd "$(dirname "${work_dir}")" && pwd)/$(basename "${work_dir}")"
case "${work_dir}/" in
  "${repo_root}/.work/"*) ;;
  *)
    echo "Refusing to reset a path outside .work: ${work_dir}" >&2
    exit 1
    ;;
esac

if [[ -f "${work_dir}/terraform.tfstate" ]]; then
  find "${work_dir}" -maxdepth 1 -type f -name '*.tf' -delete
  cp -R "${lab_dir}/solution/." "${work_dir}/"

  baseline_lock="${work_dir}/.baseline.terraform.lock.hcl"
  lock_file="${work_dir}/.terraform.lock.hcl"
  if [[ -f "${baseline_lock}" ]]; then
    cp "${baseline_lock}" "${lock_file}"
    terraform -chdir="${work_dir}" init -input=false -lockfile=readonly
  else
    rm -f -- "${lock_file}"
    terraform -chdir="${work_dir}" init -input=false
  fi
  terraform -chdir="${work_dir}" destroy -auto-approve -input=false
fi

rm -rf -- "${work_dir}"
echo 'Reset 60-debugging and removed only its work directory.'

