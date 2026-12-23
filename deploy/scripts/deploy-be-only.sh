#!/usr/bin/env bash
set -Eeuo pipefail
: "${BE_IMAGE:?Set immutable BE image reference}"
cd /opt/d5-barracks/deploy
export BE_IMAGE
compose=(docker compose -p d5-barracks -f compose.prod.yaml)
previous=$(docker inspect -f '{{.Config.Image}}' d5-barracks-backend-1)
"${compose[@]}" pull backend
"${compose[@]}" up -d --no-deps backend
for i in {1..30}; do if docker exec d5-barracks-backend-1 node -e "fetch('http://127.0.0.1:5000/api/v1/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"; then exit 0; fi; sleep 2; done
echo 'BE health failed; restoring prior image (no database rollback)' >&2
BE_IMAGE="$previous" "${compose[@]}" up -d --no-deps backend
exit 1
