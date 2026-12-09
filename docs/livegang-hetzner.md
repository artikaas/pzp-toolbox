# Livegang op Hetzner Webhosting

Stappenplan voor de PZP-toolbox op Hetzner Webhosting, beheerd via konsoleH. Eigen Hetzner Cloud-server? Zie [server-hetzner-cloud.md](server-hetzner-cloud.md). De inhoud is lokaal in ddev ingevoerd en gaat in één keer mee: code, database en uploads.

**Pakket:** Webhosting **L** of hoger raden we aan. Alleen vanaf L heb je SSH; daarmee importeer je de database en draai je `craft up` en een cronjob. Met M lukt het ook, maar dan doe je alles via konsoleH, phpMyAdmin en het Craft-CP. Check de actuele pakketten op hetzner.com.

## 1. Lokaal klaarzetten

1. Controleer de inhoud in het lokale CP. Na de livegang beheer je de inhoud alleen nog op de server, want de lokale database loopt dan achter.
2. Zet de projectconfiguratie en `composer.lock` in git. Dat is nodig om later updates te kunnen deployen:
   ```bash
   ddev craft project-config/write
   git add config/project composer.lock
   git commit -m "Projectconfiguratie en composer.lock voor de livegang"
   git push
   ```
3. Maak de releasebestanden:
   ```bash
   bash scripts/release.sh
   ```
   In `build/` staan daarna drie bestanden:
   - `pzp-toolbox-V1.0.zip`: de site, met `vendor/` en `web/dist/`, zonder `.env`
   - `pzp-toolbox-V1.0-database.sql`: de database, al omgezet voor MariaDB, die Hetzner gebruikt
   - `pzp-toolbox-V1.0-uploads.zip`: beelden, logo's en documenten
4. Maak een nieuwe security key voor productie:
   ```bash
   php -r "echo bin2hex(random_bytes(32)), PHP_EOL;"
   ```

## 2. konsoleH instellen

| Wat | Waar in konsoleH | Waarde |
| --- | --- | --- |
| PHP-versie | Einstellungen > PHP | 8.3 of hoger (Craft 5 vraagt minimaal 8.2) |
| PHP-instellingen | Einstellungen > Konfiguration > PHP-Konfiguration | `memory_limit` 256M, `max_execution_time` 120, `upload_max_filesize` en `post_max_size` 32M, `allow_url_fopen` aan (nodig voor Vimeo-voorbeeldbeelden en de update-check van Craft) |
| Startmap | Einstellungen > Konfiguration > Serverkonfiguration (.htaccess) > Startverzeichnis | `web` |
| Database | Datenbanken > MySQL | Nieuwe database. Noteer server, naam, gebruiker en wachtwoord |
| SSL | SSL-Manager (of bij de domeininstellingen) | Certificaat voor het domein aanzetten **voordat** de site live gaat. De site stuurt alles door naar https |

De menunamen in konsoleH kunnen iets afwijken. Zoek op de Duitse termen hierboven.

## 3. Bestanden uploaden

Het project komt in `public_html`, en de startmap wijst naar `public_html/web`. Daardoor zijn `.env`, `vendor`, `storage` en `config` niet via de browser te bereiken. Als extra vangnet stuurt een `.htaccess` in `public_html` alles naar `web/`.

**Met SSH (L en hoger)**
```bash
# zip, sql en uploads eerst via SFTP naar je homemap zetten
cd ~/public_html
unzip -q ~/pzp-toolbox-V1.0.zip
cp -a pzp-toolbox/. . && rm -rf pzp-toolbox
cp .env.example.production .env
nano .env   # database, PRIMARY_SITE_URL en CRAFT_SECURITY_KEY invullen
mysql -h <server> -u <gebruiker> -p <database> < ~/pzp-toolbox-V1.0-database.sql
cd web && unzip -q ~/pzp-toolbox-V1.0-uploads.zip && cd ..
php83 craft up
php83 craft clear-caches/all
```

**Zonder SSH (M)**
1. Pak de zip lokaal uit. Upload de **inhoud** van de map `pzp-toolbox` via SFTP naar `public_html`. Vergeet de verborgen bestanden niet (`.htaccess`, `.env.example.production`).
2. Maak lokaal een `.env` van `.env.example.production`, vul hem in en upload hem naar `public_html`.
3. Importeer de `.sql` in phpMyAdmin (konsoleH > Datenbanken > phpMyAdmin > Importieren).
4. Pak de uploads-zip lokaal uit en upload de map `uploads` naar `public_html/web/`.
5. Open `https://<domein>/admin` en log in. Vraagt Craft om updates af te ronden, klik dan op **Finish up**.

## 4. Controleren

- Werkt de site op `https://<domein>`? Controleer het wiel, de stappen, de panelen, de video's, de lastige woorden en Uitleg toolbox, op desktop en op je telefoon.
- Log in op `/admin`. Ga naar **Utilities > System Report**: staan de PHP-versie, de database en de extensies goed? Craft heeft onder meer intl, mbstring, pdo_mysql, gd of imagick, zip, curl en openssl nodig.
- Kijk bij **Utilities > Project Config**. Staat er een melding, kies dan **Apply YAML Changes**.
- Ga naar **Settings > Email**. Vul als afzender een adres op het eigen domein in, bijvoorbeeld noreply@domein. Verstuur een testmail, want wachtwoordherstel loopt via mail.
- Doe een wachtwoordherstel met een redacteursaccount.
- Bekijk de bron van de pagina. Er mag geen `noindex` in staan (`CRAFT_DISALLOW_ROBOTS=false`).

## 5. Cronjob (alleen met SSH)

Craft voert taken in de wachtrij standaard uit bij een paginabezoek. Dat is genoeg voor deze site. Wil je het via cron doen, maak dan in konsoleH een cronjob aan die elke 5 minuten draait:
```
/usr/bin/php83 <volledig pad>/public_html/craft queue/run
```
Het volledige pad zie je via SSH met `pwd` in `public_html`.

## 6. Na de livegang

- **Inhoud** beheer je alleen nog in het CP op de server.
- **Velden en secties** zijn op productie op slot (`CRAFT_ALLOW_ADMIN_CHANGES=false`). Een wijziging in het contentmodel doe je zo:
  1. Haal lokaal eerst de productiedatabase op, met een export van de server en `ddev import-db`.
  2. Pas lokaal het model aan.
  3. Commit `config/project`.
  4. Upload de nieuwe code.
  5. Draai `php83 craft up`.
- **Code-updates** gaan via `bash scripts/release.sh`. Upload daarna **alleen** de nieuwe code, niet de database en niet de uploads, en draai `php83 craft up`.
- **Back-ups:** spreek af wie de database en `web/uploads` back-upt. Gebruik daarvoor de back-ups van Hetzner en **Utilities > Database Backup** in Craft.
- **Craft en plugin-updates** doe je lokaal (`ddev composer update`), test je daar en rol je uit met de stappen hierboven. Op productie staan updates uit (`CRAFT_ALLOW_UPDATES=false`).

## Licenties en rechten (voor de livegang)

- **Craft:** de editie hangt af van het aantal gebruikers in het CP. Solo is voor één beheerder; meerdere redacteuren vragen om Team of Pro. Controleer de actuele voorwaarden op craftcms.com en zet de licentie op het domein.
- **Fonts:** Campton en Railroad Gothic ATF staan als webfont in `web/fonts`. Daarvoor is een webfontlicentie voor dit domein nodig. Staat de GitHub-repository openbaar, zet hem dan op privé: de fontbestanden horen niet openbaar te staan.
- **Beelden:** controleer de rechten van de illustraties, de gereedschapskist en eigen video-voorbeeldbeelden.
- **Privacy:** de video's laden pas na een klik, zonder cookies (youtube-nocookie.com, Vimeo met `dnt=1`). Laat de privacyverklaring van OWDWS daar wel naar kijken.
- **Akkoord:** beeld gaat langs de creatief eindverantwoordelijke, copy langs de eindredactie.
