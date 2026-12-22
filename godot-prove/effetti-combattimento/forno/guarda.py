#!/usr/bin/env python3
"""Ricompone un foglio animato come farebbe il gioco e salva una striscia da guardare.

  guarda.py <nome> [--fogli cartella] [--uscita file.png] [--tinta r,g,b] [--quanti 12] [--uno N] [--strati] [--canale]

Sole da destra-alto, un po' verso la camera; ambiente azzurro dall'alto; fuoco con la rampa del gioco.
Righe: sopra il cielo azzurro, poi sul mare scuro, sommando con l'alfa premoltiplicata.
--uno N ingrandisce un fotogramma; --canale mostra anche luce da destra, alfa e calore; --mucchio prova tanti sbuffi sovrapposti.
"""
import json, os, sys
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
def opz(n, b): return sys.argv[sys.argv.index(n) + 1] if n in sys.argv else b
def lin(c): return (np.asarray(c, np.float32) / 255) ** 2.2

CELLA = 341
TINTE = {'scoppio': (0.034, 0.032, 0.031), 'flak': (0.045, 0.045, 0.050), 'fumo': (0.15, 0.145, 0.14), 'fiamma': (0.07, 0.065, 0.06)}
# rampa del fuoco: posizione, colore, forza (oltre 1 = brucia davvero)
RAMPA = [(0.0, (0, 0, 0), 1), (0.22, (120, 40, 18), 0.55), (0.45, (214, 84, 28), 1.0), (0.70, (255, 168, 72), 1.35), (1.0, (255, 244, 214), 2.0)]
SOLE = np.array([0.64, 0.64, 0.42]); SOLE = SOLE / np.linalg.norm(SOLE)
SOLE_COL = np.array([1.0, 0.95, 0.86]) * 3.2; CIELO = np.array([0.36, 0.52, 0.78]) * 1.1; TERRA = np.array([0.10, 0.16, 0.20])


def fuoco(cal):
    x = [r[0] for r in RAMPA]; return np.stack([np.interp(cal, x, [lin(r[1])[k] * r[2] for r in RAMPA]) for k in range(3)], -1)


def componi(a, b, tinta):
    """a, b: celle dei due strati (0..1). Restituisce colore premoltiplicato lineare e alfa."""
    de, si, al = (a[..., k] ** 2 for k in range(3)); ba, di, da = (b[..., k] ** 2 for k in range(3)); alfa, cal = a[..., 3], b[..., 3]
    s = SOLE ** 2  # i quadrati dei coseni sommano a 1
    sole = de * s[0] + al * s[1] + da * s[2]
    amb = (al * 0.55 + (de + si + di + da) * 0.1125)[..., None] * CIELO + (ba * 0.6 + (de + si + da) * 0.05)[..., None] * TERRA
    return (sole[..., None] * SOLE_COL + amb) * np.asarray(tinta) + fuoco(cal), alfa


def tono(c):  # schermo: ginocchio morbido sopra 0,8, come fa il gioco con la luce forte
    c = np.where(c > 0.7, 0.7 + (1 - np.exp(-(c - 0.7) / 0.45)) * 0.3, c); return (np.clip(c, 0, 1) ** (1 / 2.2) * 255).round().astype(np.uint8)


def main():
    nome = sys.argv[1]; dove = opz('--fogli', os.path.join(QUI, '..', 'effetti', 'fogli')); usc = opz('--uscita', f'/tmp/forno-fluidi/{nome}.png')
    f = np.asarray(Image.open(f'{dove}/{nome}.webp').convert('RGBA'), np.float32) / 255; A, B = f[:, :2048], f[:, 2048:]
    j = json.load(open(f'{dove}/{nome}.json')); t = j.get('tempi') or [i * j['durata'] / 36 for i in range(36)]
    tinta = [float(x) for x in opz('--tinta', ','.join(map(str, TINTE.get(nome, (0.2, 0.2, 0.2))))).split(',')]
    cella = lambda S, i: S[(i // 6) * CELLA:(i // 6 + 1) * CELLA, (i % 6) * CELLA:(i % 6 + 1) * CELLA]
    fondi = [lin((130, 170, 205)), lin((20, 60, 85))]
    if '--uno' in sys.argv:
        righe = []
        for i in map(int, opz('--uno', '8').split(',')):
            c, al = componi(cella(A, i), cella(B, i), tinta); righe.append(np.concatenate([tono(c + g * (1 - al[..., None])) for g in fondi], 1))
        im = Image.fromarray(np.concatenate(righe, 0)); im = im.resize((im.width * 2, im.height * 2), Image.BICUBIC)
    elif '--mucchio' in sys.argv:  # una colonna fatta di molti sbuffi: si vede se si compongono bene
        W, HH = 1200, 900; im = np.zeros((HH, W, 3), np.float32) + fondi[0]; g = np.random.default_rng(3)
        for q in range(46, 0, -1):
            i = min(35, int(q / 46 * 35)); s = int(150 + 330 * q / 46); x = 260 + 640 * (q / 46) ** 1.3 + g.normal(0, 14); y = 780 - 620 * (q / 46) ** .8 + g.normal(0, 10)
            r = Image.fromarray; lato = lambda S: np.stack([np.asarray(r(cella(S, i)[..., k]).rotate(g0, Image.BICUBIC).resize((s, s), Image.BICUBIC)) for k in range(4)], -1)
            g0 = float(g.uniform(-40, 40)); c, al = componi(np.clip(lato(A), 0, 1), np.clip(lato(B), 0, 1), tinta); k = 0.85
            X, Y = int(x - s / 2), int(y - s / 2); x0, y0, x1, y1 = max(0, X), max(0, Y), min(W, X + s), min(HH, Y + s)
            if x1 <= x0 or y1 <= y0: continue
            z = (slice(y0 - Y, y1 - Y), slice(x0 - X, x1 - X)); im[y0:y1, x0:x1] = c[z] * k + im[y0:y1, x0:x1] * (1 - k * al[z][..., None])
        im = Image.fromarray(tono(im))
    else:
        n = int(opz('--quanti', '12')); qui = [round(k * 35 / (n - 1)) for k in range(n)]; col = 6; blocchi = []
        for r in range(0, n, col):
            for g in fondi:
                fila = [];
                for i in qui[r:r + col]:
                    c, al = componi(cella(A, i), cella(B, i), tinta); fila.append(tono(c + g * (1 - al[..., None])))
                blocchi.append(np.concatenate(fila, 1))
            if '--canale' in sys.argv:
                for S, k in ((A, 0), (A, 3), (B, 3)): blocchi.append(np.concatenate([np.repeat((cella(S, i)[..., k:k + 1] * 255).astype(np.uint8), 3, 2) for i in qui[r:r + col]], 1))
        im = Image.fromarray(np.concatenate(blocchi, 0)); print('fotogrammi', qui, 'tempi', [round(t[i], 2) for i in qui])
    im.save(usc); print(usc, im.size)


main()
