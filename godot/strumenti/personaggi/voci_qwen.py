# Le voci del gioco col motore naturale (Qwen3-TTS, Apache 2.0): scelta di Davide del 22/12. Gira su GitHub (.github/workflows/voci-qwen.yml),
# perché il cloud di lavoro non raggiunge i modelli. Stessi file in uscita di voci.py (ogg e tempi della bocca).
#   python -I voci_qwen.py rif CARTELLA            disegna la voce di ogni personaggio nei tre umori (calmo, normale, grido)
#   python -I voci_qwen.py parte CARTELLA I N RHUBARB   registra la parte I di N delle battute ancora senza voce nuova
# Si rifanno solo le battute senza «motore: qwen» nei movimenti, o il cui testo o recitazione è cambiato.
# Ogni frase si riascolta con Whisper (MIT) e si rifà se non dice le parole scritte.
import collections, difflib, gc, json, pathlib, re, subprocess, sys, tempfile

QUI = pathlib.Path(__file__).resolve().parents[2]
VOCI, MOVIMENTI = QUI / 'personaggi/voci', QUI / 'strumenti/personaggi/movimenti'
PAUSA, ATTESA, BORDO, PASSO, AL_SECONDO, SVELTA = 0.42, 1.3, 0.05, 0.02, 2.7, 1.08
RADIO, VOLTO = ['-ar', '16000', '-q:a', '2'], ['-q:a', '4']
RECITA = ('sforzo', 'velocita', 'volume', 'tono')
LINGUA = {'en': 'English', 'ja': 'Japanese'}
MODELLO = 'Qwen/Qwen3-TTS-12Hz-1.7B-'
FINE = ' Studio-clean recording, natural human speech, never robotic, never theatrical.'
# chi è ogni voce: in inglese una per nome di Kokoro, in giapponese una per personaggio (prima erano toni della stessa voce)
CHI = {
    'am_michael': 'A man in his forties, American English, a US Navy squadron commander in 1942. Deep grounded chest voice, a little rough, confident, talking plainly to his own pilots.',
    'am_onyx': 'A man in his late thirties, American English, a fighter controller on the radio in 1942. Low, steady, very clear bass-baritone, precise.',
    'am_echo': 'A man of thirty, American English, a ship radio officer in 1942. Clear crisp mid-range voice, formal and quick.',
    'am_fenrir': 'A young American fighter pilot of twenty-two, male. Bright, energetic, slightly higher voice, Midwestern accent.',
    'am_adam': 'An American aircraft gunner of twenty-five, male, working class, gravelly and blunt, slight Southern accent.',
    'am_eric': 'An American fighter pilot of twenty-seven, male. Easy baritone, relaxed, a slight drawl.',
    'am_puck': 'A young American pilot of twenty-three, male, cocky and fast talking, light tenor, New York accent.',
    'am_liam': 'A very young American pilot of nineteen, male, a rookie. Soft, young voice, a bit unsure.',
    'ja_capo': 'A Japanese man in his forties, a naval aviation squadron leader in 1942, native Japanese. Low, hard, authoritative voice.',
    'ja_nave': 'A Japanese man of thirty-five, a ship officer on the radio in 1942, native Japanese. Clear, formal, clipped mid-range voice.',
    'ja_io': 'A young Japanese man in his twenties, a navy pilot in 1942, native Japanese. Quiet, warm, low voice.',
    'ja_tre': 'A very young Japanese man of nineteen, a navy pilot in 1942, native Japanese. Light, eager, higher voice.',
    'jf_alpha': 'A young Japanese woman, a lookout in 1942, native Japanese. Clear, bright voice.',
}
UMORE = {
    'piano': ' Speaking quietly and calmly, close to the microphone, low energy, with small natural pauses.',
    'normale': ' Speaking on the radio in a normal firm voice, relaxed but alert.',
    'grido': ' Shouting over the radio in a dogfight: urgent, strained, breathless, fast, real adrenaline.',
}
PROVA = {
    'en': {'piano': 'It is quiet out here. I can see the whole sea, and nothing is moving. Stay close to me.',
           'normale': 'All right, listen up. We have a long morning ahead of us, and I want every one of you back aboard.',
           'grido': "He's on my tail! I can't shake him! Get him off me, now!"},
    'ja': {'piano': '海は静かだ。母艦はもう見えない。帰れるだろうか。',
           'normale': 'よく聞け。今日は長い朝になる。全員、必ず帰ってこい。',
           'grido': '敵機だ！右下にいるぞ！油断するな、俺に続け！'},
}


def personaggio(voce, tono):
    if voce == 'jm_kumo':
        return 'ja_capo' if tono < 0.94 else 'ja_nave' if tono < 0.99 else 'ja_io' if tono < 1.07 else 'ja_tre'
    return voce if voce in CHI else 'am_eric'


def umore(sforzo):
    return 'piano' if sforzo < 0 else 'grido' if sforzo >= 0.3 else 'normale'


def scheda(battuta, lingua):
    return battuta | (battuta.get('in_giapponese', {}) if lingua == 'ja' else {})


def recita(battuta, lingua):
    d = scheda(battuta | {'voci': {lingua: battuta['voci'][lingua]}}, lingua)
    return {k: d[k] for k in ('voci', *RECITA) if k in d}


def detto_ja():
    m = re.search(r"'ja': (\{.*?\})\}\n", (QUI / 'strumenti/personaggi/voci.py').read_text(), re.S)
    return eval(m.group(1)) if m else {}


battute = json.loads((VOCI / 'battute.json').read_text())['battute']


def da_fare():
    r = []
    for chiave, b in battute.items():
        for l, voce in b['voci'].items():
            via = MOVIMENTI / l / f'{chiave}.json'
            if via.exists() and (VOCI / l / f'{chiave}.ogg').exists():
                fatta = json.loads(via.read_text())
                if fatta.get('motore') == 'qwen' and fatta['testo'] == [f[l] for f in b['frasi']] and fatta['recita'] == recita(b, l):
                    continue
            d = scheda(b, l)
            r.append((l, chiave, personaggio(voce, d.get('tono', 1.0)), umore(d.get('sforzo', 0))))
    return r


def carica(nome):
    import torch
    from qwen_tts import Qwen3TTSModel
    return Qwen3TTSModel.from_pretrained(MODELLO + nome, device_map='cpu', dtype=torch.float32, attn_implementation='sdpa')


def rif(cartella, mia=None):
    import soundfile as sf, torch
    cartella.mkdir(parents=True, exist_ok=True)
    servono = sorted({(chi, um, l) for l, _, chi, um in (mia if mia is not None else da_fare())})
    mancano = [s for s in servono if not (cartella / f'{s[0]}-{s[1]}.flac').exists()]
    print(len(servono), 'voci, da disegnare', len(mancano), flush=True)
    if not mancano:
        return
    m = carica('VoiceDesign')
    for chi, um, l in mancano:
        torch.manual_seed(1942)   # stesso seme per i tre umori: il timbro resta vicino
        w, sr = m.generate_voice_design(text=PROVA[l][um], language=LINGUA[l], instruct=CHI[chi] + UMORE[um] + FINE)
        sf.write(cartella / f'{chi}-{um}.flac', w[0], sr)
        print(chi, um, round(len(w[0]) / sr, 1), 's', flush=True)


def fetta(i, n):
    lista = da_fare()
    # le battute della stessa voce stanno vicine; la parte i-esima è un blocco di lunghezza pari per lettere
    lista.sort(key=lambda x: (x[2], x[3], x[1]))
    pesi = [sum(len(f[x[0]]) * (1 if x[0] == 'en' else 2.5) for f in battute[x[1]]['frasi']) for x in lista]
    tot, fin, mia = sum(pesi), 0, []
    for x, p in zip(lista, pesi):
        if int((fin + p / 2) * n / tot) == i:
            mia.append(x)
        fin += p
    return mia


def parte(cartella, i, n, rhubarb):
    import librosa, numpy as np, soundfile as sf, torch, pykakasi
    from faster_whisper import WhisperModel
    mia = fetta(i, n)
    print('parte', i, 'di', n, ':', len(mia), 'battute', flush=True)
    orecchio = WhisperModel('small', device='cpu', compute_type='int8')
    kana = pykakasi.kakasi()
    tts = carica('Base')
    ja_detto = detto_ja()
    prompt = {}

    def pulito(testo, l):
        if l == 'ja':
            testo = ''.join(p['hira'] for p in kana.convert(testo))
            return re.sub(r'[^ぁ-んー0-9a-z]', '', testo.lower())
        return ' '.join(re.sub(r"[^a-z0-9' ]", ' ', testo.lower().replace('-', ' ')).split())

    def voto(w, sr, testo, l):
        w16 = librosa.resample(np.asarray(w, np.float32), orig_sr=sr, target_sr=16000)   # a numeri: faster-whisper non deve aprire file
        udito = ' '.join(s.text for s in orecchio.transcribe(w16, language=l, beam_size=1, condition_on_previous_text=False)[0])
        a, b = pulito(udito, l), pulito(testo, l)
        return (difflib.SequenceMatcher(None, a, b).ratio() if b else 1.0), udito.strip()

    def da_dire(testo, l):
        if l == 'ja':
            for scritto, detto in ja_detto.items():
                testo = testo.replace(scritto, detto)
        return testo

    def attesa_s(testo, l):
        return len(testo.split()) / 2.5 if l == 'en' else len(testo) / 6

    def rifila(s, sr):
        forte = np.nonzero(np.abs(s) > 0.012)[0]
        if not len(forte):
            return s
        m = int(BORDO * sr)
        return s[max(0, forte[0] - m):forte[-1] + m]

    def genera(testi, l, chi, um):
        if (chi, um) not in prompt:
            w, sr = sf.read(cartella / f'{chi}-{um}.flac', dtype='float32')
            prompt[chi, um] = tts.create_voice_clone_prompt(ref_audio=(w, sr), ref_text=PROVA[l][um])
        limite = int(max(attesa_s(t, l) for t in testi) * 2 * 12) + 48   # 12 passi al secondo: ferma chi non smette
        w, sr = tts.generate_voice_clone(text=[da_dire(t, l) for t in testi], language=[LINGUA[l]] * len(testi),
                                         voice_clone_prompt=prompt[chi, um] * len(testi), max_new_tokens=limite)
        return [rifila(np.asarray(x, np.float32), sr) for x in w], sr

    rapporto = []
    gruppi = collections.defaultdict(list)
    for x in mia:
        gruppi[x[0], x[2], x[3]].append(x[1])
    for (l, chi, um), chiavi in gruppi.items():
        torch.manual_seed(1942 + i)
        frasi = []   # (chiave, frase, pezzo, testo scritto)
        for chiave in chiavi:
            for j, f in enumerate(battute[chiave]['frasi']):
                for k, pezzo in enumerate(f[l].split(' ... ')):
                    frasi.append((chiave, j, k, pezzo))
        frasi.sort(key=lambda x: len(x[3]))
        fatte, sr = {}, 24000
        for a in range(0, len(frasi), 4):
            mazzo = frasi[a:a + 4]
            suoni, sr = genera([x[3] for x in mazzo], l, chi, um)
            for x, s in zip(mazzo, suoni):
                v, udito = voto(s, sr, x[3], l)
                for prova in range(2):
                    if v >= (0.8 if l == 'en' else 0.7) and 0.25 < len(s) / sr < attesa_s(x[3], l) * 2 + 1.5:
                        break
                    s2 = genera([x[3]], l, chi, um)[0][0]
                    v2, u2 = voto(s2, sr, x[3], l)
                    if v2 > v or len(s) / sr >= attesa_s(x[3], l) * 2 + 1.5:
                        s, v, udito = s2, v2, u2
                fatte[x[:3]] = s
                if v < (0.8 if l == 'en' else 0.7):
                    rapporto.append({'battuta': f'{l}/{x[0]}', 'voto': round(v, 2), 'scritto': x[3], 'udito': udito})
        for chiave in chiavi:
            registra(chiave, l, fatte, sr, rhubarb, np, sf)
    (cartella.parent / f'rapporto-{i}.json').write_text(json.dumps({'battute': len(mia), 'dubbie': rapporto}, ensure_ascii=False, indent=1))


def romaji(testi):
    # la prova delle labbra conta M, B e P nei suoni: in giapponese il testo scritto non li mostra
    import pykakasi
    return [' '.join(p['hepburn'] for p in pykakasi.kakasi().convert(t)) for t in testi]


def registra(chiave, l, fatte, sr, rhubarb, np, sf):
    d = scheda(battute[chiave], l)
    pezzi, inizi, n = [], [], 0
    for j, f in enumerate(d['frasi']):
        parti = []
        for k in range(len(f[l].split(' ... '))):
            parti += [np.zeros(int(ATTESA * sr), np.float32), fatte[chiave, j, k]] if parti else [fatte[chiave, j, k]]
        s = np.concatenate(parti)
        inizi.append(n)
        if j < len(d['frasi']) - 1:
            s = np.concatenate([s, np.zeros(int(PAUSA * sr), np.float32)])
        pezzi.append(s); n += len(s)
    suono = np.concatenate(pezzi)
    # la radio ha i tempi contati dalla campagna: se la battuta sfora si accelera appena (oltre l'8% la voce suona artificiale, 23/12)
    passo = 1.0
    if d.get('tipo') == 'radio':
        tempo = sum(len(f['en'].replace('-', ' ').split()) for f in d['frasi']) / AL_SECONDO + PAUSA * (len(d['frasi']) - 1)
        passo = max(1.0, min(SVELTA, len(suono) / sr / tempo))
    v = d.get('velocita', 1.0)
    passo = v if v > 1.0 or v < 0.8 else passo
    with tempfile.TemporaryDirectory() as t:
        t = pathlib.Path(t)
        sf.write(t / 'grezza.wav', suono, sr)
        piu = f",volume={d['volume']}dB,alimiter=limit=0.8:level=0" if 'volume' in d else ''
        veloce = f'rubberband=tempo={passo:.3f}:transients=crisp:formant=preserved,' if abs(passo - 1) > 0.01 else ''
        # volume pari per tutte con un guadagno fisso: la regolazione automatica sulle battute corte le faceva «pompare»
        prima = veloce + 'highpass=f=60'
        misura = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', '-i', t / 'grezza.wav', '-af', prima + ',loudnorm=print_format=json', '-f', 'null', '-'], check=True, capture_output=True, text=True).stderr
        m = json.JSONDecoder().raw_decode(misura[misura.rindex('{'):])[0]   # dopo il riassunto ffmpeg scrive altre righe
        forte, picco = float(m['input_i']), float(m['input_tp'])
        guadagno = -18 - forte if forte > -60 else -2 - picco
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t / 'grezza.wav', '-af', f'{prima},volume={guadagno:.2f}dB,alimiter=limit=0.79:level=0,aresample={sr}{piu}', '-ac', '1', t / 'voce.wav'], check=True)
        (t / 'testo.txt').write_text('\n'.join(f[l] for f in d['frasi']))
        come = ['-r', 'pocketSphinx', '-d', str(t / 'testo.txt')] if l == 'en' else ['-r', 'phonetic']
        bocca = []
        if 'tipo' not in d:
            r = subprocess.run([rhubarb, '-q', '-f', 'json', *come, t / 'voce.wav'], check=True, capture_output=True, text=True)
            bocca = [[c['start'], c['end'], c['value']] for c in json.loads(r.stdout)['mouthCues']]
        (VOCI / l).mkdir(exist_ok=True)
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t / 'voce.wav', *(RADIO if d.get('tipo') == 'radio' else VOLTO), '-c:a', 'libvorbis', '-map_metadata', '-1', '-fflags', '+bitexact', VOCI / l / f'{chiave}.ogg'], check=True)
        w, sr2 = sf.read(t / 'voce.wav', dtype='float32')
    p = int(sr2 * PASSO)
    vol = np.sqrt((w[:len(w) // p * p].reshape(-1, p) ** 2).mean(1)); vol /= vol.max()
    uscita = {'chiave': chiave, 'lingua': l, 'durata': round(len(w) / sr2, 3), 'frasi': [round(x / sr / passo, 3) for x in inizi], 'testo': [f[l] for f in d['frasi']],
              'bocca': bocca, **({'suoni': romaji([f[l] for f in d['frasi']])} if l == 'ja' else {}), 'motore': 'qwen', 'recita': recita(battute[chiave], l), 'passo_volume': PASSO, 'volume': [round(float(v), 2) for v in vol]}
    (MOVIMENTI / l / f'{chiave}.json').write_text(json.dumps(uscita, separators=(',', ':')) + '\n')
    print(chiave, l, uscita['durata'], 's', flush=True)


if sys.argv[1] == 'rif':
    rif(pathlib.Path(sys.argv[2]), [x for i in json.loads(sys.argv[3]) for x in fetta(i, int(sys.argv[4]))] if len(sys.argv) > 3 else None)
elif sys.argv[1] == 'parte':
    parte(pathlib.Path(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5])
else:
    print(len(da_fare()), 'da fare')
