#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
: "${BACKUP_FILE:?Set encrypted backup file}"
: "${MYSQL_CONTAINER:?Set isolated target MySQL container explicitly}"
: "${MYSQL_DATABASE:?Set existing target database explicitly}"
: "${MYSQL_USER:?Set restore account}"
: "${MYSQL_PASSWORD_FILE:?Set password file path}"
: "${BACKUP_AGE_IDENTITY:?Set age identity path}"
[[ -f "$BACKUP_FILE" && -f "$BACKUP_FILE.sha256" ]] || { echo 'Backup or checksum sidecar missing' >&2; exit 1; }
[[ "${RESTORE_CONFIRM:-}" == "${MYSQL_DATABASE}@${MYSQL_CONTAINER}" ]] || { echo 'Refusing restore: set RESTORE_CONFIRM to exact target identity' >&2; exit 1; }
[[ "$MYSQL_CONTAINER" == *test* || "${ALLOW_PRODUCTION_RESTORE:-}" == 'explicitly-approved' ]] || { echo 'Refusing unapproved non-test restore' >&2; exit 1; }
(cd "$(dirname "$BACKUP_FILE")" && sha256sum -c "$(basename "$BACKUP_FILE").sha256")
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
age -d -i "$BACKUP_AGE_IDENTITY" -o "$tmp" "$BACKUP_FILE"
test -s "$tmp"
printf 'Restore will replace rows in %s on %s. Type target identity to continue: ' "$MYSQL_DATABASE" "$MYSQL_CONTAINER" >&2
read -r answer
[[ "$answer" == "$MYSQL_DATABASE@$MYSQL_CONTAINER" ]] || { echo 'Confirmation mismatch' >&2; exit 1; }
docker exec -i -e MYSQL_PWD="$(<"$MYSQL_PASSWORD_FILE")" "$MYSQL_CONTAINER" sh -ec 'exec mysql -u "$MYSQL_USER" "$MYSQL_DATABASE"' <"$tmp"
echo 'Restore import completed. Verify schema and table counts before application use.'
