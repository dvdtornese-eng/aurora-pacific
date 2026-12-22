"""Le texture ripetibili di Oahu, fatte qui con rumori e forme (nessuna immagine presa altrove).
  oahu_dettagli.png  R chiome viste dall'alto (chiaro = cima), G grana del terreno, B pareti a pieghe (righe verticali)
  oahu_canna.png     un ciuffo di canna da zucchero visto di lato, per i cartoncini vicino alla camera
Uso: /opt/venv-mondo/bin/python isole/cuoci/oahu_texture.py  → isole/texture/*.png (+ .import: compresse, con mipmap)."""
import pathlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from rumore import spettro, liscio

DOVE = pathlib.Path(__file__).resolve().parent.parent / "texture"
IMPORT = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\ndetect_3d/compress_to=0\n'
N = 512


def salva(nome, a):
    Image.fromarray(a).save(DOVE / (nome + ".png"), optimize=True)
    f = DOVE / (nome + ".png.import")
    if not f.exists():
        f.write_text(IMPORT)


def chiome(seme, quante, r0, r1):
    """Chiome tonde e bitorzolute viste dall'alto, senza giunte: chiare in cima, scuro fra l'una e l'altra."""
    r = np.random.default_rng(seme)
    alto = np.zeros((N, N), np.float32)
    tinta = np.zeros((N, N), np.float32)
    storto = spettro(N, seme + 1, 1.0, 24)
    for _ in range(quante):
        cx, cy = r.random(2) * N
        rad = r0 + (r1 - r0) * r.random() ** 1.6
        k = int(rad * 1.5) + 2
        xs, ys = np.meshgrid(np.arange(int(cx) - k, int(cx) + k + 1), np.arange(int(cy) - k, int(cy) + k + 1))
        ix, iy = xs % N, ys % N
        d = np.hypot(xs - cx, ys - cy) / rad * (1.0 + 0.22 * storto[iy, ix])
        h = np.where(d < 1.0, np.sqrt(np.clip(1.0 - d * d, 0, 1)) * (0.55 + 0.45 * rad / r1), 0.0)
        su = h > alto[iy, ix]
        alto[iy[su], ix[su]] = h[su]
        tinta[iy[su], ix[su]] = 0.75 + 0.5 * r.random()
    foglie = spettro(N, seme + 2, 0.7, 40)
    return np.clip((alto * tinta) * (1.0 + 0.16 * foglie), 0, 1)


def dettagli():
    c = chiome(701, 900, 9, 30)
    c = np.clip(c * 0.9 + 0.08, 0, 1)
    grana = spettro(N, 702, 1.1, 3)
    grana = np.clip(0.5 + 0.17 * grana, 0, 1)
    # pareti: colonne strette e alte, spezzate, con le cenge di traverso appena accennate
    colonne = spettro(N, 703, 1.6, 6, 70)[:, :64]
    colonne = ndimage.zoom(colonne, (1, 8), order=3, mode="grid-wrap")
    righe = ndimage.zoom(spettro(N, 704, 1.4, 4, 60)[:64, :], (8, 1), order=3, mode="grid-wrap")
    pareti = ndimage.zoom(spettro(N, 705, 1.8, 2, 90)[:96, :], (N / 96.0, 1), order=3, mode="grid-wrap")
    solchi = -np.abs(spettro(N, 706, 1.5, 8, 80)[:80, :])
    solchi = ndimage.zoom(solchi, (N / 80.0, 1), order=3, mode="grid-wrap")
    p = np.clip(0.55 + 0.16 * pareti + 0.20 * solchi + 0.05 * righe + 0.04 * colonne, 0, 1)
    return np.stack([np.round(c * 255), np.round(grana * 255), np.round(p * 255)], -1).astype(np.uint8)


def canna():
    """Steli sottili e foglie lunghe che ricadono, fitti in basso, col pennacchio pallido in cima a qualcuno."""
    s = 4
    im = Image.new("RGBA", (256 * s, 256 * s), (104, 116, 48, 0))
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(711)
    for _ in range(260):
        x = r.uniform(14, 242) * s
        alta = r.uniform(120, 238) * s
        piega = r.uniform(-34, 34) * s
        tono = r.uniform(0.7, 1.2)
        col = np.array([108, 124, 48] if r.random() < 0.8 else [158, 142, 80]) * tono
        punti = [(x + piega * (t ** 2.2), 256 * s - alta * (1.0 - (1.0 - t) ** 1.5) + (t > 0.75) * (t - 0.75) ** 2 * 380 * s)
                 for t in np.linspace(0, 1, 10)]
        for k in range(9):
            d.line([punti[k], punti[k + 1]], fill=tuple(int(v) for v in np.clip(col * (0.55 + 0.06 * k), 0, 255)) + (255,),
                   width=max(int(s * 3.6 * (1.0 - k / 10.0)), s))
        if r.random() < 0.05:
            cima = punti[5]
            d.line([cima, (cima[0] + piega * 0.1, cima[1] - 26 * s)], fill=(196, 180, 148, 255), width=2 * s)
    return np.asarray(im.resize((256, 256), Image.LANCZOS))


if __name__ == "__main__":
    salva("oahu_dettagli", dettagli())
    salva("oahu_canna", canna())
