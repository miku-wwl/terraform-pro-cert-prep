#!/usr/bin/env bash
set -eo pipefail

root_dir="$(cd "$(dirname "$0")/.." && pwd)"
if [ -f "$root_dir/.env" ]; then
  set -a
  . "$root_dir/.env"
  set +a
fi

mode="$LOCALSTACK_MODE"
[ -n "$mode" ] || mode="auto"
port="$LOCALSTACK_PORT"
[ -n "$port" ] || port="4566"
endpoint="$LOCALSTACK_ENDPOINT"
[ -n "$endpoint" ] || endpoint="http://localhost:$port"
timeout="$LOCALSTACK_START_TIMEOUT"
[ -n "$timeout" ] || timeout="60"
[ "$mode" = "auto" ] || [ "$mode" = "managed" ] || [ "$mode" = "external" ] || {
  echo "LOCALSTACK_MODE must be auto, managed, or external" >&2
  exit 2
}

if curl -fsS --max-time 3 "$endpoint/_localstack/health" >/dev/null 2>&1; then
  if [ "$mode" = "managed" ]; then
    command -v docker >/dev/null 2>&1 || {
      echo "Managed mode cannot verify endpoint ownership without Docker." >&2
      exit 1
    }
    container_id="$(docker compose -f "$root_dir/compose.yaml" ps -q localstack)"
    [ -n "$container_id" ] || {
      echo "Managed mode refuses a healthy externally-owned endpoint: $endpoint" >&2
      exit 1
    }
    managed="$(docker inspect "$container_id" --format '{{ index .Config.Labels "io.tfpro-labs.managed" }}')"
    [ "$managed" = "true" ] || {
      echo "Managed mode refuses a container without the repository ownership label." >&2
      exit 1
    }
  fi
  echo "Reusing healthy LocalStack at $endpoint"
  exit 0
fi

[ "$mode" != "external" ] || {
  echo "External LocalStack is not healthy at $endpoint" >&2
  exit 1
}
command -v docker >/dev/null 2>&1 || { echo "docker is required" >&2; exit 1; }

docker compose -f "$root_dir/compose.yaml" up -d localstack
deadline=$((SECONDS + timeout))
until curl -fsS --max-time 3 "$endpoint/_localstack/health" >/dev/null 2>&1; do
  [ "$SECONDS" -lt "$deadline" ] || { echo "LocalStack start timed out" >&2; exit 1; }
  sleep 2
done
echo "Started repository-managed LocalStack at $endpoint"
