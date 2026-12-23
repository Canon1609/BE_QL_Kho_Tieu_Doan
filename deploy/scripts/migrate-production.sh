#!/usr/bin/env bash
set -Eeuo pipefail
export COMPOSE_PROJECT_NAME=${COMPOSE_PROJECT_NAME:-d5-barracks}
"$(dirname "$0")/production-deploy-guard.sh"
: "${BACKUP_DIR:?Configure encrypted off-VPS backup location}"
: "${MYSQL_CONTAINER:?Set existing production DB container identity}"
: "${MYSQL_USER:?Set DB user}"
: "${MYSQL_PASSWORD_FILE:?Set credential file}"
# Only invoke backup when the caller confirms this release has pending schema changes.
if [[ "${MIGRATION_REQUIRED:-false}" == true ]]; then
  "$(dirname "$0")/backup-mysql.sh"
  : "${MIGRATION_IMAGE:?Set immutable backend migration image}"
  docker run --rm --network d5-barracks_internal --env-file "${PROD_ENV_FILE:?Set protected env file}" "$MIGRATION_IMAGE" npm run db:migrate
fi
