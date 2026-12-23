#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || exit 1
backup=/var/backups/d5/staging-hotfix-20261223T111705Z.sql.gz
project=d5-barracks-staging; network=d5-barracks-staging-network; volume=d5-barracks-staging-mysql-data
fail(){ echo "staging preflight refused: $1" >&2; exit 1; }
[[ -s "$backup" ]] && gzip -t "$backup" || fail 'backup invalid'
cd /opt/d5-barracks-staging
docker compose --env-file .env -f compose.yaml config --quiet
db=$(docker compose --env-file .env -f compose.yaml ps -q db); be=$(docker compose --env-file .env -f compose.yaml ps -q backend)
[[ -n "$db" && -n "$be" ]] || fail 'missing staging containers'
[[ "$(docker inspect -f '{{index .Config.Labels "com.docker.compose.project"}}' "$db")" == "$project" ]] || fail 'DB project mismatch'
[[ "$(docker inspect -f '{{index .Config.Labels "com.docker.compose.project"}}' "$be")" == "$project" ]] || fail 'backend project mismatch'
docker inspect -f '{{json .Mounts}}' "$db" | grep -q '"Name":"d5-barracks-staging-mysql-data".*"Destination":"/var/lib/mysql"' || fail 'volume mismatch'
docker inspect -f '{{json .NetworkSettings.Networks}}' "$db" | grep -q "$network" || fail 'DB network mismatch'
docker inspect -f '{{json .NetworkSettings.Networks}}' "$be" | grep -q "$network" || fail 'backend network mismatch'
[[ "$(docker exec "$db" sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -Nse "SELECT DATABASE()" "$MYSQL_DATABASE"' 2>/dev/null)" == d5_staging ]] || fail 'database identity mismatch'
[[ "$(docker inspect -f '{{.Config.Image}}' "$be")" == d5-barracks-staging-backend:local ]] || fail 'unverified backend image'
docker exec -e D5_DEPLOY_ENV=staging -e D5_COMPOSE_PROJECT="$project" -e D5_STAGING_VOLUME="$volume" "$be" node /app/scripts/db-cli-staging.js db:migrate
