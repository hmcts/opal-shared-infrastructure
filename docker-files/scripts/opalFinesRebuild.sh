#!/usr/bin/env bash
set -euo pipefail

if [ -z "${BASE_DIR:-}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  BASE_DIR="$(cd "${SCRIPT_DIR}/../../../" && pwd)"
fi

acr_login() {
  local registry_name="hmctsprod"
  local subscription_name="DCD-CNP-Prod"
  local login_output

  if login_output="$(az acr login --name "$registry_name" --subscription "$subscription_name" 2>&1)"; then
    return 0
  fi

  echo "$login_output" >&2
  echo >&2
  echo "ACR login failed for $registry_name in $subscription_name." >&2
  echo "Ensure ZScaler Internet Security is Off" >&2
  exit 1
}

acr_login

PROJECT="opal-stack"
REMOVE_IMAGE=true
RUN_GRADLE=true
RESET_DATABASE=false
BRANCH=""

usage() {
  cat <<'USAGE'
Usage: opalFinesRebuild [--branch <name>] [--keep-image] [--skip-gradle] [--project <name>] [-r]

Stops and removes only the opal-fines-service container, optionally removes the image,
rebuilds the service, and starts it again.

--branch, -b      Switch opal-fines-service to this git branch before building
-r, --reset-db    Delete and recreate this service database (all its data is lost)
--keep-image      Do not remove the local opal-fines-service image
--skip-gradle     Skip ./gradlew clean assemble
--project, -p     Docker Compose project name (default: opal-stack)
Without -r, prompts to reset the database (default: No).
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --branch|-b)
      BRANCH="${2:-}"
      if [[ -z "$BRANCH" ]]; then
        echo "Missing branch name" >&2
        usage >&2
        exit 2
      fi
      shift 2
      ;;
    -r|--reset-db)
      RESET_DATABASE=true
      shift
      ;;
    --keep-image)
      REMOVE_IMAGE=false
      shift
      ;;
    --skip-gradle)
      RUN_GRADLE=false
      shift
      ;;
    --project|-p)
      PROJECT="${2:-}"
      if [[ -z "$PROJECT" ]]; then
        echo "Missing project name" >&2
        usage >&2
        exit 2
      fi
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ ! -d "$BASE_DIR/opal-fines-service" ]]; then
  echo "opal-fines-service directory not found: $BASE_DIR/opal-fines-service" >&2
  exit 1
fi

source "$BASE_DIR/opal-shared-infrastructure/docker-files/scripts/reset-service-database.sh"
prompt_database_reset "opal-fines-db"

COMPOSE_FILES=(
  -f "$BASE_DIR/opal-fines-service/docker-compose.base.yml"
  -f "$BASE_DIR/opal-fines-service/docker-compose.local.yml"
)

docker compose -p "$PROJECT" \
  "${COMPOSE_FILES[@]}" \
  stop opal-fines-service || {
  if [[ "$RESET_DATABASE" == "true" ]]; then exit 1; fi
}

docker compose -p "$PROJECT" \
  "${COMPOSE_FILES[@]}" \
  rm -f opal-fines-service || true

if [[ "$RESET_DATABASE" == "true" ]]; then
  reset_service_database "opal-fines-db"
fi

if [[ "$REMOVE_IMAGE" == "true" ]]; then
  docker image rm opal-fines-service:local || true
fi

if [[ -n "$BRANCH" ]]; then
  (cd "$BASE_DIR/opal-fines-service" && git switch "$BRANCH")
fi

if [[ "$RUN_GRADLE" == "true" ]]; then
  (cd "$BASE_DIR/opal-fines-service" && ./gradlew clean assemble)
fi

docker compose -p "$PROJECT" \
  "${COMPOSE_FILES[@]}" \
  up --build -d opal-fines-service
