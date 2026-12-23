#!/usr/bin/env bash
set -Eeuo pipefail
# Fail closed. Run before deployment scripts; never creates or substitutes the DB volume.
expected=d5-barracks-mysql-data
volume=${PROD_DB_VOLUME:-}
project=${COMPOSE_PROJECT_NAME:-}
[[ "$volume" == "$expected" ]] || { echo "Refusing deploy: PROD_DB_VOLUME must equal $expected" >&2; exit 1; }
[[ "$project" == d5-barracks ]] || { echo 'Refusing deploy: COMPOSE_PROJECT_NAME must equal d5-barracks' >&2; exit 1; }
actual=$(docker volume inspect -f '{{.Name}}' "$expected" 2>/dev/null) || { echo 'Refusing deploy: required production DB volume is absent' >&2; exit 1; }
[[ "$actual" == "$expected" ]] || { echo 'Refusing deploy: volume identity mismatch' >&2; exit 1; }
for c in d5-barracks-db-1; do docker inspect "$c" >/dev/null 2>&1 || { echo 'Refusing ordinary deployment: expected existing database container absent; first initialization requires separately authorized procedure' >&2; exit 1; }; done
echo 'Production volume/project/container identity verified; database service must not be included in ordinary deploy.'
