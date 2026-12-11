#!/usr/bin/env bash
# Maakt de bestanden voor de livegang op Hetzner Webhosting, in build/:
#   pzp-toolbox-Vx.y.zip            de site, klaar om te uploaden (met vendor/ en web/dist/, zonder .env)
#   pzp-toolbox-Vx.y-database.sql   de lokale database, geschikt voor MariaDB (import via phpMyAdmin of SSH)
#   pzp-toolbox-Vx.y-uploads.zip    de bestanden uit web/uploads (beelden, logo's, documenten)
# Draaien op je eigen computer, in de projectmap, met ddev gestart:  bash scripts/release.sh
# Zie docs/livegang-hetzner.md voor de stappen daarna.
set -euo pipefail
cd "$(dirname "$0")/.."

# Versie uit package.json: 1.1.0 wordt V1.1, 1.1.3 blijft V1.1.3
VERSIE="V$(sed -nE 's/^ *"version": "([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' package.json | head -1 | sed -E 's/\.0$//')"
NAAM="pzp-toolbox-${VERSIE}"
BUILD="build"
DOEL="${BUILD}/pzp-toolbox"

echo "== ${NAAM}"
ddev describe >/dev/null 2>&1 || { echo "Start eerst ddev (ddev start)."; exit 1; }
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "Let op: er zijn wijzigingen die nog niet gecommit zijn. Die gaan wel mee in de zip."
fi

# 1. Projectconfiguratie en composer.lock moeten er zijn (staan niet in git)
if [ ! -d config/project ]; then
  echo "== config/project ontbreekt: schrijven vanuit de lokale database"
  ddev craft project-config/write
fi
[ -f composer.lock ] || { echo "composer.lock ontbreekt: draai eerst ddev composer install."; exit 1; }

# 2. Frontend bouwen
echo "== Frontend bouwen"
# Met npm op je eigen computer als dat er is (laat node_modules voor het prototype intact), anders in ddev
if command -v npm >/dev/null 2>&1; then npm ci --no-audit --no-fund && npm run build
else ddev npm ci --no-audit --no-fund && ddev npm run build; fi

# 3. Bestanden verzamelen: alles uit git, plus composer.lock, config/project en web/dist
echo "== Bestanden verzamelen"
rm -rf "${BUILD}"
mkdir -p "${DOEL}"
git ls-files \
  | grep -vE '^(archief|prototype|docs|scripts|src|\.ddev)/|^(CLAUDE\.md|CHANGELOG-starter\.md|netlify\.toml|package\.json|package-lock\.json|vite\.config\.js|\.gitignore)$' \
  | tar -cf - -T - | tar -xf - -C "${DOEL}"
cp composer.lock "${DOEL}/"
cp -R config/project "${DOEL}/config/"
# CKEditor 5 bewaart werkbalkopties en CSS van een veld soms als bestand in config/ckeditor (jsFile/cssFile)
[ -d config/ckeditor ] && cp -R config/ckeditor "${DOEL}/config/"
for f in $(grep -hoE '^  (jsFile|cssFile): .+' config/project/fields/*.yaml 2>/dev/null | sed -E 's/^  (jsFile|cssFile): //; s/^"//; s/"$//' | grep -v '^null$' | sort -u); do
  [ -f "${DOEL}/config/ckeditor/${f}" ] || { echo "config/ckeditor/${f} ontbreekt (een CKEditor-veld verwijst ernaar). Draai ddev craft up en commit config/ckeditor."; exit 1; }
done
cp -R web/dist "${DOEL}/web/"
cp scripts/htaccess-hoofdmap "${DOEL}/.htaccess"
mkdir -p "${DOEL}/storage" "${DOEL}/web/uploads"
touch "${DOEL}/storage/.gitkeep" "${DOEL}/web/uploads/.gitkeep"

# 4. PHP-pakketten zonder ontwikkelpakketten (in de ddev-container, voor PHP 8.2 en hoger)
echo "== Composer (zonder dev)"
[ -f "${DOEL}/composer.json" ] || { echo "Kopiëren mislukt: ${DOEL}/composer.json ontbreekt."; exit 1; }
COMPOSER_OPTIES="install --no-dev --no-interaction --prefer-dist --optimize-autoloader"
if command -v composer >/dev/null 2>&1; then
  # Composer op je Mac: de platformversie (PHP 8.2) staat in composer.json, dus de pakketten passen op de server
  ( cd "${DOEL}" && composer ${COMPOSER_OPTIES} )
else
  # In ddev. Op een Mac synchroniseert ddev bestanden met Mutagen: eerst de nieuwe map naar de container,
  # daarna vendor/ terug naar je Mac, anders ziet de ene kant de bestanden van de andere nog niet.
  ddev mutagen sync >/dev/null 2>&1 || true
  ddev exec "cd ${DOEL} && composer ${COMPOSER_OPTIES}"
  ddev mutagen sync >/dev/null 2>&1 || true
fi
[ -f "${DOEL}/vendor/autoload.php" ] || { echo "vendor/ ontbreekt in ${DOEL}: composer is niet goed gelopen."; exit 1; }
rm -f "${DOEL}/.env"

# Rechten gelijk trekken: mappen 755, bestanden 644, craft uitvoerbaar. Zo kan PHP (www-data) alles lezen,
# ook na unzip of rsync op de server, ongeacht met welke rechten composer of npm de bestanden maakte.
find "${DOEL}" -type d -exec chmod 755 {} +
find "${DOEL}" -type f -exec chmod 644 {} +
chmod 755 "${DOEL}/craft"

# 5. Zip van de site
echo "== Zip maken"
( cd "${BUILD}" && zip -qr "${NAAM}.zip" pzp-toolbox -x '*.DS_Store' )

# 6. Database, aangepast voor MariaDB (lokaal draait MySQL 8)
echo "== Database exporteren"
ddev export-db --gzip=false --file="${BUILD}/${NAAM}-database.sql"
perl -pi -e 's/utf8mb4_0900_ai_ci/utf8mb4_unicode_ci/g; $_ = "" if /GTID_PURGED|SQL_LOG_BIN/;' "${BUILD}/${NAAM}-database.sql"

# 7. Uploads
echo "== Uploads"
( cd web && zip -qr "../${BUILD}/${NAAM}-uploads.zip" uploads -x '*.DS_Store' -x 'uploads/.gitkeep' )

echo
echo "Klaar. In ${BUILD}/:"
ls -lh "${BUILD}"/*.zip "${BUILD}"/*.sql
echo "Volgende stap: docs/livegang-hetzner.md"
