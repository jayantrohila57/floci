#!/usr/bin/env bash

set -euo pipefail
umask 077

cd "$(dirname "$0")/.."

source scripts/lib/lock.sh
source scripts/lib/backup.sh

acquire_lock
trap release_lock EXIT

compose=(
  docker compose
  --env-file infra/compose/.env
  -f infra/compose/compose.yaml
)

# Require a running instance
"${compose[@]}" ps --status running --services | grep -qx floci

# Restart Floci and release lock
cleanup() {
  local status=$?

  "${compose[@]}" up -d --wait floci || status=1
  release_lock || status=1

  exit "$status"
}

trap cleanup EXIT

# Stop gracefully
"${compose[@]}" stop -t 30 floci

# Create backup using shared function
create_backup