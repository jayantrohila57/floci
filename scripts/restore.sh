
#!/usr/bin/env bash

set -euo pipefail
umask 077

cd "$(dirname "$0")/.."

source scripts/lib/lock.sh
source scripts/lib/backup.sh
source scripts/lib/compose.sh

backup="${1:?Provide a backup directory}"

staging=""
rollback=""
recovery_required=false

acquire_lock

cleanup() {
  local status=$?
  trap - EXIT

  if [[ "$recovery_required" == "true" ]]; then
    echo "Restoration failed. Attempting rollback..."

    if (
      "${compose[@]}" stop -t 30 floci || exit 1

      if [[ -d "$rollback/data" ]]; then
        if [[ -d infra/data ]]; then
          sudo mv infra/data "$rollback/failed-data" || exit 1
        fi

        sudo mv "$rollback/data" infra/data || exit 1
      fi

      test -d infra/data || exit 1

      "${compose[@]}" up -d --force-recreate --wait floci || exit 1
    ); then
      echo "Rollback completed."
    else
      echo "Rollback failed. Manual recovery required." >&2
      echo "Recovery directory: $rollback" >&2
      status=1
    fi
  fi

  if [[ -n "$staging" ]]; then
    rm -rf -- "$staging" || status=1
  fi

  release_lock || status=1

  exit "$status"
}

trap cleanup EXIT

# Verify backup integrity
echo "Verifying backup integrity..."

(
  cd "$backup"

  if command -v sha256sum >/dev/null; then
    sha256sum -c checksum.sha256
  else
    shasum -a 256 -c checksum.sha256
  fi
)

# Extract backup
echo "Extracting backup into staging directory..."

staging=$(mktemp -d infra/backups/restore-staging.XXXXXX)

tar -xzpf "$backup/data.tar.gz" -C "$staging"

test -d "$staging/data"

# Confirm restoration
read -r -p "Restore backup and replace current state? [y/N] " confirm

if [[ "$confirm" != "y" ]]; then
  echo "Restoration cancelled."
  exit 0
fi

# Prepare rollback directory
rollback=$(mktemp -d infra/backups/pre-restore.XXXXXX)

sudo -v

# Stop Floci
echo "Stopping Floci..."

recovery_required=true

"${compose[@]}" stop -t 30 floci

# Create safety backup without acquiring another lock
echo "Creating safety backup..."

create_backup

# Replace persistent data
echo "Restoring persistent data..."

sudo mv infra/data "$rollback/data"
mv "$staging/data" infra/data

# Restart and validate
echo "Starting and validating infrastructure..."

"${compose[@]}" up -d --force-recreate --wait floci

recovery_required=false

echo "Previous state preserved at: $rollback/data"
echo "Restoration completed."
