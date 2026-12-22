#!/usr/bin/env python3
"""Stende le viste di cuoci.gd in una striscia: in orizzontale l'azimut (il sole sta nel mezzo), in verticale l'altezza sull'orizzonte.
   python3 strumenti/interfaccia/alba/unisci.py CARTELLA USCITA.webp [larga alta qualità]"""
import math, os, sys
import numpy as np
from PIL import Image

PASSO, CAMPO, SU = 48.0, 62.0, 18.0              # gli stessi di cuoci.gd
MEZZA, GIU, ALTO = 116.0, -9.0, 45.0             # gradi: quanto cielo copre la striscia (le usa anche cielo.gdshader)


def striscia(cartella, w, h):
    az = np.radians((np.arange(w) + 0.5) / w * 2 * MEZZA - MEZZA)
    el = np.radians(ALTO - (np.arange(h) + 0.5) / h * (ALTO - GIU))
    az, el = np.meshgrid(az, el)
    d = np.stack([np.sin(az) * np.cos(el), np.sin(el), -np.cos(az) * np.cos(el)], -1)
    somma = np.zeros((h, w, 3), np.float32)
    peso = np.zeros((h, w, 1), np.float32)
    t = math.tan(math.radians(CAMPO / 2))
    for g in range(-2, 3):
        im = np.asarray(Image.open(os.path.join(cartella, f"vista{g}.png")).convert("RGB"), np.float32)
        n = im.shape[0]
        a, e = math.radians(g * PASSO), math.radians(SU)
        avanti = np.array([math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)])
        destra = np.array([math.cos(a), 0.0, math.sin(a)])
        su = np.cross(destra, avanti)
        z = d @ avanti
        x, y = (d @ destra) / np.maximum(z, 1e-3) / t, (d @ su) / np.maximum(z, 1e-3) / t
        dentro = (z > 0.1) & (np.abs(x) < 0.995) & (np.abs(y) < 0.995)
        # da una vista all'altra si passa sfumando, in modo che la giunta non si veda
        p = np.where(dentro, np.clip((1 - np.abs(x)) / 0.18, 0, 1) ** 2 + 1e-4, 0.0)[..., None].astype(np.float32)
        px, py = np.clip((x + 1) / 2 * n - 0.5, 0, n - 1.001), np.clip((1 - y) / 2 * n - 0.5, 0, n - 1.001)
        ix, iy = px.astype(int), py.astype(int)
        fx, fy = (px - ix)[..., None], (py - iy)[..., None]
        c = (im[iy, ix] * (1 - fx) + im[iy, ix + 1] * fx) * (1 - fy) + (im[iy + 1, ix] * (1 - fx) + im[iy + 1, ix + 1] * fx) * fy
        somma += c.astype(np.float32) * p
        peso += p
    return Image.fromarray(np.clip(somma / np.maximum(peso, 1e-4) + 0.5, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    cartella, uscita = sys.argv[1:3]
    w, h, q = (int(v) for v in (sys.argv[3:6] or (1920, 464, 84)))
    # si disegna al doppio e si rimpicciolisce: bordi puliti
    striscia(cartella, w * 2, h * 2).resize((w, h), Image.LANCZOS).save(uscita, quality=q, method=6)
    print(uscita, os.path.getsize(uscita), "byte")
