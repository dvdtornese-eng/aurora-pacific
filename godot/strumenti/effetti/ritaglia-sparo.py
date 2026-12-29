#!/usr/bin/env python3
"""Ricava il foglio dello sparo (effetti/fogli/sparo.webp) dalla tavola di riferimento di Davide (24/12), un'immagine con fondo trasparente
generata con Gemini. Uso: python3 -I strumenti/effetti/ritaglia-sparo.py TAVOLA.png [uscita.webp]

Foglio 512×512: quattro scie da 512×64 (rossa, rossa corta, cannone: la punta a destra; la quarta riga è vuota), poi celle da 128×128:
stella piccola, stella con lingua, vampata grande, palla di fuoco del cannone, sbuffo di fumo, filo di fumo."""
import math
import sys
from pathlib import Path

from PIL import Image

# scie: (coda, punta) sulla tavola e mezza altezza della fascia da prendere
SCIE = [((1036, 433.8), (1131, 457), 8), ((972, 385.5), (1052, 391.5), 7), ((462, 726.6), (554, 744), 10)]
# celle: (centro x, y, lato del quadrato, inclinazione da raddrizzare in gradi)
CELLE = [(63, 707, 54, 6.0), (158, 148, 150, 4.0), (1010, 148, 208, 3.0), (446, 722, 120, 10.7), (72, 139, 52, 0.0), (340, 698, 92, 24.0)]


def premoltiplicata(im):
    r, g, b, a = im.split()
    vuoto = Image.new('L', im.size, 0)
    return Image.merge('RGBA', [Image.composite(c, vuoto, a) for c in (r, g, b)] + [a])


def dritta(im):
    """toglie la premoltiplicazione; dove non c'è niente il colore resta quello del bordo più vicino (nero)"""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (min(255, r * 255 // a), min(255, g * 255 // a), min(255, b * 255 // a), a)
    return im


def sfuma(im, sinistra, destra, sopra):
    """i bordi del ritaglio vanno a zero, se no nel gioco si vede il rettangolo (parti della larghezza o dell'altezza)"""
    px = im.load()
    w, h = im.size
    for y in range(h):
        fy = min(1.0, min(y, h - 1 - y) / max(sopra * h, 1e-6))
        for x in range(w):
            fx = min(1.0, x / max(sinistra * w, 1e-6), (w - 1 - x) / max(destra * w, 1e-6))
            f = fx * fx * (3 - 2 * fx) * fy * fy * (3 - 2 * fy)
            r, g, b, a = px[x, y]
            px[x, y] = (round(r * f), round(g * f), round(b * f), round(a * f))
    return im


def senza_canna(im):
    """nelle stelle della tavola c'è disegnata la canna (bronzo scuro, a sinistra): davanti a quella vera sarebbe doppia"""
    px = im.load()
    for y in range(36, 92):
        for x in range(0, 46):
            r, g, b, a = px[x, y]
            if a and r * 0.3 + g * 0.6 + b * 0.1 < a * 0.5:
                px[x, y] = (0, 0, 0, 0)


def raddrizzata(tavola, centro, gradi):
    return tavola.rotate(gradi, resample=Image.BICUBIC, center=centro)


def main():
    tavola = premoltiplicata(Image.open(sys.argv[1]).convert('RGBA'))
    uscita = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).resolve().parents[2] / 'effetti/fogli/sparo.webp'
    foglio = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
    for i, (coda, punta, mezza) in enumerate(SCIE):
        gradi = math.degrees(math.atan2(punta[1] - coda[1], punta[0] - coda[0]))
        lunga = math.dist(coda, punta)
        r = raddrizzata(tavola, punta, gradi)
        pezzo = r.crop((round(punta[0] - lunga - 16), round(punta[1] - mezza), round(punta[0] + 7), round(punta[1] + mezza)))
        foglio.paste(sfuma(pezzo.resize((512, 64), Image.LANCZOS), 0.12, 0.012, 0.22), (0, i * 64))
    for i, (x, y, lato, gradi) in enumerate(CELLE):
        r = raddrizzata(tavola, (x, y), gradi)
        pezzo = r.crop((round(x - lato / 2), round(y - lato / 2), round(x + lato / 2), round(y + lato / 2)))
        pezzo = sfuma(pezzo.resize((128, 128), Image.LANCZOS), 0.08, 0.08, 0.08)
        if i < 4:
            senza_canna(pezzo)
        foglio.paste(pezzo, ((i % 4) * 128, 256 + (i // 4) * 128))
    dritta(foglio).save(uscita, 'WEBP', quality=92, alpha_quality=100, method=6)
    print(uscita, uscita.stat().st_size, 'byte')


if __name__ == '__main__':
    main()
