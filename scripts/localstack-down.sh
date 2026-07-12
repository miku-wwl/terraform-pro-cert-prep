#!/usr/bin/env bash
set -eo pipefail

root_dir="$(cd "$(dirname "$0")/.." && pwd)"
if [ -f "$root_dir/.env" ]; then
  set -a
  . "$root_dir/.env"
  set +a
fi

if [ "$LOCALSTACK_MODE" = "external" ]; then
  echo "External mode: user-owned LocalStack was not touched."
  exit 0
fi

container_id="$(docker compose -f "$root_dir/compose.yaml" ps -q localstack)"
if [ -z "$container_id" ]; then
  echo "No repository-managed LocalStack container is running."
  exit 0
fi

managed="$(docker inspect "$container_id" --format '{{ index .Config.Labels "io.tfpro-labs.managed" }}')"
[ "$managed" = "true" ] || { echo "Refusing to stop an unmanaged container" >&2; exit 1; }
docker compose -f "$root_dir/compose.yaml" down
echo "Stopped only the repository-managed LocalStack service."
