#!/usr/bin/env bash
# Richt een verse Hetzner Cloud-server (Ubuntu 24.04) in voor de PZP-toolbox:
# Nginx, PHP 8.3-FPM, MySQL 8, Node 22, Composer, firewall, fail2ban, automatische beveiligingsupdates,
# Let's Encrypt, de Craft-wachtrij als dienst en een nachtelijke back-up.
#
# Gebruik, als root op de server, vanuit een map met deze scripts (zie docs/server-hetzner-cloud.md):
#   DOMEIN=pzp.voorbeeld.nl EMAIL=kbm@artica.nl bash inrichten.sh
# Nog geen domein? Gebruik het IP-adres van de server: DOMEIN=49.12.214.235. De site draait dan op http, zonder
# certificaat. Later opnieuw draaien met het echte domein: dat past Nginx, PRIMARY_SITE_URL en het certificaat aan.
# Optioneel: WWW=ja (ook www.DOMEIN), REPO=git@github.com:artikaas/pzp-toolbox.git, DB_WACHTWOORD=...,
#            SSH_VAN="203.0.113.10/32,2001:db8::/48" (SSH alleen vanaf deze adressen; leeg = overal, met snelheidslimiet)
# Het script kun je veilig opnieuw draaien: wat er al is, blijft staan.
set -euo pipefail

: "${DOMEIN:?Zet DOMEIN, bijvoorbeeld DOMEIN=pzp.voorbeeld.nl}"
: "${EMAIL:?Zet EMAIL (voor het SSL-certificaat), bijvoorbeeld EMAIL=kbm@artica.nl}"
WWW="${WWW:-nee}"
SSH_VAN="${SSH_VAN:-}"
# IP-adres in plaats van domein: alleen http, geen www en geen certificaat
ALLEEN_IP=nee
if [[ "${DOMEIN}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || [[ "${DOMEIN}" == *:* ]]; then ALLEEN_IP=ja; WWW=nee; fi
if [ "${ALLEEN_IP}" = ja ]; then SITE_URL="http://${DOMEIN}"; else SITE_URL="https://${DOMEIN}"; fi
REPO="${REPO:-git@github.com:artikaas/pzp-toolbox.git}"
APP_GEBRUIKER=pzp
APP_MAP=/var/www/pzp-toolbox
DB_NAAM=pzp_toolbox
DB_GEBRUIKER=pzp
GEGEVENS=/root/pzp-toolbox-gegevens.txt
HIER="$(cd "$(dirname "$0")" && pwd)"

[ "$(id -u)" = 0 ] || { echo "Draai dit script als root."; exit 1; }
for f in nginx-pzp-toolbox.conf php-fpm-pzp.conf php-pzp.ini craft-queue.service backup.sh; do
  [ -f "${HIER}/${f}" ] || { echo "${f} ontbreekt naast inrichten.sh."; exit 1; }
done
. /etc/os-release
[ "${VERSION_ID}" = "24.04" ] || echo "Let op: geschreven voor Ubuntu 24.04, dit is ${PRETTY_NAME}."

# Wachtwoord database: hergebruiken bij een tweede run
if [ -z "${DB_WACHTWOORD:-}" ] && [ -f "${GEGEVENS}" ]; then
  DB_WACHTWOORD="$(sed -n 's/^DB_WACHTWOORD=//p' "${GEGEVENS}")"
fi
DB_WACHTWOORD="${DB_WACHTWOORD:-$(openssl rand -base64 32 | tr -dc 'A-Za-z0-9' | cut -c1-32)}"

stap() { echo; echo "== $*"; }

stap "Swap (kleine servers)"
# Met minder dan ~3,5 GB geheugen kan het bouwen (npm, Vite) of MySQL vastlopen: 2 GB swap als buffer.
GEHEUGEN_MB=$(( $(awk '/MemTotal/ {print $2}' /proc/meminfo) / 1024 ))
if [ "${GEHEUGEN_MB}" -lt 3500 ] && ! swapon --show | grep -q .; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null
  swapon /swapfile
  grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' >> /etc/fstab
  sysctl -q -w vm.swappiness=10
  echo 'vm.swappiness=10' > /etc/sysctl.d/90-pzp-swap.conf
  echo "${GEHEUGEN_MB} MB geheugen: 2 GB swap aangemaakt."
else
  echo "${GEHEUGEN_MB} MB geheugen: geen extra swap nodig."
fi

stap "Pakketten"
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get -y -q upgrade
apt-get -y -q install nginx mysql-server \
  php8.3-fpm php8.3-cli php8.3-mysql php8.3-mbstring php8.3-xml php8.3-curl php8.3-zip \
  php8.3-intl php8.3-gd php8.3-bcmath php8.3-opcache php-imagick \
  composer git unzip zip curl ufw fail2ban unattended-upgrades certbot python3-certbot-nginx

stap "Node 22 (Vite 7 heeft minimaal Node 20.19 nodig; Ubuntu levert een oudere versie)"
if ! command -v node >/dev/null 2>&1 || [ "$(node -p 'process.versions.node.split(".")[0]')" -lt 22 ]; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
  apt-get -y -q install nodejs
fi
node --version

stap "Automatische beveiligingsupdates"
dpkg-reconfigure -f noninteractive unattended-upgrades

stap "Firewall (ufw): inkomend alleen SSH, http en https; uitgaand alles"
sed -i 's/^IPV6=.*/IPV6=yes/' /etc/default/ufw
ufw default deny incoming
ufw default allow outgoing
# Eerdere SSH-regels weg, zodat een nieuwe run met of zonder SSH_VAN klopt
ufw delete allow OpenSSH >/dev/null 2>&1 || true
ufw delete allow 'Nginx Full' >/dev/null 2>&1 || true
while ufw status numbered | grep -qE '(^|[^0-9])22(/tcp)? '; do
  NR="$(ufw status numbered | grep -E '(^|[^0-9])22(/tcp)? ' | head -1 | sed -E 's/^\[ *([0-9]+)\].*/\1/')"
  ufw --force delete "${NR}" >/dev/null
done
if [ -n "${SSH_VAN}" ]; then
  IFS=',' read -r -a SSH_BRONNEN <<< "${SSH_VAN}"
  for bron in "${SSH_BRONNEN[@]}"; do
    ufw allow from "${bron// /}" to any port 22 proto tcp comment 'SSH beheer'
  done
else
  ufw limit 22/tcp comment 'SSH, max 6 pogingen per 30 s'
fi
ufw allow 80/tcp comment 'http: certificaat en doorverwijzing'
ufw allow 443/tcp comment 'https'
ufw --force enable
ufw status verbose

stap "fail2ban: herhaalde inlogpogingen op SSH blokkeren"
cat > /etc/fail2ban/jail.d/pzp.local <<'EOF'
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 5
backend  = systemd

[sshd]
enabled = true

# Wie vaker terugkomt: een week geblokkeerd
[recidive]
enabled  = true
logpath  = /var/log/fail2ban.log
backend  = auto
bantime  = 1w
findtime = 1d
EOF
systemctl enable fail2ban >/dev/null
systemctl restart fail2ban

stap "SSH alleen met sleutel (als root al een sleutel heeft)"
if [ -s /root/.ssh/authorized_keys ]; then
  printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin prohibit-password\n' > /etc/ssh/sshd_config.d/90-pzp.conf
  systemctl reload ssh 2>/dev/null || systemctl restart ssh
else
  echo "Geen SSH-sleutel bij root gevonden: wachtwoordlogin blijft aan. Voeg een sleutel toe en draai opnieuw."
fi

stap "Gebruiker ${APP_GEBRUIKER}"
id "${APP_GEBRUIKER}" >/dev/null 2>&1 || adduser --disabled-password --gecos "" "${APP_GEBRUIKER}"
install -d -m 700 -o "${APP_GEBRUIKER}" -g "${APP_GEBRUIKER}" "/home/${APP_GEBRUIKER}/.ssh"
if [ -s /root/.ssh/authorized_keys ]; then
  install -m 600 -o "${APP_GEBRUIKER}" -g "${APP_GEBRUIKER}" /root/.ssh/authorized_keys "/home/${APP_GEBRUIKER}/.ssh/authorized_keys"
fi
cat > "/etc/sudoers.d/${APP_GEBRUIKER}" <<EOF
${APP_GEBRUIKER} ALL=(root) NOPASSWD: /usr/bin/systemctl reload php8.3-fpm, /usr/bin/systemctl restart craft-queue
EOF
chmod 440 "/etc/sudoers.d/${APP_GEBRUIKER}"
visudo -cf "/etc/sudoers.d/${APP_GEBRUIKER}"

stap "PHP 8.3 en FPM-pool"
install -m 644 "${HIER}/php-pzp.ini" /etc/php/8.3/fpm/conf.d/99-pzp.ini
install -m 644 "${HIER}/php-pzp.ini" /etc/php/8.3/cli/conf.d/99-pzp.ini
install -m 644 "${HIER}/php-fpm-pzp.conf" /etc/php/8.3/fpm/pool.d/pzp.conf
php-fpm8.3 -t
systemctl restart php8.3-fpm

stap "MySQL: database ${DB_NAAM}"
mysql <<EOF
CREATE DATABASE IF NOT EXISTS \`${DB_NAAM}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '${DB_GEBRUIKER}'@'localhost' IDENTIFIED BY '${DB_WACHTWOORD}';
ALTER USER '${DB_GEBRUIKER}'@'localhost' IDENTIFIED BY '${DB_WACHTWOORD}';
GRANT ALL PRIVILEGES ON \`${DB_NAAM}\`.* TO '${DB_GEBRUIKER}'@'localhost';
FLUSH PRIVILEGES;
EOF
cat > "/home/${APP_GEBRUIKER}/.my.cnf" <<EOF
[client]
user=${DB_GEBRUIKER}
password=${DB_WACHTWOORD}

[mysql]
database=${DB_NAAM}
EOF
chown "${APP_GEBRUIKER}:${APP_GEBRUIKER}" "/home/${APP_GEBRUIKER}/.my.cnf"
chmod 600 "/home/${APP_GEBRUIKER}/.my.cnf"
umask 077
printf 'DOMEIN=%s\nDB_NAAM=%s\nDB_GEBRUIKER=%s\nDB_WACHTWOORD=%s\n' "${DOMEIN}" "${DB_NAAM}" "${DB_GEBRUIKER}" "${DB_WACHTWOORD}" > "${GEGEVENS}"
umask 022

stap "Toegang tot GitHub (deploy key, alleen lezen)"
SLEUTEL="/home/${APP_GEBRUIKER}/.ssh/github_deploy"
if [ ! -f "${SLEUTEL}" ]; then
  sudo -u "${APP_GEBRUIKER}" ssh-keygen -q -t ed25519 -N "" -C "pzp-toolbox server ${DOMEIN}" -f "${SLEUTEL}"
fi
sudo -u "${APP_GEBRUIKER}" bash -c "printf 'Host github.com\n  IdentityFile ~/.ssh/github_deploy\n  IdentitiesOnly yes\n' > ~/.ssh/config && chmod 600 ~/.ssh/config"
sudo -u "${APP_GEBRUIKER}" bash -c "ssh-keyscan -t ed25519 github.com >> ~/.ssh/known_hosts 2>/dev/null; sort -u -o ~/.ssh/known_hosts ~/.ssh/known_hosts"

stap "Code ophalen"
install -d -o "${APP_GEBRUIKER}" -g "${APP_GEBRUIKER}" "${APP_MAP}"
if [ ! -d "${APP_MAP}/.git" ]; then
  until sudo -u "${APP_GEBRUIKER}" git clone -q "${REPO}" "${APP_MAP}"; do
    echo
    echo "GitHub weigert de toegang. Voeg deze sleutel toe als Deploy key (alleen lezen) bij"
    echo "github.com/artikaas/pzp-toolbox > Settings > Deploy keys > Add deploy key:"
    echo
    cat "${SLEUTEL}.pub"
    echo
    read -r -p "Druk op Enter als de sleutel is toegevoegd (Ctrl+C om te stoppen)... " _
  done
fi

stap ".env"
ENV="${APP_MAP}/.env"
zet() { sed -i "s|^$1=.*|$1=$2|" "${ENV}"; grep -q "^$1=" "${ENV}" || echo "$1=$2" >> "${ENV}"; }
if [ ! -f "${ENV}" ]; then
  cp "${APP_MAP}/.env.example.production" "${ENV}"
  zet CRAFT_SECURITY_KEY "$(openssl rand -hex 32)"
  zet CRAFT_DB_SERVER localhost
  zet CRAFT_DB_DATABASE "${DB_NAAM}"
  zet CRAFT_DB_USER "${DB_GEBRUIKER}"
  zet CRAFT_DB_PASSWORD "${DB_WACHTWOORD}"
  zet PRIMARY_SITE_URL "${SITE_URL}"
  zet CRAFT_RUN_QUEUE_AUTOMATICALLY false
  chown "${APP_GEBRUIKER}:${APP_GEBRUIKER}" "${ENV}"
  chmod 600 "${ENV}"
else
  # Alleen het adres van de site bijwerken (bijvoorbeeld van IP naar domein); de rest blijft staan
  zet PRIMARY_SITE_URL "${SITE_URL}"
  echo ".env bestond al: alleen PRIMARY_SITE_URL is nu ${SITE_URL}."
fi

stap "Nginx"
NAMEN="${DOMEIN}"; [ "${WWW}" = "ja" ] && NAMEN="${DOMEIN} www.${DOMEIN}"
sed -e "s|__SERVERNAMEN__|${NAMEN}|" -e "s|__APP_MAP__|${APP_MAP}|g" "${HIER}/nginx-pzp-toolbox.conf" > /etc/nginx/sites-available/pzp-toolbox
ln -sf /etc/nginx/sites-available/pzp-toolbox /etc/nginx/sites-enabled/pzp-toolbox
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl reload nginx

stap "Craft-wachtrij als dienst"
sed "s|__APP_MAP__|${APP_MAP}|g" "${HIER}/craft-queue.service" > /etc/systemd/system/craft-queue.service
systemctl daemon-reload
systemctl enable craft-queue >/dev/null
echo "Ingeschakeld; start bij de eerste deploy."

stap "Nachtelijke back-up (03:15, 14 dagen bewaard)"
install -m 755 "${HIER}/backup.sh" /usr/local/bin/pzp-backup
( crontab -u "${APP_GEBRUIKER}" -l 2>/dev/null | grep -v pzp-backup; echo "15 3 * * * /usr/local/bin/pzp-backup >> /home/${APP_GEBRUIKER}/backup.log 2>&1" ) | crontab -u "${APP_GEBRUIKER}" -

stap "Let's Encrypt"
if [ "${ALLEEN_IP}" = ja ]; then
  echo "Geen domein: de site draait op ${SITE_URL}, zonder certificaat."
  echo "Is het domein er? Zet het A-record op dit IP en draai dit script opnieuw met DOMEIN=<domein>."
else
IP="$(curl -fsS4 https://api.ipify.org || true)"
DNS="$(getent ahostsv4 "${DOMEIN}" | awk 'NR==1{print $1}')"
CERTBOT_DOMEINEN=(-d "${DOMEIN}"); [ "${WWW}" = "ja" ] && CERTBOT_DOMEINEN+=(-d "www.${DOMEIN}")
if [ -n "${IP}" ] && [ "${IP}" = "${DNS}" ]; then
  certbot --nginx "${CERTBOT_DOMEINEN[@]}" -m "${EMAIL}" --agree-tos --redirect -n
else
  echo "${DOMEIN} wijst (nog) niet naar deze server (DNS: ${DNS:-geen}, server: ${IP:-onbekend})."
  echo "Zet het A-record goed en draai daarna: certbot --nginx ${CERTBOT_DOMEINEN[*]} -m ${EMAIL} --agree-tos --redirect -n"
fi
fi

echo
echo "Klaar met inrichten. Databasegegevens staan in ${GEGEVENS} (alleen leesbaar voor root)."
echo "Volgende stappen (docs/server-hetzner-cloud.md, stap 4): database en uploads importeren, dan als ${APP_GEBRUIKER}:"
echo "  cd ${APP_MAP} && bash scripts/server/deploy.sh"
