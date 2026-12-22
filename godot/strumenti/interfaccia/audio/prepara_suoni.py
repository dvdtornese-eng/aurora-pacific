#!/usr/bin/env python3
"""Rifà da capo godot/audio/suoni/ (OGG e RISORSE.json):  python3 -I godot/strumenti/interfaccia/audio/prepara_suoni.py

Parte solo da registrazioni che si possono ripubblicare: i 24 file CC0 di Freesound in src/apertura/suoni del gioco web
e i tre brani CC BY 4.0 di Kevin MacLeod. Autore, licenza e indirizzo li legge da docs/godot/g1/interfaccia/licenze-audio.csv:
una sorgente che lì non è CC0 o CC BY ferma lo script. Il resto (radio, clic) è sintetizzato qui. Stessi ingressi, stessi file.
Gli anelli si lavorano in frequenza, cioè come suoni periodici: il punto di ripresa non ha giunzioni.
"""
import csv
import json
import os
import subprocess
import sys

import numpy as np

SR = 32000                  # le sorgenti del trailer sono a 32 kHz: non si inventa nulla sopra
SR_MUSICA = 44100
RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../..'))
GIOCO = os.path.join(RADICE, 'app-sorgenti/aurora-squadron/pacifico')
USCITA = os.path.join(RADICE, 'godot/audio/suoni')
TABELLA_LICENZE = os.path.join(RADICE, 'docs/godot/g1/interfaccia/licenze-audio.csv')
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
        grezzo = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(GIOCO, relativa), '-ac', str(canali), '-ar', str(sr),
                                 '-f', 'f32le', '-'], capture_output=True, check=True).stdout
        x = np.frombuffer(grezzo, np.float32).astype(np.float64)
        _memoria[chiave] = x.reshape(-1, canali) if canali > 1 else x
    return _memoria[chiave].copy()


def reg(nome):
    """una registrazione CC0 del trailer"""
    return sorgente(f'src/apertura/suoni/{nome}.mp3')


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


def scrivi(nome, x, sr=SR, qualita=3, nota='', gira=False):
    """un OGG con il picco vero sotto PICCO_MASSIMO, e la sua riga in RISORSE.json"""
    via = os.path.join(USCITA, nome + '.ogg')
    canali = 1 if x.ndim == 1 else x.shape[1]
    y = limita(x)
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
        if salto > normale:
            sys.exit(f'{nome}: giunzione che si sente (salto {salto:.3f}, normale {normale:.3f})')
    righe = [licenze[u] for u in usate]
    if not righe:
        risorse.append({'file': nome + '.ogg', 'origine': 'sintetizzato da strumenti/interfaccia/audio/prepara_suoni.py',
                        'autore': 'Aurora Pacific', 'licenza': 'propria'})
    else:
        lic = sorted({AMMESSE[r['licenza']] for r in righe})
        assert len(lic) == 1, nome
        voce = {'file': nome + '.ogg', 'origine': ' + '.join(dict.fromkeys(r['url'] for r in righe)),
                'autore': ', '.join(dict.fromkeys(r['autore'] for r in righe)), 'licenza': lic[0]}
        if nota:
            voce['nota'] = nota
        risorse.append(voce)
    usate.clear()


# ---------------------------------------------------------------- motori

def stabile_tossisce():
    """i tre tratti senza buchi del motore a elica, cuciti"""
    x = reg('tossisce')
    parti = [pezzo(x, 0.3, 2.15), pezzo(x, 2.75, 3.95), pezzo(x, 4.5, 5.4)]
    y = parti[0]
    n = int(0.12 * SR)
    t = np.linspace(0, 1, n)
    for p in parti[1:]:
        y = np.concatenate([y[:-n], y[-n:] * np.cos(t * np.pi / 2) + p[:n] * np.sin(t * np.pi / 2), p[n:]])
    return anello(y, 0.2)


def motori():
    """tre famiglie, due strati ciascuna (giri bassi e alti), fuori e dentro l'abitacolo.
    Non ci sono registrazioni separate dei radiali: i loro timbri sono DERIVATI (dichiarato in suoni.json)."""
    ricette = {
        'linea': (
            lambda: filtro(tono(ciclo('merlin'), 0.84), bassi=2200, picchi=[(330, 5, 1.0)]),
            lambda: filtro(somma((ciclo('merlin'), 1.0), (anello(pezzo(reg('passaggio1'), 5.8, 8.4), 0.4), 0.55)),
                           alti=60, picchi=[(620, 4, 1.0), (1250, 3, 0.8)]),
        ),
        'radiale': (
            lambda: battito(filtro(tono(stabile_tossisce(), 0.62), bassi=1100, picchi=[(75, 8, 1.2), (160, 4, 1.0)]), 9.0, 0.45),
            lambda: battito(filtro(somma((tono(stabile_tossisce(), 0.86), 1.0), (tono(anello(pezzo(reg('giri'), 2.0, 5.6), 0.5), 0.9), 0.7)),
                                   bassi=2300, picchi=[(110, 6, 1.2)]), 18.0, 0.25),
        ),
        'radiale_giapponese': (
            lambda: battito(filtro(tono(stabile_tossisce(), 1.18), alti=150, bassi=3200, picchi=[(700, 7, 1.0)]), 13.0, 0.4),
            lambda: battito(filtro(somma((tono(stabile_tossisce(), 1.6), 1.0), (tono(anello(pezzo(reg('giri'), 2.0, 5.6), 0.5), 1.35), 0.6)),
                                   alti=240, bassi=6000, picchi=[(1500, 8, 1.0)]), 27.0, 0.3),
        ),
    }
    for famiglia, (basso, alto) in ricette.items():
        for strato, ricetta in (('basso', basso), ('alto', alto)):
            usate.clear()
            x = ricetta()
            sorgenti = list(usate)
            scrivi(f'motore_{famiglia}_{strato}', rms(x, -18), gira=True)
            usate[:] = sorgenti
            dentro = filtro(x, bassi=900, ordine=2, picchi=[(105, 6, 1.0), (240, 3, 0.8)])
            scrivi(f'motore_{famiglia}_{strato}_dentro', rms(dentro, -18), gira=True)


# ---------------------------------------------------------------- armi

def attacchi(x, soglia, distanza):
    """istanti (in campioni) dei colpi: dove l'ampiezza supera la soglia dopo almeno `distanza` secondi"""
    out = []
    for i in np.flatnonzero(np.abs(x) > soglia * np.abs(x).max()):
        if not out or i - out[-1] > distanza * SR:
            out.append(i)
    return out


def colpi_singoli(nome, soglia, distanza, durata):
    x = reg(nome)
    return [sfuma(x[max(0, i - 40):i + int(durata * SR)].copy(), 0.001, 0.025) for i in attacchi(x, soglia, distanza)]


def raffica(colpi, al_secondo, quanti, peso, seme):
    """`quanti` colpi alla cadenza esatta, messi in cerchio: l'anello non ha né inizio né fine"""
    g = np.random.default_rng(seme)
    n = int(round(quanti / al_secondo * SR))
    y = np.zeros(n)
    for k in range(quanti):
        c = colpi[int(g.integers(len(colpi)))] * g.uniform(0.85, 1.0)
        i = int(round(k * SR / al_secondo))
        np.add.at(y, (i + np.arange(len(c))) % n, c)
        np.add.at(y, (i + int(0.004 * SR) + np.arange(len(peso))) % n, peso)
    return y


def coda(colpo):
    """l'ultimo colpo e il suo ritorno dall'aria"""
    y = np.zeros(int(0.9 * SR))
    y[:len(colpo)] += colpo
    lontano = filtro(np.concatenate([colpo, np.zeros(2000)]), bassi=1400)
    for ritardo, g in ((0.09, 0.45), (0.19, 0.28), (0.34, 0.16), (0.55, 0.08)):
        i = int(ritardo * SR)
        y[i:i + len(lontano)] += lontano[:len(y) - i] * g
    return sfuma(y, 0.001, 0.15)


def armi():
    def pesanti():
        colpi = [picco(c, -4) for c in colpi_singoli('raffica', 0.45, 0.08, 0.105)]
        botta = picco(filtro(pezzo(reg('cannoncino'), 0.0, 0.12), bassi=320), -12)
        return colpi, sfuma(botta, 0.002, 0.04)

    def leggere():
        colpi = [picco(filtro(tono(np.concatenate([c, np.zeros(400)]), 1.3), alti=260), -5) for c in colpi_singoli('raffica', 0.45, 0.08, 0.1)]
        return colpi, np.zeros(1)

    def cannone():
        colpi = [picco(c, -4) for c in colpi_singoli('cannoncino', 0.5, 0.2, 0.2)]
        botta = sfuma(picco(filtro(pezzo(reg('boato'), 0.0, 0.25), bassi=240), -9), 0.002, 0.1)
        return colpi, botta

    # nome, sorgenti, colpi al secondo (le cadenze vere sono [DA VERIFICARE]), colpi nell'anello
    for nome, prepara, al_secondo, quanti, seme in (('mg50', pesanti, 12.5, 20, 1), ('mg77', leggere, 15.0, 30, 2), ('cannone20', cannone, 8.0, 16, 3)):
        usate.clear()
        colpi, peso = prepara()
        sorgenti = list(usate)
        scrivi(nome, picco(raffica(colpi, al_secondo, quanti, peso, seme), -3), gira=True)
        usate[:] = sorgenti
        scrivi(nome + '_coda', picco(coda(colpi[0]), -5))


# ---------------------------------------------------------------- colpi a segno, scoppi, ambiente

def colpo(nome, x, db=-3, entra=0.001, esce=0.05, nota=''):
    scrivi(nome, picco(sfuma(x, entra, esce), db), nota=nota)


def urti():
    for i, (da, a) in enumerate(((0.055, 0.42), (0.665, 1.08), (1.445, 1.85))):
        colpo(f'lamiera{i + 1}', pezzo(reg('impatti'), da, a), -3, 0.001, 0.12)
    for i, (da, a) in enumerate(((0.19, 0.56), (0.74, 1.16), (1.62, 2.08))):
        colpo(f'acqua{i + 1}', pezzo(reg('tuffo'), da, a), -4, 0.004, 0.14)
    colpo('tuffo_grande', pezzo(reg('tuffo'), 0.55, 2.25), -3, 0.004, 0.4)
    for i, (da, a) in enumerate(((0.665, 0.95), (1.445, 1.75))):
        colpo(f'terra{i + 1}', filtro(np.concatenate([pezzo(reg('impatti'), da, a), np.zeros(1600)]), bassi=650, ordine=2,
                                      picchi=[(110, 6, 1.2)]), -3, 0.001, 0.12)
    for i, (r, da) in enumerate(((0.62, 0.055), (0.5, 0.665))):
        metallo = tono(np.concatenate([pezzo(reg('impatti'), da, da + 0.45), np.zeros(3200)]), r)
        brace = pezzo(reg('fuoco'), 1.0 + i, 1.0 + i + len(metallo) / SR)[:len(metallo)]
        brace *= np.exp(-np.arange(len(brace)) / (0.25 * SR))
        metallo[:len(brace)] += picco(brace, -8) * 1.4
        colpo(f'strappo{i + 1}', metallo, -3, 0.001, 0.2)
    colpo('aggancio', filtro(tono(np.concatenate([pezzo(reg('impatti'), 0.665, 0.82), np.zeros(1600)]), 0.75), bassi=1800), -5, 0.001, 0.08)


def scoppi():
    colpo('esplosione1', pezzo(reg('esplosione1'), 0.035, 3.0), -2, 0.001, 0.8)
    colpo('esplosione2', pezzo(reg('esplosione2'), 0.035, 3.3), -2, 0.001, 0.8)
    colpo('lontana1', filtro(pezzo(reg('boato'), 0.0, 4.6), bassi=900, ordine=2), -2, 0.004, 1.5)
    colpo('lontana2', filtro(pezzo(reg('esplosione2'), 0.035, 3.3), bassi=650, ordine=2), -2, 0.02, 1.0)
    colpo('flak1', pezzo(reg('flak1'), 1.625, 2.85), -2, 0.001, 0.35)
    colpo('flak2', pezzo(reg('flak2'), 1.675, 2.85), -2, 0.001, 0.35)
    navale = tono(np.concatenate([pezzo(reg('esplosione1'), 0.035, 1.5), np.zeros(3200)]), 1.35)
    colpo('cannone_navale', filtro(navale, bassi=1600, picchi=[(70, 6, 1.5)]), -2, 0.001, 0.3)
    colpo('sirena', reg('sirena')[:int(5.5 * SR)], -4, 0.02, 0.3)
    colpo('motore_rotto', pezzo(reg('tossisce'), 1.9, 6.4), -4, 0.05, 0.6)


def ambiente():
    scrivi('vento', rms(ciclo('vento'), -18), gira=True)
    scrivi('mare', rms(ciclo('mare'), -18), gira=True)
    scrivi('fuoco', rms(ciclo('fuoco'), -20), gira=True)
    scrivi('cabina', rms(anello(pezzo(reg('abitacolo'), 1.2, 6.2), 0.5), -20), gira=True)
    scrivi('picchiata', rms(filtro(anello(pezzo(reg('picchiata'), 4.6, 7.9), 0.5), alti=250, picchi=[(900, 5, 1.5)]), -18), gira=True)
    v = filtro(ciclo('vento'), alti=25, bassi=170)
    scrivi('vibrazione', rms(battito(v, 11.0, 0.85), -17), gira=True)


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


# ---------------------------------------------------------------- musica

def brano(nome, file, da, bpm=0.0, battute=0, a=0.0, sfuma_fine=1.5):
    """con bpm e battute è un anello di battute intere (incrocio di 1,2 s al giro); senza, un finale che finisce"""
    x = sorgente(f'src/musica/kevin-macleod-{file}.mp3', SR_MUSICA, 2)
    if battute:
        n = int(round(battute * 4 * 60 / bpm * SR_MUSICA))
        xf = int(1.2 * SR_MUSICA)
        d = x[int(da * SR_MUSICA):int(da * SR_MUSICA) + n + xf]
        y = anello(d, 1.2, SR_MUSICA)
        assert len(y) == n, nome
    else:
        y = sfuma(pezzo(x, da, a, SR_MUSICA), 0.05, sfuma_fine, SR_MUSICA)
    scrivi(nome, rms(y, -19), SR_MUSICA, 2, nota='modifiche: tagliato, volume, ' + ('anello' if battute else 'dissolvenze'),
           gira=bool(battute))


def musica():
    # tempi stimati dagli attacchi [DA VERIFICARE a orecchio]; battute: multipli di 4
    brano('musica_calma', 'americana', 8.0, bpm=103, battute=16)
    brano('musica_ingaggio', 'at-launch', 0.4, bpm=102, battute=16)
    brano('musica_vittoria', 'thaxted', 99.0, a=143.0, sfuma_fine=3.0)
    brano('musica_sconfitta', 'thaxted', 0.3, a=30.0, sfuma_fine=5.0)


def main():
    os.makedirs(USCITA, exist_ok=True)
    elenco = os.path.join(USCITA, 'RISORSE.json')
    prima = []
    if os.path.exists(elenco):
        with open(elenco, encoding='utf-8') as f:
            prima = json.load(f)['risorse']
    for passo in (motori, armi, urti, scoppi, ambiente, sintetici, musica):
        usate.clear()
        passo()
    fatti = {r['file'] for r in risorse}
    for r in risorse:
        r['da'] = 'prepara_suoni.py'
    # spariscono solo i file che aveva fatto lo script e che non fa più; quelli aggiunti a mano restano
    for r in prima:
        if r.get('da') == 'prepara_suoni.py' and r['file'] not in fatti:
            for via in (r['file'], r['file'] + '.import'):
                if os.path.exists(os.path.join(USCITA, via)):
                    os.remove(os.path.join(USCITA, via))
    a_mano = [r for r in prima if r.get('da') != 'prepara_suoni.py' and r['file'] not in fatti]
    with open(elenco, 'w', encoding='utf-8') as f:
        f.write('{\n "risorse": [\n')
        f.write(',\n'.join('  ' + json.dumps(r, ensure_ascii=False) for r in sorted(risorse + a_mano, key=lambda r: r['file'])))
        f.write('\n ]\n}\n')
    peso = sum(os.path.getsize(os.path.join(USCITA, f)) for f in fatti)
    print(f'{len(fatti)} suoni, {peso / 1e6:.2f} MB in {os.path.relpath(USCITA, RADICE)}')


if __name__ == '__main__':
    main()
