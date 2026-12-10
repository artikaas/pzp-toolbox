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
| Beveiliging | Twee firewalls (Hetzner Cloud Firewall en ufw op de server, beide alleen 22, 80, 443 inkomend), SSH alleen met sleutel, fail2ban, automatische beveiligingsupdates, deploy key met alleen leesrechten. Zie [Firewall](#firewall) |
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
| `cloud-config.yaml` | Optioneel, voor het veld Cloud config bij het aanmaken: updates en firewall vanaf de eerste minuut |
| `controle-uitgaand.sh` | Controleert updates, GitHub, Let's Encrypt, mail en het certificaat. Draait ook na elke deploy |

## 1. Server aanmaken (Hetzner Cloud Console)

1. Maak een project aan, bijvoorbeeld **PZP-toolbox**.
2. Voeg onder **Security > SSH keys** je publieke SSH-sleutel toe (`~/.ssh/id_ed25519.pub`).
3. Kies **Add server**:
   - **Locatie:** Duitsland of Finland (EU).
   - **Image:** Ubuntu 24.04.
   - **Type:** een klein shared-vCPU-type met 2 vCPU en 4 GB geheugen is ruim genoeg. Check de actuele typen en prijzen bij het aanmaken. Met minder geheugen (bijvoorbeeld 1 of 2 GB) werkt het ook, maar langzamer bij een deploy; `inrichten.sh` zet dan 2 GB swap aan. Opschalen kan later via **Rescale** in de Cloud Console.
   - **Networking:** IPv4 en IPv6.
   - **SSH key:** die van stap 2. **Backups:** aan.
   - **Cloud config:** mag leeg blijven, want `inrichten.sh` richt alles in. Wil je dat de server vanaf de eerste minuut bijgewerkt en dicht is, plak dan de inhoud van `scripts/server/cloud-config.yaml` in dit veld.
4. Maak de **Hetzner Cloud Firewall** aan en koppel hem aan de server, precies zoals in [Firewall > Laag 1](#laag-1-hetzner-cloud-firewall-cloud-console).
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
# SSH alleen vanaf vaste adressen (zie Firewall > Laag 2):
#   SSH_VAN="<kantoor-IPv4>/32,<kantoor-IPv6>/64" DOMEIN=<domein> EMAIL=<e-mail> bash inrichten.sh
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

**Nog geen domein?** Gebruik dan het IP-adres van de server als `DOMEIN`:
```bash
DOMEIN=<ip> EMAIL=<e-mail> bash inrichten.sh
```
De site draait dan op `http://<ip>`, zonder certificaat. Dat is goed genoeg om te testen; deel dat adres niet. Is het domein er:
1. Zet het A-record (en AAAA-record) op het IP van de server en wacht tot `dig +short <domein>` dat IP geeft.
2. Draai het script opnieuw, als root: `cd /root/pzp-server && DOMEIN=<domein> EMAIL=<e-mail> bash inrichten.sh`. Dat zet Nginx op het domein, past `PRIMARY_SITE_URL` in `.env` aan en vraagt het certificaat aan. De database, `.env` en de code blijven staan.
3. Leeg daarna de cache, als pzp: `cd /var/www/pzp-toolbox && php craft clear-caches/all`.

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
- De firewall klopt: zie [Controleren van buitenaf](#controleren-van-buitenaf).

## Firewall

De server heeft twee firewalls met dezelfde regels. Zo blijft de server dicht als er in één van de twee iets misgaat.

1. **Laag 1, de Hetzner Cloud Firewall:** filtert het verkeer al vóór de server. Gratis, en je beheert hem in de Cloud Console.
2. **Laag 2, ufw op de server:** stelt `inrichten.sh` zelf in.

Daarnaast blokkeert **fail2ban** adressen die te vaak een verkeerde SSH-login proberen. MySQL luistert alleen op `127.0.0.1` en staat dus nooit open naar buiten.

Open naar buiten staan alleen deze poorten:

| Poort | Waarvoor | Van wie |
| --- | --- | --- |
| TCP 22 | SSH: beheer, deploy en back-ups ophalen | Bij voorkeur alleen vaste adressen (kantoor). Anders iedereen, met snelheidslimiet en fail2ban |
| TCP 80 | http: aanvragen en verlengen van het SSL-certificaat (Let's Encrypt), daarna doorsturen naar https | Iedereen. **Niet dichtzetten**, anders verloopt het certificaat |
| TCP 443 | https: de site en het CP | Iedereen |
| ICMP | ping, handig bij storingen | Iedereen (optioneel) |

Alles wat de server zelf opvraagt mag naar buiten: updates (apt), GitHub, Let's Encrypt, de SMTP-dienst op 587 en de Vimeo-voorbeeldbeelden.

### Laag 1: Hetzner Cloud Firewall (Cloud Console)

Maak de firewall aan **vóór** je `inrichten.sh` draait, en zet SSH vanaf je eigen adres er meteen in. Anders sluit je jezelf buiten.

1. Zoek je eigen publieke adressen op, bijvoorbeeld via `curl -4 ifconfig.me` en `curl -6 ifconfig.me` op kantoor. Een thuisadres verandert soms; gebruik daarom bij voorkeur het vaste kantooradres.
2. Ga in de Cloud Console naar je project, dan **Firewalls > Create Firewall**. Noem hem `pzp-toolbox`.
3. Zet bij **Inbound** precies deze regels. Kies bij Source IPs uit de lijst of typ de adressen:

   | Beschrijving | Sources | Protocol | Port |
   | --- | --- | --- | --- |
   | SSH | `<kantoor-IPv4>/32` en `<kantoor-IPv6>/64`, of *Any IPv4* en *Any IPv6* als je vanaf wisselende plekken werkt | TCP | 22 |
   | HTTP | Any IPv4 (`0.0.0.0/0`), Any IPv6 (`::/0`) | TCP | 80 |
   | HTTPS | Any IPv4 (`0.0.0.0/0`), Any IPv6 (`::/0`) | TCP | 443 |
   | Ping | Any IPv4, Any IPv6 | ICMP | (leeg) |

   Alle andere binnenkomende verbindingen blokkeert Hetzner standaard.
4. **Outbound:** het advies is deze leeg te laten. Zonder uitgaande regels mag de server alles naar buiten. Wil je het verkeer naar buiten toch beperken, gebruik dan precies de set in [Optioneel: uitgaand verkeer beperken](#optioneel-uitgaand-verkeer-beperken). Eén regel vergeten blokkeert al het andere, ongemerkt.
5. Kies bij **Apply to** de server, en daarna **Create Firewall**.
6. Test vanaf je eigen computer: `ssh root@<ip>` moet werken. Lukt dat niet, dan klopt de SSH-regel niet. Pas hem aan; de regels gaan direct in.

De firewall is stateful: antwoorden op verbindingen die de server zelf opent, komen gewoon binnen.

### Optioneel: uitgaand verkeer beperken

**Advies: niet doen.** Een filter op uitgaand verkeer helpt alleen als iemand al binnen is. Dan blokkeert het software die via ongebruikelijke poorten naar buiten wil, zoals een cryptominer of botnet. Maar poort 443 moet open blijven voor updates, GitHub, Let's Encrypt en Vimeo, en een aanvaller gebruikt gewoon die poort. Filteren op adres kan niet zinvol: de Hetzner-firewall werkt met IP-adressen, niet met domeinnamen, en de adressen van GitHub, npm en Ubuntu veranderen. Vergeet je een regel, dan gaat er ongemerkt iets mis: het certificaat verloopt, de updates stoppen of de mail komt niet aan.

Wil je het toch? Filter dan **alleen op poort**. Zet bij de Hetzner Cloud Firewall onder **Outbound** precies deze regels, elk met als bestemming *Any IPv4* (`0.0.0.0/0`) en *Any IPv6* (`::/0`):

| Beschrijving | Protocol | Port | Nodig voor |
| --- | --- | --- | --- |
| DNS | TCP | 53 | Domeinnamen opzoeken (grote antwoorden) |
| DNS | UDP | 53 | Domeinnamen opzoeken |
| NTP | UDP | 123 | Klok gelijk houden. Een scheve klok laat https en certificaten falen |
| HTTP | TCP | 80 | Ubuntu-updates (pakketbron) |
| HTTPS | TCP | 443 | GitHub, Composer, npm, NodeSource, Let's Encrypt, Vimeo-voorbeeldbeelden |
| SSH | TCP | 22 | Code ophalen van GitHub met de deploy key |
| SMTP | TCP | 587 | Mail via de SMTP-dienst |
| Ping | ICMP | (leeg) | Storingen opsporen |

Antwoorden aan bezoekers van de site hebben geen uitgaande regel nodig. De firewall is stateful en laat het antwoord op een toegestane binnenkomende verbinding altijd door.

Verander je iets aan deze regels, controleer dan **meteen** op de server:
```bash
cd /var/www/pzp-toolbox && bash scripts/server/controle-uitgaand.sh
```
Het script geeft per onderdeel *goed* of *MIS*:
- DNS en de klok (NTP)
- de Ubuntu-pakketbron, en of de automatische updates de afgelopen 3 dagen liepen
- GitHub (https en ssh), Packagist, npm, Let's Encrypt en Vimeo
- de SMTP-server uit `.env`
- hoeveel dagen het certificaat nog geldig is. Minder dan 20 dagen betekent dat verlengen niet lukt

`deploy.sh` draait deze controle ook na elke deploy. Werkt er iets niet, dan meldt de deploy dat aan het eind; de site is dan wel bijgewerkt.

Terug naar alles open: verwijder alle Outbound-regels in de Cloud Console. Zonder regels mag weer alles naar buiten.

### Laag 2: ufw op de server

`inrichten.sh` zet ufw zo:

```bash
ufw default deny incoming
ufw default allow outgoing
ufw limit 22/tcp            # of, met SSH_VAN: ufw allow from <adres> to any port 22 proto tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable
```

- `ufw limit` blokkeert een adres dat binnen 30 seconden 6 of meer keer verbinding maakt met SSH.
- Met `SSH_VAN="<kantoor-IPv4>/32,<kantoor-IPv6>/64"` staat SSH alleen voor die adressen open. Zet in laag 1 dan dezelfde adressen.
- IPv6 staat aan (`IPV6=yes` in `/etc/default/ufw`), zodat de regels ook voor IPv6 gelden.
- Draai je het script opnieuw met andere `SSH_VAN`-waarden, dan vervangt het de oude SSH-regels.

Controleer na het inrichten met `sudo ufw status verbose`. Je hoort ongeveer dit te zien:
```
Status: active
Default: deny (incoming), allow (outgoing), deny (routed)
22/tcp        LIMIT IN    Anywhere        # SSH, max 6 pogingen per 30 s
80/tcp        ALLOW IN    Anywhere        # http: certificaat en doorverwijzing
443/tcp       ALLOW IN    Anywhere        # https
(en dezelfde drie regels met (v6))
```

Een adres toevoegen of weghalen doe je later met de hand:
```bash
sudo ufw allow from <nieuw-adres> to any port 22 proto tcp comment 'SSH beheer'
sudo ufw status numbered
sudo ufw delete <nummer>
```
Pas in dat geval ook laag 1 aan.

### fail2ban

Instellingen in `/etc/fail2ban/jail.d/pzp.local`:
- **sshd:** na 5 mislukte logins binnen 10 minuten is het adres 1 uur geblokkeerd.
- **recidive:** wie op één dag vaker geblokkeerd wordt, is een week geblokkeerd.

Handige commando's:
```bash
sudo fail2ban-client status sshd                    # geblokkeerde adressen
sudo fail2ban-client set sshd unbanip <adres>       # jezelf of een collega vrijgeven
```

### Controleren van buitenaf

Vanaf je eigen computer, niet vanaf de server:
```bash
nc -vz -w 3 <ip> 22      # open (alleen vanaf toegestane adressen als SSH_VAN of laag 1 beperkt is)
nc -vz -w 3 <ip> 80      # open
nc -vz -w 3 <ip> 443     # open
nc -vz -w 3 <ip> 3306    # moet mislukken: MySQL is niet bereikbaar
curl -sI http://<domein> | head -3    # 301 naar https://
```
Op de server zelf laat `sudo ss -tlnp` zien dat alleen 22, 80 en 443 op alle adressen luisteren, en MySQL (3306) op `127.0.0.1`.

### Buitengesloten?

1. Ga in de Cloud Console naar de server, dan **Firewalls**, en zet SSH tijdelijk op Any IPv4 en IPv6. Of koppel de firewall even los.
2. Komt je SSH er daarna nog niet door, dan blokkeert ufw of fail2ban je. Open dan in de Cloud Console bij de server de **Console** (het schermpje rechtsboven): dat is een scherm direct op de server, buiten de firewall om.
3. Root heeft geen wachtwoord, omdat je met een sleutel inlogt. Stel daarom eerst bij **Rescue > Reset root password** een wachtwoord in en log daarmee in op de Console.
4. Herstel daar de regel met `ufw allow from <jouw-adres> to any port 22 proto tcp`, of geef jezelf vrij met `fail2ban-client set sshd unbanip <jouw-adres>`.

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
