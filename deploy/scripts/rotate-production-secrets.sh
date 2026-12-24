#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || exit 1
root=/opt/d5-barracks/deploy
cd "$root"
cp .env /run/d5-production-env-before-rotation
chmod 600 /run/d5-production-env-before-rotation
OLD_DB_ROOT_PASSWORD=$(grep '^DB_ROOT_PASSWORD=' /run/d5-production-env-before-rotation | cut -d= -f2-)
export OLD_DB_ROOT_PASSWORD
python3 - <<'PY'
import secrets,os
p='.env'; d={}
for line in open(p):
 if '=' in line:
  k,v=line.rstrip('\n').split('=',1); d[k]=v
for k,n in [('DB_PASSWORD',32),('DB_ROOT_PASSWORD',36),('JWT_SECRET',48)]: d[k]=secrets.token_urlsafe(n)
tmp=p+'.rotate'; fd=os.open(tmp,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
with os.fdopen(fd,'w') as f:
 for k,v in d.items(): f.write(f'{k}={v}\n')
os.replace(tmp,p); os.chown(p,0,0); os.chmod(p,0o600)
PY
set -a; . ./.env; set +a
sql="ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}'; ALTER USER 'root'@'%' IDENTIFIED BY '${DB_ROOT_PASSWORD}'; ALTER USER '${DB_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}'; FLUSH PRIVILEGES;"
printf '%s' "$sql" | docker exec -i -e MYSQL_PWD="$OLD_DB_ROOT_PASSWORD" d5-barracks-db-1 sh -ec 'mysql -uroot "$MYSQL_DATABASE"' >/dev/null
unset sql OLD_DB_ROOT_PASSWORD
rm -f /run/d5-production-env-before-rotation
# Recreate only DB container with new environment; external production volume remains attached.
docker compose -p d5-barracks --env-file .env -f compose.prod.yaml up -d --no-deps db
for _ in {1..60}; do
 if docker exec d5-barracks-db-1 sh -ec 'mysqladmin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent' >/dev/null 2>&1; then break; fi
 sleep 2
done
docker compose -p d5-barracks --env-file .env -f compose.prod.yaml up -d --no-deps backend
for _ in {1..30}; do docker exec d5-barracks-backend-1 node -e "fetch('http://127.0.0.1:5000/api/v1/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" >/dev/null 2>&1 && exit 0; sleep 2; done
exit 1
