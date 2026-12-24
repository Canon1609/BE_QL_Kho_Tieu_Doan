#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || exit 1
root=/opt/d5-barracks/deploy; cd "$root"; export COMPOSE_PROJECT_NAME=d5-barracks
[[ -d /var/lib/docker/volumes/d5-barracks-mysql-data/_data ]] || exit 2
[[ $(docker volume inspect -f '{{index .Labels "d5.environment"}}' d5-barracks-mysql-data) == production ]] || exit 3
tables=$(docker exec d5-barracks-db-1 sh -ec 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" -Nse "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE()"')
[[ $tables == 0 ]] || { echo 'Production DB is not empty; bootstrap refused'; exit 4; }
if ! grep -q '^INITIAL_ADMIN_PASSWORD=' .env; then
 admin_password=$(openssl rand -base64 36 | tr -dc 'A-Za-z0-9_-' | head -c 40)
 printf 'admin\n%s\n' "$admin_password" >/root/d5-production-admin-credential; chmod 600 /root/d5-production-admin-credential
 printf '\nINITIAL_ADMIN_PASSWORD=%s\n' "$admin_password" >>.env; chmod 600 .env; unset admin_password
fi
set -a; . ./.env; set +a
cfg=/tmp/d5-production-sequelize-$$.js; trap 'rm -f "$cfg"' EXIT
cat >"$cfg" <<'EOF'
module.exports={production:{dialect:'mysql',host:'db',port:3306,database:process.env.DB_NAME,username:process.env.DB_USER,password:process.env.DB_PASSWORD,logging:false,dialectOptions:{allowPublicKeyRetrieval:true}}};
EOF
chmod 644 "$cfg"
run_cli(){ docker run --rm --network d5-barracks_internal --env-file "$root/.env" -v "$cfg:/tmp/prod-config.js:ro" -w /app "$BE_IMAGE" node node_modules/sequelize-cli/lib/sequelize "$@" --env production --config /tmp/prod-config.js; }
run_seed(){ run_cli db:seed --seed "$1"; }
# Apply foundational prerequisites before dependent schema migrations.
run_cli db:migrate --to 20260927000200-create-units.js
run_seed 20260927000100-seed-roles.js
run_seed 20260927000200-seed-root-unit.js
run_cli db:migrate --to 20260930000100-create-stock-ledger.js
run_seed 20260927000400-seed-companies.js
run_cli db:migrate
for seed in 20260928000100-seed-material-master.js 20261108000100-seed-source-condition-catalogs.js 20260927000300-seed-initial-admin.js; do run_seed "$seed"; done
docker exec d5-barracks-db-1 sh -ec 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" -Nse "SELECT DATABASE(),(SELECT COUNT(*) FROM users),(SELECT COUNT(*) FROM roles),(SELECT COUNT(*) FROM units),(SELECT COUNT(*) FROM material_categories),(SELECT COUNT(*) FROM material_sources),(SELECT COUNT(*) FROM condition_levels)"'
sed -i '/^INITIAL_ADMIN_PASSWORD=/d' .env; chmod 600 .env
