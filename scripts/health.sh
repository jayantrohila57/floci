#!/usr/bin/env bash

set -euo pipefail

docker inspect floci --format '{{json .Config.Healthcheck}}'