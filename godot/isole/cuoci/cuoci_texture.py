"""Texture ripetibili del terreno di un atollo, fatte qui con rumori e forme (nessuna immagine presa altrove).
Uso: /opt/venv-mondo/bin/python isole/cuoci/cuoci_texture.py  → isole/texture/*.png (+ .import: compresse, con mipmap)."""
import pathlib

import numpy as np
from PIL import Image
from scipy import ndimage

from rumore import spettro, liscio

DOVE = pathlib.Path(__file__).resolve().parent.parent / "texture"
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n{}mipmaps/generate=true\ndetect_3d/compress_to=0\n'
N = 512


def salva(nome, a, normale=False):
    Image.fromarray(np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)).save(DOVE / (nome + ".png"), optimize=True)
    f = DOVE / (nome + ".png.import")
    if not f.exists():
        f.write_text(IMPORT.format("compress/normal_map=1\n" if normale else ""))


def norm01(a):
    lo, hi = np.percentile(a, (0.5, 99.5))
    return np.clip((a - lo) / (hi - lo), 0, 1)


def colore(c):
    return np.array(c, np.float32) / 255.0


def mescola(c1, c2, t):
    return colore(c1) * (1 - t[..., None]) + colore(c2) * t[..., None]


def sopra(base, c, w):
    return base * (1 - w[..., None]) + c * w[..., None]


def sassi(seme, quanti, r0, r1, n=N):
    """Sassi e frammenti sparsi senza giunte: (copertura, rilievo, tinta a caso)."""
    r = np.random.default_rng(seme)
    cop = np.zeros((n, n), np.float32)
    alto = np.zeros((n, n), np.float32)
    tinta = np.zeros((n, n), np.float32)
    storto = spettro(n, seme + 1, 1.2, 20)
    for _ in range(quanti):
        cx, cy = r.random(2) * n
        rad = r0 + (r1 - r0) * r.random() ** 3
        schiaccia, giro = 0.4 + 0.6 * r.random(), r.random() * np.pi
        k = int(rad * 1.6) + 2
        xs, ys = np.meshgrid(np.arange(int(cx) - k, int(cx) + k + 1), np.arange(int(cy) - k, int(cy) + k + 1))
        u = (xs - cx) * np.cos(giro) + (ys - cy) * np.sin(giro)
        v = -(xs - cx) * np.sin(giro) + (ys - cy) * np.cos(giro)
        ix, iy = xs % n, ys % n
        d = np.hypot(u, v / schiaccia) / rad * (1 + 0.25 * storto[iy, ix])
        m = liscio(1.15, 0.85, d)
        h = m * np.sqrt(np.clip(1 - d * d * 0.8, 0, 1)) * rad / r1
        su = h > alto[iy, ix]
        alto[iy[su], ix[su]] = h[su]
        tinta[iy[su], ix[su]] = r.random()
        cop[iy, ix] = np.maximum(cop[iy, ix], m)
    return cop, alto, tinta


def sabbia():
    """Sabbia di corallo: grana chiara, increspature del vento, schegge e frammenti."""
    grana = spettro(N, 1, 0.15, 50)
    macchie = spettro(N, 3, 2.0, 2)
    y, x = np.mgrid[0:N, 0:N] / N
    onde = np.sin((y * 17 + x * 4 + 0.55 * spettro(N, 2, 2.3, 2)) * 2 * np.pi) * liscio(-0.3, 1.0, spettro(N, 4, 2.0, 2))
    cop, alto, tinta = sassi(5, 1400, 1.0, 5.0)
    c = mescola((205, 188, 154), (230, 216, 186), norm01(macchie + 0.45 * grana))
    c = sopra(c, mescola((150, 132, 106), (242, 234, 214), tinta), cop * 0.85)
    c *= (1.0 + 0.035 * onde + 0.03 * grana)[..., None]
    h = norm01(0.5 * onde + 0.25 * grana + 2.5 * alto + 0.4 * macchie)
    salva("sabbia", np.dstack([np.clip(c, 0, 1), h]))
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 3.0
    gz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 3.0
    n = np.stack([-gx, -gz, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    salva("sabbia_n", ndimage.zoom(n * 0.5 + 0.5, (0.5, 0.5, 1), order=1), True)


def detriti():
    """Terreno di corallo rotto e terra chiara, con sassi grigi e rami secchi: il suolo dell'entroterra."""
    macchie = spettro(N, 21, 2.0, 2)
    fine = spettro(N, 22, 0.7, 25)
    c = mescola((140, 120, 90), (196, 176, 140), norm01(macchie * 0.7 + 0.5 * fine))
    for seme, quanti, r0, r1, chiaro, scuro in ((23, 2600, 1.2, 6.0, (224, 214, 192), (112, 102, 84)),
                                                  (25, 260, 4.0, 11.0, (206, 196, 172), (104, 96, 82))):
        cop, alto, tinta = sassi(seme, quanti, r0, r1)
        ombra = np.roll(cop, (3, 3), (0, 1)) * (1 - cop)
        c *= (1 - 0.3 * ombra)[..., None]
        c = sopra(c, mescola(scuro, chiaro, tinta), cop * 0.9)
        c *= (1 + 0.18 * (alto - np.roll(alto, (2, 2), (0, 1))))[..., None]
    rami, _, _ = sassi(27, 420, 0.8, 9.0)
    fili = ndimage.gaussian_filter1d(spettro(N, 28, 0.3, 40), 2.5, axis=1, mode="wrap")
    c = sopra(c, colore((92, 74, 52)), rami * liscio(0.2, 1.2, fili / fili.std()) * 0.7)
    salva("detriti", np.clip(c, 0, 1))


def erba():
    """Erba secca a ciuffi su sabbia, vista dall'alto."""
    n = N
    r = np.random.default_rng(31)
    macchie = spettro(n, 32, 2.0, 2)
    c = mescola((158, 138, 102), (188, 170, 130), norm01(macchie + 0.4 * spettro(n, 33, 0.6, 30)))
    stoppia = ndimage.gaussian_filter1d(spettro(n, 34, 0.4, 40), 1.2, axis=0, mode="wrap")
    c = sopra(c, mescola((104, 92, 54), (150, 130, 78), norm01(spettro(n, 35, 1.4, 8))), liscio(-0.2, 1.3, stoppia / stoppia.std() + macchie))
    tinte = [(92, 88, 48), (126, 112, 62), (162, 142, 86), (184, 164, 108), (104, 94, 56)]
    densita = liscio(-1.2, 0.8, spettro(n, 36, 2.0, 3))
    for _ in range(1500):
        cx, cy = r.random(2) * n
        if r.random() > densita[int(cy), int(cx)]:
            continue
        tinta = colore(tinte[r.integers(len(tinte))]) * (0.85 + 0.3 * r.random())
        lungo = 4 + 9 * r.random()
        for _ in range(16):
            a = r.random() * 2 * np.pi
            t = np.linspace(0.1, 1.0, int(lungo)) * lungo * (0.5 + 0.5 * r.random())
            ix = ((cx + np.cos(a) * t).astype(int)) % n
            iy = ((cy + np.sin(a) * t).astype(int)) % n
            c[iy, ix] = tinta * (0.85 + 0.35 * t[:, None] / lungo)
    salva("erba", np.clip(c, 0, 1))


def macchia():
    """Scaevola vista dall'alto: cuscini di foglie verde grigiastro scuro, con ombra fra l'uno e l'altro. Alfa: copertura."""
    n = N
    r = np.random.default_rng(41)
    h = np.zeros((n, n), np.float32)
    tinta = np.zeros((n, n), np.float32)
    foglie = spettro(n, 42, 0.5, 80)
    grumi = spettro(n, 43, 1.1, 30)
    lato = 11
    for gy in range(lato):
        for gx in range(lato):
            for _ in range(3):
                cx = (gx + r.random()) * n / lato
                cy = (gy + r.random()) * n / lato
                rad = n / lato * (0.22 + 0.5 * r.random() ** 2)
                tt = r.random()
                k = int(rad * 1.4) + 1
                xx, yy = np.meshgrid(np.arange(int(cx) - k, int(cx) + k + 1), np.arange(int(cy) - k, int(cy) + k + 1))
                ix, iy = xx % n, yy % n
                d = np.hypot(xx - cx, yy - cy) / rad * (1 + 0.16 * grumi[iy, ix] + 0.08 * foglie[iy, ix])
                cupola = np.where(d < 1, rad / n * lato * (0.5 + np.sqrt(np.clip(1 - d * d, 0, 1))), 0)
                su = cupola > h[iy, ix]
                h[iy[su], ix[su]] = cupola[su]
                tinta[iy[su], ix[su]] = tt
    cop = liscio(0.02, 0.2, h + 0.06 * foglie)
    hh = h + 0.05 * foglie + 0.05 * grumi
    buio = np.clip((hh - ndimage.gaussian_filter(hh, 9, mode="wrap")) * 2.2 + 0.55, 0, 1)
    c = mescola((48, 62, 32), (92, 102, 58), norm01(tinta + 0.25 * grumi))
    c = np.where((tinta > 0.85)[..., None], c * np.array([1.18, 1.16, 1.0]), c)
    c *= (0.45 + 0.95 * liscio(0.1, 0.95, buio))[..., None] * (1 + 0.2 * foglie)[..., None]
    c = sopra(colore((58, 56, 36)) * (1 + 0.15 * foglie)[..., None], c, cop)
    salva("macchia", np.dstack([np.clip(c, 0, 1), cop]))


def rumore():
    n = 256
    a = np.dstack([np.clip(spettro(n, 51 + k, b, m) * 0.21 + 0.5, 0, 1) for k, (b, m) in enumerate(((2.0, 2), (1.6, 4), (1.2, 10), (0.7, 32)))])
    salva("rumore", a)


def ciuffo():
    """Un ciuffo d'erba secca visto di lato, su fondo trasparente."""
    from PIL import ImageDraw
    r = np.random.default_rng(61)
    k = 4
    img = Image.new("RGBA", (256 * k, 128 * k), (150, 134, 90, 0))
    d = ImageDraw.Draw(img)
    tinte = [(104, 96, 58), (140, 124, 72), (172, 152, 96), (190, 170, 116), (112, 108, 62)]
    for _ in range(230):
        x = 128 + r.normal(0, 40)
        punta = x + (x - 128) * 0.7 + r.normal(0, 14)
        alto = (30 + 95 * r.random()) * max(0.25, 1 - ((x - 128) / 130) ** 2)
        medio = ((x + punta) / 2 + r.normal(0, 6), 127 - alto * 0.62)
        t = tinte[r.integers(len(tinte))]
        d.line([(x * k, 128 * k), (medio[0] * k, medio[1] * k), (punta * k, (127 - alto) * k)], fill=t + (255,), width=int(k * 1.6))
    img.resize((256, 128), Image.LANCZOS).save(DOVE / "ciuffo.png", optimize=True)
    f = DOVE / "ciuffo.png.import"
    if not f.exists():
        f.write_text(IMPORT.format(""))


if __name__ == "__main__":
    DOVE.mkdir(exist_ok=True)
    for f in (sabbia, detriti, erba, macchia, rumore, ciuffo):
        f()
    print("texture fatte in", DOVE)
