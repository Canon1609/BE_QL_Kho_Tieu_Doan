#!/usr/bin/env bash
set -Eeuo pipefail
export COMPOSE_PROJECT_NAME=${COMPOSE_PROJECT_NAME:-d5-barracks}
"$(dirname "$0")/production-deploy-guard.sh"
compose=(docker compose -p "$COMPOSE_PROJECT_NAME" -f compose.yaml -f compose.prod.yaml)
# Backend image/container lifecycle is separate from DB; migrations are intentionally not invoked here.
"${compose[@]}" up -d --no-deps --build backend frontend
