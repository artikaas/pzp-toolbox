# Changelog pzp-toolbox

## V1.1.3 (CKEditor-instellingen mee naar de server)
- De CKEditor 5-migratie zet de werkbalkopties en CSS van de tekstvelden in `config/ckeditor/Standaard.json` en `Standaard.css`. `release.sh` neemt die map nu mee en stopt als een veld naar een bestand verwijst dat ontbreekt. Zonder die bestanden mist de stijl Lastig woord in de editor.

## V1.1.2 (hulpmiddelen gelijk)
- Stappaneel: de kop Hulpmiddelen en video's is weg; het paneel begint met de eerste groep (opmaak van de groepskoppen zoals in V1.0).
- Alle hulpmiddelkaarten even hoog (desktop): ruimte voor 3 regels titel plus de regel met doelgroep en label. Langere titels stoppen na 3 regels met een beletselteken; de volledige titel staat in de tooltip.

## V1.1.1 (werkwijzen in de navbar)
- Werkwijze per sector heeft een eigen knop in de navbar, naast Menu. Die opent een zijpaneel zo breed als het menu met de werkwijzen van alle stappen. Ook bereikbaar via het menu, onder Over de toolbox.
- Voordat je begint is weer één kolom, zonder zijbalk.
- Mobiel: beide knoppen als icoon (onder 420 px), de werkwijzeknop als icoon tot 760 px. De volledige naam staat in aria-label en title.

## V1.1 (paneel zonder informatieblad, werkwijzen bij Voordat je begint, CKEditor 5)
- Stappaneel: het tabblad Informatie is weg. Het paneel toont meteen de hulpmiddelen, controlelijsten en video's, met de rolverdeling in een zijbalk rechts. Doel en achtergrond worden niet meer getoond; de velden blijven bestaan.
- Voordat je begint: zijbalk rechts met de werkwijzen per sector van alle stappen (dubbele één keer). Zonder werkwijzen: het werkwijzedocument uit de global Toolbox.
- Craft naar ^5.12.2 en CKEditor naar ^5.11.0. Schema werkt met beide CKEditor-versies: bij 5.x staan werkbalk, opties en CSS op het veld zelf.
- Herstel: de ster met uitroepteken in de kop van Voordat je begint en in het menu heeft zijn achtergrond terug (sinds V0.14 kwijt).
- Herstel mobiel: brede tabellen scrollen binnen hun eigen vak, lange koppen breken af, het paneel valt niet meer half buiten beeld bij een zichtbare scrollbalk.

## V1.0.5 (kleine server)
- `inrichten.sh` zet 2 GB swap aan op servers met minder dan ~3,5 GB geheugen, zodat npm, Vite en MySQL niet vastlopen.

## V1.0.4 (zonder domein)
- `inrichten.sh` werkt ook met een IP-adres als DOMEIN: site op http, zonder certificaat. Later opnieuw draaien met het domein zet Nginx, PRIMARY_SITE_URL en het certificaat goed; de rest blijft staan.

## V1.0.3 (uitgaand verkeer)
- Optionele set uitgaande firewallregels (alleen op poort: 53, 123, 80, 443, 22, 587, ICMP) in `docs/server-hetzner-cloud.md`, met het advies om outbound leeg te laten en waarom.
- `scripts/server/controle-uitgaand.sh`: controleert DNS, klok, pakketbron en automatische updates, GitHub (https en ssh), Packagist, npm, Let's Encrypt, Vimeo, SMTP en de geldigheid van het certificaat. Draait aan het eind van elke deploy.

## V1.0.2 (firewall)
- Firewall uitgewerkt in `docs/server-hetzner-cloud.md`: Hetzner Cloud Firewall met exacte regels (inkomend 22, 80, 443, ICMP; uitgaand leeg), ufw op de server, fail2ban, controles van buitenaf en wat te doen als je jezelf buitensluit.
- `inrichten.sh`: ufw met expliciete standaardregels, IPv6 aan, SSH met snelheidslimiet of alleen vanaf vaste adressen (`SSH_VAN`), fail2ban met sshd- en recidive-jail.

## V1.0.1 (serverinrichting Hetzner Cloud)
- `docs/server-hetzner-cloud.md` en `scripts/server/`: volledige inrichting van een eigen Hetzner Cloud-server (Ubuntu 24.04, Nginx, PHP 8.3-FPM, MySQL 8, Node 22, Let's Encrypt, firewall, fail2ban, automatische updates, wachtrij als dienst, nachtelijke back-up, deploy key) en een deployscript.
- Mail via SMTP uit `.env` (`SMTP_HOST` enz., config/app.php), nodig op Hetzner Cloud waar poort 25 en 465 dicht zitten. Zonder `SMTP_HOST` verandert er niets.
- De site zelf is gelijk aan V1.0.

## V1.0 (klaar voor livegang op Hetzner Webhosting)
- `scripts/release.sh` maakt in build/ de zip van de site (met vendor/ en web/dist/), de database omgezet voor MariaDB en een zip van de uploads.
- `docs/livegang-hetzner.md`: stappenplan voor konsoleH (PHP, startmap web, database, SSL), uploaden met en zonder SSH, controles, cronjob, werkwijze na de livegang, licenties.
- `web/.htaccess` voor Apache: https afdwingen, verborgen bestanden blokkeren, beveiligingsheaders, lange cache voor de build en fonts, compressie. Vangnet-`.htaccess` voor de hoofdmap (stuurt alles naar web/).
- `.env.example.production` voor Hetzner, met updates en de Powered by-header uit.

## V0.19 (hulpmiddelen, knoppen, opruimen)
- Hulpmiddelen: titel, meta (doelgroep, i, label) en pijl op één regel. Bij uitvouwen faden de doelgroep, de i en het label uit en klapt de omschrijving open over de volle breedte; titel en pijl blijven staan. In smalle kaarten staat de meta onder de titel en klapt de omschrijving op die plek open.
- Niets steekt meer buiten een knop: de pijl blijft in de kaart, de gereedschapskist past in 'Bekijk alle tools' en in de balk onder de stap.
- Video's staan onder de hulpmiddelen (geen eigen tabblad meer); het tabblad heet 'Hulpmiddelen en video's'.
- Opgeruimd: het oude veld Checklist en het type Checklist, de labels Lees meer, Toolbox en Tabblad Video's, vier ongebruikte iconen en ongebruikte CSS. In de YAML weggehaald; in een bestaande site verwijder je ze in het CP (zie de stappen in de oplevering).

## V0.18 (navbar, tooltip, video's)
- Navbar volgens Figma V0.5: witte balk, PZP in aubergine, toolbox in roze, menuknop met het icoon voor de tekst.
- Lastig woord: stippellijn in plaats van kringellijn; de tooltip staat rechtsonder het woord (klapt naar links als er rechts geen ruimte is). Ook in de editor een stippellijn.
- Video's: nieuw tabblad Video's in het paneel van een stap, naast Hulpmiddelen. Per stap categorieën met video's (titel, YouTube- of Vimeo-link, optioneel eigen voorbeeldbeeld). Het tabblad verschijnt alleen als er video's zijn.
  - Geen cookies tot de klik: de kaart toont alleen het voorbeeldbeeld (i.ytimg.com of i.vimeocdn.com). Pas bij een klik laadt de speler, via youtube-nocookie.com of Vimeo met dnt=1, in een eigen venster boven het paneel. Sluiten met Terug, Esc of naast de speler; de video stopt dan.
  - Vimeo-voorbeeldbeelden haalt Craft één keer op via oEmbed en bewaart ze 30 dagen (Twig-functie `video()`).
- Nieuw in het contentmodel (alleen toevoegingen): velden videogroepen, videos, videoLink, videoBeeld, tabVideos; typen Video en Categorie video's; tab "Paneel: Video's" op de stap. Draai `ddev craft site/setup/schema`; bestaande inhoud blijft staan.

## V0.17 (feedback projectcoördinator)
- Kop in het wiel: 'Tijdig spreken over *wensen, waarden en behoeften*' (seed en standaardtekst).
- Panelen sluiten met een knop 'Terug' in plaats van een kruisje.
- Lastige woorden: markeer in een rijke-tekstveld een woord of afkorting met de stijl 'Lastig woord' (stijlmenu in CKEditor). Staat het woord in Begrippen met een uitleg, dan krijgt het op de site een kringellijn en een tooltip. Zonder uitleg geen kringel. De automatische herkenning van afkortingen is vervangen door deze markering; in de seed zijn HIS, EPD en ECD gemarkeerd.
- `site/setup/schema` vult een bestaande CKEditor-config aan (stijlmenu, stijl, CSS voor de editor) zonder iets weg te halen.

## V0.16 (review tegen Figma V0.5)
- Stap 1 volgens Figma V0.5: 'Met wie?' en 'Wanneer?' met de korte opsommingen en de tips uit het ontwerp; de extra doelgroep uit de feedbacksheet (opmerking Ester) staat eronder in dezelfde zinsbouw: 'Bij iemand met toenemende kwetsbaarheid op hogere leeftijd'. Verbeterd ten opzichte van Figma: 'risicio', 'patient' en 'euthanasie- verklaring'.
- Stap 2: 'Voorbereiding van de patiënt' als opsomming, zoals in Figma.
- Vaste teksten uit het ontwerp hebben een standaardwaarde in de templates (labels, PZP / toolbox, kop, subtitel). Is een veld in Craft leeg, bijvoorbeeld omdat de V0.14-velden nog niet gevuld zijn, dan staat de tekst uit Figma er toch.
- Footer: zonder logo in de global Footer toont de footer het ZZSD-logo uit Figma (templates/_svg/zzsd-logo.svg).
- Nieuw commando `php craft site/setup/bestanden`: zet ontbrekende bestanden uit seed/bestanden terug (bijvoorbeeld het footerlogo na een nieuwe clone). Entries en globals blijven staan. De seed doet dit voortaan ook.

## V0.15 (feedback Kurt 8 december)
- Wiel: lijnen tussen kaart en stapnummer precies horizontaal, van de kaartrand naar het midden van het nummer.
- Wiel: segmenten wippen niet meer op bij aanwijzen, ze veranderen alleen van kleur.
- Stapkaarten zweven omhoog bij aanwijzen, met een kleinere, hardere schaduw.
- Stappen vullen op desktop (vanaf 1025 px) het scherm onder de navbar. Past een stap niet, dan schalen alle stappen evenveel mee (minimaal 68 procent); op lage schermen is de witruimte in de stap kleiner. Nieuwe module `stappen.js`.
- Footer: regel 'De PZP-Tool is geïnspireerd door …' weg (seed: onderschrift leeg).
- Referenties: PZP-Tool van Netwerk Palliatieve Zorg Zuidoost-Brabant (pzptool.nl) toegevoegd als inspiratie voor het concept.

## V0.14 (Redesign V0.5 en feedbackronde)
- Wiel en stapkaarten volgens Figma Redesign V0.5: nieuw wiel (5 segmenten in de stapkleuren), kaarten met rolicoontjes en een zijpaneel 'Bekijk alle tools' dat het paneel op Hulpmiddelen opent. Het wiel schaalt nog steeds mee met de schermhoogte.
- Stapblok volgens V0.5: witte kaart, Tips en legenda rechts, balk onder elke stap ('Meer leren over ...? Bekijk de tools in de toolbox.') die het paneel op Hulpmiddelen opent. Lees meer en de kleine gereedschapskist zijn weg; tabblad Informatie blijft.
- Uitleg toolbox: nieuwe badge linksonder (opent Voordat je begint).
- Nieuwe rol Patiënt (oranje), bij elke stap als eerste. Rollen kunnen ook per hulpmiddel (veld Doelgroep); de verdeling volgt nog.
- Checklist wordt Controlelijst: eigen sectie Controlelijsten, te koppelen aan meerdere stappen (staat bij stap 1 en 5 onder Hulpmiddelen).
- Begrippen: eigen sectie met uitleg; afkortingen in de tekst krijgen een uitleg bij aanwijzen of tikken (HIS, EPD, ECD gevuld; MDO, PTO en PaTz nog leeg).
- Hulpmiddelen met een video (mp4 of YouTube/Vimeo) krijgen het label Video.
- Teksten uit de feedbacksheet: 'verkennen' in de lopende tekst (titels houden Exploreren), extra doelgroep bij stap 1, Surprise Question en PZP in het MDO/PaTz omgedraaid, drie hulpmiddelen bij stap 2, stap 4 zonder systeemnamen en met de film over digitale gegevensuitwisseling.
- Velden Lees meer, Toolbox-label en Checklist (op de stap) worden niet meer gebruikt; ze blijven bestaan zolang er inhoud in staat.
- Prototype-scripts werken nu ook in een map met een spatie in de naam (`prototype:serve` stopte daar zonder melding).
- Nieuw in het contentmodel: velden toolboxVraag, uitleg, uitlegLabel, bekijkTools, bandVraag, bandTekst, doelgroep, controlelijsten; secties Controlelijsten en Begrippen; kleur oranje. Draai `ddev craft site/setup/schema`.

## V0.13
- Stappen zijn losse entries in de sectie Stappen (structure, één niveau) in plaats van een Matrix op de toolbox; de toolbox laadt de eerste vijf in de volgorde van de structuur. Vraagt een schone installatie (zie README).
- Gereedschapskist terug naast Lees meer (120 px), zodat lange tips het blok niet meer oprekken.
- Tabblad Hulpmiddelen weer met het witte lijnicoon.
- Geen scrollen op de achtergrond zolang een paneel open is (scrollbalkruimte blijft staan).
- Rolverdeling: meer ruimte tussen de punten.

## V0.12 (B3: templates en frontend)
- Templates uit prototype V0.10 overgezet naar de Craft-API: `_entries/home`, `_components/wiel`, `stapblok`, `paneel-stap`, `paneel-voordat`, `paneel-menu`, `checklist`, `linkrij`; header en footer vervangen.
- Startertemplates die niet gebruikt worden weggehaald (blokken, pagina, artikel, hero, kaarten).
- CSS: tokens van de toolbox in `@theme` (De Bron-namen blijven bestaan), componenten uit het prototype in `@layer components`; preflight van Tailwind blijft aan, lijsten krijgen hun opsommingsteken expliciet. Koppen krijgen hun lettertype per component.
- JavaScript als modules: `panelen.js`, `wiel.js`, `checklist.js`, `navbar.js` (menu, reveal, video en contactformulier weg).
- Fonts in `web/fonts`, ster en ballonpunt in `src/assets` (via Vite).
- Prototype via de mock en Twing van De Bron: geen fouten, geen kapotte links, geen JavaScript-fouten.

## V0.11 (B2: contentmodel en seed)
- Project gestart vanuit De Bron V1.0 (zie CHANGELOG-starter.md).
- `contentmodel.yaml` volgens de blokkenspecificatie: singles Toolbox en Voordat je begint, sectie Rollen, stappen als Matrix (vast op vijf), globals Algemeen, Toolbox, Labels en Footer.
- `seed/content.json` gegenereerd uit prototype V0.10 met `scripts/prototype-naar-seed.py`; teksten letterlijk.
- Footertekst: 'is geïnspireerd door' in plaats van 'is een product van' (besluit Kurt).
- Prototype V0.10 bewaard in `archief/prototype-v0.10` als bron voor de templates (B3).

## V0.1 tot en met V0.10
- Statisch prototype (twig.js en Tailwind-CLI), zie `archief/prototype-v0.10/docs/afwijkingen.md`.
