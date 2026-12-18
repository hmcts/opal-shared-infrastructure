#!/usr/bin/env bash
# Shared by the individual service rebuild scripts after stopping the service.
reset_service_database() {
  local database="$1"
  local compose_file="$BASE_DIR/opal-shared-infrastructure/docker-compose.yml"
  local attempt

  docker compose -p "$PROJECT" -f "$compose_file" up -d --no-deps opal-db
  # First-time initialization uses a temporary socket-only server. Wait for
  # TCP so init scripts have finished and the final server is running.
  for ((attempt = 0; attempt < 30; attempt++)); do
    if docker compose -p "$PROJECT" -f "$compose_file" exec -T opal-db \
      sh -c 'pg_isready -h 127.0.0.1 -U "$POSTGRES_USER" -d postgres' >/dev/null 2>&1; then
      break
    fi
    sleep 1
  done
  if (( attempt == 30 )); then
    echo "Postgres did not become ready; database reset aborted." >&2
    return 1
  fi

  echo "Deleting and recreating $database..."
  docker compose -p "$PROJECT" -f "$compose_file" exec -T opal-db \
    sh -eu -c '
      dropdb -U "$POSTGRES_USER" --maintenance-db=postgres --if-exists --force "$1"
      createdb -U "$POSTGRES_USER" --maintenance-db=postgres --owner="$POSTGRES_USER" "$1"
    ' sh "$database"
}

# Leave the default unchanged on blank input or EOF (for non-interactive runs).
prompt_database_reset() {
  local answer=""
  if [[ "$RESET_DATABASE" == "true" ]]; then
    return 0
  fi
  read -r -p "Reset $1? All data in these databases will be lost. [y/N] " answer || true
  case "$answer" in
    [yY]|[yY][eE][sS]) RESET_DATABASE=true ;;
  esac
}
