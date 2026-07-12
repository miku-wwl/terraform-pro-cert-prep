#!/usr/bin/env bash
set -eo pipefail

root_dir="$(cd "$(dirname "$0")/.." && pwd)"
labs_dir="$root_dir/labs"
temp_root="$(mktemp -d "${TMPDIR:-/tmp}/tfpro-check.XXXXXX")"
original_tf_data_dir="${TF_DATA_DIR:-}"

cleanup() {
  if [ -n "$original_tf_data_dir" ]; then
    export TF_DATA_DIR="$original_tf_data_dir"
  else
    unset TF_DATA_DIR
  fi
  rm -rf -- "$temp_root"
}
trap cleanup EXIT

cd "$root_dir"
terraform fmt -check -recursive

required_keys='id title objectives difficulty timebox_minutes runtime localstack_support terraform_version services destructive invariants'
export TF_DATA_DIR="$temp_root/data"

find "$labs_dir" -mindepth 2 -maxdepth 2 -type f -name lab.yaml -print | sort |
  while read -r metadata; do
    lab_dir="$(dirname "$metadata")"
    lab_name="$(basename "$lab_dir")"

    for key in $required_keys; do
      grep -Eq "^${key}:[[:space:]]*" "$metadata" || {
        printf '%s is missing required key %s\n' "$metadata" "$key" >&2
        exit 1
      }
    done

    id="$(sed -n 's/^id:[[:space:]]*//p' "$metadata" | head -n 1 | tr -d '"')"
    [ "$id" = "$lab_name" ] || {
      printf '%s id %s does not match directory %s\n' "$metadata" "$id" "$lab_name" >&2
      exit 1
    }
    grep -Eq '^terraform_version:[[:space:]]*1\.6\.6[[:space:]]*$' "$metadata" || {
      printf '%s must pin terraform_version: 1.6.6\n' "$metadata" >&2
      exit 1
    }
    grep -Eq '^timebox_minutes:[[:space:]]*(15|30|45|60|90)[[:space:]]*$' "$metadata" || {
      printf '%s has an unsupported timebox_minutes value\n' "$metadata" >&2
      exit 1
    }
    grep -Eq '^runtime:[[:space:]]*(local|localstack|localstack-optional-aws)[[:space:]]*$' "$metadata" || {
      printf '%s has an unsupported runtime\n' "$metadata" >&2
      exit 1
    }
    grep -Eq '^localstack_support:[[:space:]]*(required|optional|unsupported)[[:space:]]*$' "$metadata" || {
      printf '%s has an unsupported localstack_support value\n' "$metadata" >&2
      exit 1
    }
    grep -Eq '^destructive:[[:space:]]*(true|false)[[:space:]]*$' "$metadata" || {
      printf '%s destructive must be true or false\n' "$metadata" >&2
      exit 1
    }
    [ -d "$lab_dir/starter" ] && [ -d "$lab_dir/solution" ] || {
      printf '%s must contain starter/ and solution/\n' "$lab_dir" >&2
      exit 1
    }

    expected_failure=0
    grep -Eq '^starter_expected_failure:[[:space:]]*true[[:space:]]*$' "$metadata" && expected_failure=1

    find "$lab_dir" -type f -name versions.tf -print | sort |
      while read -r versions_file; do
        terraform_root="$(dirname "$versions_file")"
        if printf '%s' "$terraform_root" | grep -Eq '/(modules|\.terraform)/'; then
          continue
        fi
        if [ "$expected_failure" -eq 1 ] &&
          [ "${terraform_root#"$lab_dir/starter"}" != "$terraform_root" ]; then
          continue
        fi

        printf '>>> %s\n' "$terraform_root"
        terraform -chdir="$terraform_root" init -backend=false -input=false >/dev/null
        terraform -chdir="$terraform_root" validate >/dev/null
      done
  done

printf 'Static metadata, formatting, and Terraform checks passed.\n'
