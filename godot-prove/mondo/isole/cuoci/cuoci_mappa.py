"""Cuoce le quote e le maschere delle isole (vulcano con laguna e barriera, atollo) e la `fondale_mappa`.
Uso:  /opt/venv-mondo/bin/python cuoci/cuoci_mappa.py     (seme fisso, circa 1-2 minuti)
Scrive in ../dati/: *_quote.bin.gz (float16), *_rilievo.bin.gz e *_maschere.bin.gz (RGBA8), fondale.bin.gz
(RGBA float16, 2048²) e luoghi.json. Coordinate: x est, z sud, metri, mare a 0."""
import ctypes
import gzip
import json
import pathlib
import subprocess
import tempfile

import numpy as np
from scipy import ndimage

from rumore import Campo, liscio

QUI = pathlib.Path(__file__).resolve().parent
DATI = QUI.parent / "dati"
DATI.mkdir(exist_ok=True)
SEME = 1942

# --- geografia -------------------------------------------------------------------------------------------------
CENTRO = np.array([2500.0, -3000.0])
ISOLA_X0, ISOLA_Z0, ISOLA_LATO, ISOLA_N = -900.0, -6200.0, 6400.0, 2048
ATOLLO_C = np.array([-3800.0, -4900.0])
ATOLLO_X0, ATOLLO_Z0, ATOLLO_LATO, ATOLLO_N = ATOLLO_C[0] - 2304.0, ATOLLO_C[1] - 2304.0, 4608.0, 1024
FONDO = -60.0
QUOTA_MAX = 1200.0
# pista: centro, direzione (parallela alla costa di sud-ovest), lunghezza, larghezza, quota
PISTA_C = np.array([1450.0, -2300.0])
PISTA_DIR = np.array([0.555, 0.832])
PISTA_LUNGA, PISTA_LARGA, PISTA_QUOTA = 1100.0, 45.0, 14.0
TERRA_DIR = np.array([0.832, -0.555])   # dalla pista verso l'interno (la montagna)

# azimut in gradi: 0 est, 90 sud, 180 ovest, 270 nord
COSTA_AZ = [0, 45, 80, 105, 125, 146, 170, 195, 215, 235, 252, 265, 280, 292, 305, 325, 345, 360]
COSTA_R = [2050, 1850, 2000, 1750, 1630, 1630, 1630, 1800, 2150, 1900, 1150, 2000, 2100, 1250, 1950, 2300, 2150, 2050]
BARRIERA_R = [2400, 2250, 2450, 2500, 2520, 2560, 2600, 2550, 2500, 2250, 2150, 2300, 2350, 2200, 2250, 2550, 2500, 2400]
PASSI_AZ = [182.0, 92.0, 281.0]   # passi nella barriera (ovest, sud, davanti alla baia nord)


def griglia(x0, z0, lato, n):
    p = (np.arange(n, dtype=np.float32) + 0.5) * (lato / n)
    return np.meshgrid(x0 + p, z0 + p)


def compila():
    so = pathlib.Path(tempfile.gettempdir()) / "isole_erosione.so"
    subprocess.run(["g++", "-O3", "-ffast-math", "-shared", "-fPIC", str(QUI / "erosione.cpp"), "-o", str(so)], check=True)
    return ctypes.CDLL(str(so))


def ptr(a):
    return a.ctypes.data_as(ctypes.c_void_p)


def scrivi(nome, a):
    with gzip.GzipFile(DATI / nome, "wb", compresslevel=6, mtime=0) as f:
        f.write(np.ascontiguousarray(a).tobytes())


def diff_azimut(a, b):
    return (a - b + 180.0) % 360.0 - 180.0


def massiccio(x, z, az, r, piede, rum):
    """La montagna prima dell'erosione: cono a creste radiali, orlo di caldera, torrione, corno e guglie."""
    dx, dz = x - CENTRO[0], z - CENTRO[1]
    # creste radiali: rumore angolare deformato
    ang = np.radians(az) + rum["torci"](x, z) * 0.13 + rum["torci2"](x, z) * 0.05
    cresta = np.zeros_like(x)
    for freq, peso, fase in ((5.0, 1.0, 0.7), (9.0, 0.55, 2.1), (17.0, 0.22, 4.0)):
        cresta += peso * (1.0 - np.abs(np.sin(ang * freq * 0.5 + fase + 0.5 * rum["torci"](x * 1.7, z * 1.7)))) ** 1.6
    cresta = cresta / 1.77
    q = np.clip(1.0 - r / piede, 0.0, 1.0)
    h = 470.0 * q ** 1.45
    h *= 0.52 + 0.95 * cresta * liscio(0.04, 0.3, r / piede) + 0.3 * (1.0 - liscio(0.04, 0.3, r / piede))
    # orlo della caldera, aperto a nord-nord-est
    rc = np.hypot(dx + 60.0 + 90 * rum["torci"](x, z), dz + 40.0 + 90 * rum["torci2"](x, z))
    aperta = liscio(35.0, 85.0, np.abs(diff_azimut(az, 290.0)))
    merli = 1.0 + 0.16 * rum["merli"](x, z)
    h += 250.0 * np.exp(-((rc - 560.0) / 150.0) ** 2) * aperta * merli * liscio(0.0, 0.2, q)
    h -= 190.0 * np.exp(-(rc / 380.0) ** 2)
    # creste lunghe che scendono al mare (promontori)
    for a, forza, largo in ((318.0, 190.0, 150.0), (248.0, 170.0, 140.0), (8.0, 150.0, 170.0), (68.0, 130.0, 150.0), (203.0, 135.0, 120.0)):
        lungo = r * np.cos(np.radians(diff_azimut(az, a)))
        fuori = r * np.sin(np.radians(diff_azimut(az, a))) + 110.0 * rum["torci"](x * 1.3 + 700, z * 1.3)
        fine = 1.0 - liscio(0.6, 1.08, lungo / np.maximum(piede, 1.0))
        h += forza * np.exp(-np.abs(fuori / largo) ** 1.4) * liscio(150.0, 600.0, lungo) * fine * (1.0 + 0.2 * rum["merli"](x + 500, z))
    return h.astype(np.float32)


def torri(x, z, h, rum):
    """Pareti verticali di basalto (tipo Otemanu e Ua Pou), aggiunte dopo l'erosione perché non franino."""
    def torre(h, ox, oz, rx, rz, giro, cima, spigolo, seme_dx):
        c, s = np.cos(giro), np.sin(giro)
        dx, dz = x - (CENTRO[0] + ox), z - (CENTRO[1] + oz)
        u, v = dx * c + dz * s, -dx * s + dz * c
        d = np.hypot(u / rx, v / rz)
        d = d * (1.0 + 0.13 * rum["scanala"](x + seme_dx, z) + 0.05 * rum["merli"](x * 4, z * 4 + seme_dx))
        profilo = np.where(d < 1.0, 1.0 - 0.2 * d ** spigolo, 0.8 * np.exp(-((d - 1.0) / 0.5)))
        base = ndimage.map_coordinates(h, [[(CENTRO[1] + oz - ISOLA_Z0) * ISOLA_N / ISOLA_LATO], [(CENTRO[0] + ox - ISOLA_X0) * ISOLA_N / ISOLA_LATO]], order=1)[0]
        salto = max(cima - base, 40.0)
        nuova = h + salto * profilo * (1.0 + 0.05 * rum["merli"](x * 2 + seme_dx, z * 2))
        peso = 1.0 - liscio(2.0, 3.0, d)
        return (h * (1.0 - peso) + np.maximum(h, np.minimum(nuova, cima + 25.0 * rum["merli"](x * 3, z * 3))) * peso).astype(np.float32)

    h = torre(h, -230.0, 190.0, 165.0, 100.0, -0.95, 765.0, 2.0, 0)       # il torrione
    h = torre(h, 420.0, -130.0, 95.0, 75.0, 0.4, 672.0, 1.3, 900)         # il corno
    h = torre(h, -560.0, -330.0, 62.0, 55.0, 0.0, 545.0, 1.6, 1700)       # le guglie
    h = torre(h, -660.0, -175.0, 40.0, 38.0, 0.0, 455.0, 1.6, 2500)
    return h


def isola(c):
    n, passo = ISOLA_N, ISOLA_LATO / ISOLA_N
    x, z = griglia(ISOLA_X0, ISOLA_Z0, ISOLA_LATO, n)
    rum = {
        "torci": Campo(SEME + 1, 3400, beta=2.6, minimo=2), "torci2": Campo(SEME + 2, 1300, beta=2.3, minimo=3),
        "merli": Campo(SEME + 3, 1500, beta=1.9, minimo=4), "scanala": Campo(SEME + 4, 600, n=512, beta=1.4, minimo=6, massimo=40),
        "costa": Campo(SEME + 5, 3000, beta=2.2, minimo=3), "piccolo": Campo(SEME + 6, 700, beta=1.8, minimo=3),
        "medio": Campo(SEME + 7, 1600, beta=2.0, minimo=4),
    }
    # deformazione leggera delle coordinate, per coste irregolari
    xx = x + 70 * rum["costa"](x, z) + 14 * rum["piccolo"](x, z)
    zz = z + 70 * rum["costa"](x + 1111, z) + 14 * rum["piccolo"](x, z + 999)
    dx, dz = xx - CENTRO[0], zz - CENTRO[1]
    r = np.hypot(dx, dz).astype(np.float32)
    az = (np.degrees(np.arctan2(dz, dx)) % 360.0).astype(np.float32)
    r_costa = np.interp(az, COSTA_AZ, COSTA_R).astype(np.float32)
    terra = r < r_costa
    d_in = ndimage.distance_transform_edt(terra).astype(np.float32) * passo
    d_out = ndimage.distance_transform_edt(~terra).astype(np.float32) * passo
    d_costa = (d_out - d_in).astype(np.float32)          # positivo in mare

    # il piede della montagna: stretto a sud-ovest (la piana), fino al mare altrove
    piana = np.exp(-(np.abs(diff_azimut(az, 145.0)) / 52.0) ** 4)
    piede = r_costa * 1.04 * (1.0 - piana) + 1020.0 * piana
    piede = piede.astype(np.float32)

    h_m = massiccio(x, z, az, r, piede, rum)
    piana_h = np.interp(d_in, [0, 14, 34, 80, 160, 300, 600, 3000], [0.0, 0.9, 2.1, 3.4, 8.0, 13.5, 19.0, 26.0]).astype(np.float32)
    piana_h += 1.2 * rum["piccolo"](x, z) * liscio(60.0, 250.0, d_in)
    h = (piana_h + h_m * liscio(0.0, 130.0, d_in)).astype(np.float32)
    h += (11.0 * rum["medio"](x, z) * liscio(30.0, 130.0, h_m)).astype(np.float32)

    attivo = (terra & (h_m > 6.0)).astype(np.uint8)
    h = np.ascontiguousarray(h, np.float32)
    area = np.zeros_like(h)
    c.incidi(ptr(h), ptr(attivo), n, ctypes.c_float(passo), ctypes.c_float(0.0032), ctypes.c_float(0.42), 9, ptr(area))
    c.frana(ptr(h), ptr(attivo), n, ctypes.c_float(passo), ctypes.c_float(1.45), 30)
    h = torri(x, z, h, rum)
    h = np.ascontiguousarray(h, np.float32)
    attivo2 = (terra & (h > 30.0)).astype(np.uint8)
    c.gocce(ptr(h), ptr(attivo2), n, 260000, SEME)
    c.frana(ptr(h), ptr(attivo), n, ctypes.c_float(passo), ctypes.c_float(2.4), 6)
    # rilievo fine sui pendii
    h += 3.2 * rum["scanala"](x, z) * liscio(60.0, 220.0, h) + 0.9 * rum["scanala"](x * 2.7, z * 2.7) * liscio(20.0, 90.0, h)
    h = np.where(terra, np.maximum(h, np.minimum(d_in * 0.06, 0.8)), h).astype(np.float32)

    # ---------------- il mare: riva, laguna, teste di corallo, barriera, passi, scarpata ----------------
    r_bar = np.interp(az, COSTA_AZ, BARRIERA_R).astype(np.float32) + 55 * rum["costa"](x + 333, z) + 9 * rum["piccolo"](x + 50, z)
    r_bar = np.maximum(r_bar, r_costa + 150.0)
    u = r - r_bar                                         # negativo dentro la barriera
    fondo = -np.interp(d_out, [0, 25, 55, 110, 220, 420, 900], [0.0, 0.9, 1.8, 3.0, 4.2, 5.2, 6.0]).astype(np.float32)
    fondo += 1.1 * rum["medio"](x + 90, z) * liscio(50.0, 200.0, d_out) + 0.12 * rum["scanala"](x, z)
    fondo = np.minimum(fondo, -0.04 - np.minimum(d_out, 30.0) * 0.03)
    corallo = np.zeros_like(h)
    # teste di corallo sparse
    caso = np.random.default_rng(SEME + 9)
    yy, xxg = np.mgrid[-18:19, -18:19].astype(np.float32)
    fatte = 0
    deforma = rum["scanala"](x * 3.1, z * 3.1)
    gruppi = rum["medio"](x * 1.3, z * 1.3)
    while fatte < 2600:
        i, j = caso.integers(20, n - 20, 2)
        if not (d_out[j, i] > 55.0 and u[j, i] < -70.0):
            continue
        if gruppi[j, i] < 0.15 and caso.random() < 0.85:
            continue
        rad = 1.3 + 7.0 * caso.random() ** 2.2
        k = int(rad * 1.7) + 2
        sl = (slice(j - k, j + k + 1), slice(i - k, i + k + 1))
        d = np.hypot(yy[18 - k:19 + k, 18 - k:19 + k], xxg[18 - k:19 + k, 18 - k:19 + k]) / rad * (1.0 + 0.35 * deforma[sl])
        m = liscio(1.25, 0.55, d)
        cima = -0.5 - 1.2 * caso.random()
        fondo[sl] = fondo[sl] * (1 - m) + np.maximum(fondo[sl], cima) * m
        corallo[sl] = np.maximum(corallo[sl], m * (0.75 + 0.25 * caso.random()))
        fatte += 1
    # corallo frangente vicino alla barriera
    macchie = liscio(0.3, 1.3, rum["piccolo"](x * 2.3, z * 2.3) + 0.6 * rum["scanala"](x * 2, z * 2))
    corallo = np.maximum(corallo, macchie * liscio(-420.0, -90.0, u) * 0.9)
    fondo += 1.6 * macchie * liscio(-330.0, -80.0, u)
    # la barriera: cresta che affiora, poi la scarpata con speroni e canaloni
    speroni = np.abs(np.sin(np.radians(az) * 190.0 + 3.0 * rum["piccolo"](x, z)))
    cresta = -0.3 + 0.28 * rum["scanala"](x * 1.9 + 40, z * 1.9)
    m_cr = liscio(-110.0, -40.0, u) * (1.0 - liscio(25.0, 60.0, u))
    fondo = fondo * (1 - m_cr) + np.clip(cresta, -1.4, 0.35) * m_cr
    corallo = np.maximum(corallo, m_cr)
    fuori = -np.interp(u, [25, 60, 120, 200, 330, 520], [0.6, 5.0, 14.0, 30.0, 52.0, 60.0]).astype(np.float32)
    fuori -= speroni.astype(np.float32) * 5.0 * liscio(40.0, 90.0, u) * (1.0 - liscio(220.0, 330.0, u))
    fondo = np.where(u > 25.0, fuori, fondo)
    corallo = np.where(u > 25.0, liscio(200.0, 40.0, u), corallo)
    # passi nella barriera e canali nella laguna
    for a in PASSI_AZ:
        lat = np.abs(r * np.sin(np.radians(diff_azimut(az, a))) + 30 * rum["piccolo"](x + a, z))
        davanti = np.abs(diff_azimut(az, a)) < 60.0
        m = liscio(120.0, 45.0, lat) * liscio(-520.0, -140.0, u) * davanti
        fondo = fondo * (1 - m) + np.minimum(fondo, -17.0 - 3.0 * rum["medio"](x, z)) * m
        corallo *= 1.0 - m * 0.92
    fondo = np.clip(fondo, FONDO, 0.4)
    h = np.where(terra, h, fondo).astype(np.float32)
    # tre motu sulla barriera (nord-est ed est)
    sabbia_motu = np.zeros_like(h)
    for a, mezzo in ((340.0, 11.0), (20.0, 7.0), (44.0, 4.0), (232.0, 5.0)):
        largo = 1.0 - liscio(mezzo * 0.55, mezzo, np.abs(diff_azimut(az, a)) + 1.5 * rum["piccolo"](x, z))
        w = np.abs(u + 75.0 + 20 * rum["piccolo"](x + 9, z))
        m = largo * liscio(95.0, 30.0, w)
        h = np.maximum(h, np.where(m > 0.01, -1.5 + 4.2 * m + 0.3 * rum["scanala"](x, z), -100.0)).astype(np.float32)
        sabbia_motu = np.maximum(sabbia_motu, liscio(0.2, 0.5, m))

    # ---------------- pista, piazzole, raccordi (corallo battuto) ----------------
    px, pz = x - PISTA_C[0], z - PISTA_C[1]
    lungo = px * PISTA_DIR[0] + pz * PISTA_DIR[1]
    dentro = px * TERRA_DIR[0] + pz * TERRA_DIR[1]       # verso la montagna
    spiano = liscio(720.0, 600.0, np.abs(lungo)) * liscio(230.0, 150.0, dentro) * liscio(-110.0, -60.0, dentro) * terra
    h = (h * (1 - spiano) + PISTA_QUOTA * spiano).astype(np.float32)
    bordo = 3.5 * rum["scanala"](x * 2.2, z * 2.2)
    terreno_duro = liscio(3.0, -3.0, np.maximum(np.abs(dentro) - 30.0, np.abs(lungo) - 575.0) + bordo)
    # raccordo parallelo e traverse
    terreno_duro = np.maximum(terreno_duro, liscio(2.0, -2.0, np.maximum(np.abs(dentro - 95.0) - 8.0, np.abs(lungo - 20) - 430.0) + bordo))
    for t in (-410.0, -40.0, 450.0):
        terreno_duro = np.maximum(terreno_duro, liscio(2.0, -2.0, np.maximum(np.abs(dentro - 55.0) - 45.0, np.abs(lungo - t) - 9.0) + bordo))
    piazzole = []
    for t, v in ((-340.0, 135.0), (-270.0, 138.0), (-200.0, 133.0), (-130.0, 137.0), (290.0, 134.0), (360.0, 137.0)):
        a, b = lungo - t, dentro - v
        d = np.hypot(a, b)
        terreno_duro = np.maximum(terreno_duro, np.maximum(liscio(19.0, 16.0, d), liscio(2.0, -2.0, np.maximum(np.abs(a) - 7.0, np.abs(b + 25.0) - 20.0))))
        # terrapieno a ferro di cavallo, aperto verso il raccordo
        anello = np.exp(-((d - 22.0) / 3.6) ** 2) * liscio(-12.0, -4.0, b)
        h = (h + 3.0 * anello).astype(np.float32)
        terreno_duro *= 1.0 - np.clip(anello * 1.6, 0, 1)
        p = PISTA_C + PISTA_DIR * t + TERRA_DIR * v
        piazzole.append([round(float(p[0]), 1), PISTA_QUOTA, round(float(p[1]), 1)])
    radura = liscio(182.0, 150.0, dentro + 14 * rum["piccolo"](x * 3, z * 3)) * liscio(-70.0, -45.0, dentro + 14 * rum["piccolo"](x * 3 + 50, z * 3)) * liscio(690.0, 620.0, np.abs(lungo)) * terra

    # ---------------- maschere ----------------
    gz, gx = np.gradient(h, passo)
    pend = np.hypot(gx, gz)
    d_c = d_costa + 4.0 * rum["scanala"](x * 2, z * 2)
    sabbia = liscio(-55.0, -22.0, d_c) * liscio(5.0, 2.2, h) * liscio(0.8, 0.3, pend)
    sabbia = np.where(h < 0.0, 1.0, np.maximum(sabbia, sabbia_motu * liscio(2.6, 1.2, h)))
    roccia_riva = liscio(0.35, 0.8, pend) * (1 - piana)
    sabbia = sabbia * (1.0 - roccia_riva)
    giungla = liscio(1.6, 3.2, h) * liscio(2.1, 1.25, pend) * (1.0 - sabbia)
    # radure d'erba sulla piana e sulle creste
    giungla *= 1.0 - 0.95 * liscio(1.05, 1.7, rum["medio"](x * 1.9 + 40, z * 1.9) + 0.3 * rum["piccolo"](x, z)) * liscio(1.0, 0.3, pend)
    giungla *= 1.0 - radura
    giungla *= liscio(690.0, 560.0, h)
    return dict(x=x, z=z, h=h, d_costa=d_costa, corallo=np.clip(corallo, 0, 1), sabbia=np.clip(sabbia, 0, 1),
                giungla=np.clip(giungla, 0, 1), duro=np.clip(terreno_duro, 0, 1), area=area, passo=passo), piazzole


def atollo():
    n, passo = ATOLLO_N, ATOLLO_LATO / ATOLLO_N
    x, z = griglia(ATOLLO_X0, ATOLLO_Z0, ATOLLO_LATO, n)
    a_c = Campo(SEME + 20, 2600, beta=2.6, minimo=3)
    a_p = Campo(SEME + 21, 600, beta=2.0, minimo=3)
    a_f = Campo(SEME + 22, 250, n=512, beta=1.4, minimo=4, massimo=60)
    dx = x + 85 * a_c(x, z) + 7 * a_p(x, z) - ATOLLO_C[0]
    dz = z + 85 * a_c(x + 500, z) + 7 * a_p(x, z + 500) - ATOLLO_C[1]
    r = np.hypot(dx, dz * 1.18).astype(np.float32)
    az = (np.degrees(np.arctan2(dz, dx)) % 360.0).astype(np.float32)
    u = r - 1520.0                                        # 0 = mezzeria della corona
    # laguna interna
    h = -np.interp(-u, [0, 120, 190, 330, 700, 1600], [0.8, 1.2, 3.5, 11.0, 16.0, 22.0]).astype(np.float32)
    h += 2.5 * a_c(x * 2.5, z * 2.5) * liscio(200.0, 500.0, -u)
    teste = liscio(1.15, 1.9, a_p(x * 2.2, z * 2.2) + 0.4 * a_f(x, z)) * (-u > 150)
    h = h * (1 - teste) + (-1.3) * teste
    corallo = teste
    # piattaforma di scogliera e bordo oceanico: una corona continua, col ciglio netto
    piatta = liscio(-175.0, -130.0, u) * (1.0 - liscio(105.0, 130.0, u))
    h = h * (1 - piatta) + (-0.7 + 0.25 * a_f(x * 1.7, z * 1.7)) * piatta
    corallo = np.maximum(corallo, piatta * (0.45 + 0.4 * liscio(-0.6, 0.9, a_p(x * 3, z * 3))))
    ciglio = np.exp(-((u - 108.0) / 17.0) ** 2)
    h = h * (1 - ciglio) + (-0.12) * ciglio
    corallo = np.maximum(corallo, np.exp(-((u - 118.0) / 30.0) ** 2))
    fuori = -np.interp(u, [125, 160, 240, 360, 520], [0.6, 8.0, 27.0, 50.0, 60.0]).astype(np.float32)
    h = np.where(u > 125.0, fuori, h).astype(np.float32)
    # passo a sud-est
    lat = np.abs(r * np.sin(np.radians(diff_azimut(az, 55.0))))
    m = liscio(110.0, 50.0, lat) * (np.abs(diff_azimut(az, 55.0)) < 40) * liscio(-420.0, -200.0, u) * liscio(360.0, 200.0, u)
    h = (h * (1 - m) + np.minimum(h, -12.0) * m).astype(np.float32)
    corallo *= 1.0 - m * 0.9
    # i motu: tratti lunghi e stretti di corona emersa, separati da canali (l'ampiezza cambia solo lungo l'anello)
    giro = np.radians(diff_azimut(az, 0.0) + 2.5 * a_p(x, z))
    onda = (np.sin(giro * 3 + 0.6) + 0.8 * np.sin(giro * 7 + 2.0) + 0.55 * np.sin(giro * 13 + 4.1) + 0.35 * np.sin(giro * 23 + 1.3))
    quanto = onda * 0.62 + 0.42 + 0.45 * np.cos(np.radians(diff_azimut(az, 250.0)))
    quanto *= np.where(np.abs(diff_azimut(az, 55.0)) < 60, liscio(70.0, 210.0, lat), 1.0)
    largo = 30.0 + 80.0 * np.clip(quanto, 0, 1.2)
    m = liscio(0.0, 0.3, quanto) * liscio(1.1, 0.6, np.abs(u - 15.0 + 12 * a_p(x + 40, z)) / largo)
    h = np.where(m > 0.02, np.maximum(h, -0.9 + 3.6 * np.sqrt(m) + 0.25 * a_f(x, z) * m), h).astype(np.float32)
    terra = h > 0.0
    d_in = ndimage.distance_transform_edt(terra).astype(np.float32) * passo
    d_out = ndimage.distance_transform_edt(~terra).astype(np.float32) * passo
    sabbia = np.where(h < 0, 1.0, np.maximum(liscio(14.0, 7.0, d_in), liscio(1.3, 0.7, h)))
    giungla = liscio(7.0, 15.0, d_in) * liscio(0.9, 1.6, h)
    return dict(x=x, z=z, h=h, d_costa=d_out - d_in, corallo=np.clip(corallo, 0, 1), sabbia=sabbia.astype(np.float32),
                giungla=np.clip(giungla, 0, 1), duro=np.zeros_like(h), area=np.ones_like(h), passo=passo)


def salva_area(nome, a):
    h, passo = a["h"], a["passo"]
    gz, gx = np.gradient(h, passo)
    norm = np.sqrt(gx * gx + gz * gz + 1.0)
    nx, nz = -gx / norm, -gz / norm
    # ombra d'ambiente: quanto il punto sta sotto la media dei dintorni (valli scure, creste chiare)
    ao = np.zeros_like(h)
    for raggio, forza in ((12.0, 9.0), (40.0, 26.0), (120.0, 75.0)):
        media = ndimage.gaussian_filter(h, raggio / passo)
        ao += np.clip((media - h) / forza, -0.25, 1.0)
    ao = np.clip(1.0 - 0.42 * np.clip(ao, -0.3, 2.0), 0.25, 1.0)
    ao = np.where(h > 0.0, ao, 1.0)
    umido = np.clip(np.log1p(ndimage.maximum_filter(a["area"], 3)) / 9.0, 0, 1)
    umido = ndimage.gaussian_filter(umido.astype(np.float32), 1.5)
    u8 = lambda v: np.clip(v * 255.0 + 0.5, 0, 255).astype(np.uint8)
    scrivi(nome + "_quote.bin.gz", h.astype(np.float16))
    scrivi(nome + "_rilievo.bin.gz", np.stack([u8(nx * 0.5 + 0.5), u8(nz * 0.5 + 0.5), u8(ao), u8(umido)], -1))
    scrivi(nome + "_maschere.bin.gz", np.stack([u8(a["giungla"]), u8(a["sabbia"]), u8(a["corallo"]), u8(a["duro"])], -1))


def fondale(parti):
    """La mappa per il mare: 16 km, 2048². R quota, G distanza dalla costa (>0,5 = in mare, ±512 m), B corallo."""
    n, lato = 2048, 16000.0
    p = (np.arange(n, dtype=np.float32) + 0.5) * (lato / n) - 8000.0
    h = np.full((n, n), FONDO, np.float32)
    cor = np.zeros((n, n), np.float32)
    for a, x0, z0, l in parti:
        passo = a["passo"]
        ci = np.nonzero((p >= x0 + passo) & (p <= x0 + l - passo))[0]
        ri = np.nonzero((p >= z0 + passo) & (p <= z0 + l - passo))[0]
        coord = np.meshgrid((p[ri] - z0) / passo - 0.5, (p[ci] - x0) / passo - 0.5, indexing="ij")
        for chiave, dest in (("h", h), ("corallo", cor)):
            v = a[chiave]
            if chiave == "h":
                v = ndimage.uniform_filter(v, 2)
            dest[np.ix_(ri, ci)] = ndimage.map_coordinates(v, coord, order=1)
    terra = h > 0.0
    passo = lato / n
    # le secche della barriera che affiorano di pochi centimetri non sono "costa"
    terra &= h > 0.45
    d = (ndimage.distance_transform_edt(~terra) - ndimage.distance_transform_edt(terra)).astype(np.float32) * passo
    r = (h - FONDO) / (QUOTA_MAX - FONDO)
    g = np.clip(0.5 + d / 1024.0, 0, 1)
    scrivi("fondale.bin.gz", np.stack([r, g, cor, np.zeros_like(r)], -1).astype(np.float16))


def main():
    c = compila()
    i, piazzole = isola(c)
    a = atollo()
    salva_area("isola", i)
    salva_area("atollo", a)
    fondale([(i, ISOLA_X0, ISOLA_Z0, ISOLA_LATO), (a, ATOLLO_X0, ATOLLO_Z0, ATOLLO_LATO)])

    def q(px, pz):
        return float(i["h"][int((pz - ISOLA_Z0) / i["passo"]), int((px - ISOLA_X0) / i["passo"])])

    j, k = np.unravel_index(np.argmax(i["h"]), i["h"].shape)
    angolo = float(np.degrees(np.arctan2(PISTA_DIR[0], -PISTA_DIR[1])) % 360)
    luoghi = {
        "nota": "metri; x est, z sud. fondale_mappa.g > 0,5 = in mare (distanza dalla costa / 1024 + 0,5)",
        "quote_fondale": [FONDO, QUOTA_MAX],
        "isola": {"x0": ISOLA_X0, "z0": ISOLA_Z0, "lato": ISOLA_LATO, "n": ISOLA_N, "centro": CENTRO.tolist()},
        "atollo": {"x0": ATOLLO_X0, "z0": ATOLLO_Z0, "lato": ATOLLO_LATO, "n": ATOLLO_N, "centro": ATOLLO_C.tolist()},
        "pista": {"centro": [PISTA_C[0], PISTA_QUOTA, PISTA_C[1]], "direzione": PISTA_DIR.tolist(), "rotta_gradi": round(angolo, 1),
                  "verso_monte": TERRA_DIR.tolist(), "lunga": PISTA_LUNGA, "larga": PISTA_LARGA, "piazzole": piazzole},
        "cima": [round(float(i["x"][j, k])), round(float(i["h"][j, k])), round(float(i["z"][j, k]))],
        "spiaggia": [1208, 1.2, -2174],
        "passi": [[round(float(CENTRO[0] + 2520 * np.cos(np.radians(t)))), round(float(CENTRO[1] + 2520 * np.sin(np.radians(t))))] for t in PASSI_AZ],
    }
    (DATI / "luoghi.json").write_text(json.dumps(luoghi, indent=1))
    print("cima", luoghi["cima"], "quota pista", q(*PISTA_C), "q(1500,-2450)", q(1500, -2450), "q(1080,-2050)", q(1080, -2050))
    return i, a


if __name__ == "__main__":
    main()
