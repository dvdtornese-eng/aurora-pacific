"""Ricava i contorni delle isole di Midway (com'erano nel 1942) dal mosaico delle quote e li scrive in
midway_contorni.json. Si esegue solo se si cambiano i contorni: serve il mosaico «Terrain Tiles» (dentro ci sono i dati
SRTM dell'USGS, pubblico dominio) salvato come npz; la cottura della mappa legge poi solo il json.
Uso:  /opt/venv-mondo/bin/python -I cuoci/contorni.py /percorso/dem.npz"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

QUI = pathlib.Path(__file__).resolve().parent
PASSO = 4.0
X0, Z0, X1, Z1 = -5000.0, -1800.0, 3200.0, 1900.0

# Sand Island nel 1942 era circa 2,4 x 1,6 km: si tolgono l'allungamento a sud-ovest e i riempimenti squadrati a nord
# e a nord-est, che sono del dopoguerra [DA VERIFICARE su una carta del 1941]
SAND_1942 = [(-3480, -520), (-3250, -800), (-2800, -930), (-2350, -1000), (-1950, -950), (-1620, -760), (-1450, -480),
             (-1370, -180), (-1500, 40), (-1750, 220), (-2080, 420), (-2320, 560), (-2560, 640), (-2850, 850),
             (-3050, 1060), (-3280, 1140), (-3500, 1050), (-3660, 760), (-3690, 250), (-3620, -200)]
# punti che devono stare sulla terra, con quanta terra attorno (m)
SAND_PUNTI = [((-2513, 179), 150), ((-3169, 973), 130), ((-3402, -171), 150)]
# (le piste di Eastern allargano l'isola dove serve: lo fa cuoci_midway.py, che le ha)
EASTERN_PUNTI = [((2200, -250), 120), ((2050, -700), 120), ((1850, -400), 120)]


def segmenti(maschera):
    """Contorno (marching squares a soglia 0,5) di una maschera sfumata: lista di anelli chiusi in indici di cella."""
    m = np.pad(maschera, 1)
    alto, largo = m.shape
    dentro = m > 0.5
    lati = {}

    def punto(a, b):
        va, vb = m[a], m[b]
        t = (0.5 - va) / (vb - va)
        return (round(a[1] + (b[1] - a[1]) * t - 1.0, 4), round(a[0] + (b[0] - a[0]) * t - 1.0, 4))

    for j in range(alto - 1):
        cambia = np.nonzero((dentro[j, :-1] != dentro[j, 1:]) | (dentro[j + 1, :-1] != dentro[j + 1, 1:])
                            | (dentro[j, :-1] != dentro[j + 1, :-1]))[0]
        for i in cambia:
            angoli = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
            bordi = [(angoli[k], angoli[(k + 1) % 4]) for k in range(4)]
            tagli = [(k, punto(a, b)) for k, (a, b) in enumerate(bordi) if dentro[a] != dentro[b]]
            # il verso: la terra sta a sinistra
            for n in range(0, len(tagli), 2):
                (k1, p1), (_, p2) = tagli[n], tagli[n + 1]
                if not dentro[bordi[k1][0]]:
                    p1, p2 = p2, p1
                lati[p1] = p2
    anelli = []
    while lati:
        inizio, poi = lati.popitem()
        anello = [inizio]
        while poi != inizio and poi in lati:
            anello.append(poi)
            poi = lati.pop(poi)
        anelli.append(anello)
    return anelli


def semplifica(p, scarto):
    """Douglas-Peucker su un anello chiuso."""
    def corda(a, b):
        if b - a < 2:
            return []
        u, v = p[a], p[b % len(p)]
        d = v - u
        q = p[a + 1:b] - u
        dist = np.abs(q[:, 0] * d[1] - q[:, 1] * d[0]) / (np.hypot(*d) + 1e-9)
        k = int(np.argmax(dist))
        if dist[k] <= scarto:
            return []
        k += a + 1
        return corda(a, k) + [k] + corda(k, b)

    lontano = int(np.argmax(np.hypot(*(p - p[0]).T)))
    tenuti = [0] + corda(0, lontano) + [lontano] + corda(lontano, len(p))
    return p[tenuti]


def main():
    d = np.load(sys.argv[1])
    a, mpp = d["A"], float(d["mpp"])
    ox, oy = (float(d["cx"]) - int(d["x0"])) * 256, (float(d["cy"]) - int(d["y0"])) * 256
    largo, alto = int((X1 - X0) / PASSO), int((Z1 - Z0) / PASSO)
    x, z = np.meshgrid(X0 + (np.arange(largo) + 0.5) * PASSO, Z0 + (np.arange(alto) + 0.5) * PASSO)
    dove = [oy + z / mpp - 0.5, ox + x / mpp - 0.5]
    h = ndimage.map_coordinates(a, dove, order=1)
    # i dati SRTM sono granulosi, il riempimento ETOPO attorno è liscio: solo i primi sono terra
    ruvido = ndimage.map_coordinates(ndimage.uniform_filter(np.abs(ndimage.laplace(a)), 7), dove, order=1)
    terra = (h > 0.5) & (ruvido > 0.12)

    def disco(punti):
        m = np.zeros_like(terra)
        for (px, pz), r in punti:
            m |= np.hypot(x - px, z - pz) < r
        return m

    def cerchio(r):
        yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
        return xx * xx + yy * yy <= r * r

    # via le righe sottili (giunte fra le tessere) e i buchi
    def pulisci(m, r):
        m = ndimage.binary_opening(m, cerchio(r))
        m = ndimage.binary_closing(m, cerchio(6), iterations=1) | m
        return ndimage.binary_fill_holes(m)

    def poligono(punti):
        img = Image.new("1", (largo, alto), 0)
        ImageDraw.Draw(img).polygon([((px - X0) / PASSO, (pz - Z0) / PASSO) for px, pz in punti], fill=1)
        return np.array(img)

    sand = pulisci(terra & (x < -900), 9)
    sand &= poligono(SAND_1942)
    sand |= disco(SAND_PUNTI)
    eastern = pulisci(terra & (x > 870) & (x < 2750), 7) | disco(EASTERN_PUNTI)
    spit = pulisci(terra & (x > -170) & (x < 260), 9)

    uscita = {"nota": "metri; x est, z sud; origine 28,2075 N 177,35 O. Contorni del 1942 [DA VERIFICARE]", "isole": {}}
    for nome, m, sfuma in (("sand", sand, 22.0), ("eastern", eastern, 14.0), ("spit", spit, 12.0)):
        etichette, quante = ndimage.label(m)
        if quante > 1:
            m = etichette == 1 + int(np.argmax(ndimage.sum(m, etichette, range(1, quante + 1))))
        liscia = ndimage.gaussian_filter(m.astype(np.float32), sfuma / PASSO)
        anello = max(segmenti(liscia), key=len)
        p = np.array([(X0 + (i + 0.5) * PASSO, Z0 + (j + 0.5) * PASSO) for i, j in anello])
        p = semplifica(p, 2.5)
        uscita["isole"][nome] = [[round(float(u), 1), round(float(v), 1)] for u, v in p]
        print("%s: %d punti, x %.0f..%.0f, z %.0f..%.0f" % (nome, len(p), p[:, 0].min(), p[:, 0].max(), p[:, 1].min(), p[:, 1].max()))
    (QUI / "midway_contorni.json").write_text(json.dumps(uscita, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    main()
