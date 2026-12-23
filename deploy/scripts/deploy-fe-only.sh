#!/usr/bin/env bash
set -Eeuo pipefail
: "${FE_IMAGE:?Set immutable FE image reference}"
cd /opt/d5-barracks/deploy
export FE_IMAGE
compose=(docker compose -p d5-barracks -f compose.prod.yaml)
previous=$(docker inspect -f '{{.Config.Image}}' d5-barracks-frontend-1)
"${compose[@]}" pull frontend
"${compose[@]}" up -d --no-deps frontend
for i in {1..30}; do if curl -fsS http://127.0.0.1:8080/ >/dev/null; then exit 0; fi; sleep 2; done
echo 'FE health failed; restoring prior image' >&2
FE_IMAGE="$previous" "${compose[@]}" up -d --no-deps frontend
exit 1
