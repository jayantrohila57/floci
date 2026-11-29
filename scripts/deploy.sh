#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/.."

source scripts/lib/compose.sh
source scripts/lib/lock.sh

acquire_lock
trap release_lock EXIT

echo "Validating configuration..."
"${compose[@]}" --profile tools config --quiet

echo "Starting infrastructure..."
"${compose[@]}" up -d --wait --wait-timeout 120

echo "Deployment completed."
"${compose[@]}" ps