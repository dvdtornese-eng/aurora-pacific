# Le voci di tutte le missioni con un comando solo: dice quali battute mancano o sono vecchie, e le registra.
#   python -I missioni.py                                  che cosa manca, missione per missione (non tocca niente)
#   python -I missioni.py --copione op1-s2 > op1-s2.txt    il copione da completare: chi ha quale voce, recitazione, cinque traduzioni
#   python -I missioni.py --scrivi op1-s2.txt              lo mette in battute.json (e toglie le battute che la campagna ha tolto)
#   python -I missioni.py --fai --kokoro … --rhubarb … [--caratteri …]     registra ciò che manca, lo fa riascoltare, scrive i sottotitoli e i
#                                                          caratteri giapponesi, importa, cuoce
# Inglese e italiano sono della campagna (dati/campagna/testi) e qui non si scrivono mai. Le altre lingue le scrive chi traduce: nessuna macchina qui dentro.
import argparse, collections, fcntl, json, os, pathlib, re, subprocess, sys

QUI = pathlib.Path(__file__).resolve().parent
RADICE = QUI.parents[1]
VOCI, TESTI, MISSIONI = RADICE / 'personaggi/voci', RADICE / 'dati/campagna/testi', RADICE / 'dati/campagna/missioni'
MOVIMENTI = QUI / 'movimenti'
TRADUZIONI = ['es', 'fr', 'de', 'ja', 'pt']
VOLTO = {'usa': 'pilota-usa', 'giappone': 'pilota-giap'}   # il volto del briefing è sempre il capo di chi gioca
A_TERRA = {'p40', 'p38', 'p47', 'p51', 'b25', 'g3m', 'g4m', 'ki21', 'ki43', 'j2m'}   # partono da una pista: alle spalle di chi parla c'è il campo e non il ponte
AMERICANE = ['am_onyx', 'am_fenrir', 'am_echo', 'am_eric', 'am_adam', 'am_puck', 'am_liam']   # am_michael è il capo; le ultime due sono già in «comune»
RECITA = {'sf': 'sforzo', 'v': 'velocita', 'db': 'volume', 't': 'tono', 'p': 'priorita'}   # come si scrivono nel copione: sf0.5 v0.9 db1

a = argparse.ArgumentParser()
a.add_argument('--copione', nargs='+', metavar='MISSIONE'); a.add_argument('--scrivi', nargs='+', type=pathlib.Path); a.add_argument('--fai', action='store_true')
a.add_argument('--kokoro'); a.add_argument('--rhubarb'); a.add_argument('--caratteri', help='cartella dei Noto Sans JP interi: rifà il font coi segni nuovi')
a = a.parse_args()
if a.fai or a.scrivi:   # due giri insieme si cancellano le battute a vicenda (22/12: perse due missioni): il secondo aspetta il primo
    lucchetto = os.open(VOCI, os.O_RDONLY); fcntl.flock(lucchetto, fcntl.LOCK_EX)
leggi = lambda via: json.loads(via.read_text())
corto = lambda x: json.dumps(x, ensure_ascii=False)
elenco = leggi(VOCI / 'battute.json')
battute = elenco['battute']
campagna = {f.stem: {k: v for k, v in leggi(f)['testi'].items() if re.search(r'\.(radio|debriefing)\.|\.briefing$', k)} for f in sorted(TESTI.glob('*.json'))}


def salva():
    r = ['{'] + [f' {corto(k)}: {corto(v)},' for k, v in elenco.items() if k != 'battute'] + [' "battute": {']
    for i, (chiave, d) in enumerate(battute.items(), 1):
        r.append(f'  {corto(chiave)}: {{')
        r += [f'   {corto(k)}: {corto(v)},' for k, v in d.items() if k != 'frasi'] + ['   "frasi": [']
        for j, f in enumerate(d['frasi'], 1):
            righe = [f'{corto(l)}: {corto(t)}' for l, t in f.items()]
            r.append('    {' + ',\n     '.join(righe) + '}' + (',' if j < len(d['frasi']) else ''))
        r += ['   ]', '  }' + (',' if i < len(battute) else '')]
    (VOCI / 'battute.json').write_text('\n'.join(r + [' }', '}']) + '\n')


def frasi(testo):
    return testo.get('frasi', [testo])


def stato(missione):
    """(senza voce, con il testo cambiato, tolte dalla campagna): chiavi della campagna"""
    testi = campagna[missione]
    nuove = [k for k in testi if k.replace('.', '_') not in battute]
    cambiate = [k for k in testi if k not in nuove and [(f['en'], f['it']) for f in battute[k.replace('.', '_')]['frasi']] != [(f['en'], f['it']) for f in frasi(testi[k])]]
    tolte = [d['testo'] for d in battute.values() if d.get('testo', '').startswith(missione + '.') and d['testo'] not in testi]
    return nuove, cambiate, tolte


def recita(d, lingua):
    d = d | {'voci': {lingua: d['voci'][lingua]}} | (d.get('in_giapponese', {}) if lingua == 'ja' else {})
    return {k: d[k] for k in ('voci', *RECITA.values()) if k in d and k != 'priorita'}


def da_registrare():
    """le battute scritte la cui voce non c'è, dice un altro testo o è recitata in un altro modo: «lingua/battuta»"""
    r = []
    for chiave, d in battute.items():
        for l in d['voci']:
            via = MOVIMENTI / l / f'{chiave}.json'
            if via.exists() and (VOCI / l / f'{chiave}.ogg').exists():
                fatta = leggi(via)
                if fatta['testo'] == [f[l] for f in d['frasi']] and fatta.get('recita', recita(d, l)) == recita(d, l): continue
            r.append(f'{l}/{chiave}')
    return r


def riepilogo():
    aspettano = collections.Counter(battute[c].get('testo', c).split('.')[0] for c in (x.split('/')[1] for x in da_registrare()))
    mute = 0
    for m in campagna:
        nuove, cambiate, tolte = stato(m)
        cose = [f'{len(x)} {nome}' for x, nome in ((nuove, 'senza voce'), (cambiate, 'con il testo cambiato'), (tolte, 'tolte dalla campagna')) if x]
        if aspettano[m]: cose.append(f'{aspettano[m]} da registrare')
        mute += bool(cose)
        print(f"{m:8} {len(campagna[m]):3} battute  {', '.join(cose) or 'tutte dette'}{'  (Davide non le ha ancora ascoltate)' if m in elenco['provvisorie'] else ''}")
        for k in (*cambiate, *tolte): print('           ', k)
    print(f'{mute} missioni aspettano qualcosa' if mute else 'nessuna missione è muta')


def copione(missione):
    testi, chi = campagna[missione], leggi(TESTI / f'{missione}.json').get('voci', {})
    dati = MISSIONI / f'{missione}.json'
    lingua = 'ja' if dati.exists() and leggi(dati)['giocatore']['parte'] == 'giappone' else 'en'
    nuove, cambiate, _ = stato(missione)
    dette = {testi[k]['voce']: battute[k.replace('.', '_')] for k in testi if k not in nuove}
    cast = {c: ':'.join([*d['voci'].values(), *([str(d['tono'])] if 'tono' in d else [])]) for c, d in dette.items()}
    libere = [v for v in AMERICANE if v not in cast.values()]
    for c in dict.fromkeys(t['voce'] for k, t in testi.items() if k in nuove):
        if c not in cast: cast[c] = ('jm_kumo:0.92' if c == 'capo' else 'jm_kumo') if lingua == 'ja' else 'am_michael' if c == 'capo' else libere.pop(0)
    gia = [d['sfondo'] for d in dette.values() if 'sfondo' in d]
    sfondo = gia[0] if gia else 'campo' if dati.exists() and leggi(dati)['giocatore']['tipo'] in A_TERRA else 'ponte'
    print(f"# {missione} {lingua} sfondo={sfondo} {' '.join(f'{c}={v}' for c, v in cast.items())}")
    print('#   sfondo: ponte (portaerei) o campo (pista a terra), che cosa si vede dietro a chi parla: controllare da dove si parte')
    for c in cast: print(f"#   {c}: {chi.get(c, {}).get('chi', '')}; {chi.get(c, {}).get('tono', '')}")
    print('# chiave | come si recita | es | fr | de | ja | pt     (più frasi: « // »)')
    for k in (*nuove, *cambiate):
        vecchia = battute.get(k.replace('.', '_'))
        print('#', testi[k]['voce'] + ':', ' // '.join(f['en'] for f in frasi(testi[k])), '|', ' // '.join(f['it'] for f in frasi(testi[k])))
        come = ' '.join(f'{s}{vecchia[n]}' for s, n in RECITA.items() if n in vecchia) if vecchia else ''
        print(' | '.join([k, come, *(' // '.join(f[l] for f in vecchia['frasi']) if vecchia else '' for l in TRADUZIONI)]))


def scrivi(via):
    missione, lingua, cast = None, '', {}
    for riga in via.read_text().splitlines():
        if m := re.match(r'# (\S+) (en|ja) (\S+=.*)', riga):
            missione, lingua, cast = m[1], m[2], dict(x.split('=') for x in m[3].split())
            sfondo = cast.pop('sfondo', 'ponte')
            assert sfondo in ('ponte', 'campo'), f'{missione}: sfondo «{sfondo}»'
            doppie = [v for v, n in collections.Counter(cast.values()).items() if n > 1 and lingua == 'en']
            assert not doppie, f'{missione}: due persone con la stessa voce {doppie}'
            parte = leggi(MISSIONI / f'{missione}.json')['giocatore']['parte'] if (MISSIONI / f'{missione}.json').exists() else 'usa'
            for k in stato(missione)[2]: togli(k.replace('.', '_'))
            if missione not in elenco['provvisorie']: elenco['provvisorie'] = sorted([*elenco['provvisorie'], missione])
        if not riga.strip() or riga.startswith('#'): continue
        chiave, come, *lingue = [x.strip() for x in riga.split('|')]
        testo = campagna[missione][chiave]; suoi = frasi(testo)
        assert len(lingue) == len(TRADUZIONI), f'{chiave}: {len(lingue)} traduzioni'
        tradotte = [[t.strip() for t in x.split(' // ')] for x in lingue]
        for l, t in zip(TRADUZIONI, tradotte): assert len(t) == len(suoi) and all(t), f'{chiave} {l}: {len(t)} frasi, dovevano essere {len(suoi)}'
        d = {} if '.radio.' in chiave else {'tipo': 'voce'}
        if '.radio.' in chiave: d['tipo'] = 'radio'
        # ha un volto il capo e, dove non c'è, chi spiega la missione: niente «tipo», la bocca si muove
        elif testo['voce'] in ('capo', campagna[missione].get(f'{missione}.briefing', {}).get('voce')): d = {}
        voce, _, tono = cast[testo['voce']].partition(':')   # jm_kumo:0.92 = la stessa voce, più grande
        d |= {'testo': chiave, 'chi': testo['voce'] if 'tipo' in d else VOLTO[parte], 'voci': {lingua: voce}, **({'tono': float(tono)} if tono else {})}
        for x in come.split():
            m = re.fullmatch(r'([a-z]+)(-?[\d.]+)', x); d[RECITA[m[1]]] = float(m[2]) if '.' in m[2] else int(m[2])
        d['frasi'] = [{'en': f['en'], 'it': f['it'], **{l: t[i] for l, t in zip(TRADUZIONI, tradotte)}} for i, f in enumerate(suoi)]
        if '.radio.' not in chiave and sfondo != 'ponte': d['sfondo'] = sfondo
        battute[chiave.replace('.', '_')] = d
    resta = [k for k in (*stato(missione)[0], *stato(missione)[1])]
    print(f'{missione}: ' + (f'mancano ancora {len(resta)}: {resta[:5]}' if resta else 'completa'))


def togli(chiave):
    for l in battute.pop(chiave)['voci']:
        for f in (*(VOCI / l).glob(f'{chiave}.*'), MOVIMENTI / l / f'{chiave}.json'): f.unlink(missing_ok=True)
    print('tolta', chiave)


def fai():
    chiavi = da_registrare() if a.kokoro else []   # senza --kokoro: solo ciò che segue le voci (sottotitoli, font, import, cottura)
    godot = [os.environ.get('GODOT_BIN', 'godot'), '--headless', '--path', RADICE]
    if chiavi:
        # un processo per nucleo, ognuno con le sue battute: le lunghe per prime, così finiscono insieme
        lunghe = sorted(chiavi, key=lambda c: -sum(len(f[c[:2]]) for f in battute[c[3:]]['frasi'])); n = min(os.cpu_count(), len(lunghe))
        lavori = [subprocess.Popen([sys.executable, '-I', QUI / 'voci.py', '--kokoro', a.kokoro, '--rhubarb', a.rhubarb, *lunghe[i::n]]) for i in range(n)]
        if any([l.wait() for l in lavori]): sys.exit('una registrazione si è fermata: rilanciare --fai, riparte da dove era')
        inglesi = [c[3:] for c in chiavi if c.startswith('en/')]
        if inglesi: subprocess.run([sys.executable, '-I', QUI / 'ascolta.py', *inglesi])   # dice quali rifare, non ferma
    subprocess.run([sys.executable, '-I', QUI / 'voci.py', '--csv', RADICE / 'lingue/voci.csv'], check=True)
    if a.caratteri: subprocess.run([sys.executable, '-I', RADICE / 'strumenti/interfaccia/font_giapponese.py', a.caratteri], check=True)
    subprocess.run([*godot, '--import'], check=True, capture_output=True)
    if chiavi or not a.kokoro: subprocess.run([*godot, '-s', 'res://strumenti/personaggi/cuoci_battute.gd', '--', *{c[3:] for c in chiavi}], check=True)   # senza chiavi le cuoce tutte
    print(f'{len(chiavi)} registrate. Restano: prova.sh personaggi, prova.sh lingue, prova.sh sottotitoli, e ascoltarle.')


if a.copione: [copione(m) for m in a.copione]
elif a.scrivi:
    for via in a.scrivi: scrivi(via)
    salva()
elif a.fai: fai()
else: riepilogo()
