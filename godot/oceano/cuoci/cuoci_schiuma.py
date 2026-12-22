#!/usr/bin/env python3
"""Cuoce la trama della schiuma (scie, risacca, frangenti): ../dati/schiuma.png, seme fisso.

Uso: /opt/venv-mondo/bin/python cuoci_schiuma.py
Tutti i canali sono ripetibili e con istogramma piatto: «schiuma dove il valore supera 1 - q» copre la parte q.
  R  merletto: filamenti marmorizzati (rumore a creste, piegato su se stesso)
  G  strie: filamenti allungati lungo u (l'asse della scia)
  B  grumi medi, per sfrangiare i bordi e rompere la continuità
  A  grana fine (bolle)
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

SEME = 1943
N = 512


def rumore(rng, fmin, fmax, beta=2.0, stira=1.0):
    """Rumore periodico a media 0 e scarto 1. `stira` > 1 allunga le forme lungo u (orizzontale)."""
    f = np.fft.fftfreq(N, 1.0 / N)
    kx, ky = np.meshgrid(f * stira, f)
    k = np.hypot(kx, ky)
    filtro = np.where((k >= fmin) & (k <= fmax), np.maximum(k, 1.0) ** -(beta / 2 + 0.5), 0.0)
    z = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * filtro).real
    return (z - z.mean()) / z.std()


def piega(campo, dx, dy):
    y, x = np.mgrid[0:N, 0:N]
    return map_coordinates(campo, [y + dy, x + dx], order=1, mode="grid-wrap")


def piatto(campo):
    """Istogramma uniforme fra 0 e 1."""
    return np.argsort(np.argsort(campo.ravel())).reshape(N, N) / (N * N - 1.0)


def filamenti(rng, ottave, forza, stira=1.0):
    """Creste sottili e connesse: 1 - |rumore|, a più scale, piegate due volte perché sembrino marmorizzate."""
    somma = np.zeros((N, N))
    for fmin, fmax, peso in ottave:
        r = rumore(rng, fmin, fmax, 1.6, stira)
        somma += peso * np.exp(-np.abs(r) * 2.6)
    for passata, quanto in enumerate(forza):
        fmin = 3 * (passata + 1)
        dx = rumore(rng, fmin, fmin * 5, 2.4, stira) * quanto * stira
        dy = rumore(rng, fmin, fmin * 5, 2.4, stira) * quanto
        somma = piega(somma, dx, dy)
    return somma


def main():
    rng = np.random.default_rng(SEME)
    merletto = filamenti(rng, [(4, 9, 0.50), (10, 22, 0.32), (24, 56, 0.18)], [14.0, 5.0])
    merletto = merletto + 0.10 * rumore(rng, 2, 14)
    strie = filamenti(rng, [(5, 12, 0.55), (13, 30, 0.30), (32, 70, 0.15)], [6.0, 2.5], stira=4.0)
    strie = strie + 0.12 * rumore(rng, 3, 20, 2.0, 3.0)
    grumi = rumore(rng, 3, 28, 2.1)
    grana = rumore(rng, 40, 190, 0.6)
    canali = [piatto(merletto), piatto(strie), piatto(grumi), piatto(grana)]
    img = np.round(np.stack(canali, -1) * 255).astype(np.uint8)
    via = Path(__file__).resolve().parent.parent / "dati" / "schiuma.png"
    Image.fromarray(img, "RGBA").save(via, optimize=True)
    print(via, via.stat().st_size, "byte")


if __name__ == "__main__":
    main()
