# Server op Hetzner Cloud (eigen VPS)

Volledige inrichting van een Hetzner Cloud-server voor de PZP-toolbox. Kies je voor Hetzner Webhosting of een Managed Server via konsoleH, gebruik dan [livegang-hetzner.md](livegang-hetzner.md).

| Onderdeel | Keuze |
| --- | --- |
| Besturingssysteem | Ubuntu 24.04 LTS |
| Webserver | Nginx, met https via Let's Encrypt (certbot, verlengt automatisch) |
| PHP | 8.3-FPM, eigen pool die als gebruiker `pzp` draait |
| Database | MySQL 8, gelijk aan lokaal in ddev |
| Build | Node 22 en Composer op de server; een deploy haalt de code van GitHub en bouwt op de server |
| Wachtrij | Craft-wachtrij als systemd-dienst (`craft-queue`) |
| Beveiliging | ufw (alleen 22, 80, 443), SSH alleen met sleutel, fail2ban, automatische beveiligingsupdates, deploy key met alleen leesrechten |
| Back-up | Elke nacht database en uploads naar `~/backups`, 14 dagen bewaard. Zet daarnaast Hetzner Backups aan |

Alles staat in `scripts/server/`:

| Bestand | Wat |
| --- | --- |
| `inrichten.sh` | Richt de server in, eenmalig als root. Je kunt hem veilig opnieuw draaien |
| `deploy.sh` | Haalt de nieuwste code op en werkt de site bij. Draai je als `pzp` |
| `nginx-pzp-toolbox.conf` | Nginx-site voor Craft: beveiligingsheaders, cache voor de build, geen PHP uit uploads |
| `php-fpm-pzp.conf`, `php-pzp.ini` | PHP-FPM-pool en PHP-instellingen |
| `craft-queue.service` | systemd-dienst voor de wachtrij |
| `backup.sh` | Nachtelijke back-up |

## 1. Server aanmaken (Hetzner Cloud Console)

1. Maak een project aan, bijvoorbeeld **PZP-toolbox**.
2. Voeg onder **Security > SSH keys** je publieke SSH-sleutel toe (`~/.ssh/id_ed25519.pub`).
3. Kies **Add server**:
   - **Locatie:** Duitsland of Finland (EU).
   - **Image:** Ubuntu 24.04.
   - **Type:** een klein shared-vCPU-type met 2 vCPU en 4 GB geheugen is ruim genoeg. Check de actuele typen en prijzen bij het aanmaken.
   - **Networking:** IPv4 en IPv6.
   - **SSH key:** die van stap 2. **Backups:** aan.
4. *Optioneel:* zet een **Firewall** in de Cloud Console met alleen inkomend 22, 80 en 443. De server zet ook zelf een firewall aan.
5. Zet bij je DNS-beheerder een **A-record**, en een **AAAA-record** voor IPv6, van het domein naar het IP van de server. Doe dit vóór stap 3, anders kan het SSL-certificaat niet worden aangevraagd.

## 2. Lokaal klaarzetten

1. Zet `config/project` en `composer.lock` in git. De deploy haalt de code van GitHub en heeft die bestanden nodig:
   ```bash
   ddev craft project-config/write
   git add config/project composer.lock && git commit -m "Projectconfiguratie en composer.lock" && git push
   ```
2. Maak de database-export en de uploads-zip:
   ```bash
   bash scripts/release.sh
   ```
   Je gebruikt daarvan `build/pzp-toolbox-V1.0-database.sql` en `build/pzp-toolbox-V1.0-uploads.zip`. De site-zip is voor deze route niet nodig.

## 3. Server inrichten

```bash
# vanaf je eigen computer: de serverscripts naar de server zetten
scp -r scripts/server root@<ip>:/root/pzp-server
ssh root@<ip>
cd /root/pzp-server
DOMEIN=<domein> EMAIL=<jouw e-mail> bash inrichten.sh
# met www erbij:  WWW=ja DOMEIN=<domein> EMAIL=<e-mail> bash inrichten.sh
```

Halverwege toont het script een **deploy key**. Voeg die toe bij **github.com/artikaas/pzp-toolbox > Settings > Deploy keys > Add deploy key**, zonder schrijfrechten, en druk daarna op Enter. De server kan dan de privérepo lezen, en niets anders.

Het script doet daarna dit:
- maakt de database en de gebruiker aan
- zet de gegevens in `/root/pzp-toolbox-gegevens.txt`
- schrijft `.env` met een nieuwe security key
- zet Nginx en de wachtrij-dienst klaar
- zet de nachtelijke back-up klaar
- vraagt het SSL-certificaat aan, als de DNS al klopt

Vanaf nu log je in als `ssh pzp@<domein>`. Root-login met een wachtwoord staat uit.

## 4. Inhoud overzetten en eerste deploy

```bash
# vanaf je eigen computer
scp build/pzp-toolbox-V1.0-database.sql build/pzp-toolbox-V1.0-uploads.zip pzp@<domein>:~

# op de server, als pzp
mysql < ~/pzp-toolbox-V1.0-database.sql      # gebruikt ~/.my.cnf
cd /var/www/pzp-toolbox/web && unzip -q ~/pzp-toolbox-V1.0-uploads.zip && cd ..
bash scripts/server/deploy.sh
```

## 5. Mail

Hetzner Cloud blokkeert uitgaande mail op poort 25 en 465. Gebruik een SMTP-dienst op poort **587**, bijvoorbeeld de mailserver van het domein of een transactionele maildienst. Vul in `/var/www/pzp-toolbox/.env` in:
```
SMTP_HOST=...
SMTP_PORT=587
SMTP_USERNAME=...
SMTP_PASSWORD=...
SYSTEM_EMAIL=noreply@<domein>
```
Daarna `sudo systemctl reload php8.3-fpm`. Zet SPF en DKIM voor het domein op de maildienst en verstuur een testmail via **Settings > Email** in het CP. Wachtwoordherstel loopt via mail, dus zonder SMTP komt dat niet aan.

## 6. Controleren

- `https://<domein>` werkt en `http` stuurt door naar `https`. Bekijk het wiel, de panelen, de video's en de tooltips, ook op je telefoon.
- Log in op `/admin`. **Utilities > System Report** toont PHP 8.3, MySQL 8 en geen ontbrekende extensies.
- `systemctl status craft-queue` staat op *active (running)*.
- `sudo -u pzp /usr/local/bin/pzp-backup` werkt en zet twee bestanden in `~/backups`.
- `certbot renew --dry-run` werkt; het certificaat verlengt dan zelf.

## Na de livegang

- **Code-update:** push naar `main` en draai op de server, als pzp, `cd /var/www/pzp-toolbox && bash scripts/server/deploy.sh`.
- **Contentmodel aanpassen:** op productie staan velden en secties op slot. Werk zo:
  1. Haal de productiedatabase lokaal op: `scp pzp@<domein>:~/backups/db-<datum>.sql.gz .`, dan `ddev import-db --file=…`.
  2. Pas lokaal het model aan.
  3. Commit `config/project` en push.
  4. Draai de deploy; `craft up` voert de wijziging door.
- **Craft-updates:** draai lokaal `ddev composer update`, test, commit `composer.lock` en draai de deploy.
- **Serverupdates:** beveiligingsupdates gaan vanzelf. Draai af en toe `apt upgrade` en herstart als dat gevraagd wordt.
- **Back-ups:** de nachtelijke back-up staat op dezelfde server. Kopieer `~/backups` regelmatig naar een andere plek (bijvoorbeeld een Hetzner Storage Box) en houd Hetzner Backups aan.
- **Logs:**
  - Nginx: `/var/log/nginx/pzp-toolbox.error.log`
  - PHP: `/var/log/php8.3-fpm-pzp.log`
  - Craft: `storage/logs/`
  - Wachtrij: `journalctl -u craft-queue`

Licenties, rechten en privacy: zie het laatste deel van [livegang-hetzner.md](livegang-hetzner.md). Die punten gelden hier ook.
