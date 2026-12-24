#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || exit 1
root=/opt/d5-barracks/deploy; cd "$root"; export COMPOSE_PROJECT_NAME=d5-barracks
[[ -f .env && -d /var/lib/docker/volumes/d5-barracks-mysql-data/_data ]] || { echo 'Production env/volume missing' >&2; exit 2; }
[[ $(docker volume inspect -f '{{.Labels.d5.environment}}' d5-barracks-mysql-data) == production ]] || { echo 'Production volume label mismatch' >&2; exit 3; }
# Run only after production app images and root-owned env are installed; DB starts on the external volume.
docker compose --env-file .env -f compose.prod.yaml up -d db
for _ in {1..60}; do
 if docker exec d5-barracks-db-1 mysqladmin ping -h 127.0.0.1 -uroot -p"$(awk -F= '$1=="DB_ROOT_PASSWORD"{print substr($0,index($0,"=")+1)}' .env)" --silent >/dev/null 2>&1; then break; fi
 sleep 2
done
docker exec d5-barracks-db-1 mysqladmin ping -h 127.0.0.1 -uroot -p"$(awk -F= '$1=="DB_ROOT_PASSWORD"{print substr($0,index($0,"=")+1)}' .env)" --silent >/dev/null
# Explicitly require the expected database to be empty before migrations; do not drop/create it here.
count=$(docker exec d5-barracks-db-1 sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" -Nse "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE()"' 2>/dev/null || true)
[[ "$count" == 0 ]] || { echo 'Production schema is not empty; refusing bootstrap' >&2; exit 4; }
