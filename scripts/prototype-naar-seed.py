"""Zet de inhoud van prototype V0.10 (archief/prototype-v0.10/seed/content.json) om naar het seedformaat
van De Bron (seed/content.json). Teksten blijven letterlijk; alleen de verpakking verandert.

    python3 scripts/prototype-naar-seed.py
"""
import json, re, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
bron = json.loads((root / 'archief/prototype-v0.10/seed/content.json').read_text())
g = bron['globals']

def p(html):          # losse tekst als alinea (ook als die met <strong> of <em> begint)
    if not html: return ''
    return html if re.match(r'\s*<(p|ul|ol|figure|table)[\s>]', html) else f'<p>{html}</p>'
def ul(items):
    return '<ul>' + ''.join(f'<li>{i}</li>' for i in items) + '</ul>' if items else ''
def plat(html):
    return re.sub(r'<[^>]+>', '', html or '').strip()

rol_slug = {'alle-zorgprofessionals': 'alle-zorgprofessionals', 'regiebehandelaar': 'regiebehandelaar'}
rollen = [{'sectie': 'rollen', 'type': 'rol', 'slug': h, 'titel': r['label'], 'velden': {'kleur': r['kleur']}}
          for h, r in g['rollen'].items()]

def groep(kop, tekst='', items=(), kolom=None):
    v = {'tekst': p(tekst) + ul(list(items))}
    if kolom: v['kolom'] = kolom
    return {'type': 'groep', 'titel': kop, 'velden': v}
# Let op: de Seeder van De Bron herkent een Matrix-lijst alleen als het EERSTE item een sleutel 'velden' heeft.
# Geef daarom elk Matrix-item 'velden' mee, ook als die leeg is.

def hulpmiddel(l):
    v = {}
    if plat(l.get('omschrijving')): v['omschrijving'] = plat(l['omschrijving'])
    if l.get('url'): v['hulpmiddelLink'] = {'type': 'url', 'value': l['url']}
    return {'type': 'hulpmiddel', 'titel': l['titel'], 'velden': v}

stappen = []
for s in bron['stappen']:
    m = s['meer']
    groepen = []
    for i, kolom in enumerate(s['kolommen']):
        for gr in kolom:
            groepen.append(groep(gr['kop'], gr.get('tekst', ''), gr.get('items', []), 'links' if i == 0 else 'rechts'))
    v = {
        'rollen': [f'@entry:rollen/{rol_slug[r]}' for r in s['rollen']],
        'groepen': groepen,
        'tips': ''.join(f'<p>{t}</p>' for t in s['tips']),
        'doel': p(s['doel']),
        'achtergrond': [groep(a['kop'], items=a['items']) for a in m['achtergrond']],
        'rolverdeling': ul(m['rolverdeling']),
        'werkwijzen': [hulpmiddel(w) for w in m['werkwijzen']],
        'hulpmiddelgroepen': [{'type': 'hulpmiddelgroep', 'velden': {'kop': hg['kop'], 'hulpmiddelen': [hulpmiddel(l) for l in hg['links']]}}
                              for hg in m['hulpmiddelen']],
    }
    if s['kaarttitel'] != s['titel']: v['kaarttitel'] = s['kaarttitel']
    c = m.get('checklist')
    if c:
        u = c['uitkomst']
        v['checklist'] = [{'type': 'checklist', 'titel': c['titel'], 'velden': {
            'instructie': p(c['instructie']),
            'signalen': [{'signaal': plat(x)} for x in c['signalen']],
            'conclusie': plat(c['conclusie']),
            'uitkomstKop': u['kop'],
            'uitkomstNee': f"<p><strong>Alle vragen 'Nee':</strong> {u['nee']}</p>",
            'uitkomstAnders': f"<p><strong>{u['anders_kop']}:</strong></p>" + ul(u['anders']),
        }}]
    stappen.append({'sectie': 'stappen', 'type': 'stap', 'slug': f"stap-{s['nummer']}", 'titel': s['titel'], 'velden': v})

def inhoud(blokken):
    """Tussenkoppen los; tekst, lijsten en tabellen ertussen samen in één tekstblok."""
    uit, buf = [], []
    def flush():
        if buf: uit.append({'type': 'tekstInhoud', 'velden': {'tekst': ''.join(buf)}}); buf.clear()
    for b in blokken:
        if b['type'] == 'kop':
            flush(); uit.append({'type': 'tussenkop', 'titel': b['tekst'], 'velden': {}})  # 'velden' verplicht, anders ziet de Seeder geen Matrix
        elif b['type'] == 'tekst': buf.append(p(b['html']))
        elif b['type'] == 'lijst': buf.append(ul(b['items']))
        elif b['type'] == 'tabel':
            kop = ''.join(f'<th>{k}</th>' for k in b['kop'])
            rijen = ''.join('<tr>' + ''.join(f'<td>{c}</td>' for c in r) + '</tr>' for r in b['rijen'])
            buf.append(f'<figure class="table"><table><thead><tr>{kop}</tr></thead><tbody>{rijen}</tbody></table></figure>')
    flush()
    return uit

vjb = bron['voordatJeBegint']; ref = bron['referenties']
seed = {
    'assets': [{'key': 'zzsd-logo', 'volume': 'media', 'file': 'zzsd-logo.svg', 'alt': 'Zelf zorgen, samen doen'}],
    'entries': rollen + stappen + [
        {'sectie': 'toolbox', 'titel': 'Toolbox', 'velden': {}},
        {'sectie': 'voordat', 'titel': vjb['titel'], 'velden': {
            'intro': g['documentOndertitel'],
            'onderdelen': [{'type': 'onderdeel', 'titel': s['titel'], 'velden': {'inhoud': inhoud(s['blokken'])}} for s in vjb['secties']],
            'kop': ref['titel'], 'tekst': ul(ref['items'])}},
    ],
    'globals': {
        'algemeen': {'siteTitel': g['documentTitel']},
        'toolboxAlgemeen': {'naamDeel1': g['toolnaam'][0], 'naamDeel2': g['toolnaam'][1], 'kop': g['heroTitel'],
                            'heroSubtitel': g['heroSubtitel'], 'documentTitel': g['documentTitel']},
        'labels': {'menuLabel': g['menuLabel'],
                   'voordatLabel': g['voordatLabel'], 'tabInformatie': g['tabInformatie'], 'tabHulpmiddelen': g['tabHulpmiddelen'],
                   'tabWerkwijze': g['tabWerkwijze'], 'tipsKop': g['tipsKop'], 'leegTekst': g['leegTekst'],
                   **dict(zip(['antwoordNee', 'antwoordTwijfel', 'antwoordJa'], bron['stappen'][4]['meer']['checklist']['kolommen']))},
        'footer': {'logo': '@asset:zzsd-logo', 'onderschrift': g['footerTekst']},
    },
}

# ---------------------------------------------------------------------------- V0.14: feedback klant en focusgroep
# Bron: Feedback (Twentse) PZP Toolbox - Artica (Google Sheet) en Kurt (8 december 2026). Alleen wat daar staat.
def feedback_v014(seed):
    E = seed['entries']
    stap = {e['slug']: e for e in E if e.get('sectie') == 'stappen'}

    # Rol Patiënt erbij (oranje), bij elke stap vooraan zoals in Figma V0.5
    E.insert(0, {'sectie': 'rollen', 'type': 'rol', 'slug': 'patient', 'titel': 'Patiënt', 'velden': {'kleur': 'oranje'}})
    for e in stap.values():
        e['velden']['rollen'] = ['@entry:rollen/patient'] + e['velden']['rollen']

    # 'Exploreren' blijft in titels, in de tekst wordt het 'verkennen'
    for e in stap.values():
        for g in e['velden']['groepen']:
            g['titel'] = g['titel'].replace('Wat exploreren?', 'Wat verkennen?')

    # Stap 1: kwetsbaarheid op hogere leeftijd, volgorde hulpmiddelen, controlelijst
    s1 = stap['stap-1']['velden']
    met_wie = s1['groepen'][0]['velden']
    met_wie['tekst'] = met_wie['tekst'].replace('</ul>', '<li>Patiënten met toenemende kwetsbaarheid op hogere leeftijd.</li></ul>', 1)
    hm = s1['hulpmiddelgroepen'][0]['velden']['hulpmiddelen']
    hm[0], hm[2] = hm[2], hm[0]          # Surprise Question en PZP in het MDO/PaTz omwisselen

    # Stap 2: drie hulpmiddelen erbij voor patiënt en naasten (links en bestanden voegt Kurt toe)
    s2 = stap['stap-2']['velden']['hulpmiddelgroepen'][0]['velden']['hulpmiddelen']
    s2 += [{'type': 'hulpmiddel', 'titel': t, 'velden': {}} for t in [
        'Cultuursensitief wensenboekje.',
        'Film "Praat vandaag over morgen".',
        'Gesprekskaarten "Praat vandaag over morgen".']]

    # Stap 4: 'landelijke' weg, geen systeemnamen meer (de afkortingen krijgen een tooltip)
    g4 = stap['stap-4']['velden']['groepen'][2]['velden']
    for oud, nieuw in [(' onder het landelijke PZP-bouwblok', ' onder het PZP-bouwblok'),
                       (' (Medicom, Bricks, Sanday, Topicus)', ''), (' (HiX)', ''), (' (ONS / PUUR)', '')]:
        assert oud in g4['tekst'], oud
        g4['tekst'] = g4['tekst'].replace(oud, nieuw)
    stap['stap-4']['velden']['hulpmiddelgroepen'][0]['velden']['hulpmiddelen'].append(
        {'type': 'hulpmiddel', 'titel': 'Film over digitale gegevensuitwisseling (Versneld Verbinden).', 'velden': {}})

    # Controlelijst: losse entry, gekoppeld aan stap 1 en stap 5; 'checklist' wordt 'controlelijst'
    c = stap['stap-5']['velden'].pop('checklist')[0]
    E.append({'sectie': 'controlelijsten', 'type': 'controlelijst', 'slug': 'herkennen-van-veranderingen',
              'titel': c['titel'].replace('Checklist', 'Controlelijst'), 'velden': c['velden']})
    for slug in ('stap-1', 'stap-5'):
        stap[slug]['velden']['controlelijsten'] = ['@entry:controlelijsten/herkennen-van-veranderingen']

    # Vraag in de toolboxbalk, letterlijk uit Figma V0.5 (stap 2: verkennen in de tekst)
    for slug, vraag in [('stap-1', 'Meer leren over signaleren en markeren?'),
                        ('stap-2', 'Meer leren over het verkennen van waarden en behoeften?'),
                        ('stap-3', 'Meer leren over gezamenlijke besluitvorming?'),
                        ('stap-4', 'Meer leren over gegevens vastleggen en delen?'),
                        ('stap-5', 'Meer leren over evaluatie en borging?')]:
        stap[slug]['velden']['toolboxVraag'] = vraag

    # Begrippen voor de tooltips. Uitleg alleen waar die is aangeleverd; de rest vult Noortje in het CMS.
    for afk, uitleg in [('HIS', 'Huisartseninformatiesysteem'), ('EPD', 'Elektronisch patiëntendossier'),
                        ('ECD', 'Elektronisch cliëntendossier'), ('MDO', ''), ('PTO', ''), ('PaTz', '')]:
        E.append({'sectie': 'begrippen', 'type': 'begrip', 'slug': afk.lower(), 'titel': afk, 'velden': {'uitleg': uitleg} if uitleg else {}})

    # Globals volgens Figma V0.5
    seed['globals']['toolboxAlgemeen']['heroSubtitel'] = 'Proactieve zorgplanning (PZP)'
    seed['globals']['labels'].update({'tipsKop': 'Tips', 'bekijkTools': 'Bekijk alle tools', 'bandVraag': 'Meer leren over',
                                      'bandTekst': 'Bekijk de tools in de toolbox.', 'uitlegLabel': 'Uitleg toolbox'})
    return seed

seed = feedback_v014(seed)


def feedback_v015(seed):
    """Feedback Kurt 8 december: footerregel weg, PZP-Tool Zuidoost-Brabant als referentie voor het concept."""
    seed['globals']['footer']['onderschrift'] = ''
    voordat = next(e for e in seed['entries'] if e['sectie'] == 'voordat')
    voordat['velden']['tekst'] = voordat['velden']['tekst'].replace('</ul>',
        '<li><strong>PZP-Tool</strong>, Netwerk Palliatieve Zorg Zuidoost-Brabant '
        '(<a href="https://pzptool.nl/">pzptool.nl</a>). Inspiratie voor het concept van deze toolbox.</li></ul>')
    return seed

seed = feedback_v015(seed)


def figma_v016(seed):
    """Stap 1 volgens Figma Redesign V0.5 (node 404:5733), plus de extra doelgroep uit de feedbacksheet.
    Verbeterd t.o.v. Figma: 'risicio' -> 'risico', 'patient' -> 'patiënt', 'euthanasie- verklaring' -> 'euthanasieverklaring'."""
    stappen = {e['slug']: e for e in seed['entries'] if e['sectie'] == 'stappen'}
    s1 = stappen['stap-1']['velden']
    s1['groepen'] = [
        {'type': 'groep', 'titel': 'Met wie?', 'velden': {'kolom': 'links', 'tekst':
            '<ul><li>Bij iemand met verhoogd risico op overlijden op korte of langere termijn</li>'
            '<li>Bij iemand met verhoogd risico op ernstige en blijvende invaliditeit na behandeling</li>'
            '<li>Bij iemand met ernstig psychisch of spiritueel lijden</li>'
            '<li>Bij iemand met een (te verwachten) toename van cognitieve beperkingen</li>'
            '<li>Bij iemand met toenemende kwetsbaarheid op hogere leeftijd</li></ul>'}},
        {'type': 'groep', 'titel': 'Wanneer?', 'velden': {'kolom': 'rechts', 'tekst':
            '<ul><li>Bij markeren palliatieve fase</li>'
            '<li>Na diagnose waarbij patiënt wilsonbekwaam kan worden of communicatieproblemen te verwachten zijn</li>'
            '<li>Bij melding van een wils- of euthanasieverklaring of op vraag van patiënt</li>'
            '<li>Naar aanleiding van MDO, PTO of PaTz overleg</li></ul>'}},
    ]
    s1['tips'] = ('<p>Voer de PZP-gesprekken voordat zich een acute situatie voordoet.</p>'
                  '<p>Is de patiënt nog niet toe aan PZP? Kom er op een later moment op terug en noteer dat in het dossier.</p>')
    # Stap 2: 'Voorbereiding van de patiënt' is in Figma een opsomming.
    for g in stappen['stap-2']['velden']['groepen']:
        t = g['velden']['tekst']
        if g['titel'] == 'Voorbereiding van de patiënt' and t.startswith('<p>'):
            g['velden']['tekst'] = '<ul><li>' + t[3:-4] + '</li></ul>'
    return seed

seed = figma_v016(seed)


def feedback_v017(seed):
    """Feedback projectcoördinator (besluit Kurt 9 december): nieuwe kop. HIS, EPD en ECD gemarkeerd als lastig woord."""
    seed['globals']['toolboxAlgemeen']['kop'] = 'Tijdig spreken over *wensen, waarden en behoeften*'
    import re as _re
    termen = [b['titel'] for b in seed['entries'] if b['sectie'] == 'begrippen' and (b.get('velden') or {}).get('uitleg')]
    patroon = _re.compile(r'(?<![\w>])(' + '|'.join(_re.escape(t) for t in termen) + r')(?![\w<])') if termen else None

    def markeer(html):
        if not patroon or not isinstance(html, str) or '<' not in html:
            return html
        # alleen in tekst, niet in tags of bestaande markeringen
        delen = _re.split(r'(<[^>]+>)', html)
        return ''.join(d if d.startswith('<') else patroon.sub(r'<span class="lastig">\1</span>', d) for d in delen)

    def loop(o):
        if isinstance(o, dict):
            return {k: (loop(v) if k != 'titel' else v) for k, v in o.items()}
        if isinstance(o, list):
            return [loop(v) for v in o]
        return markeer(o)

    for e in seed['entries']:
        if e['sectie'] in ('stappen', 'voordat', 'controlelijsten'):
            e['velden'] = loop(e.get('velden', {}))
    return seed

seed = feedback_v017(seed)


def opruimen_v019(seed):
    """V0.19: tab heet 'Hulpmiddelen en video's'; geen oude checklist meer op de stap."""
    seed['globals']['labels']['tabHulpmiddelen'] = "Hulpmiddelen en video's"
    for e in seed['entries']:
        if e['sectie'] == 'stappen':
            e['velden'].pop('checklist', None)
    return seed

seed = opruimen_v019(seed)
(root / 'seed/content.json').write_text(json.dumps(seed, ensure_ascii=False, indent=2) + '\n')
print(f"{len(stappen)} stappen, {len([e for e in seed['entries'] if e['sectie']=='begrippen'])} begrippen, {len([e for e in seed['entries'] if e['sectie']=='rollen'])} rollen, {len(vjb['secties'])} onderdelen, {len(ref['items'])} referenties")
