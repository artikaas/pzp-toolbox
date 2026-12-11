# Afwijkingen van de starter

Alles waarin dit project afwijkt van De Bron (Artica website-starter). Starterversie: zie CHANGELOG-starter.md (V1.0).

| Datum | Onderdeel | Wat is er anders en waarom | Herbruikbaar? | Naar starter? |
| --- | --- | --- | --- | --- |
| 2026-11-25 | Contentmodel | Geen blokken, pagina's en artikelen. De toolbox is één vaste pagina | nee | nee |
| 2026-11-25 | Contentmodel | Stappen als losse entries in een structure-sectie Stappen (één niveau), ingeladen op de toolbox; de template toont de eerste vijf | nee | nee |
| 2026-11-25 | Contentmodel | Sectie Rollen (label en kleur) als relatie bij elke stap | nee | nee |
| 2026-11-25 | Contentmodel | Volume Documenten en linkvelden met soort `asset` voor hulpmiddelen | ja | voorgesteld (seed en mock ondersteunen nog geen asset-links) |
| 2026-11-25 | CKEditor | Knop Tabel invoegen in de standaardconfiguratie (matrix rollen en verantwoordelijkheden als rijke tekst) | misschien | nee |
| 2026-11-25 | Plugins | Contact Form niet geïnstalleerd; het pakket blijft in composer.json omdat de module ernaar verwijst. Opruimen bij B4 met PHP-review | nee | nee |
| 2026-11-25 | Templates | Geen blokken; vaste templates voor wiel, stapblok, panelen, menu en checklist | nee | nee |
| 2026-11-25 | Component | Paneel (dialog met tabbladen, ankers en in- en uitschuiven via Tailwind `starting:`) | ja | voorgesteld |
| 2026-11-25 | Component | Linkrij met automatisch label en omschrijving bij aanwijzen | ja | voorgesteld |
| 2026-11-25 | Component | Interactieve checklist (alleen in de browser) | misschien | nee |
| 2026-11-25 | Component | Zwevende actieknop (de ster) met aandachtsanimatie | misschien | nee |
| 2026-11-25 | CSS | Basisregel h1 tot h4 zonder font-kop en font-bold: koppen krijgen hun lettertype per component | nee | nee |
| 2026-11-25 | JavaScript | Modules menu, reveal, video en contactformulier vervangen door panelen, wiel, checklist en navbar | nee | nee |
| 2026-11-25 | Seed | De Seeder herkent een Matrix-lijst alleen als het eerste item `velden` heeft; in de seed opgelost, in de starter beter de Seeder aanpassen | ja | voorgesteld (PHP, met review) |
| 2026-12-08 | Component | Wiel volgens Figma V0.5 als vaste SVG met absolute posities (1806 × 842) en schalen via `zoom`; vervangt de generator voor gelijke segmenten | nee | nee |
| 2026-12-08 | Component | Begrippen: uitleg bij afkortingen via JSON in de layout en een script dat de termen in de lopende tekst omzet naar tooltips | ja | voorgesteld |
| 2026-12-08 | Contentmodel | Secties Controlelijsten en Begrippen (channels); controlelijsten als relatie op de stap | nee | nee |
| 2026-12-08 | Contentmodel | Velden leesMeer, toolboxLabel en checklist blijven staan maar zijn niet meer in gebruik (niet weghalen via de YAML zolang er inhoud in staat) | nee | nee |
| 2026-12-08 | Component | Uitleg toolbox als zwevende badge linksonder in plaats van de ster rechtsonder | nee | nee |
| 2026-12-08 | JavaScript | Module stappen.js: elke stap schermvullend op desktop, met CSS zoom als een stap niet past | misschien | nee |
| 2026-12-08 | Templates | Standaardteksten uit Figma als terugval voor lege labels en toolbox-velden (`(veld ?? null) ?: 'tekst'`) | ja | voorgesteld |
| 2026-12-08 | Console | `site/setup/bestanden`: alleen assets en hun bestanden terugzetten, zonder entries of globals te overschrijven | ja | voorgesteld |
| 2026-12-09 | CKEditor | Stijl 'Lastig woord' (span.lastig) met tooltip uit Begrippen; Schema vult een bestaande CKEditor-config aan | ja | voorgesteld |
| 2026-12-09 | Component | Video's per stap: kaart met voorbeeldbeeld, speler pas na klik (youtube-nocookie / Vimeo dnt=1), Twig-functie video() met Vimeo-oEmbed in de cache | ja | voorgesteld |
| 2026-12-09 | Navbar | Witte navbar volgens Figma V0.5 in plaats van aubergine | nee | nee |
| 2026-12-11 | Component | Stappaneel zonder tabbladen: hulpmiddelen links, rolverdeling als zijbalk rechts; de tab-JS blijft voor andere panelen | nee | nee |
| 2026-12-11 | Component | Paneel Werkwijze per sector (knop in de navbar naast Menu, breedte van het menu): werkwijzen van alle stappen verzameld en ontdubbeld op titel en link | nee | nee |
| 2026-12-11 | Navbar | Tweede knop naast Menu (omlijnd); op mobiel alleen iconen | misschien | nee |
| 2026-12-11 | Contentmodel | Velden doel en achtergrond niet meer in gebruik (tab 'Niet getoond'); niet weghalen via de YAML zolang er inhoud in staat | nee | nee |
| 2026-12-11 | CKEditor | Schema ondersteunt CKEditor 5.x (instellingen per veld) naast 4.x (gedeelde config) | ja | voorgesteld (PHP, met review) |
| 2026-12-11 | CSS | `.rich-text figure.table` met `display:block !important`: de Tailwind-utility `.table` (utilities-laag) maakt er anders een tabel van en dan werkt overflow niet | ja | voorgesteld |
