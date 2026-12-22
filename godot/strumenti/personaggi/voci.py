# Dalle frasi di personaggi/voci/battute.json alla voce (.ogg) e ai tempi della bocca (.json). Gira solo qui, mai nel gioco.
#   python -I voci.py --kokoro <cartella con kokoro-v1.0.onnx e voices-v1.0.bin> --rhubarb <eseguibile> [chiave ...]
# Serve: pip install kokoro-onnx soundfile numpy, e ffmpeg. Licenze e indirizzi in LEGGIMI.md.
import argparse, json, pathlib, subprocess, tempfile
import numpy as np, soundfile as sf
from kokoro_onnx import Kokoro

QUI = pathlib.Path(__file__).resolve().parents[2]
VOCI, MOVIMENTI = QUI / 'personaggi/voci', QUI / 'strumenti/personaggi/movimenti'
LINGUE = {'en': 'en-us', 'it': 'it', 'fr': 'fr-fr', 'es': 'es', 'pt': 'pt-br', 'ja': 'ja'}   # il tedesco Kokoro non lo parla
PAUSA = 0.42      # s di respiro fra una frase e l'altra
BORDO = 0.05      # s di silenzio lasciati attorno alla frase
PASSO = 0.02      # s fra due misure del volume

a = argparse.ArgumentParser()
a.add_argument('--kokoro', required=True); a.add_argument('--rhubarb', required=True); a.add_argument('chiavi', nargs='*')
a = a.parse_args()
k = Kokoro(f'{a.kokoro}/kokoro-v1.0.onnx', f'{a.kokoro}/voices-v1.0.bin')


def rifila(s, sr):
    """toglie il silenzio che Kokoro mette in testa e in coda, così le pause le decidiamo noi"""
    forte = np.nonzero(np.abs(s) > 0.012)[0]
    b = int(BORDO * sr)
    return s[max(0, forte[0] - b):forte[-1] + b]


for chiave, d in json.loads((VOCI / 'battute.json').read_text())['battute'].items():
    if a.chiavi and chiave not in a.chiavi:
        continue
    for lingua, voce in d['voci'].items():
        pezzi, inizi, n = [], [], 0
        for i, f in enumerate(d['frasi']):
            s, sr = k.create(f[lingua], voice=voce, speed=1.0, lang=LINGUE[lingua])
            s = rifila(s.astype(np.float32), sr)
            inizi.append(round(n / sr, 3))
            if i < len(d['frasi']) - 1:
                s = np.concatenate([s, np.zeros(int(PAUSA * sr), np.float32)])
            pezzi.append(s); n += len(s)
        suono = np.concatenate(pezzi)
        with tempfile.TemporaryDirectory() as t:
            t = pathlib.Path(t)
            sf.write(t / 'grezza.wav', suono, sr)
            # volume uguale per tutte le voci (-18 LUFS), mono, senza effetti: il filtro della radio lo mette il gioco
            subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t / 'grezza.wav', '-af', f'loudnorm=I=-18:TP=-2:LRA=9,aresample={sr}',
                            '-ac', '1', t / 'voce.wav'], check=True)
            (t / 'testo.txt').write_text('\n'.join(f[lingua] for f in d['frasi']))
            # l'inglese si riconosce con le parole scritte; per le altre lingue vale il riconoscimento dei soli suoni
            come = ['-r', 'pocketSphinx', '-d', str(t / 'testo.txt')] if lingua == 'en' else ['-r', 'phonetic']
            r = subprocess.run([a.rhubarb, '-q', '-f', 'json', *come, t / 'voce.wav'], check=True, capture_output=True, text=True)
            subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', t / 'voce.wav', '-c:a', 'libvorbis', '-q:a', '4', '-map_metadata', '-1',
                            VOCI / lingua / f'{chiave}.ogg'], check=True)
            w, sr = sf.read(t / 'voce.wav', dtype='float32')
        p = int(sr * PASSO)
        vol = np.sqrt((w[:len(w) // p * p].reshape(-1, p) ** 2).mean(1)); vol /= vol.max()
        uscita = {'chiave': chiave, 'lingua': lingua, 'durata': round(len(w) / sr, 3), 'frasi': inizi,
                  'bocca': [[c['start'], c['end'], c['value']] for c in json.loads(r.stdout)['mouthCues']],
                  'passo_volume': PASSO, 'volume': [round(float(v), 2) for v in vol]}
        (MOVIMENTI / lingua / f'{chiave}.json').write_text(json.dumps(uscita, separators=(',', ':')) + '\n')
        print(chiave, lingua, uscita['durata'], 's', len(uscita['bocca']), 'forme', inizi)
