#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
lab_dir="$(cd "${script_dir}/.." && pwd)"
repo_root="$(cd "${lab_dir}/../.." && pwd)"
work_dir="${1:-${repo_root}/.work/60-debugging}"
baseline_dir="${lab_dir}/fixtures/baseline"
fingerprint_file="${work_dir}/.baseline-resource-fingerprint"
baseline_lock_file="${work_dir}/.baseline.terraform.lock.hcl"

if [[ -f "${fingerprint_file}" ]]; then
  echo "Debugging baseline already exists at ${work_dir}; leaving it unchanged."
  exit 0
fi

if [[ -d "${work_dir}" ]] && [[ -n "$(find "${work_dir}" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
  echo "Refusing to overwrite non-empty work directory: ${work_dir}" >&2
  exit 1
fi

mkdir -p "${work_dir}"
cp -R "${baseline_dir}/." "${work_dir}/"

terraform -chdir="${work_dir}" init -input=false
terraform -chdir="${work_dir}" apply -auto-approve -input=false
terraform -chdir="${work_dir}" output -raw resource_fingerprint > "${fingerprint_file}"

lock_file="${work_dir}/.terraform.lock.hcl"
cp "${lock_file}" "${baseline_lock_file}"

find "${work_dir}" -maxdepth 1 -type f -name '*.tf' -delete
cp -R "${lab_dir}/starter/." "${work_dir}/"

worker_manifest="${work_dir}/generated/worker.json"
[[ -f "${worker_manifest}" ]] || {
  echo 'Baseline worker manifest was not created.' >&2
  exit 1
}
rm -f -- "${worker_manifest}"

temporary_lock="${lock_file}.tmp"
awk '
  BEGIN { replaced = 0 }
  replaced == 0 && /"h1:/ {
    sub(/h1:[^"]+/, "h1:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=")
    replaced = 1
  }
  { print }
  END { if (replaced == 0) exit 42 }
' "${lock_file}" > "${temporary_lock}" || {
  rm -f -- "${temporary_lock}"
  echo 'No h1 provider checksum was available to corrupt.' >&2
  exit 1
}
mv "${temporary_lock}" "${lock_file}"

echo "Broken starter installed over the retained baseline state: ${work_dir}"
echo 'Expected first result: terraform init fails. Diagnose one lifecycle layer at a time.'

