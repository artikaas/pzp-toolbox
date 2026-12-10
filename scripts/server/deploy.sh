#!/usr/bin/env bash
# Werkt de PZP-toolbox op de Hetzner Cloud-server bij naar de laatste versie op GitHub (main).
# Draaien als gebruiker pzp:  cd /var/www/pzp-toolbox && bash scripts/server/deploy.sh
set -euo pipefail
cd "$(dirname "$0")/../.."

[ -f .env ] || { echo ".env ontbreekt in $(pwd)."; exit 1; }

echo "== Code ophalen"
git pull --ff-only
[ -d config/project ] || { echo "config/project staat niet in git. Commit die lokaal (ddev craft project-config/write) en push."; exit 1; }
[ -f composer.lock ] || { echo "composer.lock staat niet in git. Commit die lokaal en push."; exit 1; }

echo "== PHP-pakketten"
composer install --no-dev --no-interaction --prefer-dist --optimize-autoloader

echo "== Frontend bouwen"
npm ci --no-audit --no-fund
npm run build

echo "== Craft bijwerken (migraties en projectconfiguratie)"
php craft up --interactive=0
php craft clear-caches/compiled-templates
php craft clear-caches/data

echo "== Diensten herladen"
sudo /usr/bin/systemctl reload php8.3-fpm
sudo /usr/bin/systemctl restart craft-queue

echo "Klaar: $(git log --oneline -1)"

echo
# Werkt alles wat de server naar buiten nodig heeft nog (firewall, certificaat, mail)?
bash scripts/server/controle-uitgaand.sh || echo "Let op: de site is bijgewerkt, maar niet alle uitgaande verbindingen werken (zie hierboven)."
