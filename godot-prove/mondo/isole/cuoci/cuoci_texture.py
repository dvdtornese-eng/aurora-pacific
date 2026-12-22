"""Texture ripetibili del terreno, fatte qui con rumori e forme (nessuna immagine presa altrove).
Uso: /opt/venv-mondo/bin/python cuoci/cuoci_texture.py  → ../texture/*.png (+ .import: compresse, con mipmap)."""
import pathlib

import numpy as np
from PIL import Image
from scipy import ndimage

from rumore import spettro, liscio

DOVE = pathlib.Path(__file__).resolve().parent.parent / "texture"
DOVE.mkdir(exist_ok=True)
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\n'


def salva(nome, a):
    Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)).save(DOVE / (nome + ".png"))
    f = DOVE / (nome + ".png.import")
    if not f.exists():
        f.write_text(IMPORT)


def norm01(a):
    lo, hi = np.percentile(a, (0.5, 99.5))
    return np.clip((a - lo) / (hi - lo), 0, 1)


def normale(h, forza):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * forza
    gz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forza
    n = np.stack([-gx, -gz, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def celle(n, punti, seme):
    """Celle di Worley senza giunte: distanze dal primo e secondo punto, indice del primo."""
    r = np.random.default_rng(seme)
    lato = int(np.ceil(np.sqrt(punti)))
    g = (np.stack(np.meshgrid(np.arange(lato), np.arange(lato)), -1).reshape(-1, 2) + r.random((lato * lato, 2))) * (n / lato)
    from scipy.spatial import cKDTree
    albero = cKDTree(g % n, boxsize=n)
    y, x = np.mgrid[0:n, 0:n]
    x = (x + 6 * spettro(n, seme + 1, 1.8, 6)) % n
    y = (y + 6 * spettro(n, seme + 2, 1.8, 6)) % n
    d, i = albero.query(np.stack([x.ravel(), y.ravel()], -1), k=2)
    return (d[:, 0] / (n / lato)).reshape(n, n), (d[:, 1] / (n / lato)).reshape(n, n), i[:, 0].reshape(n, n), r.random((lato * lato, 4))


def mescola(c1, c2, t):
    return np.array(c1) / 255.0 * (1 - t[..., None]) + np.array(c2) / 255.0 * t[..., None]


def sabbia():
    n = 512
    grana = spettro(n, 1, 0.2, 40)
    onde = np.sin((np.mgrid[0:n, 0:n][0] / n * 14 + 0.7 * spettro(n, 2, 2.2, 2)) * 2 * np.pi)
    macchie = spettro(n, 3, 1.9, 3)
    h = norm01(0.5 * onde * liscio(-0.4, 0.8, spettro(n, 4, 2.0, 2)) + 0.35 * grana + 0.5 * macchie)
    c = mescola((206, 184, 142), (235, 220, 184), norm01(macchie + 0.4 * grana))
    conchiglie = liscio(2.4, 3.0, spettro(n, 5, 0.6, 60))
    c = c * (1 - conchiglie[..., None]) + conchiglie[..., None] * np.array([0.96, 0.93, 0.87])
    scure = liscio(2.6, 3.2, spettro(n, 6, 0.6, 50))
    c *= 1 - 0.35 * scure[..., None]
    salva("sabbia", np.dstack([c, h]))
    salva("sabbia_n", normale(h, 2.0))


def roccia():
    n = 1024
    d1, d2, i, col = celle(n, 90, 11)
    e1, e2, k, col2 = celle(n, 900, 14)
    grosso = spettro(n, 12, 2.0, 2)
    fine = spettro(n, 13, 1.0, 16)
    crepa = liscio(0.10, 0.0, d2 - d1)
    crepa2 = liscio(0.14, 0.0, e2 - e1)
    y = np.mgrid[0:n, 0:n][0] / n
    strati = spettro(1024, 15, 1.6, 4)[:, 0]
    strati = strati[((y + 0.012 * spettro(n, 16, 2.0, 3)) % 1.0 * n).astype(int) % n]
    h = norm01(0.9 * grosso + 0.5 * col[i, 0] * 2 + 0.25 * fine + 0.6 * strati - 1.5 * crepa - 0.6 * crepa2 + 0.3 * col2[k, 0])
    t = norm01(0.7 * grosso + 0.5 * strati + 0.8 * col[i, 1] + 0.3 * fine)
    c = mescola((66, 60, 56), (146, 134, 120), t)
    ferro = liscio(0.4, 1.8, spettro(n, 17, 2.1, 3))
    c = c * (1 - 0.45 * ferro[..., None]) + 0.45 * ferro[..., None] * np.array([0.47, 0.30, 0.20])
    lichene = liscio(1.2, 2.2, spettro(n, 18, 1.5, 6))
    c = c * (1 - 0.5 * lichene[..., None]) + 0.5 * lichene[..., None] * np.array([0.62, 0.63, 0.52])
    c *= (1 - 0.45 * crepa - 0.25 * crepa2)[..., None]
    salva("roccia", np.dstack([c, h]))
    salva("roccia_n", normale(h, 9.0))


def terra():
    n = 512
    macchie = spettro(n, 21, 2.0, 2)
    fine = spettro(n, 22, 0.8, 20)
    d1, _, i, col = celle(n, 2500, 23)
    sassi = liscio(0.45, 0.2, d1) * (col[i, 0] > 0.82)
    h = norm01(macchie + 0.5 * fine + 3.0 * sassi)
    c = mescola((112, 66, 42), (166, 108, 66), norm01(macchie + 0.5 * fine))
    c = c * (1 - 0.8 * sassi[..., None]) + 0.8 * sassi[..., None] * mescola((90, 80, 72), (150, 136, 120), col[i, 1])
    salva("terra", np.dstack([c, h]))


def erba():
    n = 512
    macchie = spettro(n, 31, 2.0, 2)
    ciuffi = ndimage.gaussian_filter1d(spettro(n, 32, 0.5, 24), 1.6, axis=0, mode="wrap")
    ciuffi /= ciuffi.std()
    h = norm01(0.6 * macchie + ciuffi)
    c = mescola((66, 92, 34), (138, 150, 68), norm01(macchie * 0.8 + 0.5 * ciuffi))
    secca = liscio(0.5, 1.7, spettro(n, 33, 1.8, 3))
    c = c * (1 - 0.6 * secca[..., None]) + 0.6 * secca[..., None] * np.array([0.62, 0.55, 0.30])
    salva("erba", np.dstack([c, h]))


def chioma():
    """La giungla vista dall'alto: tante chiome a cupola sovrapposte, con foglie, ombre tra l'una e l'altra."""
    n = 1024
    r = np.random.default_rng(41)
    h = np.zeros((n, n), np.float32)
    tinta = np.zeros((n, n), np.float32)
    specie = np.zeros((n, n), np.float32)
    foglie = spettro(n, 42, 0.7, 60)
    grumi = spettro(n, 43, 1.2, 24)
    lato = 15
    for gy in range(lato):
        for gx in range(lato):
            for _ in range(2):
                cx = (gx + r.random()) * n / lato
                cy = (gy + r.random()) * n / lato
                rad = n / lato * (0.34 + 0.55 * r.random() ** 2)
                alto = 0.45 + 0.55 * r.random() * (rad / (n / lato))
                tt, ss = r.random(), r.random()
                k = int(rad * 1.3) + 1
                xs = np.arange(int(cx) - k, int(cx) + k + 1)
                ys = np.arange(int(cy) - k, int(cy) + k + 1)
                xx, yy = np.meshgrid(xs, ys)
                ix, iy = xx % n, yy % n
                d = np.hypot(xx - cx, yy - cy) / rad * (1 + 0.13 * grumi[iy, ix] + 0.05 * foglie[iy, ix])
                cupola = np.where(d < 1, alto + 0.55 * np.sqrt(np.clip(1 - d * d, 0, 1)) + 0.07 * grumi[iy, ix], 0)
                sopra = cupola > h[iy, ix]
                h[iy[sopra], ix[sopra]] = cupola[sopra]
                tinta[iy[sopra], ix[sopra]] = tt
                specie[iy[sopra], ix[sopra]] = ss
    hh = norm01(h + 0.035 * foglie)
    buio = np.clip(hh - ndimage.gaussian_filter(hh, 14, mode="wrap") + 0.5, 0, 1)
    c = mescola((30, 56, 24), (78, 112, 40), norm01(tinta + 0.18 * grumi))
    chiaro = (specie > 0.88)[..., None]
    c = np.where(chiaro, c * np.array([1.35, 1.28, 0.95]), c)
    scuro = (specie < 0.14)[..., None]
    c = np.where(scuro, c * np.array([0.72, 0.8, 0.85]), c)
    c *= (0.22 + 1.45 * liscio(0.12, 0.85, buio))[..., None] * (1 + 0.16 * foglie)[..., None]
    salva("chioma", np.dstack([np.clip(c, 0, 1), hh]))
    salva("chioma_n", normale(ndimage.gaussian_filter(h, 1.2, mode="wrap"), 7.0))


def rumore():
    n = 512
    a = np.dstack([np.clip(spettro(n, 51 + k, b, m) * 0.22 + 0.5, 0, 1) for k, (b, m) in enumerate(((2.0, 1), (1.7, 4), (1.3, 12), (0.6, 48)))])
    salva("rumore", a)


if __name__ == "__main__":
    for f in (sabbia, roccia, terra, erba, chioma, rumore):
        f()
    print("texture fatte in", DOVE)
