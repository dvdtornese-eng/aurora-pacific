#!/usr/bin/env python3
"""Ricompone i fogli degli schizzi come farebbe il gioco, per giudicarli a occhio.

uso: guarda_schizzi.py acqua|terra|minuti [--foto CARTELLA] [--grande 8,16,24]
  acqua/terra: striscia di 12 fotogrammi su mare scuro e su cielo (più, con --grande, singoli fotogrammi ingranditi)
  minuti:      le 16 celle su mare scuro, su cielo e su nero
"""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

QUI = Path(__file__).resolve().parent
FOGLI = QUI.parent / "effetti" / "fogli"
MARE = (20, 60, 85)
CIELO = (130, 170, 205)
TINTE = {"acqua": (0.92, 0.96, 1.0), "terra": (0.32, 0.25, 0.18)}
SOLE = np.array([1.0, 0.94, 0.84]) * 1.25
AMBIENTE = np.array([0.42, 0.56, 0.80]) * 0.62
VERSO_SOLE = np.array([0.72, 0.56, 0.42])  # destra, alto, verso la camera


def lineare(c):
    c = np.asarray(c, np.float32) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return (np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055) * 255 + 0.5).astype(np.uint8)


def carica(nome):
    im = np.asarray(Image.open(FOGLI / f"{nome}.webp").convert("RGBA"), np.float32) / 255.0
    return im[:, :2048], im[:, 2048:]


def fotogramma(A, B, f, tinta):
    x, y = (f % 6) * 341, (f // 6) * 341
    a, b = A[y:y + 341, x:x + 341], B[y:y + 341, x:x + 341]
    destra, sinistra, alto = a[..., 0] ** 2, a[..., 1] ** 2, a[..., 2] ** 2
    basso, dietro, davanti = b[..., 0] ** 2, b[..., 1] ** 2, b[..., 2] ** 2
    s = VERSO_SOLE / np.linalg.norm(VERSO_SOLE)
    w = s * s
    sole = w[0] * destra + w[1] * alto + w[2] * davanti
    amb = 0.55 * alto + 0.12 * (destra + sinistra + davanti + dietro) + 0.05 * basso
    col = np.array(tinta) * (sole[..., None] * SOLE + amb[..., None] * AMBIENTE)
    return col, a[..., 3:4]


def sopra(col, alfa, fondo):
    return col + fondo * (1 - alfa)


def sfondo(h, w, colore, orizzonte=None):
    """Fondo pieno; con orizzonte: cielo sopra e mare sotto, per vedere l'effetto come in volo radente."""
    img = np.empty((h, w, 3), np.float32)
    img[:] = lineare(colore)
    return img


def striscia(nome, foto, grande):
    A, B = carica(nome)
    meta = json.loads((FOGLI / f"{nome}.json").read_text())
    scelti = [0, 2, 5, 8, 11, 14, 17, 21, 25, 28, 31, 34]
    righe = []
    for colore in (MARE, CIELO):
        celle = []
        for f in scelti:
            col, alfa = fotogramma(A, B, f, TINTE[nome])
            c = Image.fromarray(srgb(sopra(col, alfa, sfondo(341, 341, colore))))
            d = ImageDraw.Draw(c)
            d.text((6, 4), f"{f}  {meta['tempi'][f]:.2f}s", fill=(255, 220, 120))
            celle.append(np.asarray(c))
        righe += [np.concatenate(celle[:6], 1), np.concatenate(celle[6:], 1)]
    foto.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.concatenate(righe, 0)).save(foto / f"{nome}_striscia.png")
    print(foto / f"{nome}_striscia.png")
    if grande:
        pezzi = []
        for f in grande:
            col, alfa = fotogramma(A, B, f, TINTE[nome])
            # cielo sopra l'orizzonte, mare sotto: come si vedrebbe dalla quota bassa
            fondo = sfondo(341, 341, CIELO)
            fondo[250:] = lineare(MARE)
            c = Image.fromarray(srgb(sopra(col, alfa, fondo))).resize((682, 682), Image.BICUBIC)
            pezzi.append(np.asarray(c))
        Image.fromarray(np.concatenate(pezzi, 1)).save(foto / f"{nome}_grande.png")
        print(foto / f"{nome}_grande.png")


def minuti(foto):
    im = np.asarray(Image.open(FOGLI / "minuti.webp").convert("RGBA"), np.float32) / 255.0
    foto.mkdir(parents=True, exist_ok=True)
    for nome, colore in (("mare", MARE), ("cielo", CIELO), ("nero", (8, 8, 10))):
        col = lineare(im[..., :3] * 255)
        # il foglio è premoltiplicato: si compone direttamente nei valori salvati
        fondo = np.array(colore, np.float32) / 255.0
        out = im[..., :3] + fondo * (1 - im[..., 3:4])
        c = Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))
        d = ImageDraw.Draw(c)
        for i in range(16):
            x, y = (i % 4) * 256, (i // 4) * 256
            d.text((x + 6, y + 4), str(i), fill=(255, 220, 120))
            d.rectangle([x, y, x + 255, y + 255], outline=(90, 90, 90))
        c.save(foto / f"minuti_{nome}.png")
        print(foto / f"minuti_{nome}.png")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("cosa", choices=["acqua", "terra", "minuti"])
    p.add_argument("--foto", type=Path, default=Path("/tmp/forno-schizzi/foto"))
    p.add_argument("--grande", default="")
    a = p.parse_args()
    if a.cosa == "minuti":
        minuti(a.foto)
    else:
        striscia(a.cosa, a.foto, [int(x) for x in a.grande.split(",") if x])


if __name__ == "__main__":
    main()
