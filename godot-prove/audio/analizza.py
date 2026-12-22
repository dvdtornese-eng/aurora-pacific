# Misure sui WAV resi da Movie Maker. uso: python3 -I analizza.py cartella_esiti prova [prova...]
import json, os, re, subprocess, sys
import numpy as np

DIR = sys.argv[1]
SR = 48000
C = 343.0
AUDIO = os.path.dirname(os.path.abspath(__file__))


def decodifica(percorso, extra=()):
    cmd = ['ffmpeg', '-v', 'error', '-i', percorso, '-ac', '1', '-ar', str(SR), *extra, '-f', 'f32le', '-']
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(np.float64)


def carica(nome):
    return decodifica(os.path.join(DIR, nome + '.wav'))


def esito_motore(nome):
    r = re.search(r'ESITO (\{.*\})', open(os.path.join(DIR, nome + '.log'), encoding='utf-8').read())
    return json.loads(r.group(1))


def tratto(x, da, a):
    return x[int(da * SR):int(a * SR)]


def spettro(x, n=8192):
    q = [x[i:i + n] * np.hanning(n) for i in range(0, len(x) - n + 1, n // 2)]
    return np.mean([np.abs(np.fft.rfft(f)) ** 2 for f in q], axis=0), np.fft.rfftfreq(n, 1 / SR)


def centroide(x):
    p, f = spettro(x)
    m = (f > 30) & (f < 12000)
    return float((p[m] * f[m]).sum() / p[m].sum())


def acuti(x, sopra=1200):
    """quanto pesano le frequenze sopra `sopra` Hz rispetto al totale, in dB"""
    p, f = spettro(x)
    return float(10 * np.log10(p[f > sopra].sum() / p[f > 30].sum()))


def atteso_doppler(da, a):
    t = np.linspace(da, a, 200)
    x = -500 + 100 * t
    return float(np.mean(C / (C + 100 * x / np.hypot(x, 30))))


def giudica(ok, testo):
    print(('  VERDE  ' if ok else '  ROSSO  ') + testo)
    return ok


def doppler_tono():
    x = carica('doppler_tono')
    f = []
    for da, a in [(1.0, 2.5), (7.5, 9.0)]:
        y = tratto(x, da, a)
        s = np.log(np.abs(np.fft.rfft(y * np.hanning(len(y)), 1 << 19)) + 1e-12)
        i = int(np.argmax(s))
        d = 0.5 * (s[i - 1] - s[i + 1]) / (s[i - 1] - 2 * s[i] + s[i + 1])
        f.append((i + d) * SR / (1 << 19))
    att = atteso_doppler(1.0, 2.5) / atteso_doppler(7.5, 9.0)
    err = (f[0] / f[1]) / att - 1
    # tolleranza 1%: velocità stimata da un fotogramma all'altro e tono che cambia a blocchi di mix (~11 ms)
    return giudica(abs(err) < 0.01, f'doppler tono 440 Hz a 100 m/s: {f[0]:.1f} -> {f[1]:.1f} Hz, rapporto {f[0]/f[1]:.3f}, '
                   f'formula {att:.3f}, errore {err*100:+.2f}% (max 1%)')


def doppler_motore():
    x = carica('doppler_motore')
    griglia = 80 * 2 ** (np.arange(0, np.log2(2500 / 80), 1 / 480))
    curve = []
    for da, a in [(1.0, 3.0), (7.0, 9.0)]:
        p, f = spettro(tratto(x, da, a), 16384)
        c = np.log(np.interp(griglia, f, p) + 1e-12)
        liscio = np.convolve(c, np.ones(241) / 241, 'same')   # via la pendenza (volume, aria): restano le righe
        curve.append((c - liscio)[240:-240])
    prima, dopo = curve
    passi = np.arange(0, 500)
    cor = [np.corrcoef(prima[k:], dopo[:len(dopo) - k])[0, 1] for k in passi]
    rap = 2 ** (passi[int(np.argmax(cor))] / 480)
    att = atteso_doppler(1.0, 3.0) / atteso_doppler(7.0, 9.0)
    err = rap / att - 1
    # tolleranza 4%: il campione vero ha righe larghe e cambia nel tempo
    return giudica(abs(err) < 0.04, f'doppler Merlin registrato: rapporto {rap:.3f}, formula {att:.3f}, '
                   f'errore {err*100:+.2f}% (max 4%), correlazione {max(cor):.2f}')


def radio():
    x = carica('radio')

    def banda(da):
        y = tratto(x, da, da + 0.05)
        s = np.fft.rfft(y * np.hanning(len(y)))
        f = np.fft.rfftfreq(len(y), 1 / SR)
        return 20 * np.log10(np.abs(s[(f > 7900) & (f < 8100)]).max() / len(y) + 1e-12)

    def liv(da, a):
        return np.median([banda(t) for t in np.arange(da, a, 0.05)])
    base = liv(0.5, 1.8)
    sotto = base - liv(2.2, 4.4)
    dopo = base - liv(6.0, 7.8)
    return giudica(6 <= sotto <= 15 and abs(dopo) < 0.5,
                   f'radio: il mondo scende di {sotto:.1f} dB (mediana mentre parla, attesi 6-15) e torna a {dopo:+.2f} dB (max 0.5)')


def regime():
    x = carica('regime')
    mb, ma, rb, ra = [centroide(tratto(x, i * 5 + 0.4, i * 5 + 4.9)) for i in range(4)]
    cambio = [abs(np.log2(ma / mb)), abs(np.log2(ra / rb))]
    diversi = [abs(np.log2(mb / rb)), abs(np.log2(ma / ra))]
    soglia = np.log2(1.12)
    return giudica(min(cambio) > soglia and min(diversi) > soglia,
                   f'regime (tono fermo, solo strati): centroide Merlin {mb:.0f} -> {ma:.0f} Hz, radiale {rb:.0f} -> {ra:.0f} Hz; '
                   f'fra i due aerei {abs(mb/rb-1)*100:.0f}% al minimo e {abs(ma/ra-1)*100:.0f}% al massimo (soglia 12% per ogni confronto)')


def cabina():
    x = carica('cabina')
    fuori, dentro = acuti(tratto(x, 0.5, 2.9)), acuti(tratto(x, 3.3, 5.8))
    return giudica(fuori - dentro >= 6, f'cabina: acuti (>1,2 kHz) sul totale {fuori:.1f} dB fuori, {dentro:.1f} dB dentro (almeno 6 dB in meno)')


def inizio(x, da, a):
    y = np.abs(tratto(x, da, a))
    return da + int(np.argmax(y > y.max() * 10 ** (-30 / 20))) / SR


def aria():
    x = carica('aria')
    v = inizio(x, 0.4, 3.5)
    l = inizio(x, 5.9, 9.0)
    cv, cl = acuti(tratto(x, v, v + 1.5), 4000), acuti(tratto(x, l, l + 1.5), 4000)
    return giudica(cv - cl >= 6, f'aria: stesso scoppio, alte (>4 kHz) sul totale {cv:.1f} dB a 20 m, {cl:.1f} dB a 800 m (almeno 6 dB in meno)')


def ritardo():
    x = carica('ritardo')
    vicino = inizio(x, 0.3, 4.0) - 0.5
    lontano = inizio(x, 5.2, 12.0) - 5.0
    mis, att = lontano - vicino, (1000 - 10) / C
    # tolleranza 40 ms: un fotogramma (17 ms) + un blocco di mix (11 ms) + margine sulla soglia d'attacco
    return giudica(abs(mis - att) < 0.04, f'ritardo: a 1 km il suono arriva {mis:.3f} s dopo quello a 10 m, attesi {att:.3f} (max 0.040 di errore)')


def _colpi(nome):
    y = tratto(carica(nome), 0.4, 3.56)
    h = 48
    e = np.array([np.sqrt(np.mean(np.diff(y[i:i + h * 3]) ** 2)) for i in range(0, len(y) - h * 3, h)])
    salita = np.maximum(e[3:] - e[:-3], 0)
    soglia = np.percentile(salita, 99.5) * 0.3
    ist = []
    for i in np.argsort(salita)[::-1]:
        if salita[i] < soglia:
            break
        if all(abs(i - j) > 55 for j in ist):
            ist.append(i)
    return np.diff(np.sort(ist)) * h / SR * 1000, len(ist)


def cadenza():
    ok = True
    for nome, fps in [('cadenza', 60), ('cadenza30', 30)]:
        d, n = _colpi(nome)
        buono = 35 <= n <= 37 and abs(np.median(d) - 83.3) < 4 and d.max() < 100 and d.min() > 66
        ok &= giudica(buono, f'raffica a {fps} fps: {n} colpi in 3 s (36 attesi), intervallo mediano {np.median(d):.1f} ms, '
                      f'min {d.min():.0f}, max {d.max():.0f} (83.3 attesi; limiti 66-100)')
    return ok


def musica():
    x = carica('musica')
    istanti = []
    for nome, da, a in [('calma', 0.3, 1.2), ('ingaggio', 3.0, 7.5)]:
        m = decodifica(os.path.join(AUDIO, 'suoni', nome + '.ogg'), ('-t', '1.5'))
        y = tratto(x, da, a + 1.6)
        n = 1 << int(np.ceil(np.log2(len(y) + len(m))))
        c = np.fft.irfft(np.fft.rfft(y, n) * np.conj(np.fft.rfft(m, n)))[:int((a - da) * SR)]
        istanti.append(da + int(np.argmax(c)) / SR)
    att = 2 * 4 * 60 / 110
    mis = istanti[1] - istanti[0]
    return giudica(abs(mis - att) < 0.05, f'musica: chiesto l\'ingaggio a 3.0 s, parte {mis:.3f} s dopo la calma '
                   f'(2 battute = {att:.3f} s, max 0.05 di errore)')


def tetto():
    e = esito_motore('tetto')
    ok = e['massimo_voci'] <= e['tetto'] == 32 and e.get('voci_dei_tre_vicini', 0) >= 5 and e['rubate'] + e['rifiutate'] > 0
    return giudica(ok, f"tetto: 40 aerei + 40 eventi, al massimo {e['massimo_voci']} voci (tetto {e['tetto']}), "
                   f"{e['rubate']} rubate, {e['rifiutate']} rifiutate, i tre aerei più vicini hanno {e.get('voci_dei_tre_vicini')} voci (min 5)")


def volume():
    ok = True
    for nome in ['demo', 'tetto']:
        r = subprocess.run(['ffmpeg', '-hide_banner', '-i', os.path.join(DIR, nome + '.wav'), '-af', 'ebur128=peak=true',
                            '-f', 'null', '-'], capture_output=True, text=True).stderr
        fine = r[r.rindex('Summary:'):]
        lufs = float(re.search(r'I:\s+(-?[\d.]+) LUFS', fine).group(1))
        picco = float(re.search(r'Peak:\s+(-?[\d.]+|-inf) dBFS', fine).group(1))
        ok &= giudica(picco <= -1.0 and -30 <= lufs <= -10, f'volume {nome}: {lufs:.1f} LUFS integrati, picco vero {picco:.1f} dBFS (max -1)')
    return ok


esiti = [globals()[n]() for n in sys.argv[2:]]
sys.exit(0 if all(esiti) else 1)
