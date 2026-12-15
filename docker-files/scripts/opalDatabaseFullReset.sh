#!/usr/bin/env bash
set -euo pipefail

# Deletes all Opal stack volumes, including database and cache data.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="${BASE_DIR:-$(cd "$SCRIPT_DIR/../../../" && pwd)}"
PROJECT="${PROJECT:-opal-stack}"

usage() {
  cat <<'USAGE'
Usage: opalDatabaseFullReset

Delete the Opal stack and its volumes, start a fresh database, and restore
only services that were running before the reset. All local stack data is lost.
USAGE
}

case "${1:-}" in
  "") ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac
if [[ $# -gt 0 ]]; then
  usage >&2
  exit 2
fi

cd "$BASE_DIR"

COMPOSE_FILES=(
  -f "$BASE_DIR/opal-fines-service/docker-compose.base.yml"
  -f "$BASE_DIR/opal-fines-service/docker-compose.local.yml"
  -f "$BASE_DIR/opal-user-service/docker-compose.base.yml"
  -f "$BASE_DIR/opal-user-service/docker-compose.local.yml"
  -f "$BASE_DIR/opal-logging-service/docker-compose.base.yml"
  -f "$BASE_DIR/opal-logging-service/docker-compose.local.yml"
  -f "$BASE_DIR/opal-legacy-db-stub/docker-compose.base.yml"
  -f "$BASE_DIR/opal-legacy-db-stub/docker-compose.local.yml"
  -f "$BASE_DIR/opal-file-handler-service/docker-compose.base.yml"
  -f "$BASE_DIR/opal-file-handler-service/docker-compose.local.yml"
  -f "$BASE_DIR/opal-maintenance-service/docker-compose.base.yml"
  -f "$BASE_DIR/opal-maintenance-service/docker-compose.local.yml"
  -f "$BASE_DIR/opal-frontend/docker-compose.base.yml"
  -f "$BASE_DIR/opal-frontend/docker-compose.local.yml"
)


compose() {
  docker compose -p "$PROJECT" "${COMPOSE_FILES[@]}" "$@"
}

# Capture state before down removes the containers. Keep this command separate
# so a failed query aborts the reset instead of losing the running service list.
RUNNING_SERVICES="$(compose ps --status running --services)"
SERVICES=()
while IFS= read -r service; do
  if [[ -n "$service" && "$service" != "opal-db" ]]; then
    SERVICES+=("$service")
  fi
done <<< "$RUNNING_SERVICES"

echo "Removing $PROJECT containers and volumes..."
compose down --volumes

echo "Starting a fresh Opal database..."
compose up -d --no-deps opal-db

# Do not start dependencies implicitly: they may have been stopped deliberately.
if [[ ${#SERVICES[@]} -gt 0 ]]; then
  echo "Restoring previously running services..."
  compose up -d --no-deps "${SERVICES[@]}"
fi
