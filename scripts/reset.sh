#!/usr/bin/env bash
set -eo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
lab_id="$1"
[ -n "$lab_id" ] || {
  echo "Usage: scripts/reset.sh <lab-id> [--force]" >&2
  echo "Global state deletion is intentionally unsupported." >&2
  exit 2
}
exec bash "$script_dir/lab.sh" reset "$lab_id" "$2"
