compose=(
  docker compose
  --env-file "${FLOCI_ENV_FILE:-infra/compose/.env}"
  -f infra/compose/compose.yaml
)