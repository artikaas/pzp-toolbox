#!/usr/bin/env bash
# Controleert of de server alles kan bereiken wat hij nodig heeft: updates, GitHub, Composer, npm,
# Let's Encrypt, Vimeo, de klok en de SMTP-dienst; en of het certificaat op tijd verlengd wordt.
# Draait aan het eind van deploy.sh, en handmatig na elke wijziging aan de (uitgaande) firewall:
#   cd /var/www/pzp-toolbox && bash scripts/server/controle-uitgaand.sh
# Geeft exit 1 als er iets niet werkt.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

FOUT=0
goed() { printf '  \033[32mgoed\033[0m  %s\n' "$1"; }
mis()  { printf '  \033[31mMIS \033[0m  %s\n' "$1"; FOUT=1; }
env_waarde() { sed -n "s/^$1=//p" .env 2>/dev/null | tail -1 | tr -d '"'"'"; }
https() { # naam url
  if curl -fsS -o /dev/null -m 10 -I "$2" 2>/dev/null || curl -fsS -o /dev/null -m 10 "$2" 2>/dev/null; then goed "$1"; else mis "$1 ($2)"; fi
}

echo "== Uitgaande verbindingen"

# DNS (poort 53)
if getent hosts github.com >/dev/null; then goed "DNS"; else mis "DNS: github.com niet op te zoeken (TCP/UDP 53)"; fi

# Klok (NTP, UDP 123)
if [ "$(timedatectl show -p NTPSynchronized --value 2>/dev/null)" = "yes" ]; then goed "Klok gelijk (NTP)"; else mis "Klok niet gesynchroniseerd (UDP 123)"; fi

# Ubuntu-updates (poort 80 naar de pakketbron)
BRON="$(sed -n 's/^URIs: *//p' /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null | head -1 | awk '{print $1}')"
BRON="${BRON:-http://archive.ubuntu.com/ubuntu/}"
https "Pakketbron Ubuntu" "${BRON%/}/dists/"
STEMPEL=/var/lib/apt/periodic/update-success-stamp
if [ -f "${STEMPEL}" ] && [ $(( $(date +%s) - $(stat -c %Y "${STEMPEL}") )) -lt $(( 3 * 86400 )) ]; then
  goed "Automatische updates liepen de afgelopen 3 dagen"
else
  mis "Automatische updates liepen niet recent (zie /var/log/unattended-upgrades/)"
fi

# HTTPS (poort 443)
https "GitHub (https)" "https://github.com"
https "Composer (Packagist)" "https://repo.packagist.org/packages.json"
https "npm" "https://registry.npmjs.org/"
https "Let's Encrypt" "https://acme-v02.api.letsencrypt.org/directory"
https "Vimeo (voorbeeldbeelden)" "https://vimeo.com"

# GitHub via SSH (poort 22), met de deploy key
UIT="$(ssh -T -o BatchMode=yes -o ConnectTimeout=10 git@github.com 2>&1 || true)"
if printf '%s' "${UIT}" | grep -q "successfully authenticated"; then goed "GitHub (ssh, deploy key)"; else mis "GitHub via ssh: ${UIT:-geen antwoord} (TCP 22)"; fi

# SMTP (poort 587 of wat in .env staat)
SMTP_HOST="$(env_waarde SMTP_HOST)"; SMTP_PORT="$(env_waarde SMTP_PORT)"; SMTP_PORT="${SMTP_PORT:-587}"
if [ -z "${SMTP_HOST}" ]; then
  mis "SMTP_HOST staat niet in .env: mail (wachtwoordherstel) werkt niet"
elif timeout 10 bash -c "exec 3<>/dev/tcp/${SMTP_HOST}/${SMTP_PORT}" 2>/dev/null; then
  goed "SMTP ${SMTP_HOST}:${SMTP_PORT}"
else
  mis "SMTP ${SMTP_HOST}:${SMTP_PORT} niet bereikbaar"
fi

echo "== Certificaat"
DOMEIN="$(env_waarde PRIMARY_SITE_URL | sed -E 's#^https?://##; s#/.*$##')"
EINDE="$(echo | timeout 10 openssl s_client -servername "${DOMEIN}" -connect "${DOMEIN}:443" 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)"
if [ -n "${EINDE}" ]; then
  DAGEN=$(( ( $(date -d "${EINDE}" +%s) - $(date +%s) ) / 86400 ))
  # certbot verlengt vanaf 30 dagen voor het einde; minder dan 20 dagen betekent dat verlengen mislukt
  if [ "${DAGEN}" -ge 20 ]; then goed "${DOMEIN}: nog ${DAGEN} dagen geldig"; else mis "${DOMEIN}: nog maar ${DAGEN} dagen geldig, verlengen lukt niet (draai: sudo certbot renew --dry-run)"; fi
else
  mis "Geen certificaat gevonden op ${DOMEIN:-(PRIMARY_SITE_URL ontbreekt)}:443"
fi

echo
if [ "${FOUT}" = 0 ]; then echo "Alles bereikbaar."; else echo "Niet alles werkt: controleer de uitgaande firewallregels (docs/server-hetzner-cloud.md)."; fi
exit "${FOUT}"
