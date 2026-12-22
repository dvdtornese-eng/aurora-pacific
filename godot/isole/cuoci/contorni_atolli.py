"""Contorni delle isole di Wake (dicembre 1941) e di Roi-Namur (febbraio 1942). Legge i mosaici delle quote «Terrain
Tiles» (terrarium, zoom 14; dentro c'è l'SRTM, pubblico dominio) salvati come npz (A, x0, y0, cx, cy, mpp) e scrive
wake_contorni.json e roi_contorni.json, che poi le cotture leggono senza rete.
Le quote moderne vanno riportate indietro: i canali si ritagliano a mano e Roi, allargata con i riporti, è ridisegnata
a mano sopra le quote [tutto DA VERIFICARE su una carta del 1941-42].
Uso (solo se si cambiano i contorni):  /opt/venv-mondo/bin/python isole/cuoci/contorni_atolli.py CARTELLA_DEI_NPZ"""
import json
import pathlib
import sys

import numpy as np
from scipy import ndimage

from contorni import segmenti, semplifica

QUI = pathlib.Path(__file__).resolve().parent
PASSO = 4.0

# --- Wake: canali da ritagliare (da, a, mezza larghezza) --------------------------------------------------------
TAGLI_WAKE = [
    ((-1700, -1540), (-2280, -500), 42.0),   # fra Wilkes e Wake
    ((-2820, -1940), (-3010, -1590), 24.0),  # il canale nuovo di Wilkes, scavato a metà
    ((-380, -2780), (-290, -2200), 30.0),    # fra Peale e Wake
]

# --- Roi e Namur com'erano: la prima circa 1.140 x 1.070 m, la seconda 810 x 730 ---------------------------------
ROI = [(-300, -575), (60, -548), (300, -522), (470, -430), (545, -260), (556, -60), (522, 90), (558, 240), (522, 400),
       (380, 485), (180, 518), (-40, 530), (-250, 502), (-420, 432), (-540, 330), (-590, 150), (-570, -60), (-580, -280),
       (-505, -468)]
NAMUR = [(760, -150), (842, -300), (1000, -368), (1200, -378), (1380, -332), (1500, -212), (1562, -30), (1540, 160),
         (1452, 292), (1282, 362), (1080, 382), (900, 332), (790, 222), (742, 60)]
# la striscia di sabbia che unisce le due isole (la strada rialzata la fa la cottura)
SABBIA = [(520, 215), (640, 232), (780, 205), (790, 262), (640, 282), (520, 272)]
# l'isolotto che si scambia per Roi: sabbia e poche palme, a 3,7 km a sud-ovest
ISOLOTTO = [(-2905, 2520), (-2800, 2372), (-2590, 2300), (-2430, 2375), (-2300, 2500), (-2318, 2690), (-2440, 2842),
            (-2660, 2885), (-2822, 2770), (-2880, 2660)]
# due isolotti in più sulla barriera di sud-ovest
PICCOLI = {"sudovest_1": [(-1640, 1420), (-1520, 1335), (-1400, 1390), (-1380, 1500), (-1500, 1555), (-1615, 1520)],
           "sudovest_2": [(-4080, 4180), (-3930, 4060), (-3760, 4100), (-3690, 4250), (-3800, 4370), (-3990, 4330)]}


def carica(cartella, nome):
    d = np.load(pathlib.Path(cartella) / (nome + "14.npz"))
    return d["A"], float(d["mpp"]), (float(d["cx"]) - int(d["x0"])) * 256, (float(d["cy"]) - int(d["y0"])) * 256


def terra_su_griglia(dem, riquadro):
    """La maschera «terra» del mosaico, riportata su una griglia in metri e resa liscia."""
    a, mpp, ox, oy = dem
    x0, z0, x1, z1 = riquadro
    largo, alto = int((x1 - x0) / PASSO), int((z1 - z0) / PASSO)
    x, z = np.meshgrid(x0 + (np.arange(largo) + 0.5) * PASSO, z0 + (np.arange(alto) + 0.5) * PASSO)
    h = ndimage.map_coordinates(a, [oy + z / mpp - 0.5, ox + x / mpp - 0.5], order=1)
    liscia = ndimage.gaussian_filter((h > 0.6).astype(np.float32), 14.0 / PASSO)
    return liscia, x, z


def anelli(maschera, riquadro, sfuma, minimo_m2, scarto=2.5):
    """Poligoni lisci (in metri) delle macchie di una maschera, dalla più grande."""
    x0, z0 = riquadro[0], riquadro[1]
    etichette, quante = ndimage.label(maschera > 0.5)
    pezzi = []
    for k in range(1, quante + 1):
        m = etichette == k
        area = float(m.sum()) * PASSO * PASSO
        if area < minimo_m2:
            continue
        liscia = ndimage.gaussian_filter(m.astype(np.float32), sfuma / PASSO)
        p = max(segmenti(liscia), key=len)
        p = np.array([(x0 + (i + 0.5) * PASSO, z0 + (j + 0.5) * PASSO) for i, j in p])
        p = semplifica(p, scarto)
        pezzi.append((area, [[round(float(u), 1), round(float(v), 1)] for u, v in p]))
    return [p for _, p in sorted(pezzi, key=lambda c: -c[0])]


def segmento(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
    return np.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


def wake(cartella):
    riquadro = (-4800.0, -4600.0, 2800.0, 2000.0)
    m, x, z = terra_su_griglia(carica(cartella, "wake"), riquadro)
    for a, b, mezzo in TAGLI_WAKE:
        m = np.where(segmento(x, z, a, b) < mezzo, 0.0, m)
    pezzi = anelli(m, riquadro, 10.0, 40000.0)
    assert len(pezzi) >= 3, "Wake, Wilkes e Peale devono restare staccate (%d pezzi)" % len(pezzi)
    isole = {}
    for p in pezzi[:3]:
        cx, cz = np.mean(p, axis=0)
        isole["wilkes" if cx < -2000 and cz > -2500 else "peale" if cz < -2500 and cx < -300 else "wake"] = p
    assert len(isole) == 3, "non riconosco le tre isole: %s" % list(isole)
    return isole


def roi(cartella):
    riquadro = (-6400.0, -1400.0, 5200.0, 8600.0)
    m, x, z = terra_su_griglia(carica(cartella, "roi"), riquadro)
    # dalle quote solo gli isolotti lontani: la catena di sud-est e quello di sud-ovest
    catena = np.where((z > 1000) & (x > 1300), m, 0.0)
    lontano = np.where((x < -4300) & (x > -6200) & (z > 5000), m, 0.0)
    isole = {"roi": ROI, "namur": NAMUR, "sabbia": SABBIA, "isolotto": ISOLOTTO, **PICCOLI}
    for k, p in enumerate(anelli(lontano, riquadro, 14.0, 60000.0)[:1]):
        isole["ovest_%d" % k] = p
    for k, p in enumerate(anelli(catena, riquadro, 14.0, 40000.0)):
        isole["catena_%d" % k] = p
    return isole


def main():
    for nome, fa, nota in (("wake", wake, "zero = pista, 19,2825 N 166,6367 E. Com'era a dicembre 1941"),
                           ("roi", roi, "zero = pista di Roi, 9,3969 N 167,4708 E. Com'era a febbraio 1942")):
        isole = fa(sys.argv[1])
        uscita = {"nota": "metri; x est, z sud; %s [DA VERIFICARE]" % nota, "isole": isole}
        (QUI / (nome + "_contorni.json")).write_text(json.dumps(uscita, separators=(",", ":")) + "\n")
        for k, p in isole.items():
            a = np.array(p, float)
            print("%s %-11s %3d punti  x %6.0f..%6.0f  z %6.0f..%6.0f" % (nome, k, len(p), a[:, 0].min(), a[:, 0].max(),
                                                                         a[:, 1].min(), a[:, 1].max()))


if __name__ == "__main__":
    main()
