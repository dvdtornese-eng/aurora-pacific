# Dalle frasi di personaggi/voci/battute.json alla voce (.ogg) e ai tempi della bocca (.json). Gira solo qui, mai nel gioco.
# Di solito lo chiama missioni.py, che sa quali battute mancano.
#   python -I voci.py --kokoro <cartella con kokoro-v1.0.onnx e voices-v1.0.bin> --rhubarb <eseguibile> [chiave ... | en/chiave ...]
#   python -I voci.py --csv lingue/voci.csv      scrive i sottotitoli nel formato delle traduzioni, senza toccare le voci
# Serve: pip install kokoro-onnx soundfile numpy (per il giapponese anche misaki fugashi jaconv mojimoji unidic-lite), e ffmpeg. Licenze e indirizzi in LEGGIMI.md.
import argparse, csv, json, pathlib, re, subprocess, sys, tempfile

QUI = pathlib.Path(__file__).resolve().parents[2]
VOCI, MOVIMENTI = QUI / 'personaggi/voci', QUI / 'strumenti/personaggi/movimenti'
LINGUE = {'en': 'en-us', 'ja': 'ja'}   # ognuno parla la sua (scelta di Davide, 22/12); gli altri leggono i sottotitoli
PAUSA = 0.42      # s di respiro fra una frase e l'altra
ATTESA = 1.3      # s di silenzio dove il testo ha « ... » fra due frasi
BORDO = 0.05      # s di silenzio lasciati attorno alla frase
PASSO = 0.02      # s fra due misure del volume
AL_SECONDO = 2.7  # parole al secondo in radio: è il passo con cui la prova a secco della campagna conta i tempi
# quanto pesano: il gioco si scarica nel browser. La radio taglia comunque gli acuti sopra i 3 kHz: a 16 kHz pesa un terzo in meno e ascolta.py
# capisce le stesse parole (82%); a 24 kHz con -q:a 1 pesava lo stesso e ne capiva il 70%
RADIO, VOLTO = ['-ar', '16000', '-q:a', '2'], ['-q:a', '4']
SVELTA = 1.25     # oltre questa velocità la voce si mangia le parole
# nomi che Kokoro leggerebbe male: a sinistra com'è scritto (e come resta nei sottotitoli), a destra come si dice
DETTO = {'en': {'Ewa': 'Evva', 'Haleiwa': 'Hahlay-eeva', 'Wahiawa': 'Wahhee-ahwah', 'Kwajalein': 'Kwahja-layn', 'Misima': 'Missima',
                # letti all'inglese diventavano «mjusasci», «KÀhili», «biùin», «ràbol», «bàugheinvil», «li», «leit», «sèipan», «sèivo»
                'Musashi': 'Moo-sahshee', 'Kahili': 'Kah-heelee', 'Buin': 'Boo-in', 'Rabaul': 'Rah-bowel', 'Bougainville': 'Boogunville', 'Lae': 'Lay',
                'Dagua and But': 'Dagua and Boot', 'Leyte': 'Lay-tee', 'Saipan': 'Sigh-pan', 'Savo': 'Sahvo'},
         # il lettore giapponese conta «ichi-ki»: gli aerei e le volte si contano «ikki» e «ikkai», i siluri «nihon», i colpi «ippatsu», gli uomini in divisa «shichi-nin»
         'ja': {'瑞鶴': 'ずいかく', '甲板': 'かんぱん', '探照灯': 'たんしょうとう', '帰投': 'きとう', '発動機': 'はつどうき', '一機': 'いっき', '一回': 'いっかい', '一隻': 'いっせき', '一発': 'いっぱつ', '三発': 'さんぱつ', '四発': 'よんぱつ', '一本': 'いっぽん', '二本': 'にほん', '三本': 'さんぼん',
                '一分': 'いっぷん', '三分': 'さんぷん', '七人': 'しちにん', '何も': 'なにも', '空く': 'あく', '二手': 'ふたて', 'P-40': 'ピーよんじゅう',
                # senza aiuto legge «okonatta», eseguire: nei nostri testi è sempre «itta», andare
                '行った': 'いった', '行って': 'いって', '兵と米': '兵とこめ', '砂粒': 'すなつぶ', '攻撃隊の下': '攻撃隊のした',
                '左前': 'ひだりまえ', '何を': 'なにを', '何が': 'なにが', '、数を': '、かずを', '来させ': 'こさせ', '一日、': 'いちにち、', '楓島': 'かえでしま', '一滴': 'いってき', '今日三度目': 'きょう三度目', '降りはじめ': 'おりはじめ',
                '九時間': 'くじかん', '四時間': 'よじかん', '八つ': 'やっつ', '翼の下': '翼のした', '太陽の下': '太陽のした', '笠野原': 'かさのはら', '八隻': 'はっせき', '全機': 'ぜんき', '数を答': 'かずを答', '朝霜': 'アサシモ', '秋霜': 'アキシモ', '満潮': 'ミチシオ', '敵機': 'てっき', '何かが': 'なにかが', '七つ': 'ななつ', '九時五十七分': 'くじ ごじゅうななふん', '気に入らない': '気にいらない'}}

a = argparse.ArgumentParser()
a.add_argument('--kokoro'); a.add_argument('--rhubarb'); a.add_argument('--csv'); a.add_argument('chiavi', nargs='*')
a = a.parse_args()


# i testi inglesi e italiani arrivano dalla campagna con missioni.py, che dice anche quando lì cambiano
battute = json.loads((VOCI / 'battute.json').read_text())['battute']
if a.csv:
    with open(a.csv, 'w', newline='') as f:
        t = csv.writer(f, lineterminator='\n'); t.writerow(['keys', *(c := ['en', 'it', 'es', 'fr', 'de', 'ja', 'pt'])])
        for chiave, d in battute.items():
            for i, frase in enumerate(d['frasi'], 1): t.writerow([f'{chiave}_{i}', *(frase[l] for l in c)])
    sys.exit()

import numpy as np, soundfile as sf
import onnxruntime
from kokoro_onnx import Kokoro
# un filo solo: missioni.py lancia un processo per nucleo, e con più fili a testa si pestano i piedi (tre volte più lento)
filo = onnxruntime.SessionOptions(); filo.intra_op_num_threads = 1
k = Kokoro.from_session(onnxruntime.InferenceSession(f'{a.kokoro}/kokoro-v1.0.onnx', filo, providers=['CPUExecutionProvider']), f'{a.kokoro}/voices-v1.0.bin')
giapponese = None   # il lettore si carica solo se serve


def rifila(s, sr):
    """toglie il silenzio che Kokoro mette in testa e in coda, così le pause le decidiamo noi"""
    forte = np.nonzero(np.abs(s) > 0.012)[0]
    b = int(BORDO * sr)
    return s[max(0, forte[0] - b):forte[-1] + b]


def sforzo(quanto):
    """come cambia una voce quando grida (fino a 1) o parla a mezza voce (fino a -1). Kokoro ha un tono solo: più acuta e tesa, con le
    medie davanti, chi grida; più bassa e chiusa chi parla piano. La differenza di volume si scrive in `volume`."""
    if quanto > 0:
        return (f'rubberband=pitch={1 + 0.3 * quanto}:formant=preserved,highpass=f={60 + 120 * quanto},equalizer=f=250:t=q:w=1:g={-5 * quanto},'
                f'equalizer=f=1700:t=q:w=0.9:g={7 * quanto},equalizer=f=3000:t=q:w=1.2:g={4 * quanto},'
                f'acompressor=threshold=0.08:ratio={1 + 5 * quanto}:attack=3:release=60:makeup={1 + 3 * quanto},asoftclip=type=tanh:threshold=0.6,')
    if quanto < 0:
        return f'rubberband=pitch={1 + 0.05 * quanto}:formant=preserved,bass=g={-2 * quanto}:f=220,treble=g={6 * quanto}:f=2600,'
    return ''


def suoni(testo, lingua):
    """il testo come si pronuncia: in giapponese i segni diventano suoni qui, l'inglese lo legge Kokoro"""
    global giapponese
    for scritto, detto in DETTO[lingua].items():
        testo = re.sub(rf'\b{scritto}\b', detto, testo) if lingua == 'en' else testo.replace(scritto, detto)
    if lingua != 'ja':
        return testo
    if giapponese is None:
        from misaki import ja
        giapponese = ja.JAG2P()
    detto = giapponese(testo).replace('…', '.')
    persi = {c for c in detto if c not in k.tokenizer.vocab}
    assert not persi, f'suoni che Kokoro non conosce: {persi} in {testo}'
    return detto


def recita(frase, voce, lingua, d):
    """una frase; « ... » fra due frasi («Three? ... Three, answer me.») è un'attesa vera, che Kokoro da solo salterebbe"""
    parti = []
    # il tempo che la missione dà alla battuta lo contano le parole inglesi: il giapponese non ha spazi
    for pezzo, inglese in zip(frase[lingua].split(' ... '), frase['en'].split(' ... '), strict=True):
        def dice(velocita):
            s, sr = k.create(suoni(pezzo, lingua), voice=voce, speed=velocita, lang=LINGUE[lingua], is_phonemes=lingua == 'ja')
            return rifila(s.astype(np.float32), sr), sr
        s, sr = dice(d.get('velocita', 1.0))
        tempo = len(inglese.replace('-', ' ').split()) / AL_SECONDO
        if d.get('tipo') == 'radio' and 'velocita' not in d and len(s) / sr > tempo:
            s, sr = dice(min(SVELTA, len(s) / sr / tempo))
        parti += [np.zeros(int(ATTESA * sr), np.float32), s] if parti else [s]
    return np.concatenate(parti), sr


for chiave, battuta in battute.items():
    for lingua, voce in battuta['voci'].items():
        if a.chiavi and chiave not in a.chiavi and f'{lingua}/{chiave}' not in a.chiavi:
            continue
        d = battuta | (battuta.get('in_giapponese', {}) if lingua == 'ja' else {})
        pezzi, inizi, n = [], [], 0
        for i, f in enumerate(d['frasi']):
            s, sr = recita(f, voce, lingua, d)
            inizi.append(round(n / sr, 3))
            if i < len(d['frasi']) - 1:
                s = np.concatenate([s, np.zeros(int(PAUSA * sr), np.float32)])
            pezzi.append(s); n += len(s)
        suono = np.concatenate(pezzi)
        with tempfile.TemporaryDirectory() as t:
            t = pathlib.Path(t)
            sf.write(t / 'grezza.wav', suono, sr)
            # volume uguale per tutte le voci (-18 LUFS), mono, senza effetti: il filtro della radio lo mette il gioco.
            # `volume` nella battuta: decibel in più o in meno, per una voce che cresce (il conto delle quote in picchiata)
            piu = f",volume={d['volume']}dB,alimiter=limit=0.8:level=0" if 'volume' in d else ''
            # `tono`: sotto 1 una voce più grande. In giapponese c'è una sola voce maschile e gli uomini sono due
            tono = f"rubberband=pitch={d['tono']}," if 'tono' in d else ''
            subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t / 'grezza.wav', '-af', tono + sforzo(d.get('sforzo', 0)) + f'loudnorm=I=-18:TP=-2:LRA=9,aresample={sr}{piu}',
                            '-ac', '1', t / 'voce.wav'], check=True)
            (t / 'testo.txt').write_text('\n'.join(f[lingua] for f in d['frasi']))
            # l'inglese si riconosce con le parole scritte; per le altre lingue vale il riconoscimento dei soli suoni
            come = ['-r', 'pocketSphinx', '-d', str(t / 'testo.txt')] if lingua == 'en' else ['-r', 'phonetic']
            bocca = []
            if 'tipo' not in d:   # radio e voce fuori campo: non si vede nessuna bocca
                r = subprocess.run([a.rhubarb, '-q', '-f', 'json', *come, t / 'voce.wav'], check=True, capture_output=True, text=True)
                bocca = [[c['start'], c['end'], c['value']] for c in json.loads(r.stdout)['mouthCues']]
            subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t / 'voce.wav', *(RADIO if d.get('tipo') == 'radio' else VOLTO), '-c:a', 'libvorbis', '-map_metadata', '-1', '-fflags', '+bitexact',
                            VOCI / lingua / f'{chiave}.ogg'], check=True)
            w, sr = sf.read(t / 'voce.wav', dtype='float32')
        p = int(sr * PASSO)
        vol = np.sqrt((w[:len(w) // p * p].reshape(-1, p) ** 2).mean(1)); vol /= vol.max()
        uscita = {'chiave': chiave, 'lingua': lingua, 'durata': round(len(w) / sr, 3), 'frasi': inizi, 'testo': [f[lingua] for f in d['frasi']],
                  'bocca': bocca, **({'suoni': [suoni(f[lingua], lingua) for f in d['frasi']]} if lingua == 'ja' else {}),
                  'recita': {'voci': {lingua: voce}} | {k: d[k] for k in ('sforzo', 'velocita', 'volume', 'tono') if k in d},   # se cambia, missioni.py la fa rifare
                  'passo_volume': PASSO, 'volume': [round(float(v), 2) for v in vol]}
        (MOVIMENTI / lingua / f'{chiave}.json').write_text(json.dumps(uscita, separators=(',', ':')) + '\n')
        print(chiave, lingua, uscita['durata'], 's', len(uscita['bocca']), 'forme', inizi, flush=True)
