#!/usr/bin/env python3
"""Rifà da capo godot/audio/suoni/ (OGG e RISORSE.json):
    python3 -I godot/strumenti/interfaccia/audio/prepara_suoni.py --originali CARTELLA [--solo a_segno,urti]

Con --solo rifà soltanto quei passi e lascia stare gli altri file.
Parte solo da registrazioni che si possono ripubblicare: i file CC0 di Freesound in src/apertura/suoni del gioco web, due
brani di Kevin MacLeod già lì, e gli originali scaricati a parte (archivio USC su Internet Archive, CC0, e brani di
MacLeod, CC BY 4.0), che restano fuori dal repo: la CARTELLA li contiene come li elenca licenze-audio.csv
(originali/motori/…), oppure si dà con la variabile AURORA_SUONI. Autore, licenza e indirizzo li legge da
docs/godot/g1/interfaccia/licenze-audio.csv: una sorgente che lì non è CC0 o CC BY ferma lo script. Il resto (radio,
clic, chitarra hawaiana) è sintetizzato qui. Stessi ingressi, stessi file.
Gli anelli si chiudono con un incrocio a potenza costante, nel punto in cui testa e coda si somigliano di più (per un
motore: un numero intero di giri).
"""
import argparse
import csv
import glob
import json
import os
import subprocess
import sys

import numpy as np

SR = 44100
RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../..'))
GIOCO = os.path.join(RADICE, 'app-sorgenti/aurora-squadron/pacifico')
USCITA = os.path.join(RADICE, 'godot/audio/suoni')
TABELLA_LICENZE = os.path.join(RADICE, 'docs/godot/g1/interfaccia/licenze-audio.csv')
ORIGINALI = os.environ.get('AURORA_SUONI', '')
AMMESSE = {'CC0 1.0': 'CC0', 'CC BY 4.0': 'CC-BY-4.0'}
PICCO_MASSIMO = -1.0        # dBFS, misurato sul file OGG riletto

licenze = {}
with open(TABELLA_LICENZE, encoding='utf-8') as f:
    for riga in csv.DictReader(f):
        if not riga['ritaglio']:
            licenze[riga['file']] = riga

risorse = []
usate = []                  # sorgenti lette per il file che si sta preparando
_memoria = {}


def sorgente(relativa, sr=SR, canali=1):
    riga = licenze.get(relativa)
    if riga is None or riga['licenza'] not in AMMESSE or 'pixabay' in riga['url'].lower():
        sys.exit(f'{relativa}: non è fra le sorgenti che si possono ripubblicare (licenze-audio.csv)')
    if relativa not in usate:
        usate.append(relativa)
    chiave = (relativa, sr, canali)
    if chiave not in _memoria:
        via = os.path.join(ORIGINALI, relativa[len('originali/'):]) if relativa.startswith('originali/') else os.path.join(GIOCO, relativa)
        grezzo = subprocess.run(['ffmpeg', '-v', 'error', '-i', via, '-ac', str(canali), '-ar', str(sr),
                                 '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        x = np.frombuffer(grezzo, np.float32).astype(np.float64)
        _memoria[chiave] = x.reshape(-1, canali) if canali > 1 else x
    return _memoria[chiave].copy()


def reg(nome):
    """una registrazione CC0 del trailer"""
    return sorgente(f'src/apertura/suoni/{nome}.mp3')


def orig(voce, da=0.0, a=0.0, canali=1):
    """un tratto (secondi) di un originale scaricato, chiamato con l'inizio del suo nome: 'motori/…__g04-14'"""
    trovati = [n for n in licenze if n.startswith('originali/' + voce)]
    if len(trovati) != 1:
        sys.exit(f'{voce}: in licenze-audio.csv ci sono {len(trovati)} originali che cominciano così')
    x = sorgente(trovati[0], SR, canali)
    return pezzo(x, da, a) if a else x


# ---------------------------------------------------------------- attrezzi

def pezzo(x, da, a, sr=SR):
    return x[int(round(da * sr)):int(round(a * sr))].copy()


def sfuma(x, entra=0.002, esce=0.02, sr=SR):
    a, b = min(len(x), max(1, int(sr * entra))), min(len(x), max(1, int(sr * esce)))
    forma = (slice(None), None) if x.ndim > 1 else slice(None)
    x[:a] *= np.linspace(0, 1, a)[forma]
    x[-b:] *= np.linspace(1, 0, b)[forma]
    return x


def anello(x, incrocio, sr=SR):
    """la coda si mescola sulla testa a potenza costante: l'anello si chiude da solo"""
    n = min(int(round(incrocio * sr)), len(x) // 3)
    m = len(x) - n
    y = x[:m].copy()
    t = (np.arange(n) + 0.5) / n
    su, giu = np.sin(t * np.pi / 2), np.cos(t * np.pi / 2)
    if x.ndim > 1:
        su, giu = su[:, None], giu[:, None]
    y[:n] = x[:n] * su + x[m:] * giu
    return y


def tono(x, r):
    """più acuto di r volte (e più corto di r): ricampionamento periodico"""
    n = len(x)
    m = int(round(n / r))
    X = np.fft.rfft(x)
    Y = np.zeros(m // 2 + 1, complex)
    k = min(len(X), len(Y))
    Y[:k] = X[:k]
    return np.fft.irfft(Y, m) * m / n


def filtro(x, alti=0.0, bassi=0.0, ordine=3, picchi=(), sr=SR):
    """passa-alto `alti`, passa-basso `bassi`, picchi (Hz, dB, larghezza in ottave): circolare, quindi adatto agli anelli"""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / sr)
    g = np.ones_like(f)
    if alti:
        g *= 1 / np.sqrt(1 + (alti / np.maximum(f, 1e-6)) ** (2 * ordine))
    if bassi:
        g *= 1 / np.sqrt(1 + (f / bassi) ** (2 * ordine))
    for fc, db, ottave in picchi:
        g *= 10 ** (db / 20 * np.exp(-0.5 * (np.log2(np.maximum(f, 1e-6) / fc) / (ottave / 2)) ** 2))
    return np.fft.irfft(X * g, len(x))


def senza_note(x, db=3.0, ottave=0.7):
    """toglie le note a un colpo: nessuna riga dello spettro resta più di `db` sopra la media di ciò che ha intorno.
    È ciò che separa una lamiera sfondata (rumore) da un campanello (poche righe che suonano)"""
    n = len(x)
    m = 1 << int(np.ceil(np.log2(n * 2)))
    X = np.fft.rfft(x, m)
    f = np.fft.rfftfreq(m, 1 / SR)
    c = np.concatenate([[0.0], np.cumsum(np.abs(X) ** 2)])
    a = np.searchsorted(f, f * 2 ** (-ottave / 2))
    b = np.maximum(np.searchsorted(f, f * 2 ** (ottave / 2)), a + 1)
    tetto = np.sqrt((c[b] - c[a]) / (b - a)) * 10 ** (db / 20)
    return np.fft.irfft(X * np.minimum(1, tetto / (np.abs(X) + 1e-12)), m)[:n]


def in_primo_piano(x, k, picchi, alti=75):
    """porta un suono davanti agli altri senza alzarne i picchi: la saturazione dà ai bassi le armoniche che anche
    l'altoparlante di un telefono sa suonare, poi si alza la fascia dove l'orecchio è più attento. Niente memoria e
    filtri circolari: un anello resta chiuso. `k` è quanto satura"""
    return filtro(np.tanh(filtro(x, alti=alti, ordine=2) * k), alti=alti, ordine=2, picchi=picchi)


def battito(x, hz, fondo, sr=SR):
    """modulazione d'ampiezza con un numero intero di cicli nell'anello"""
    n = len(x)
    cicli = max(1, round(hz * n / sr))
    t = np.arange(n) / n
    return x * (1 - fondo * 0.5 * (1 - np.cos(2 * np.pi * cicli * t)))


def somma(*coppie):
    """somma anelli di lunghezze diverse: si ripetono fino alla lunghezza del primo, ricucendo il giro"""
    n = len(coppie[0][0])
    y = np.zeros(n)
    for x, g in coppie:
        if len(x) != n:
            lungo = np.tile(x, n // len(x) + 2)
            x = anello(lungo[:n + SR // 4], 0.25)
        y += rms(x, -18) * g
    return y


def ciclo(nome, secondi=0.3):
    """la registrazione di un anello del trailer, richiusa su se stessa (lì ha 0,15 s di giunta per lato)"""
    x = reg(nome)
    return anello(x[int(0.1 * SR):len(x) - int(0.1 * SR)], secondi)


def rms(x, db):
    return x * (10 ** (db / 20) / (np.sqrt(np.mean(x ** 2)) + 1e-12))


def picco(x, db):
    return x * (10 ** (db / 20) / (np.abs(x).max() + 1e-12))


def limita(x, db=-2.0):
    """taglia morbido solo ciò che passa la soglia"""
    s = 10 ** (db / 20)
    g = s * 0.7
    alto = np.abs(x) > g
    y = x.copy()
    y[alto] = np.sign(x[alto]) * (g + (s - g) * np.tanh((np.abs(x[alto]) - g) / (s - g)))
    return y


def alla_pari(x, db):
    """porta a `db` i 4 decimi più forti: due varianti dello stesso suono con lo stesso picco possono distare 6 dB all'orecchio"""
    n = min(len(x), int(SR * 0.4))
    forza = np.convolve(x ** 2, np.ones(n) / n, 'valid')[::200].max()
    return x * 10 ** ((db - 10 * np.log10(forza + 1e-20)) / 20)


def scrivi(nome, x, sr=SR, qualita=2, nota='', gira=False):
    """un OGG con il picco vero sotto PICCO_MASSIMO, e la sua riga in RISORSE.json"""
    via = os.path.join(USCITA, nome + '.ogg')
    canali = 1 if x.ndim == 1 else x.shape[1]
    y = limita(x)
    if gira and qualita > 1:     # agli estremi di un anello il codificatore sbaglia di più: un gradino di qualità in più
        qualita += 1
    for _ in range(4):
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(sr), '-ac', str(canali), '-i', '-',
                        '-c:a', 'libvorbis', '-q:a', str(qualita), '-map_metadata', '-1', '-fflags', '+bitexact',
                        '-flags:a', '+bitexact', via], input=y.astype('<f4').tobytes(), check=True)
        r = subprocess.run(['ffmpeg', '-v', 'error', '-i', via, '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        p = 20 * np.log10(np.abs(np.frombuffer(r, np.float32)).max() + 1e-12)
        if p <= PICCO_MASSIMO:
            break
        y *= 10 ** ((PICCO_MASSIMO - 0.4 - p) / 20)
    else:
        sys.exit(f'{nome}: picco {p:.1f} dBFS')
    if gira:    # al punto di ripresa il salto fra due campioni dev'essere uno di quelli normali del suono
        z = np.frombuffer(r, np.float32).reshape(-1, canali)
        salto, normale = np.abs(z[0] - z[-1]).max(), np.quantile(np.abs(np.diff(z, axis=0)), 0.999)
        if salto > normale * 1.3:
            sys.exit(f'{nome}: giunzione che si sente (salto {salto:.3f}, normale {normale:.3f})')
    righe = [licenze[u] for u in usate]
    if not righe:
        risorse.append({'file': nome + '.ogg', 'origine': 'sintetizzato da strumenti/interfaccia/audio/prepara_suoni.py',
                        'autore': 'Aurora Pacific', 'licenza': 'propria'})
    else:
        lic = sorted({AMMESSE[r['licenza']] for r in righe})
        assert len(lic) == 1, nome
        autori = [r['autore'] + (f' «{r["fonte"].split(": ", 1)[1]}»' if lic[0] == 'CC-BY-4.0' else '') for r in righe]
        voce = {'file': nome + '.ogg', 'origine': ' + '.join(dict.fromkeys(r['url'] for r in righe)),
                'autore': ', '.join(dict.fromkeys(autori)), 'licenza': lic[0]}
        if nota:
            voce['nota'] = nota
        risorse.append(voce)
    usate.clear()


# ---------------------------------------------------------------- motori

def spiana(x, finestra=0.5, limite_db=4.0):
    """toglie le onde lente di volume (l'aereo che si avvicina o si allontana dal microfono)"""
    n = int(finestra * SR)
    c = np.concatenate([[0.0], np.cumsum(np.pad(x, (n // 2, n - n // 2), 'reflect') ** 2)])
    env = np.sqrt((c[n:] - c[:-n]) / n)[:len(x)]
    s = 10 ** (limite_db / 20)
    return x * np.clip(np.median(env) / (env + 1e-9), 1 / s, s)


def chiudi_motore(x, minimo=2.5, massimo=5.5, incrocio=0.3):
    """l'anello di un motore: fra le lunghezze permesse sceglie quella in cui il seguito somiglia di più alla testa
    (un numero intero di giri e di scoppi); l'incrocio tiene la potenza ferma anche se i due pezzi sono in parte uguali"""
    n = int(incrocio * SR)
    da, a = int(minimo * SR), min(int(massimo * SR), len(x) - n)
    assert a > da, 'tratto troppo corto per un anello'
    testa_, resto = x[:n], x[da:a + n]
    m = 1 << int(np.ceil(np.log2(len(resto) + n)))
    corr = np.fft.irfft(np.fft.rfft(resto, m) * np.conj(np.fft.rfft(testa_, m)), m)[:a - da + 1]
    c = np.concatenate([[0.0], np.cumsum(resto ** 2)])
    r = corr / (np.linalg.norm(testa_) * np.sqrt(c[n:] - c[:-n])[:a - da + 1] + 1e-12)
    k = int(np.argmax(r))
    lungo, uguali = da + k, max(float(r[k]), 0.0)
    y = x[:lungo].copy()
    t = (np.arange(n) + 0.5) / n
    su, giu = np.sin(t * np.pi / 2), np.cos(t * np.pi / 2)
    y[:n] = (x[:n] * su + x[lungo:lungo + n] * giu) / np.sqrt(1 + 2 * su * giu * uguali)
    return y


def alza(x, r):
    """tono() su un tratto qualunque: i bordi, che il ricampionamento periodico sporca, si buttano"""
    if r == 1.0:
        return x
    y = tono(x, r)
    n = int(0.05 * SR)
    return y[n:-n]


def motore(parti, picchi=()):
    """parti: (originale, da, a, altezza, peso). Si mescolano, si spianano, si tolgono il rombo sotto i 35 Hz e
    l'aria sopra i 9 kHz, e si chiudono ad anello"""
    pezzi = [(alza(orig(v, da, a), r), g) for v, da, a, r, g in parti]
    n = min(len(x) for x, _ in pezzi)
    y = sum(rms(spiana(x[:n]), -18) * g for x, g in pezzi)
    return chiudi_motore(filtro(y, alti=35, bassi=9000, ordine=2, picchi=picchi))


GRANDE_MINIMO = 'motori/radiale_grande_minimo__g04-11'
GRANDE_CROCIERA = 'motori/radiale_grande_crociera__g04-14'
GRANDE_PIENO = 'motori/radiale_grande_pieno__g04-27'
PICCOLO_MINIMO = 'motori/radiale_piccolo_minimo__r17-03'
PICCOLO_CROCIERA = 'motori/radiale_piccolo_crociera__r03-04'
TOSSISCE = 'motori/motore_tossisce__r02-40'
C47 = 'motori/bimotore_crociera__g05-09a'
BIMOTORE = 'motori/bimotore_crociera__g06-12'
C47_STOP = 'motori/spegnimento__g06-15a'
B17 = 'motori/quadrimotore_crociera__g07-18'

# famiglia -> strato -> (parti, picchi). L'altezza diversa da 1 è un timbro DERIVATO (dichiarato in suoni.json)
MOTORI = {
    'radiale': {      # Pratt & Whitney R-2800 e Wright R-2600: Hellcat, Corsair, Avenger
        'basso': ([(GRANDE_MINIMO, 1.8, 9.4, 1.0, 1.0)], [(260, 4, 1.4)]),
        'crociera': ([(GRANDE_CROCIERA, 2.5, 11.5, 1.0, 1.0)], []),
        'alto': ([(GRANDE_PIENO, 22.0, 45.0, 1.0, 1.0)], []),
    },
    'radiale_giapponese': {      # lo Zero: radiale più piccolo, più acuto
        'basso': ([(PICCOLO_MINIMO, 2.0, 13.0, 1.18, 1.0)], [(420, 5, 1.4)]),
        'crociera': ([(PICCOLO_CROCIERA, 4.0, 23.0, 1.06, 1.0)], [(380, 3, 1.2)]),
        'alto': ([(TOSSISCE, 22.0, 45.0, 1.2, 0.6), (PICCOLO_CROCIERA, 4.0, 23.0, 1.22, 1.0)], []),
    },
    'bimotore': {      # B-25, G3M, G4M: il battimento fra i due motori è quello della registrazione
        'basso': ([(BIMOTORE, 12.0, 35.0, 1.0, 1.0)], [(240, 4, 1.4)]),
        'crociera': ([(C47, 5.0, 40.0, 1.0, 1.0)], []),
        'alto': ([(C47, 20.0, 58.0, 1.14, 1.0), (C47_STOP, 6.0, 20.0, 1.05, 0.6)], []),
    },
    'quadrimotore': {      # B-17, B-29
        'basso': ([(B17, 9.0, 34.0, 0.86, 1.0)], [(230, 4, 1.4)]),
        'crociera': ([(B17, 9.0, 34.0, 1.0, 1.0)], []),
        'alto': ([(B17, 9.0, 34.0, 1.13, 1.0)], [(500, 3, 1.5)]),
    },
}


def linea_basso():
    """il Merlin del P-51: la registrazione di Freesound, che resta la migliore per un V12 in linea"""
    return filtro(tono(ciclo('merlin'), 0.84), alti=45, bassi=3000, picchi=[(330, 5, 1.0), (640, 5, 1.3)])


def linea_alto():
    return filtro(somma((ciclo('merlin'), 1.0), (anello(pezzo(reg('passaggio1'), 5.8, 8.4), 0.4), 0.55)),
                  alti=60, picchi=[(620, 4, 1.0), (1250, 3, 0.8)])


def rombo(x):
    """Davide, 23/12: «voglio sentire il rombo del motore». I bassi pulsano (un battito lento, come le pale) e una
    saturazione ne porta le armoniche dove arriva anche l'altoparlante di un telefono"""
    bassi = filtro(x, alti=45, bassi=300, ordine=2)
    corpo = filtro(np.tanh(rms(bassi, -14) * 6), alti=330, bassi=1500, ordine=2)
    return x + battito(corpo, 24, 0.75) * np.sqrt(np.mean(x ** 2) / (np.mean(corpo ** 2) + 1e-12)) * 0.9


def motori():
    """ogni famiglia a strati (giri bassi, di crociera, pieni), fuori e dentro l'abitacolo"""
    strati = [(f, s, lambda p=parti, q=picchi: motore(p, q)) for f, d in MOTORI.items() for s, (parti, picchi) in d.items()]
    strati += [('linea', 'basso', linea_basso), ('linea', 'alto', linea_alto)]
    for famiglia, strato, ricetta in strati:
        usate.clear()
        x = ricetta()
        sorgenti = list(usate)
        x = rombo(in_primo_piano(rms(x, -18), 3, ((650, 5, 2.4), (1600, 3, 1.4))))
        scrivi(f'motore_{famiglia}_{strato}', rms(x, -13), gira=True)
        usate[:] = sorgenti
        # da dentro: cofano e tettuccio tolgono l'aria e lasciano il corpo, anche dove l'altoparlante del telefono arriva
        dentro = filtro(x, bassi=1500, ordine=2, picchi=[(110, 4, 1.0), (420, 4, 1.3)])
        scrivi(f'motore_{famiglia}_{strato}_dentro', rms(dentro, -13), gira=True)


# ---------------------------------------------------------------- armi

def colpo_vero(x, vicino, durata, smorza):
    """il colpo registrato che parte intorno al secondo `vicino`: si taglia dove il volume sale di più (così alla
    cadenza giusta gli attacchi cadono tutti allo stesso passo), poi la coda si smorza perché i colpi restino staccati"""
    h = SR // 250      # 4 ms
    a, b = int((vicino - 0.02) * SR), int((vicino + 0.04) * SR)
    inviluppo = np.lib.stride_tricks.sliding_window_view(np.abs(x[a - h:b]), h).max(axis=1)
    i = a + int(np.argmax(inviluppo[h:] - inviluppo[:-h]))
    y = x[i - int(0.002 * SR):i + int(durata * SR)].copy()
    t = np.arange(len(y)) / SR
    y *= np.exp(-np.maximum(t - 0.015, 0.0) / smorza)
    y /= np.abs(y[:int(0.012 * SR)]).max() + 1e-12      # il picco dell'attacco vale 1 per tutti
    y = np.clip(y, -1.15, 1.15)
    return sfuma(y, 0.0005, 0.02)


def ferro(g, t, altezza, smorza):
    """risonanze di metallo non intonate fra loro, eccitate da un soffio di 2 ms: rumore che sa di ferro, non un campanello"""
    n, k = len(t), int(0.0025 * SR)
    soffio = np.zeros(n)
    soffio[:k] = g.standard_normal(k) * np.linspace(1, 0, k)
    y = np.zeros(n)
    for hz, forza, dura in ((830, 0.8, 1.2), (1190, 1.0, 1.0), (1730, 0.9, 0.9), (2410, 0.8, 0.75), (3170, 0.55, 0.6), (4050, 0.35, 0.5)):
        hz *= altezza * g.uniform(0.96, 1.04)
        modo = np.exp(-t / (smorza * dura)) * np.sin(2 * np.pi * hz * t + g.uniform(0, 6.3))
        r = np.fft.irfft(np.fft.rfft(soffio, 2 * n) * np.fft.rfft(modo, 2 * n))[:n]
        y += r / np.abs(r).max() * forza
    return y / np.abs(y).max()


def colpo_di_ferro(g, altezza, veri, lungo=1.0):
    """un «pam» (Davide, 23/12 sera: fra le tre prove ha scelto «più ferro», «con poco poco più bassi», un mix col «pom»
    di prima, e poi «più schiocco»): il colpo vero registrato, il ferro dell'arma, lo schiocco, e sotto un poco del petto
    che scende di tono.
    Poi silenzio fino al colpo dopo"""
    n = int(SR * 0.12 * lungo)
    t = np.arange(n) / SR
    st = altezza * g.uniform(0.975, 1.025)      # nessun colpo è identico al precedente
    attacco = 1 - np.exp(-t / 0.001)

    def rumore(alti, bassi, smorza):
        r = filtro(g.standard_normal(n), alti=alti, bassi=bassi, ordine=2)
        return r / np.abs(r).max() * np.exp(-t / smorza)

    v = filtro(np.pad(veri[g.integers(len(veri))], (0, n))[:n], alti=300, bassi=7000, ordine=2) * np.exp(-t / (0.030 * lungo))
    pugno = np.tanh(2 * np.sin(2 * np.pi * np.cumsum((120 + 90 * np.exp(-t / 0.012)) * st) / SR)) * attacco * np.exp(-t / (0.014 * lungo))
    y = (v / np.abs(v).max() * 0.7 + pugno * 0.3 + rumore(600 * st, 1400 * st, 0.012 * lungo) * 0.65
         + rumore(2000, 6000, 0.003) * 0.5 + ferro(g, t, st, 0.022 * lungo) * 0.9)
    y = senza_note(y, db=5.0)
    y /= np.abs(y).max()
    # i bassi: il petto del «pom», ma poco, se no torna il tamburo
    fase = 2 * np.pi * np.cumsum((175 + 250 * np.exp(-t / 0.015)) * st) / SR
    petto = np.sin(fase) + 0.55 * np.sin(2 * fase + 0.6) * np.exp(-t / 0.018) + 0.3 * np.sin(3 * fase) * np.exp(-t / 0.012)
    petto = np.tanh(petto * attacco * np.exp(-t / (0.022 * lungo)) * 2.8) / np.tanh(2.8)
    y += (petto + rumore(170 * st, 750 * st, 0.014 * lungo) * 0.6) * 0.35
    y = sfuma(y, 0.0004, 0.02)
    y /= np.abs(y).max()
    # lo schiocco fra 3 e 7 kHz (Davide, 23/12 notte: fra tre prove sui suoi video ha scelto «più schiocco»)
    r = filtro(g.standard_normal(n), alti=3100, bassi=7000, ordine=4)
    y += r / np.abs(r).max() * np.exp(-t / 0.016) * 0.8
    return sfuma(y / np.abs(y).max(), 0.0004, 0.02)


def raffica(colpi, al_secondo, quanti, seme):
    """`quanti` colpi alla cadenza esatta, messi in cerchio: l'anello non ha né inizio né fine"""
    g = np.random.default_rng(seme)
    n = int(round(quanti / al_secondo * SR))
    y = np.zeros(n)
    prima = -1
    for k in range(quanti):
        j = int(g.integers(len(colpi) - 1))      # mai due volte di fila lo stesso colpo
        prima = j + (j >= prima >= 0)
        c = colpi[prima] * g.uniform(0.9, 1.0)
        i = int(round(k * SR / al_secondo))
        np.add.at(y, (i + np.arange(len(c))) % n, c)
    return y


def coda(vera):
    """la fine registrata di una raffica e il suo ritorno dall'aria"""
    y = np.zeros(len(vera) + int(0.3 * SR))
    y[:len(vera)] += vera
    lontano = filtro(np.concatenate([vera, np.zeros(2000)]), bassi=1400)
    for ritardo, g in ((0.19, 0.22), (0.34, 0.12), (0.55, 0.06)):
        i = int(ritardo * SR)
        n = min(len(lontano), len(y) - i)
        y[i:i + n] += lontano[:n] * g
    return sfuma(y, 0.001, 0.15)


MG50 = 'armi/mg50_raffica__r12-10'


def armi():
    """una sola famiglia (Davide, 23/12: «gli spari devono assomigliarsi con piccole differenze»; la sera «pam pam pam»
    col rumore metallico): lo stesso colpo per tutte le armi automatiche; cambiano altezza, cadenza e durata. Le cadenze
    sono quelle che si devono sentire, a colpi staccati, non quelle vere dell'arma"""
    usate.clear()
    veri = [colpo_vero(orig(MG50), t, 0.12, 0.039) for t in (2.14, 3.008, 4.24, 5.108, 6.281, 7.503)]
    sorgenti = list(usate)
    nota = 'colpo sintetizzato in prepara_suoni.py, con sotto un colpo registrato'
    # nome, altezza, colpi al secondo, colpi nell'anello, durata del colpo, seme
    for nome, altezza, al_secondo, quanti, lungo, seme in (
            ('mg50', 1.0, 8, 16, 1.0, 3), ('mg77', 1.16, 10, 20, 0.85, 4), ('cannone20', 0.9, 6, 12, 1.2, 5)):
        g = np.random.default_rng(seme + 10)
        colpi = [colpo_di_ferro(g, altezza, veri, lungo) for _ in range(6)]
        giro = raffica(colpi, al_secondo, quanti, seme)
        usate[:] = sorgenti
        scrivi(nome, picco(giro, -3), nota=nota, gira=True)
        usate[:] = sorgenti
        # la coda: un ultimo colpo un poco più lungo, e il suo ritorno dall'aria
        scrivi(nome + '_coda', picco(coda(np.pad(colpo_di_ferro(g, altezza, veri, lungo * 1.8), (0, SR // 4))), -5), nota=nota)
        # la stessa raffica, dal posto di chi spara: più avanti dove l'orecchio è attento, senza riempire i vuoti
        usate[:] = sorgenti
        mie = in_primo_piano(picco(giro, 0), 1.6, ((1200, 4, 1.6), (2600, 4, 1.6)), 130)
        scrivi(nome + '_mia', picco(limita(picco(mie, -1.6)), -1.6), nota=nota, gira=True)


# ---------------------------------------------------------------- colpi a segno e scoppi

def colpo(nome, x, db=-3, entra=0.001, esce=0.05, nota=''):
    scrivi(nome, picco(sfuma(x, entra, esce), db), nota=nota)


def strati_insieme(*coppie):
    """somma suoni di lunghezze diverse, ciascuno col suo picco (dB), a partire dall'inizio"""
    y = np.zeros(max(len(x) for x, _ in coppie))
    for x, db in coppie:
        y[:len(x)] += picco(x, db)
    return y


def gomme():
    """Davide, 16/12: «gomme che stridono». La gomma ferma prende di colpo la velocità della pista: rumore con tre risonanze che
    trema perché la gomma salta, una nota a sega che scende, le due ruote a pochi millisecondi (la ricetta di audio/terra.js del gioco web)"""
    def risonanza(x, f0, q):
        f = np.fft.rfftfreq(len(x), 1 / SR)
        return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + ((f - f0) / (f0 / (2 * q))) ** 2), len(x))

    def inviluppo(t, dur, attacco=0.006):
        return np.minimum(t / attacco, 1) * np.exp(-np.maximum(t - attacco - dur * 0.35, 0) / (dur * 0.3))

    for nome, seme, dur, r in (('stridio1', 1612, 0.34, 0.97), ('stridio2', 1613, 0.42, 1.04)):
        g = np.random.default_rng(seme)
        y = np.zeros(int(SR * (dur * 2.2 + 0.05)))
        for dt, k in ((0.0, 1.0), (g.uniform(0.012, 0.042), 0.85)):
            n = len(y) - int(dt * SR)
            t = np.arange(n) / SR
            rumore = g.uniform(-1, 1, n)
            trema = 1 + 0.35 * np.sign(np.sin(2 * np.pi * g.uniform(38, 58) * t))
            v = np.zeros(n)
            for f0, q, lungo, forte in ((1120, 14, 1.0, 1.0), (1980, 16, 0.85, 0.55), (3200, 10, 0.6, 0.3), (650, 1.2, 0.7, 0.45)):
                b = risonanza(rumore, f0 * r, q)
                v += forte * b / np.sqrt(np.mean(b ** 2)) * inviluppo(t, dur * lungo)
            fase = np.cumsum(r * (860 - 160 * np.minimum(t / dur, 1)) / SR)
            nota = risonanza(2 * (fase % 1) - 1, 1700, 2.5)
            v = v * trema * 0.3 + nota * inviluppo(t, dur, 0.01) * 0.35
            y[len(y) - n:] += k * v
        colpo(nome, y, -4, 0.002, 0.05)


def urti():
    lamiera = 'impatti/colpi_lamiera__blltimpt-50-cal'
    bersagli = 'impatti/colpi_lamiera__blltimpt-shooting-gallery'
    for i, (da, suona) in enumerate(((3.22, 1.62), (3.84, 2.84), (4.54, 5.34))):
        colpo(f'lamiera{i + 1}', senza_note(orig(lamiera, da, da + 0.45)), -3, 0.001, 0.12)
        # sulla propria cellula: il colpo, più la lamiera che risponde bassa, sentita da dentro
        dentro = filtro(alza(orig(bersagli, suona - 0.06, suona + 0.55), 0.72), bassi=2600, ordine=2)
        botta = sfuma(orig(lamiera, da + 1.99, da + 2.45), 0.001, 0.2)
        colpo(f'lamiera_mia{i + 1}', senza_note(strati_insieme((botta, -3), (dentro, -7))), -3, 0.001, 0.15)
    for i, da in enumerate((0.95, 2.77, 4.21)):
        colpo(f'acqua{i + 1}', orig('impatti/colpi_acqua__', da, da + 0.5), -4, 0.004, 0.16)
    for i, (da, a) in enumerate(((0.665, 0.95), (1.445, 1.75))):
        colpo(f'terra{i + 1}', filtro(np.concatenate([pezzo(reg('impatti'), da, a), np.zeros(2200)]), bassi=650, ordine=2,
                                      picchi=[(110, 6, 1.2)]), -3, 0.001, 0.12)
    colpo('aggancio', filtro(tono(np.concatenate([pezzo(reg('impatti'), 0.665, 0.82), np.zeros(2200)]), 0.75), bassi=1800), -5, 0.001, 0.08)
    travi = 'impatti/metallo_torce__'
    for i, (da, urto) in enumerate(((2.2, 3.22), (22.2, 4.54))):
        colpo(f'strappo{i + 1}', strati_insieme((orig(travi, da, da + 1.8), -5), (orig(lamiera, urto, urto + 0.5), -3)), -3, 0.001, 0.5)
    colpo('torsione', orig(travi, 24.6, 28.6), -3, 0.05, 1.2)
    crolli = 'impatti/schianto_terra__'
    colpo('schianto_terra1', orig(crolli, 8.0, 11.6), -2, 0.004, 0.9)
    colpo('schianto_terra2', orig(crolli, 16.4, 19.8), -2, 0.004, 0.9)


def cannoni(scoppio, tuono):
    """i cannoni (Davide, 23/12 notte: «i suoni di guerra e spari dei cannoni»). Navali: la botta registrata, lo schiocco
    di uno scoppio secco, il rimbombo che torna dall'acqua; da lontano la botta scura e il tuono. Contraerea: due colpi di
    un pezzo automatico grosso, non più il cannone navale alzato di tono. Tutto saturato quanto basta perché anche
    l'altoparlante di un telefono, che sotto i 300 Hz non suona, senta il colpo"""
    navale = 'armi/cannone_navale__'

    def dopo(x, secondi):
        return np.pad(x, (int(secondi * SR), 0))

    def botta():
        return picco(orig(navale, 0.2, 3.3), 0)

    def rimbombo():
        return picco(filtro(orig(tuono, 2.8, 6.0), alti=120, bassi=900, ordine=2), 0)

    def schiocco():
        x = picco(filtro(orig(scoppio, 3.15, 3.5), alti=700, bassi=6000, ordine=2), 0)
        return x * np.exp(-np.arange(len(x)) / SR / 0.06)

    y = strati_insieme((botta(), 0), (schiocco(), -5), (dopo(rimbombo(), 0.18), -10))
    colpo('cannone_navale', in_primo_piano(picco(y, 0), 2.2, ((550, 4, 1.8), (1700, 3, 1.6)), 90), -2, 0.001, 0.8)
    b = botta()
    y = strati_insieme((filtro(b, bassi=1000, ordine=2), -2), (dopo(rimbombo(), 0.25), -4), (dopo(filtro(b, bassi=600, ordine=2), 0.62), -11))
    colpo('cannone_navale_lontano', in_primo_piano(picco(y, 0), 1.8, ((420, 4, 1.8), (800, 3, 1.4)), 90), -3, 0.012, 1.3)

    pezzo_grosso = 'armi/cannone20_sostituto__r12-33'
    for i, quando in enumerate((1.149, 3.217)):
        y = strati_insieme((colpo_vero(orig(pezzo_grosso), quando, 0.42, 0.13), 0), (schiocco()[:int(0.2 * SR)], -9))
        y = in_primo_piano(picco(y, 0), 2.0, ((700, 4, 1.8), (2200, 3, 1.6)), 100)
        scrivi(f'contraerea{i + 1}', sfuma(limita(alla_pari(y, -12), -2), 0.001, 0.1))      # alla pari all'orecchio
    b = filtro(colpo_vero(orig(pezzo_grosso), 3.217, 0.42, 0.16), bassi=1100, ordine=2)
    y = strati_insieme((b, 0), (dopo(b, 0.21), -10), (dopo(filtro(b, bassi=600, ordine=2), 0.47), -15))
    colpo('contraerea_lontana', in_primo_piano(picco(y, 0), 1.5, ((500, 4, 1.6),), 100), -3, 0.006, 0.25)


def scoppi():
    grandi = 'impatti/esplosione_vicina__explreal'
    r01, r06 = 'impatti/esplosione_vicina__r30-01', 'impatti/esplosione_vicina__r30-06'
    g32, r07 = 'impatti/esplosione_lontana__g33-32', 'impatti/esplosione_lontana__r30-07'
    for i, x in enumerate((orig(grandi, 0.0, 3.4), orig(r01, 7.68, 11.0), orig(r06, 3.15, 6.5))):
        scrivi(f'esplosione{i + 1}', sfuma(limita(alla_pari(x, -10), -2), 0.001, 0.9))
    colpo('esplosione_mia', strati_insieme((orig(r06, 9.75, 12.9), -3), (orig(grandi, 0.0, 3.4), -5)), -1.5, 0.001, 0.9)
    colpo('lontana1', filtro(orig(g32, 2.8, 7.3), bassi=1600, ordine=2), -2, 0.004, 1.5)
    colpo('lontana2', filtro(orig(r07, 20.0, 24.6), bassi=1600, ordine=2), -2, 0.004, 1.5)
    brevi = 'armi/contraerea_vicina__g33-30'
    for i, da in enumerate((18.17, 25.16, 40.84)):
        colpo(f'flak{i + 1}', orig(brevi, da, da + 1.15), -2, 0.001, 0.35)
    colpo('flak4', orig('armi/contraerea_vicina__explreal', 0.0, 2.3), -2, 0.001, 0.8)
    colpo('flak_lontana1', orig('armi/contraerea_lontana__explreal', 0.0, 3.2), -3, 0.004, 1.0)
    colpo('flak_lontana2', filtro(orig(brevi, 33.19, 34.6), bassi=1100, ordine=2), -3, 0.004, 0.6)
    profonde = 'impatti/esplosione_acqua__explreal'
    colpo('colonna1', orig(profonde, 0.53, 4.0), -2, 0.001, 0.9)
    colpo('colonna2', orig(profonde, 5.78, 9.3), -2, 0.001, 0.9)
    colpo('tuffo_grande', orig('impatti/schianto_mare_sostituto__', 4.05, 7.0), -2, 0.002, 0.7)
    colpo('siluro', orig('impatti/esplosione_acqua__g45-14', 10.1, 13.7), -2, 0.002, 0.9)
    cannoni(r06, g32)
    # la partenza di un razzo: secca, poi il soffio si allontana. Registrata bassa: senza le armoniche un telefono non la suona
    for i, da in enumerate((1.325, 11.015)):
        colpo(f'razzo{i + 1}', in_primo_piano(picco(orig('armi/razzo__gunartl', da, da + 1.5), 0), 1.5, ((800, 5, 2.2), (2200, 4, 1.5)), 110), -2, 0.002, 0.6)


# ---------------------------------------------------------------- aerei e navi

def aerei_e_navi():
    colpo('passaggio1', orig('motori/passaggio_radente__g04-28', 3.6, 6.7), -3, 0.25, 0.8)
    colpo('passaggio2', orig('motori/passaggio_radente__g04-15', 10.2, 13.3), -3, 0.25, 0.8)
    colpo('motore_rotto', orig('motori/motore_tossisce__aeroprop', 0.4, 5.6), -4, 0.05, 0.6)
    colpo('sirena', orig('navi/sirena_antiaerea__', 0.2, 6.4), -4, 0.02, 0.8)
    colpo('allarme_nave', orig('navi/allarme_bordo__boatsub', 18.55, 21.7), -4, 0.01, 0.4)
    scrivi('sala_macchine', rms(anello(orig('navi/sala_macchine__', 20.0, 24.6), 0.6), -20), gira=True)
    scrivi('onda_prua', rms(anello(orig('navi/onda_di_prua__', 8.0, 13.8), 0.8), -20), gira=True)


# ---------------------------------------------------------------- ambiente

def ambiente():
    scrivi('vento', rms(filtro(anello(orig('aereo/vento_cabina__', 10.0, 16.6), 0.6), alti=60), -18), gira=True)
    scrivi('mare', rms(anello(orig('ambiente/mare_aperto__', 40.0, 47.0), 1.0), -18), gira=True)
    brace = anello(orig('impatti/incendio__', 10.0, 14.6), 0.6)
    scrivi('fuoco', rms(somma((ciclo('fuoco'), 1.0), (filtro(brace, alti=60), 0.8)), -20), gira=True)
    scrivi('cabina', rms(anello(pezzo(reg('abitacolo'), 1.2, 6.2), 0.5), -20), gira=True)
    # picchiata: l'aria che urla e il fischio dell'elica in affondata
    fischio = anello(alza(orig('motori/picchiata__g04-17', 13.4, 17.6), 1.3), 0.5)
    urlo = filtro(anello(pezzo(reg('picchiata'), 4.6, 7.9), 0.5), alti=250, picchi=[(900, 5, 1.5)])
    aria = filtro(anello(orig('aereo/vento_cabina__', 20.0, 24.0), 0.5), alti=600)
    scrivi('picchiata', rms(somma((urlo, 1.0), (fischio, 0.8), (aria, 0.5)), -18), gira=True)
    rombo = battito(filtro(ciclo('vento'), alti=25, bassi=170), 11.0, 0.85)
    lamiera = filtro(anello(orig('aereo/vibrazione_cellula__', 7.5, 11.6), 0.5), alti=150, bassi=5000)
    scrivi('vibrazione', rms(somma((rombo, 1.0), (lamiera, 0.7)), -17), gira=True)

# ---------------------------------------------------------------- radio e clic: sintetizzati (nessun campione)

def sintetici():
    g = np.random.default_rng(1942)
    t = lambda s: np.arange(int(s * SR)) / SR
    rumore = lambda s: g.normal(0, 1, int(s * SR))
    for nome, durata, fischio in (('squelch_apri', 0.09, 1900.0), ('squelch_chiudi', 0.16, 1400.0)):
        u = t(durata)
        x = filtro(rumore(durata), alti=500, bassi=3000) * np.minimum(1, (durata - u) * 60) * 0.35
        x += np.sin(2 * np.pi * fischio * u) * np.exp(-u * 70) * 0.5
        x[:40] += g.normal(0, 0.6, 40)
        colpo(nome, x, -9, 0.0005, 0.01)
    crepiti = np.zeros(SR * 3)
    for i in g.integers(0, len(crepiti) - 200, 70):
        crepiti[i:i + 60] += g.normal(0, 1, 60) * np.exp(-np.arange(60) / 12) * g.uniform(0.5, 3)
    scrivi('fruscio', rms(filtro(rumore(3.0) * 0.25 + crepiti, alti=450, bassi=2800), -30), gira=True)

    def scatto(freq, smorza, durata, forte=1.0):
        u = t(durata)
        return (np.sin(2 * np.pi * freq * u) * 0.6 + filtro(rumore(durata), alti=1500) * 0.4) * np.exp(-u * smorza) * forte

    def metti(durata, *colpi_):
        y = np.zeros(int(durata * SR))
        for quando, x in colpi_:
            i = int(quando * SR)
            y[i:i + len(x)] += x[:len(y) - i]
        return y

    colpo('ui_clic', scatto(2100, 320, 0.05), -10, 0.0003, 0.005)
    colpo('ui_conferma', metti(0.16, (0.0, scatto(850, 110, 0.07)), (0.055, scatto(1700, 90, 0.09))), -8, 0.0003, 0.01)
    colpo('ui_indietro', metti(0.14, (0.0, scatto(1300, 130, 0.06)), (0.05, scatto(620, 90, 0.08))), -9, 0.0003, 0.01)
    colpo('ui_errore', metti(0.24, (0.0, scatto(230, 40, 0.1)), (0.11, scatto(190, 35, 0.12))), -8, 0.001, 0.02)


def secco(x, coda_ms=0.0, spinta=2.6):
    """Davide, 24/12: il colpo a segno e l'abbattimento si devono sentire sopra motore e raffica, anche dal telefono:
    più presenza fra 700 e 4500 Hz e un filo di saturazione, a parità di picco. Con `coda_ms` la coda si accorcia"""
    y = filtro(np.pad(x, (0, len(x))), alti=250, ordine=2, picchi=[(1800, 7, 2.2)])[:len(x)]
    y = senza_note(y)
    y = np.tanh(spinta * y / np.abs(y).max())
    if coda_ms:
        y *= np.exp(-np.maximum(np.arange(len(y)) / SR - 0.05, 0) / (coda_ms / 1000))
    return sfuma(y, 0.0003, 0.03)


def cala(x, ms):
    return x * np.exp(-np.arange(len(x)) / SR / (ms / 1000))


def a_segno():
    """i segni per chi spara: un proiettile che entra nella carlinga e un aereo abbattuto. Solo registrazioni: colpi di
    .50 sul metallo e carrozzerie che si sfasciano, senza nessuna riga che suoni come una nota. (La prima versione era
    fatta di tre seni a 1,2, 2,7 e 4,4 kHz: Davide, 22/12: «tin tin, come se stessi sgranocchiando dei Lego»)"""
    colpi, sfascio = 'impatti/colpi_lamiera__blltimpt-50-cal', 'impatti/schianto_terra__'

    def dall_attacco(voce, circa, durata):
        """il colpo tagliato sul suo attacco, che sta subito dopo il secondo `circa`"""
        x = orig(voce, circa - 0.02, circa + durata + 0.05)
        h = SR // 500
        e = np.array([np.abs(x[i:i + h]).max() for i in range(0, int(0.06 * SR), h // 2)])
        k = int(np.argmax(np.diff(e))) * (h // 2)
        return x[max(0, k - 20):k + int(durata * SR)]

    def pieno(x, spinta):
        """un filo di saturazione: più corpo a parità di picco"""
        return np.tanh(spinta * x / np.abs(x).max()) / np.tanh(spinta)

    def buco(colpo_, strappo):
        x = dall_attacco(colpi, colpo_, 0.22)
        schiocco = cala(filtro(x, alti=900, bassi=5200, ordine=2), 14)                             # il proiettile che arriva
        corpo = cala(filtro(x, alti=130, bassi=900, ordine=2, picchi=[(330, 5, 1.4)]), 48)         # la carlinga che incassa
        lamiera = cala(filtro(senza_note(orig(sfascio, strappo, strappo + 0.2), 2), alti=450, bassi=3200, ordine=2), 42)
        y = strati_insieme((schiocco, -5), (corpo, -1.5), (sfuma(lamiera, 0.004, 0.03), -7))       # l'alluminio che si apre
        return pieno(sfuma(senza_note(y), 0.0005, 0.05), 2.0)

    buchi = [(2.119, 7.776), (3.202, 8.036), (3.850, 16.671), (5.197, 20.807), (6.789, 8.30)]
    for i, (a, b) in enumerate(buchi):
        colpo(f'a_segno{i + 1}', secco(buco(a, b), 60), -2.5, 0.0003, 0.03)
    for i, da in enumerate((12.665, 8.0)):
        crollo = sfuma(filtro(senza_note(orig(sfascio, da, da + 0.85)), alti=300, bassi=3600, ordine=2), 0.004, 0.4)
        botto = cala(filtro(orig('impatti/esplosione_vicina__explreal', 0.0, 1.0), alti=60, bassi=700, ordine=2, picchi=[(260, 4, 1.4)]), 170)
        insieme = pieno(sfuma(senza_note(strati_insieme((crollo, -3), (botto, -3), (buco(*buchi[1]), -4))), 0.0005, 0.3), 1.8)
        colpo(f'abbattuto{i + 1}', secco(insieme, 250, 1.5), -2.5 - i, 0.0005, 0.2)     # il secondo crollo è più pieno: 1 dB sotto, alla pari


# ---------------------------------------------------------------- il carrello di chi gioca

def carrello():
    """il carrello dell'aereo di chi gioca (audio/carrello_audio.gd). L'anello è la meccanica che gira: la pompa idraulica di
    un periscopio, il fischio di un motorino abbassato di tono e i denti degli ingranaggi che battono. Il blocco è un colpo
    secco: due sportelli di ferro che si chiudono e lo scatto di una serratura. Tutto sopra i 300 Hz, come dal telefono"""
    olio = filtro(orig('aereo/carrello_flap', 7.2, 10.6), alti=400, bassi=5000, ordine=2)
    motorino = filtro(alza(orig('aereo/carrello_motorino', 21.6, 24.6), 0.65), alti=450, bassi=4200, ordine=3)
    denti = filtro(orig('aereo/carrello_ingranaggi', 3.0, 6.4), alti=350, bassi=2800, ordine=2)
    n = len(olio)
    y = rms(olio, -18) + rms(motorino[:n], -18) * 1.1 + rms(denti[:n], -18) * 0.6
    y = battito(anello(y, 0.4), 13, 0.35)
    scrivi('carrello_moto', rms(y, -17), nota='modifiche: tagliato, filtrato, motorino abbassato di tono, mescolato e chiuso ad anello', gira=True)

    sportelli = orig('aereo/carrello_blocco', 13.38, 13.66)
    scatto_ = orig('aereo/carrello_scatto', 2.44, 2.56)
    y = strati_insieme((cala(filtro(sportelli, alti=250, bassi=3200, ordine=2), 70), 0), (cala(filtro(scatto_, alti=900, bassi=5500, ordine=2), 30), -5))
    colpo('carrello_blocco', secco(senza_note(y), 90, 2.0), -2.5, 0.0005, 0.04, nota='modifiche: tagliato, filtrato, mescolato, coda corta')


# ---------------------------------------------------------------- la radio di Honolulu: chitarra hawaiana sintetizzata

def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def steel(da_nota, nota, durata):
    """una nota di chitarra hawaiana: si arriva scivolando col ferro da `da_nota`, poi il vibrato lento"""
    t = np.arange(int(durata * SR)) / SR
    scivolo = np.clip(t / 0.16, 0, 1)
    altezza = da_nota + (nota - da_nota) * (scivolo * scivolo * (3 - 2 * scivolo))
    altezza = altezza + 0.28 * np.clip((t - 0.3) / 0.3, 0, 1) * np.sin(2 * np.pi * 5.6 * t)
    fase = 2 * np.pi * np.cumsum(midi(altezza)) / SR
    y = sum(np.sin(k * fase) / k ** 1.3 * np.exp(-t * (0.5 + 0.45 * k)) for k in range(1, 9))
    return sfuma(y * np.minimum(1, t / 0.012), 0.002, min(0.12, durata / 3))


def corda(g, nota, durata, chiara=0.5):
    """una corda pizzicata (Karplus-Strong): l'ukulele e il contrabbasso"""
    periodo = int(round(SR / midi(nota)))
    anello_ = g.uniform(-1, 1, periodo)
    anello_ = chiara * anello_ + (1 - chiara) * (anello_ + np.roll(anello_, 1) + np.roll(anello_, 2)) / 3
    y = np.zeros(int(durata * SR))
    for i in range(0, len(y), periodo):
        y[i:i + periodo] = anello_[:len(y) - i]
        anello_ = 0.497 * (anello_ + np.roll(anello_, -1))
    return sfuma(y, 0.001, 0.05)


def honolulu():
    """Dodici battute originali (melodia composta qui, non ne cita nessuna) sul giro G E7 A7 D7, con ritmo dondolato,
    suonate come le manderebbe una radio a onde medie: banda stretta, un po' di saturazione, fruscio, il segnale che
    va e viene. Anello senza giunzione: le note che finiscono oltre la fine rientrano dall'inizio."""
    g = np.random.default_rng(1941)
    bpm = 92.0
    battito_s = 60 / bpm
    n = int(round(12 * 4 * battito_s * SR))
    y = np.zeros(n)

    def metti(quando, x, peso):
        """quando = battiti dall'inizio; l'ottavo in levare cade ai due terzi (dondolo)"""
        intero, resto = divmod(quando, 1.0)
        i = int(round((intero + (2 / 3 if abs(resto - 0.5) < 0.01 else resto)) * battito_s * SR))
        np.add.at(y, (i + np.arange(len(x))) % n, x * peso)

    accordi = {'G': (31, 38, [62, 67, 71]), 'E7': (28, 35, [62, 68, 71]), 'A7': (33, 40, [61, 67, 69]),
               'D7': (26, 33, [60, 66, 69]), 'C': (36, 31, [60, 64, 67])}
    giro = ['G', 'E7', 'A7', 'D7', 'G', 'E7', 'A7', 'D7', 'C', 'G', 'D7', 'G']
    for battuta, nome in enumerate(giro):
        fondamentale, quinta, note = accordi[nome]
        for tempo, basso in ((0, fondamentale), (2, quinta)):
            metti(battuta * 4 + tempo, corda(g, basso + 12, 0.8, 0.15), 0.5)
        for tempo, forte, verso in ((1, 1.0, 1), (2.5, 0.55, -1), (3, 1.0, 1), (3.5, 0.5, -1)):
            for k, nota in enumerate(note[::verso]):
                metti(battuta * 4 + tempo + k * 0.022, corda(g, nota, 0.35, 0.8), 0.2 * forte)
    # la melodia: (battito nella battuta, nota, durata in battiti, da quale nota scivola)
    melodia = [
        [(0.0, 74, 1.5, 72), (1.5, 76, 0.5, 76), (2.0, 71, 2.0, 74)],
        [(0.0, 68, 1.0, 66), (1.0, 71, 1.0, 71), (2.0, 76, 1.5, 74), (3.5, 74, 0.5, 74)],
        [(0.0, 73, 2.5, 76), (2.5, 69, 0.5, 69), (3.0, 71, 1.0, 69)],
        [(0.0, 72, 1.0, 71), (1.0, 69, 1.0, 69), (2.0, 66, 2.0, 62)],
        [(0.5, 67, 0.5, 67), (1.0, 71, 1.0, 69), (2.0, 74, 2.0, 71)],
        [(0.0, 80, 1.5, 76), (1.5, 76, 0.5, 76), (2.0, 74, 2.0, 76)],
        [(0.0, 73, 1.0, 71), (1.0, 76, 1.0, 73), (2.0, 79, 2.0, 76)],
        [(0.0, 78, 1.5, 79), (1.5, 76, 0.5, 76), (2.0, 74, 2.0, 72)],
        [(0.0, 76, 2.0, 79), (2.0, 72, 1.0, 72), (3.0, 76, 1.0, 74)],
        [(0.0, 74, 2.5, 76), (2.5, 71, 0.5, 71), (3.0, 67, 1.0, 69)],
        [(0.0, 69, 1.0, 67), (1.0, 72, 1.0, 71), (2.0, 78, 2.0, 74)],
        [(0.0, 79, 3.0, 74)],
    ]
    for battuta, frase in enumerate(melodia):
        for tempo, nota, durata, da_nota in frase:
            x = steel(da_nota, nota, durata * battito_s + 0.25)
            metti(battuta * 4 + tempo, x, 0.3)
            if durata >= 1.5:      # sulle note lunghe entra la seconda corda, una terza o una quarta sotto
                sotto = next(v for v in (nota - 3, nota - 4, nota - 5) if v % 12 in {m % 12 for m in accordi[giro[battuta]][2]} or v == nota - 5)
                metti(battuta * 4 + tempo + 0.02, steel(da_nota - (nota - sotto), sotto, durata * battito_s + 0.2), 0.13)
    # la radio: banda stretta, valvole, fruscio, qualche scarica, il segnale che va e viene, un fischio lontano
    y = rms(filtro(y, alti=320, bassi=3400, ordine=4, picchi=[(1400, 4, 1.6)]), -16)
    y = np.tanh(y * 2.2) / 2.2
    t = np.arange(n) / n
    y *= 1 + 0.2 * np.sin(2 * np.pi * 3 * t) + 0.08 * np.sin(2 * np.pi * 7 * t + 1.3)
    fondo = filtro(g.normal(0, 1, n), alti=400, bassi=3600)
    scariche = np.zeros(n)
    for i in g.integers(0, n - 300, 40):
        scariche[i:i + 120] += g.normal(0, 1, 120) * np.exp(-np.arange(120) / 25) * g.uniform(0.4, 2.0)
    fischio = np.sin(2 * np.pi * np.cumsum(2900 + 25 * np.sin(2 * np.pi * 2 * t)) / SR)
    return y + rms(fondo, -41) + filtro(scariche, alti=500, bassi=3600) * 0.012 + fischio * 0.0018


# ---------------------------------------------------------------- musica

def pari_al_telefono(x, db=-19):
    """porta un brano al volume degli altri, a metà fra ciò che si sente in cuffia e ciò che resta sull'altoparlante di un
    telefono (sopra i 300 Hz): un brano tutto bassi, uguale in cuffia, dal telefono spariva"""
    forza = lambda y: 10 * np.log10(np.mean(y ** 2) + 1e-20)
    alto = np.stack([filtro(x[:, c], alti=300, ordine=2) for c in range(x.shape[1])], axis=1)
    return x * 10 ** ((db - 0.5 * forza(x) - 0.5 * (forza(alto) + 6)) / 20)


def brano(nome, voce, da, bpm=0.0, battute=0, misura=4, a=0.0, sfuma_fine=1.5):
    """con bpm e battute è un anello di battute intere (incrocio di 1,2 s al giro); senza, un finale che finisce.
    voce: un originale scaricato, oppure un brano già nel gioco web (src/…)"""
    x = sorgente(voce, SR, 2) if voce.startswith('src/') else orig(voce, canali=2)
    if battute:
        n = int(round(battute * misura * 60 / bpm * SR))
        xf = int(1.2 * SR)
        d = x[int(da * SR):int(da * SR) + n + xf]
        y = anello(d, 1.2)
        assert len(y) == n, nome
    else:
        y = sfuma(pezzo(x, da, a), 0.05, sfuma_fine)
    scrivi(nome, pari_al_telefono(y), SR, 1, nota='modifiche: tagliato, volume, ' + ('anello' if battute else 'dissolvenze'),
           gira=bool(battute))


def musica():
    web = 'src/musica/kevin-macleod-{}.mp3'
    # tempi e primo battito misurati dagli attacchi, e ogni anello provato sulla giunta (ritmo e armonia che combaciano);
    # che la prima battuta sia quella giusta resta [DA VERIFICARE a orecchio]
    brano('musica_menu', 'musica/menu_eroico__', 50.98, bpm=130.0, battute=16)
    brano('musica_calma', web.format('americana'), 8.0, bpm=103, battute=16)
    brano('musica_tensione', 'musica/attesa_volo__', 281.676, bpm=153.5, battute=16)      # arrivano i nemici
    brano('musica_ingaggio', 'musica/combattimento__five-armies', 25.28, bpm=114, battute=16)
    brano('musica_ingaggio2', 'musica/combattimento__exciting-trailer', 33.05, bpm=180.1, battute=24, misura=3)
    # l'ondata è finita: ogni battaglia si chiude col finale del suo stesso brano, preso da un inizio di battuta
    brano('musica_respiro', 'musica/combattimento__five-armies', 141.08, a=151.6, sfuma_fine=2.0)
    brano('musica_respiro2', 'musica/combattimento__exciting-trailer', 62.03, a=72.0, sfuma_fine=1.0)
    brano('musica_ripresa', 'musica/missione_navale__at-launch', 9.95, bpm=102, battute=16)      # e si riparte
    brano('musica_vittoria', web.format('thaxted'), 99.0, a=139.0, sfuma_fine=3.0)
    brano('musica_sconfitta', 'musica/sconfitta_lutto__for-the', 40.0, a=74.0, sfuma_fine=6.0)
    usate.clear()
    scrivi('radio_honolulu', rms(honolulu(), -19), SR, 1, gira=True)


def menu():
    """i suoni della scena del menu: nel browser devono esserci prima del primo volo, quindi si chiamano «ui_» (stanno nel
    pacchetto di partenza, comune/taglio.gd). Due copie leggere di registrazioni già preparate (per rifarle da sole:
    --originali qualunque cartella, --solo menu) e il soffio sintetizzato che accompagna il cambio di schermata"""
    with open(os.path.join(USCITA, 'RISORSE.json'), encoding='utf-8') as f:
        gia = {r['file']: r for r in json.load(f)['risorse']}
    for nome, da, gira in (('ui_motore', 'motore_radiale_basso', True), ('ui_passaggio', 'passaggio1', False)):
        grezzo = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(USCITA, da + '.ogg'), '-ac', '1', '-ar', str(SR),
                                 '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        scrivi(nome, np.frombuffer(grezzo, np.float32).astype(np.float64), qualita=0, gira=gira)
        risorse[-1] = dict(gia[da + '.ogg'], file=nome + '.ogg')
    # il soffio: rumore dentro una banda che sale da 350 a 2600 Hz (filtro a stato variabile), con l'entrata e l'uscita morbide
    n = int(0.34 * SR)
    g = np.random.default_rng(1943)
    rumore, y = g.normal(0, 1, n), np.zeros(n)
    basso = banda = 0.0
    for i in range(n):
        f = 2 * np.sin(np.pi * 350 * (2600 / 350) ** (i / n) / SR)
        basso += f * banda
        banda += f * (rumore[i] - basso - 0.9 * banda)
        y[i] = banda
    y *= np.sin(np.pi * np.arange(n) / n) ** 2
    colpo('ui_passa', y, -12, 0.002, 0.04)


PASSI = (motori, armi, gomme, urti, scoppi, aerei_e_navi, ambiente, sintetici, a_segno, carrello, musica, menu)


def main():
    global ORIGINALI
    arg = argparse.ArgumentParser(description='Rifà godot/audio/suoni/')
    arg.add_argument('--originali', default=ORIGINALI, help='cartella con gli originali scaricati (o AURORA_SUONI)')
    arg.add_argument('--solo', default='', help='solo questi passi, separati da virgole: ' + ', '.join(p.__name__ for p in PASSI))
    ORIGINALI = arg.parse_args().originali
    solo = [n for n in arg.parse_args().solo.split(',') if n]
    if set(solo) - {p.__name__ for p in PASSI}:
        sys.exit('passi sconosciuti: ' + ', '.join(sorted(set(solo) - {p.__name__ for p in PASSI})))
    if not os.path.isdir(ORIGINALI):
        sys.exit('manca la cartella degli originali: --originali CARTELLA oppure AURORA_SUONI')
    os.makedirs(USCITA, exist_ok=True)
    elenco = os.path.join(USCITA, 'RISORSE.json')
    prima = []
    if os.path.exists(elenco):
        with open(elenco, encoding='utf-8') as f:
            prima = json.load(f)['risorse']
    for passo in PASSI:
        if solo and passo.__name__ not in solo:
            continue
        usate.clear()
        passo()
    fatti = {r['file'] for r in risorse}
    for r in risorse:
        r['da'] = 'prepara_suoni.py'
    # spariscono solo i file che aveva fatto lo script e che non fa più; quelli aggiunti a mano restano
    for r in prima if not solo else []:
        if r.get('da') == 'prepara_suoni.py' and r['file'] not in fatti:
            for via in (r['file'], r['file'] + '.import'):
                if os.path.exists(os.path.join(USCITA, via)):
                    os.remove(os.path.join(USCITA, via))
    restano = [r for r in prima if (solo or r.get('da') != 'prepara_suoni.py') and r['file'] not in fatti
               and os.path.exists(os.path.join(USCITA, r['file']))]
    with open(elenco, 'w', encoding='utf-8') as f:
        f.write('{\n "risorse": [\n')
        f.write(',\n'.join('  ' + json.dumps(r, ensure_ascii=False) for r in sorted(risorse + restano, key=lambda r: r['file'])))
        f.write('\n ]\n}\n')
    peso = sum(os.path.getsize(os.path.join(USCITA, f)) for f in fatti)
    totale = sum(os.path.getsize(os.path.join(USCITA, f)) for f in os.listdir(USCITA))
    print(f'{len(fatti)} suoni, {peso / 1e6:.2f} MB (cartella intera {totale / 1e6:.2f} MB) in {os.path.relpath(USCITA, RADICE)}')


if __name__ == '__main__':
    main()
