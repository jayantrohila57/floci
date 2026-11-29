#!/usr/bin/env bash

set -euo pipefail
umask 077

cd "$(dirname "$0")/.."

compose=(
  docker compose
  --env-file infra/compose/.env
  -f infra/compose/compose.yaml
)

# Require a running instance
"${compose[@]}" ps --status running --services | grep -qx floci

# Restart Floci even if backup fails
trap '"${compose[@]}" up -d --wait floci' EXIT

# Stop gracefully
"${compose[@]}" stop -t 30 floci

# Create backup
backup=$(mktemp -d "infra/backups/$(date -u +%Y%m%dT%H%M%SZ)-XXXXXX")

tar -czf "$backup/data.tar.gz" -C infra data

# Generate portable checksum (Linux and macOS)
(
  cd "$backup"
  if command -v sha256sum >/dev/null; then
    sha256sum data.tar.gz > checksum.sha256
  else
    shasum -a 256 data.tar.gz > checksum.sha256
  fi
)

echo "Backup created: $backup"