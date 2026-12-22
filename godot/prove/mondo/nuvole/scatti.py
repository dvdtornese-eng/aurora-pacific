#!/usr/bin/env python3
"""Cerca gli scatti nella sequenza di volo.gd. Ogni fotogramma si confronta con quello prima riportato con la rotazione
della camera (lo spostamento di 4 m è trascurabile a chilometri). Per riquadri di 16 punti, dopo una sfocatura che toglie
grana e bordi: la differenza più grande di ogni coppia; una nuvola che compare o cambia di colpo dà un picco. In più le pose
ferme contro le stesse in movimento (i fantasmi). Uso: scatti.py CARTELLA"""
import json
import pathlib
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

cartella = pathlib.Path(sys.argv[1])
pose = json.loads((cartella / "pose.json").read_text())


def leggi(nome):
    return np.asarray(Image.open(cartella / f"{nome}.png").convert("L"), np.float32)


primo = leggi("volo-00")
H, W = primo.shape
t = np.tan(np.radians(pose["fov"]) / 2)
y, x = np.mgrid[0:H, 0:W].astype(np.float32)
raggi = np.stack([(2 * (x + 0.5) / W - 1) * t * W / H, -(2 * (y + 0.5) / H - 1) * t, -np.ones_like(x)], -1)


def base(k):
    return np.array(pose["basi"][k], np.float32).reshape(3, 3).T          # colonne: destra, su, indietro


def riporta(img, da, a):
    d = raggi @ (base(a).T @ base(da)).T      # raggi di `da` visti dalla camera `a`
    px = (d[..., 0] / -d[..., 2] / (t * W / H) + 1) * W / 2 - 0.5
    py = (-d[..., 1] / -d[..., 2] / t + 1) * H / 2 - 0.5
    dentro = (px > 1) & (px < W - 2) & (py > 1) & (py < H - 2)
    return map_coordinates(img, [py, px], order=1), dentro


def riquadri(a, b, dentro):
    d = np.abs(gaussian_filter(a, 2.0) - gaussian_filter(b, 2.0))
    d[~dentro] = np.nan
    h, w = H // 16 * 16, W // 16 * 16
    q = d[:h, :w].reshape(h // 16, 16, w // 16, 16).transpose(0, 2, 1, 3).reshape(-1, 256)
    interi = q[~np.isnan(q).any(1)]
    return interi.mean(1)


massimi, medie = [], []
for k in range(1, len(pose["basi"])):
    prima, dentro = riporta(leggi(f"volo-{k - 1:02d}"), k, k - 1)
    q = riquadri(leggi(f"volo-{k:02d}"), prima, dentro)
    massimi.append(float(q.max()))
    medie.append(float(q.mean()))
print(f"fra fotogrammi: differenza media {np.mean(medie):.2f}, riquadro peggiore mediano {np.median(massimi):.1f}, "
      f"il peggiore {max(massimi):.1f} (al fotogramma {1 + int(np.argmax(massimi))}) su 255")
for f in sorted(cartella.glob("fermo-*.png")):
    k = int(f.stem.split("-")[1])
    q = riquadri(leggi(f"volo-{k:02d}"), leggi(f.stem), np.ones((H, W), bool))
    print(f"fotogramma {k} in movimento contro fermo: media {q.mean():.2f}, riquadro peggiore {q.max():.1f}")
