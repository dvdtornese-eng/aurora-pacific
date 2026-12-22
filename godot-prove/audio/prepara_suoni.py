# Usato da prepara-suoni.sh. Legge i fogli di PAC/src/audio/fogli con i tagli di banca-dati.js, i suoni del trailer
# e tre brani di PAC/src/musica; scrive solo dentro la cartella di uscita.
import json, os, re, subprocess, sys
import numpy as np

PAC, OUT = sys.argv[1], sys.argv[2]
SR = 32000
os.makedirs(OUT, exist_ok=True)

testo = open(os.path.join(PAC, 'src/audio/banca-dati.js'), encoding='utf-8').read()
BANCA = json.loads(re.search(r'export const BANCA = (\{.*\});', testo, re.S).group(1))


def leggi(rel, sr=SR, canali=1, filtri=None):
    cmd = ['ffmpeg', '-v', 'error', '-i', os.path.join(PAC, rel)]
    if filtri:
        cmd += ['-af', filtri]
    cmd += ['-ac', str(canali), '-ar', str(sr), '-f', 'f32le', '-']
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(np.float64)
    return x.reshape(-1, canali) if canali > 1 else x


def pezzo(x, da, durata, sr=SR):
    return x[int(round(da * sr)):int(round((da + durata) * sr))].copy()


def picco(x, db):
    return x * (10 ** (db / 20) / (np.abs(x).max() + 1e-12))


def rms(x, db):
    y = x * (10 ** (db / 20) / (np.sqrt(np.mean(x ** 2)) + 1e-12))
    return y if np.abs(y).max() < 0.89 else picco(y, -1)


def sfuma(x, ms_in=2, ms_out=10, sr=SR):
    a, b = int(sr * ms_in / 1000), int(sr * ms_out / 1000)
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b)
    return x


def anello(x, da, a, dissolvenza=0.08, sr=SR):
    # come src/audio/anello-continuo.js: coda mescolata sulla testa, così il giro si chiude da solo
    d = x[int(round(da * sr)):int(round(a * sr))]
    n = len(d)
    xf = min(int(round(dissolvenza * sr)), n // 3)
    m = n - xf
    out = d[:m].copy()
    t = (np.arange(xf) + 0.5) / xf
    out[:xf] = d[:xf] * np.sin(t * np.pi / 2) + d[m:] * np.cos(t * np.pi / 2)
    return out


def wav(nome, x, sr=SR):
    pcm = (np.clip(x, -1, 1) * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(sr), '-ac', '1', '-i', '-',
                    '-bitexact', os.path.join(OUT, nome + '.wav')], input=pcm, check=True)


def foglio(nome):
    return leggi('src/audio/fogli/' + BANCA[nome]['file']), BANCA[nome]['voci']


# armi: ogni colpo ha 100 ms di silenzio davanti; il direttore parte più avanti o più indietro e il colpo cade
# nell'istante voluto anche fra due fotogrammi
armi, v = foglio('armi')
for i, (da, du) in enumerate(v['mg']['varianti'][:8]):
    wav(f'mg{i}', np.concatenate([np.zeros(SR // 10), sfuma(picco(pezzo(armi, da, du), -3), 0.3, 8)]))
wav('mg_coda', sfuma(picco(pezzo(armi, v['coda']['da'], v['coda']['durata']), -6), 5, 60))

colpi, v = foglio('colpi')
for i, n in enumerate(['boato1', 'boato3', 'boato5']):
    wav(f'boato{i}', sfuma(picco(pezzo(colpi, v[n]['da'], v[n]['durata']), -3), 1, 120))
for i, n in enumerate(['flak1', 'flak3']):
    wav(f'flak{i}', sfuma(picco(pezzo(colpi, v[n]['da'], v[n]['durata']), -3), 1, 60))

motori, v = foglio('motori')
for nome, chiave in [('merlin_basso', 'merlinBasso'), ('merlin_alto', 'merlinAlto'),
                     ('radiale_basso', 'radiale'), ('quadrimotore', 'quadrimotore')]:
    da, a = v[chiave]['ciclo']
    wav(nome, rms(anello(motori, da, a), -18))
# il foglio ha UN solo anello radiale: lo strato «alto» è DERIVATO (più veloce, saturato, medi in su)
da, a = v['radiale']['ciclo']
alto = leggi('src/audio/fogli/motori.mp3', filtri=
             f'asetrate={int(SR * 1.28)},aresample={SR},volume=10dB,asoftclip=type=tanh,highpass=f=110,'
             'equalizer=f=900:t=q:w=1:g=6,equalizer=f=2600:t=q:w=1:g=5')
k = 1 / 1.28
wav('radiale_alto', rms(anello(alto, da * k, a * k), -18))

amb, v = foglio('ambienti')
da, a = v['cabina']['ciclo']
wav('cabina', rms(anello(amb, da, a), -24))

wav('metallo', sfuma(picco(leggi('src/apertura/suoni/impatti.mp3'), -3), 1, 60))
wav('acqua', sfuma(picco(leggi('src/apertura/suoni/tuffo.mp3'), -3), 1, 100))
for i, n in enumerate(['voce1', 'voce4']):
    wav(f'voce{i}', rms(leggi(f'src/apertura/suoni/{n}.mp3', sr=24000), -17), sr=24000)

# fabbricati qui (nessun campione, nessuna licenza): portante della radio, clic di squelch, clic d'interfaccia,
# e due toni di misura usati solo dalle prove
g = np.random.default_rng(1942)
t = np.arange(SR) / SR
wav('fruscio', rms(anello(g.normal(0, 1, SR * 2), 0, 2), -34))
wav('squelch', sfuma(picco(g.normal(0, 1, SR // 80), -12), 1, 4))
wav('clic', picco(np.sin(2 * np.pi * 1800 * t[:640]) * np.exp(-t[:640] * 260), -12))
wav('tono440', 0.25 * np.sin(2 * np.pi * 440 * t))
wav('tono8k', 0.1 * np.sin(2 * np.pi * 8000 * t))

# musica: 8 battute di tre brani. I BPM sono stimati con l'autocorrelazione degli attacchi [DA VERIFICARE a orecchio]
BRANI = [('calma', 'the-mountain-war', 110, 40.0), ('ingaggio', 'apalonbeats-war', 122, 30.0),
         ('asso', 'electroanimals-air', 120, 100.0)]
for nome, f, bpm, circa in BRANI:
    x = leggi(f'src/musica/{f}.mp3', sr=44100, canali=2)
    mono = x.mean(axis=1)
    # si parte dall'attacco più forte entro un battito da `circa`
    h = 441
    i0, i1 = int(circa * 44100), int((circa + 60 / bpm) * 44100)
    e = np.array([np.sqrt(np.mean(mono[i:i + h] ** 2)) for i in range(i0 - h, i1, h)])
    inizio = i0 + int(np.argmax(np.diff(e))) * h
    n = int(round(32 * 60 / bpm * 44100))
    xf = 1323
    d = x[inizio:inizio + n + xf]
    out = d[:n].copy()
    r = np.linspace(0, 1, xf)[:, None]
    out[:xf] = d[:xf] * r + d[n:n + xf] * (1 - r)
    out *= 10 ** (-18 / 20) / np.sqrt(np.mean(out ** 2))
    out = np.clip(out, -0.89, 0.89)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '44100', '-ac', '2', '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', '2', '-bitexact', os.path.join(OUT, nome + '.ogg')],
                   input=out.astype('<f4').tobytes(), check=True)

tot = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT))
print(f'suoni/: {len(os.listdir(OUT))} file, {tot / 1e6:.2f} MB')
if tot > 6e6:
    sys.exit('la cartella supera 6 MB')
