#!/usr/bin/env bash
# Back-up van database en uploads, 14 dagen bewaard. Draait elke nacht als gebruiker pzp (cron, zie inrichten.sh).
# De databasegegevens staan in ~/.my.cnf. Zet de map ~/backups ook ergens anders neer (Hetzner Backups, Storage Box).
set -euo pipefail
APP_MAP="${APP_MAP:-/var/www/pzp-toolbox}"
DB_NAAM="${DB_NAAM:-pzp_toolbox}"
DOEL="${HOME}/backups"
NU="$(date +%Y-%m-%d_%H%M)"
mkdir -p "${DOEL}"
mysqldump --single-transaction --no-tablespaces --routines "${DB_NAAM}" | gzip > "${DOEL}/db-${NU}.sql.gz"
tar -czf "${DOEL}/uploads-${NU}.tar.gz" -C "${APP_MAP}/web" uploads
find "${DOEL}" -type f -mtime +14 -delete
