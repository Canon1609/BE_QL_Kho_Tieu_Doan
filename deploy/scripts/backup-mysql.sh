#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
: "${BACKUP_DIR:?Set encrypted off-VPS backup destination}"
: "${MYSQL_CONTAINER:?Set verified production MySQL container name}"
: "${MYSQL_USER:?Set backup account}"
: "${MYSQL_PASSWORD_FILE:?Set password file path}"
: "${BACKUP_AGE_RECIPIENT:?Set age public recipient}"
[[ -r "$MYSQL_PASSWORD_FILE" ]] || { echo 'Missing MySQL credential file' >&2; exit 1; }
mkdir -p "$BACKUP_DIR"
[[ -d "$BACKUP_DIR" && -w "$BACKUP_DIR" ]] || { echo 'Backup destination unavailable' >&2; exit 1; }
timestamp=$(TZ=Asia/Ho_Chi_Minh date +%Y%m%dT%H%M%S%z)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sql="$tmp/d5-barracks-$timestamp.sql"
enc="$tmp/d5-barracks-$timestamp.sql.age"
docker exec -e MYSQL_PWD="$(<"$MYSQL_PASSWORD_FILE")" "$MYSQL_CONTAINER" sh -ec 'exec mysqldump --single-transaction --routines --triggers --events --hex-blob --set-gtid-purged=OFF -u "$MYSQL_USER" "$MYSQL_DATABASE"' >"$sql"
test -s "$sql"
sha256sum "$sql" >"$tmp/SHA256SUMS"
age -r "$BACKUP_AGE_RECIPIENT" -o "$enc" "$sql"
age -d -i "${BACKUP_AGE_IDENTITY:?Set age identity path}" -o "$tmp/verified.sql" "$enc"
cmp -s "$sql" "$tmp/verified.sql"
final="$BACKUP_DIR/$(basename "$enc")"
cp "$enc" "$final.tmp"
cp "$tmp/SHA256SUMS" "$final.tmp.sha256"
chmod 600 "$final.tmp" "$final.tmp.sha256"
mv -f -- "$final.tmp" "$final"
mv -f -- "$final.tmp.sha256" "$final.sha256"
sha256sum -c "$final.sha256" >/dev/null 2>&1 || { echo 'Encrypted backup checksum verification failed' >&2; rm -f -- "$final" "$final.sha256"; exit 1; }
find "$BACKUP_DIR" -maxdepth 1 -type f -name 'd5-barracks-*.sql.age' -printf '%f\n' | sort -r | tail -n +7 | while IFS= read -r old; do rm -f -- "$BACKUP_DIR/$old" "$BACKUP_DIR/$old.sha256"; done
echo "Verified encrypted backup created: d5-barracks-$timestamp.sql.age"
