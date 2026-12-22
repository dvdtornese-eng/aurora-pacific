"""Rumore frattale ripetibile (sintesi spettrale) e lettura con coordinate qualsiasi. Seme fisso = stesso risultato."""
import numpy as np
from scipy import ndimage


def spettro(n, seme, beta=2.0, minimo=1.0, massimo=None):
    """Rumore n x n senza giunte, media 0 e deviazione 1. beta alto = più liscio; frequenze tra minimo e massimo."""
    r = np.random.default_rng(seme)
    fx = np.fft.rfftfreq(n) * n
    fz = np.fft.fftfreq(n) * n
    f = np.hypot(fx[None, :], fz[:, None])
    amp = np.where(f >= minimo, np.maximum(f, 1e-3) ** (-beta), 0.0)
    if massimo:
        amp *= np.exp(-(f / massimo) ** 4)
    fase = np.exp(2j * np.pi * r.random(f.shape))
    a = np.fft.irfft2(amp * fase, s=(n, n)).astype(np.float32)
    a -= a.mean()
    a /= a.std() + 1e-9
    return a


class Campo:
    """Un rumore che si ripete ogni `metri` e si legge in qualsiasi punto del mondo."""

    def __init__(self, seme, metri, n=512, beta=2.4, minimo=2.0, massimo=None):
        # niente forme più piccole di 10 m (salvo richiesta): sul terreno e sulla riva darebbero gradini e punte
        self.a = spettro(n, seme, beta, minimo, massimo if massimo else max(metri / 10.0, minimo + 1.0))
        self.k = n / metri

    def __call__(self, x, z):
        c = np.stack([np.asarray(z) * self.k, np.asarray(x) * self.k])
        return ndimage.map_coordinates(self.a, c, order=1, mode="grid-wrap").astype(np.float32)


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)
