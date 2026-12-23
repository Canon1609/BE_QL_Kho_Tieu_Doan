#!/usr/bin/env bash
set -Eeuo pipefail
# Prepare a local crontab entry only; this script does not connect to or alter a VPS.
root=$(cd "$(dirname "$0")/.." && pwd)
command -v age >/dev/null || { echo 'Install age on the VPS before enabling backups' >&2; exit 1; }
[[ "${ENABLE_BACKUP_CRON:-}" == yes ]] || { echo 'Set ENABLE_BACKUP_CRON=yes only during authorized VPS setup' >&2; exit 1; }
entry="0 2 1 * * TZ=Asia/Ho_Chi_Minh $root/scripts/backup-mysql.sh >>/var/log/d5-barracks-backup.log 2>&1 || logger -p daemon.err 'D5 monthly backup FAILED'"
( crontab -l 2>/dev/null | grep -vF "$root/scripts/backup-mysql.sh" || true; printf '%s\n' "$entry" ) | crontab -
echo 'Monthly schedule installed on this host (not executed here). Configure approved encrypted off-host BACKUP_DIR and monitoring.'
