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


# ---------------------------------------------------------------- il fondale per il mare (4 byte per punto)
# R quota fra FONDALE_DA e FONDALE_A (22 cm a gradino: più fondo o più alto per il mare è uguale), G distanza dalla riva
# con segno (0,5 = riva, > 0,5 = in mare, 1 m a gradino fino a 128 m: oltre non serve), B corallo, A quanto mare aperto
# ha davanti (vedi `apertura`; 0 = dentro un porto: niente risacca e acqua torbida). Le stesse costanti in isole.gd (FONDALE_QUOTE) e in oceano/onde.gdshaderinc (FONDALE_RIVA)
FONDALE_DA, FONDALE_A, FONDALE_RIVA = -48.0, 8.0, 128.0
# lo specchio d'acqua che un'onda deve poter correre: sotto il primo non ne nasce, dal secondo è mare aperto
CORSA_DA, CORSA_A = 600.0, 3000.0


def apertura(quota, passo):
    """Per ogni punto, quanto mare ha davanti: la media, sulle otto direzioni, di quanta acqua libera c'è prima della
    terra (0 = nessuna, 1 = almeno CORSA_A dappertutto; oltre il bordo della mappa è oceano). Un porto e una baia stretta
    restano bassi, una riva sul mare o su una laguna larga sta a 0,4 e più: lì il mare mette la risacca."""
    # un sasso o una testa di corallo non riparano niente: senza toglierli lascerebbero righe d'ombra nell'acqua dietro
    terra = ndimage.binary_opening(quota > 0.2, np.ones((3, 3)))
    n = terra.shape[0]
    somma = np.zeros(terra.shape)
    for dz, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
        t = terra
        if dz == 0:                                 # per le direzioni lungo x si gira la mappa e si scorre per righe
            t, dz, dx = terra.T, dx, 0
        lungo = passo * np.hypot(1.0 if dx else 0.0, 1.0)
        corsa = np.zeros(t.shape)
        prima = np.full(n, CORSA_A)
        for i in (range(n) if dz > 0 else range(n - 1, -1, -1)):
            da = prima
            if dx:
                da = np.roll(prima, dx)
                da[0 if dx > 0 else -1] = CORSA_A
            prima = np.where(t[i], 0.0, np.minimum(da + lungo, CORSA_A))
            corsa[i] = prima
        if t is not terra:
            corsa = corsa.T
        x = np.clip((corsa - CORSA_DA) / (CORSA_A - CORSA_DA), 0.0, 1.0)
        somma += x * x * (3.0 - 2.0 * x)
    a = somma / 8.0
    # sfumata su un centinaio di metri, contando solo l'acqua (le otto direzioni da sole farebbero dei raggi)
    acqua = (~terra).astype(float)
    sigma = max(120.0 / passo, 0.8)
    a = ndimage.gaussian_filter(a * acqua, sigma) / np.maximum(ndimage.gaussian_filter(acqua, sigma), 1e-3)
    # la terra prende il valore dell'acqua accanto: la lettura sfumata sulla riva non si deve abbassare
    bagnata = ndimage.maximum_filter(np.where(terra, 0.0, a), 5)
    return np.clip(np.where(terra, bagnata, a), 0.0, 1.0)


def fondale_byte(quota, distanza_in_mare, corallo, passo, porto=None):
    b = lambda a: np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)
    return np.stack([b((np.clip(quota, FONDALE_DA, FONDALE_A) - FONDALE_DA) / (FONDALE_A - FONDALE_DA)),
                     b(np.clip(0.5 + distanza_in_mare / (2.0 * FONDALE_RIVA), 0, 1)), b(corallo),
                     b(apertura(quota, passo) if porto is None else np.where(porto, 0.0, apertura(quota, passo)))], -1)
