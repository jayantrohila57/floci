#!/usr/bin/env bash

set -euo pipefail

docker inspect floci --format \
  'Status: {{.State.Status}} | Health: {{.State.Health.Status}} | Restarts: {{.RestartCount}}'