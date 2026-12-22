"""Cuoce Oahu com'era il 7 dicembre 1941: quote (dalle tessere del mosaico delle quote, dati USGS), costa, Pearl Harbor,
campi d'aviazione, campi coltivati, foreste, fondale per il mare, alberi e canna, e l'albero dei riquadri del terreno.
Uso:  OAHU_DEM=cartella /opt/venv-mondo/bin/python isole/cuoci/cuoci_oahu.py     (scarica solo ciò che manca; circa un minuto)
Una sola area fitta, senza toccare il resto della mappa: … cuoci_oahu.py area piana
Scrive:  dati/mappe/oahu.json + oahu.bin                  (le quote: le leggono simulazione e disegno)
         isole/dati/oahu/*                                (colori e maschere, normali, fondale, piante, albero)
Coordinate: x est, z sud, metri, mare a 0; zero = centro di Wheeler Field, 21,4836 N 158,0397 O. Seme fisso."""
import gzip
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import filari
import oahu_contorni as C
from oahu_scarica import LAT0, LON0, M_LAT, M_LON, Mosaico
from rumore import Campo, fondale_byte, liscio

QUI = pathlib.Path(__file__).resolve().parent
GIOCO = QUI.parent.parent
MAPPE = GIOCO / "dati" / "mappe"
DATI = QUI.parent / "dati" / "oahu"

# --- la mappa del contratto ---------------------------------------------------------------------------------------
X0, Z0, LATO = -28672.0, -28672.0, 65536.0       # il quadrato di tutta l'isola (multipli di 4096: ci sta l'albero)
N, PASSO = 2048, 32.0
QUOTA_MIN, QUOTA_MAX = -60.0, 1300.0
FONDALE_N = 768
NORMALI_N = 1536
MASCHERA_N = 1024
LIVELLI, CELLE = 8, 16                           # l'albero dei riquadri: 8 livelli, i più piccoli di 512 m
SOLE_AZIMUT = 128.0                              # il sole di una mattina di dicembre, per le ombre delle creste
ORIZZONTE_MASSIMO = 0.6                          # radianti: l'angolo più alto scritto nella mappa delle normali
# aree dove si vola basso: colori, maschere e piante più fitti (x0, z0, punti per lato, metri per punto)
AREE = {"wheeler": (-4096.0, -4096.0, 1024, 8.0), "ewa": (-8192.0, 14336.0, 1024, 8.0),
        "porto": (2048.0, 8192.0, 1024, 10.0), "haleiwa": (-8192.0, -14336.0, 512, 8.0),
        # fra Wheeler e Ewa: la prima missione la attraversa bassa, e senza era sfocata e senza un albero
        "piana": (-6144.0, 4096.0, 1280, 8.0)}


def xz(lat, lon):
    return ((lon - LON0) * M_LON, -(lat - LAT0) * M_LAT)


def verso(gradi):
    """Versore (x, z) di una rotta in gradi bussola."""
    return np.array([np.sin(np.radians(gradi)), -np.cos(np.radians(gradi))])


def rettangolo(x, z, centro, direzione, mezzo_lungo, mezzo_largo):
    """Distanza con segno da un rettangolo girato: positiva dentro."""
    px, pz = x - centro[0], z - centro[1]
    u = np.abs(px * direzione[0] + pz * direzione[1]) - mezzo_lungo
    v = np.abs(-px * direzione[1] + pz * direzione[0]) - mezzo_largo
    fuori = np.hypot(np.maximum(u, 0.0), np.maximum(v, 0.0))
    return -(fuori + np.minimum(np.maximum(u, v), 0.0))


def segmento(x, z, a, b):
    ax, az = a
    dx, dz = b[0] - ax, b[1] - az
    t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
    return np.hypot(x - ax - dx * t, z - az - dz * t)


# --- i campi d'aviazione del 1941 ---------------------------------------------------------------------------------
# Wheeler: la linea di volo delle missioni sta su una retta a 60 gradi, 200 m a nord-nord-ovest dello zero; gli hangar
# a 330 m; il prato per decollare a cavallo dello zero
_W = verso(60.0)
_WN = np.array([-0.5, -0.866025])                 # di traverso, verso la linea di volo


def _rett(nome, tipo, centro, rotta, lunga, larga, quota):
    d = verso(rotta)
    return {"nome": nome, "tipo": tipo, "centro": [round(float(centro[0]), 1), round(float(centro[1]), 1)],
            "direzione": [round(float(d[0]), 5), round(float(d[1]), 5)], "lunghezza": lunga, "larghezza": larga, "quota": quota}


PISTE = [
    _rett("wheeler_prato", "erba", _WN * -30.0, 60.0, 1500.0, 320.0, 255.0),
    _rett("wheeler_linea", "cemento", _WN * 232.0, 60.0, 1100.0, 140.0, 255.0),
    _rett("haleiwa", "erba", (-6300.0, -13230.0), 30.0, 720.0, 70.0, 3.0),
    _rett("ewa_est", "corallo", (-1150.0, 17060.0), 45.0, 960.0, 60.0, 15.0),
    _rett("ewa_nord", "corallo", (-1150.0, 17060.0), 135.0, 820.0, 60.0, 15.0),
    _rett("ewa_piazzale", "corallo", (-1070.0, 17015.0), 121.0, 420.0, 120.0, 15.0),
    _rett("hickam_pista", "asfalto", (10300.0, 17620.0), 80.0, 1500.0, 60.0, 3.0),
    _rett("hickam_piazzale", "cemento", (9650.0, 16960.0), 60.0, 800.0, 260.0, 3.0),
    _rett("ford_pista", "asfalto", (7920.0, 13040.0), 55.0, 900.0, 45.0, 4.0),
    _rett("ford_piazzale", "cemento", (7830.0, 13360.0), 55.0, 560.0, 110.0, 4.0),
]
# dove il terreno va spianato: (centro, rotta, mezzo lungo, mezzo largo, quota, sfumatura)
SPIANATE = [
    (_WN * 110.0, 60.0, 900.0, 340.0, 255.0, 380.0),
    ((-6300.0, -13230.0), 30.0, 420.0, 90.0, 3.0, 120.0),
    ((-1120.0, 17040.0), 90.0, 560.0, 420.0, 15.0, 320.0),
    ((10000.0, 17350.0), 80.0, 1180.0, 660.0, 3.0, 300.0),
    ((7900.0, 13180.0), 55.0, 560.0, 260.0, 4.0, 160.0),
]


def poligono(punti, n, passo, x0, z0, dentro=None):
    """Maschera di un poligono su una griglia n x n."""
    im = Image.new("1", (n, n), 0)
    ImageDraw.Draw(im).polygon([((x - x0) / passo, (z - z0) / passo) for x, z in punti], fill=1)
    return np.array(im)


def centri(x0, z0, passo, n, fascia=None):
    u = x0 + (np.arange(n) + 0.5) * passo
    v = z0 + (np.arange(n) + 0.5) * passo
    if fascia is not None:
        v = v[fascia]
    return np.meshgrid(u, v)


class Griglia:
    """Una mappa n x n a passo fisso, letta per bilineare in qualunque punto (come la scheda grafica)."""

    def __init__(self, a, x0=X0, z0=Z0, passo=PASSO):
        self.a, self.x0, self.z0, self.passo = a.astype(np.float32), x0, z0, passo

    def __call__(self, x, z):
        return ndimage.map_coordinates(self.a, [(z - self.z0) / self.passo - 0.5, (x - self.x0) / self.passo - 0.5],
                                       order=1, mode="nearest")


# ---------------------------------------------------------------- costa, porto, quote
def porto():
    """L'acqua di Pearl Harbor: nelle quote è una superficie liscia e piana (a qualche metro), chiusa da rive nette."""
    x0, z0, nx, nz = 1900.0, 8100.0, 1313, 1300
    m = Mosaico(14, x0, z0, x0 + nx * 8.0, z0 + nz * 8.0)
    x, z = np.meshgrid(x0 + 8.0 * (np.arange(nx) + 0.5), z0 + 8.0 * (np.arange(nz) + 0.5))
    h = m(x, z)
    curva = np.abs(ndimage.laplace(ndimage.gaussian_filter(h, 0.7)))
    piano = (ndimage.uniform_filter((curva < 0.03).astype(np.float32), 5) > 0.8) & (h < 9.0)
    bianco = ndimage.binary_opening(~piano, np.ones((5, 5)))
    zone, _ = ndimage.label(~bianco)
    acqua = np.zeros(h.shape, bool)
    for sx, sz in C.SEMI_PORTO:
        k = zone[int((sz - z0) / 8.0), int((sx - x0) / 8.0)]
        # (una zona troppo grande è pianura, non acqua)
        if k and (zone == k).sum() < 600000:
            acqua |= zone == k
    im = Image.new("1", (nx, nz), 0)
    disegno = ImageDraw.Draw(im)
    for p in C.ACQUA_PORTO:
        disegno.polygon([((u - x0) / 8.0, (v - z0) / 8.0) for u, v in p], fill=1)
    acqua |= np.array(im)
    acqua = ndimage.binary_closing(ndimage.binary_dilation(acqua, iterations=2), np.ones((5, 5)))
    return Griglia(acqua.astype(np.float32), x0, z0, 8.0)


class Terra:
    """Costa, fondale e quote di tutta l'isola."""

    def __init__(self):
        n16, p16 = 4096, 16.0
        dem = Mosaico(13, X0, Z0, X0 + LATO, Z0 + LATO)
        x, z = centri(X0, Z0, p16, n16)
        d16 = dem(x, z)
        terra = (d16 > 0.7) & poligono([xz(*p) for p in C.COSTA], n16, p16, X0, Z0)
        for p in C.ACQUE:
            terra &= ~poligono([xz(*q) for q in p], n16, p16, X0, Z0)
        nuove = np.zeros_like(terra)
        for p in C.TERRE:
            nuove |= poligono([xz(*q) for q in p], n16, p16, X0, Z0)
        terra |= nuove
        self.porto = porto()
        terra &= self.porto(x, z) < 0.5
        terra = ndimage.binary_opening(terra, np.ones((2, 2)))
        # pozze chiuse (laghetti, paludi che le quote danno sotto lo zero) diventano terra: il mare non ci arriva
        buchi = ndimage.binary_fill_holes(terra) & ~terra
        terra |= buchi & (self.porto(x, z) < 0.5)
        d = (ndimage.distance_transform_edt(terra) - ndimage.distance_transform_edt(~terra)).astype(np.float32) * p16
        d -= np.sign(d) * p16 / 2
        d = ndimage.gaussian_filter(d, 1.0)          # la riva non segue i quadretti dei punti a 16 m
        self.costa = Griglia(d, X0, Z0, p16)
        del x, z, d16, terra
        self.n = {k: Campo(s, m) for k, s, m in (("largo", 301, 4300), ("riva", 302, 420), ("sasso", 303, 160))}
        x, z = centri(X0, Z0, PASSO, N)
        self.h = self.quote(x, z, dem)
        self.q = Griglia(self.h)

    def quote(self, x, z, dem):
        d = self.costa(x, z)
        h = dem(x, z)
        # terra: la riva sale piano (mai sotto il mare), poi le quote vere
        su = np.minimum(np.maximum(h, 0.3 + np.minimum(np.maximum(d, 0.0), 30.0) * 0.04), 0.6 + np.maximum(d, 0.0) * 0.8)
        # mare: la piattaforma di corallo (larga a sud, stretta a ovest), poi la scarpata
        largo = self.piattaforma(x, z)
        fuori = np.maximum(-d, 0.0)
        p = fuori / largo
        mare = -np.interp(p, [0.0, 0.04, 0.2, 1.0, 1.35, 2.1, 3.6], [0.1, 0.7, 1.7, 2.6, 14.0, 36.0, 60.0])
        mare += 0.55 * self.n["sasso"](x, z) * liscio(10.0, 80.0, fuori) * (p < 1.1)
        mare = np.where(fuori > largo * 3.6, -60.0, np.minimum(mare, -0.1))
        # dentro Pearl Harbor: fanghi bassi presso le rive e canali dragati
        nel_porto = self.porto(x, z)
        fondo_porto = -np.interp(fuori, [0, 16, 40, 90], [3.0, 8.0, 12.0, 14.5])
        mare = mare * (1.0 - nel_porto) + fondo_porto * nel_porto
        h = np.where(d > 0.0, su, mare)
        # sulla riva la quota va con la distanza, da tutte e due le parti: così la linea dell'acqua disegnata con i punti a
        # 32 m segue la costa vera invece di fare la scala (prima si saltava da +0,6 a -3 m da un punto all'altro)
        riva = liscio(56.0, 24.0, np.abs(d))
        h = h * (1.0 - riva) + d * 0.07 * riva
        for centro, rotta, lungo, largo_, quota, sfuma in SPIANATE:
            s = rettangolo(x, z, centro, verso(rotta), lungo, largo_)
            w = liscio(-sfuma, 0.0, s) * liscio(0.0, 40.0, d)
            h = h * (1.0 - w) + quota * w
        return np.clip(h, QUOTA_MIN, QUOTA_MAX).astype(np.float32)

    def piattaforma(self, x, z):
        """Quanto è larga la barriera (metri dalla riva al ciglio)."""
        sud = liscio(12500.0, 15500.0, z) * liscio(-8200.0, -5000.0, x)
        est = liscio(9000.0, 16000.0, x)
        nord = liscio(-8000.0, -11000.0, z)
        w = 130.0 + 600.0 * sud + 260.0 * est * (1.0 - sud) + 120.0 * nord * (1.0 - est)
        return np.maximum(w * (1.0 + 0.30 * self.n["riva"](x, z) + 0.22 * self.n["largo"](x, z)), 60.0)


# ---------------------------------------------------------------- che cosa c'è per terra
def colore(*c):
    return np.array(c, np.float32)


def sopra(base, c, w):
    w = np.clip(w, 0.0, 1.0)[..., None].astype(np.float32)
    return base * (1.0 - w) + c * w


PAESI = [  # (x, z, raggio, pieno): abitati del 1941, solo macchie di tetti fra gli alberi
    (1750, -2250, 650, 0.8), (-2100, 350, 550, 0.7), (2400, 9900, 520, 0.6), (6900, 9100, 420, 0.5),
    (9700, 9900, 420, 0.5), (-1500, 14700, 380, 0.7), (-5750, -12950, 450, 0.6), (-13000, 6500, 700, 0.35),
]
HONOLULU = [(13800, 16400), (15800, 18300), (18200, 19200), (19800, 20500), (21800, 22300), (23500, 21600)]


def boschetti_basi(x, z, rumore):
    """Dove crescono gli alberi attorno ai campi d'aviazione: in una corona fuori dal terreno spianato (fra 25 e 420 m), a
    boschetti, mai sulle piste né sulle loro testate. 0..1."""
    dentro = np.full(x.shape, -1e9)
    for centro, rotta, lungo, largo, _q, _s in SPIANATE:
        dentro = np.maximum(dentro, rettangolo(x, z, centro, verso(rotta), lungo, largo))
    corona = liscio(-440.0, -250.0, dentro) * liscio(-10.0, -60.0, dentro)
    for p in PISTE:
        testa = rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2 + 700.0, p["larghezza"] / 2 + 60.0)
        corona = corona * liscio(0.0, -40.0, testa)
    return corona * liscio(0.15, 0.75, rumore)


class Suolo:
    """Colore, chiome, coltivazione e strade in un punto qualunque: lo stesso calcolo per la mappa larga e le aree."""

    def __init__(self, t):
        self.t = t
        h = t.h
        liscia = ndimage.gaussian_filter(h, 1.0)
        gz, gx = np.gradient(liscia, PASSO)
        self.pendenza = Griglia(np.hypot(gx, gz))
        self.conca = Griglia(h - ndimage.gaussian_filter(h, 5.0))          # negativo nelle gole
        gz2, gx2 = np.gradient(ndimage.gaussian_filter(h, 3.0), PASSO)
        lun = np.hypot(gx2, gz2) + 1e-5
        self.verso_x, self.verso_z = Griglia(gx2 / lun), Griglia(gz2 / lun)
        self.n = {k: Campo(s, m, n=1024, beta=b, minimo=2.0, massimo=1024 / (m / f)) for k, s, m, b, f in
                  (("vasto", 311, 23000, 2.2, 400), ("medio", 312, 9700, 1.9, 90), ("fine", 313, 6100, 1.6, 30),
                   ("minuto", 314, 3700, 1.3, 14), ("storto_x", 315, 5300, 2.4, 120), ("storto_z", 316, 5900, 2.4, 120),
                   ("coste", 317, 8300, 1.4, 45), ("gruppi", 318, 13000, 2.4, 1300), ("cespi", 319, 2900, 0.9, 40))}
        # i riquadri coltivati: file di campi dai lati dritti, di larghezze diverse, con tre orientamenti a zone
        caso = np.random.default_rng(1207)
        self.sorte = caso.random((4096, 4)).astype(np.float32)
        self.sposta = (caso.random(4096) - 0.5).astype(np.float32)

    def riquadri(self, x, z):
        """Per ogni punto: quale campo, quanto dista dal suo bordo (m) e il verso delle file (radianti)."""
        zona = self.n["gruppi"](x + 3000.0, z - 2000.0)
        angolo = np.radians(np.where(zona > 0.45, -12.0, np.where(zona < -0.55, 62.0, 24.0))).astype(np.float32)
        u = x * np.cos(angolo) + z * np.sin(angolo) + 14.0 * self.n["storto_x"](x, z)
        v = -x * np.sin(angolo) + z * np.cos(angolo) + 14.0 * self.n["storto_z"](x, z)
        alta, larga = 330.0, 520.0
        riga = np.floor(v / alta).astype(np.int64)
        lungo = u / larga + 7.0 * self.sposta[np.mod(riga * 131, 4096)]
        col = np.floor(lungo).astype(np.int64)
        # ogni confine fra due campi della stessa fila è spostato a modo suo (mai più di un terzo di campo)
        di = lambda c: c + 0.66 * self.sposta[np.mod(c * 7919 + riga * 104729, 4096)]
        col = np.where(lungo < di(col), col - 1, col)
        col = np.where(lungo >= di(col + 1), col + 1, col)
        bordo = np.minimum((lungo - di(col)) * larga, (di(col + 1) - lungo) * larga)
        bordo = np.minimum(bordo, (0.5 - np.abs(v / alta - riga - 0.5)) * alta)
        return np.mod(col * 3571 + riga * 7127, 4096), bordo.astype(np.float32), angolo

    def __call__(self, x, z):
        t, n = self.t, self.n
        d = t.costa(x, z)
        h = t.q(x, z)
        # i confini fra un paesaggio e l'altro non sono tirati col righello
        sx, sz = x + 55.0 * n["storto_x"](x, z), z + 55.0 * n["storto_z"](x, z)
        pend = self.pendenza(sx, sz)
        conca = self.conca(sx, sz)
        vasto, medio, fine, minuto = (n[k](x, z) for k in ("vasto", "medio", "fine", "minuto"))

        # ---- clima: bagnato a est e in alto, secco sottovento (costa ovest, pianura di Ewa) ----
        bagnato = np.clip(liscio(3000.0, 17000.0, x) * liscio(40.0, 330.0, h) + liscio(450.0, 800.0, h) * 0.7, 0, 1)
        ovest = liscio(-5600.0, -10500.0, x + 700.0 * vasto) * (1.0 - liscio(450.0, 800.0, h))
        ewa = liscio(14500.0, 18000.0, z + 900.0 * vasto) * liscio(3000.0, 0.0, x) * liscio(140.0, 60.0, h)
        secco = np.clip(np.maximum(ovest, ewa * 0.45), 0, 1)

        # ---- il fondo: erba secca e terra ----
        c = sopra(np.broadcast_to(colore(102, 118, 58), x.shape + (3,)).copy(), colore(132, 130, 76), liscio(-0.6, 0.9, medio))
        c = sopra(c, colore(166, 143, 100), secco * liscio(-0.8, 0.8, fine))
        c = sopra(c, colore(146, 92, 62), liscio(0.9, 1.9, fine + 0.5 * minuto) * 0.55)
        chiome = np.zeros(x.shape, np.float32)

        # ---- montagne e gole: foresta scura, più satura dove piove; cime più chiare, fondo delle gole quasi nero ----
        monte = np.maximum(liscio(0.13, 0.30, pend + 0.035 * fine), liscio(330.0, 470.0, h + 70.0 * medio))
        gola = liscio(-2.5, -9.0, conca + 2.0 * minuto) * liscio(12.0, 40.0, h)
        bosco = np.clip(np.maximum(monte, gola), 0, 1)
        verde = sopra(np.broadcast_to(colore(54, 68, 32), x.shape + (3,)).copy(), colore(32, 56, 22), bagnato * liscio(-1.0, 0.5, fine))
        verde = sopra(verde, colore(76, 86, 40), liscio(0.4, 1.7, medio + 0.6 * minuto) * (1.0 - bagnato * 0.6))   # kukui, felci
        verde = sopra(verde, colore(100, 102, 50), liscio(1.5, 8.0, conca) * 0.75)          # crinali al vento
        verde = sopra(verde, colore(17, 31, 15), liscio(-1.5, -10.0, conca) * 0.85)           # ombra nei valloni
        arido = sopra(np.broadcast_to(colore(140, 118, 76), x.shape + (3,)).copy(), colore(108, 100, 58), liscio(-0.7, 0.6, fine))
        arido = sopra(arido, colore(70, 76, 42), liscio(-3.0, -9.0, conca) + liscio(380.0, 700.0, h) * 0.8)
        manto = sopra(verde, arido, secco) * (1.0 - 0.16 * liscio(250.0, 500.0, h))[..., None]
        c = sopra(c, manto, bosco)
        chiome = np.maximum(chiome, bosco * (1.0 - 0.45 * secco))

        # ---- roccia: le pareti a pieghe verticali (righe lungo la massima pendenza) ----
        parete = liscio(0.62, 1.05, pend + 0.14 * minuto + 0.08 * fine)
        tx, tz = -self.verso_z(sx, sz), self.verso_x(sx, sz)                                 # la direzione di livello
        piega = n["coste"]((x * tx + z * tz) * 4.5, (h * 0.6 + 40.0 * fine))
        roccia = sopra(np.broadcast_to(colore(116, 100, 76), x.shape + (3,)).copy(), colore(70, 60, 46), liscio(-0.2, 1.0, piega))
        roccia = sopra(roccia, colore(54, 72, 34), bagnato * liscio(-0.9, 0.4, -piega + 0.5 * medio))   # muschio nelle pieghe
        roccia = sopra(roccia, colore(150, 122, 90), secco * liscio(0.2, 1.3, medio - piega))
        c = sopra(c, roccia, parete * (0.9 - 0.3 * bagnato))
        chiome *= 1.0 - 0.7 * parete

        # ---- boscaglia secca di kiawe: la costa ovest, Barbers Point, la riva di Ewa ----
        boscaglia = np.clip(ovest * liscio(330.0, 120.0, h) + ewa * np.maximum(liscio(700.0, 150.0, d), liscio(-3800.0, -5600.0, x))
                            + liscio(0.7, 1.6, fine + medio * 0.6) * secco * 0.7, 0, 1) * (1.0 - bosco) * liscio(25.0, 70.0, d)
        fitta = liscio(-0.3, 0.8, n["cespi"](x, z) + 0.35 * fine)
        sterpi = sopra(np.broadcast_to(colore(172, 150, 108), x.shape + (3,)).copy(), colore(76, 82, 46), fitta)
        c = sopra(c, sterpi, boscaglia * 0.95)
        chiome = np.maximum(chiome, boscaglia * fitta * 0.75)

        # ---- i campi: canna da zucchero a grandi riquadri, ananas in file sull'altopiano ----
        arato = ((1.0 - liscio(0.12, 0.22, pend + 0.02 * fine)) * liscio(390.0, 320.0, h) * (1.0 - liscio(0.1, 0.5, gola))
                 * liscio(140.0, 260.0, d) * liscio(-9800.0, -8200.0, x) * liscio(12800.0, 10500.0, x) * (1.0 - boscaglia))
        # l'orlo dei coltivi: segue il terreno, con lembi incolti che entrano fra i campi
        arato = liscio(0.35, 0.6, arato + 0.12 * medio)
        cella, bordo, angolo = self.riquadri(x, z)
        s = self.sorte[cella]
        quale = s[..., 0]
        da_wheeler = np.hypot(x, z)
        ananas = liscio(9500.0, 7500.0, da_wheeler + 900.0 * vasto) * liscio(165.0, 200.0, h) * (s[..., 1] < 0.8)
        canna = (1.0 - ananas)
        # i campi vicini si somigliano (piantati e tagliati a gruppi), con qualche eccezione
        gruppo = n["gruppi"](x, z)
        quale = np.clip(0.60 + 0.20 * gruppo + (quale - 0.5) * 0.95, 0.0, 0.999)
        # (dicembre: quasi tutta canna in piedi, verde chiara a vari stadi; pochi campi tagliati o appena arati)
        toni_canna = np.stack([colore(144, 110, 74), colore(160, 150, 88), colore(140, 158, 72), colore(122, 150, 62),
                               colore(146, 166, 76), colore(104, 136, 54), colore(128, 156, 66)])
        scelta_canna = (quale * 7).astype(int)
        toni_ananas = np.stack([colore(150, 96, 68), colore(132, 104, 78), colore(112, 108, 84), colore(100, 107, 80),
                                colore(118, 112, 86)])
        scelta_ananas = (quale * 5).astype(int)
        campo = np.where(ananas[..., None] > 0.5, toni_ananas[scelta_ananas], toni_canna[scelta_canna])
        campo = campo * (0.90 + 0.20 * s[..., 2])[..., None] * (1.0 + 0.055 * minuto + 0.035 * fine)[..., None]
        # il bordo di un campo non è un filo netto: la capezzagna sfuma, e da lontano non si vede una scacchiera
        campo = sopra(campo, colore(118, 122, 66), liscio(14.0, 2.0, bordo) * 0.45)
        c = sopra(c, campo, arato)
        chiome *= 1.0 - arato
        in_piedi = np.where(ananas > 0.5, scelta_ananas > 0, scelta_canna > 1)
        coltura = np.where(ananas > 0.5, 0.5, 1.0) * in_piedi * (arato > 0.5) * (bordo > 6.0)
        # le file seguono uno dei due lati del campo
        orient = np.mod(angolo + np.where(s[..., 3] < 0.6, 0.0, np.pi / 2), np.pi).astype(np.float32)

        # ---- macchie d'alberi nella pianura incolta: l'isola non è mai liscia ----
        cespi = n["cespi"](x + 900.0, z - 400.0)
        macchie = liscio(0.7, 1.5, cespi + 0.6 * medio) * (1.0 - arato) * (1.0 - bosco) * liscio(60.0, 250.0, d)
        c = sopra(c, sopra(np.broadcast_to(colore(58, 70, 34), x.shape + (3,)).copy(), colore(84, 90, 46), liscio(-0.5, 0.9, minuto)), macchie * 0.85)
        chiome = np.maximum(chiome, macchie * 0.8 * (1.0 - boscaglia))

        # ---- strade di terra rossa: fra i campi e le vie dell'isola ----
        strada = np.where(arato > 0.5, 3.6 - bordo, -50.0).astype(np.float32)
        for mezza, punti in C.STRADE.values():
            sel = np.full(x.shape, 1e9)
            for a, b in zip(punti[:-1], punti[1:]):
                sel = np.minimum(sel, segmento(x + 9.0 * minuto, z + 9.0 * fine, a, b))
            strada = np.maximum(strada, (mezza - sel).astype(np.float32))
        strada = np.where((d > 25.0) & (h < 520.0), strada, -50.0).astype(np.float32)

        # ---- abitati: macchie di tetti fra gli alberi (Honolulu da lontano è una distesa chiara) ----
        citta = np.full(x.shape, 1e9)
        for a, b in zip(HONOLULU[:-1], HONOLULU[1:]):
            citta = np.minimum(citta, segmento(x, z, a, b))
        paese = liscio(2300.0, 900.0, citta + 500.0 * fine) * liscio(170.0, 60.0, h) * 0.95
        for px, pz, r, pieno in PAESI:
            paese = np.maximum(paese, liscio(r, r * 0.45, np.hypot(x - px, z - pz) + 130.0 * fine) * pieno)
        paese *= liscio(30.0, 90.0, d)
        tetto = n["coste"](x * 2.3, z * 2.3)
        case = sopra(np.broadcast_to(colore(96, 100, 62), x.shape + (3,)).copy(), colore(188, 180, 164), liscio(0.3, 0.9, tetto))
        case = sopra(case, colore(152, 86, 62), liscio(0.6, 1.1, -tetto))
        case = sopra(case, colore(52, 68, 32), liscio(0.2, 1.0, minuto) * 0.8)
        c = sopra(c, case, paese)
        chiome = chiome * (1.0 - paese) + 0.35 * paese
        coltura = coltura * (paese < 0.2)

        # ---- campi d'aviazione: erba rasata, terra battuta attorno ----
        prati = np.zeros(x.shape, np.float32)
        for centro, rotta, lungo, largo, _q, _s in SPIANATE:
            s_ = rettangolo(x, z, centro, verso(rotta), lungo, largo)
            prati = np.maximum(prati, liscio(-60.0, 20.0, s_ + 45.0 * fine))
        prati *= liscio(8.0, 40.0, d)
        erba = sopra(np.broadcast_to(colore(108, 124, 60), x.shape + (3,)).copy(), colore(116, 128, 62), liscio(-0.5, 0.9, fine))
        erba = sopra(erba, colore(140, 118, 76), liscio(1.3, 2.2, minuto + 0.4 * fine) * 0.3)
        c = sopra(c, erba, prati)
        chiome *= 1.0 - prati
        coltura = coltura * (prati < 0.1)
        strada = np.where(prati > 0.3, -50.0, strada).astype(np.float32)

        # ---- attorno alle basi: boschetti di kiawe, mango ed eucalipti fra baracche e campi ----
        giro = np.maximum(boschetti_basi(x, z, n["cespi"](x * 1.3 - 500.0, z * 1.3 + 800.0) + 0.3 * minuto), 0.0) * liscio(40.0, 90.0, d)
        c = sopra(c, sopra(np.broadcast_to(colore(50, 66, 30), x.shape + (3,)).copy(), colore(76, 88, 42), liscio(-0.5, 0.9, minuto)), giro * 0.9)
        chiome = np.maximum(chiome, giro * 0.8)
        coltura = coltura * (giro < 0.2)

        # ---- rive: sabbia di corallo sul mare aperto, fango e mangrovie dentro il porto ----
        nel_porto = liscio(0.0, 0.2, t.porto(x + 0.0, z + 0.0)) if False else liscio(2500.0, 1500.0, np.maximum(np.abs(x - 7200.0) - 2600.0, 0) + np.maximum(np.abs(z - 13000.0) - 2600.0, 0))
        spiaggia = liscio(48.0, 20.0, d + 14.0 * minuto) * liscio(9.0, 4.0, h) * (d > -20.0)
        sabbia = sopra(np.broadcast_to(colore(214, 196, 158), x.shape + (3,)).copy(), colore(176, 160, 128), liscio(-0.3, 1.2, minuto))
        fango = sopra(np.broadcast_to(colore(78, 76, 52), x.shape + (3,)).copy(), colore(52, 66, 34), liscio(-0.3, 0.8, fine))
        c = sopra(c, sopra(sabbia, fango, nel_porto), spiaggia * (1.0 - 0.9 * prati))
        chiome *= 1.0 - spiaggia * (1.0 - nel_porto)
        coltura = coltura * (spiaggia < 0.2)
        # sott'acqua il colore della riva (il terreno non si vede oltre i 75 cm)
        c = sopra(c, colore(132, 130, 100), liscio(0.0, -24.0, d))
        terra_rossa = colore(160, 96, 64) * (0.92 + 0.12 * minuto)[..., None]
        c = sopra(c, terra_rossa, liscio(-4.0, 4.0, strada) * 0.92)
        c = c * (1.0 + 0.045 * minuto + 0.03 * fine)[..., None]
        return (np.clip(c, 0, 255).astype(np.float32), np.clip(chiome, 0, 1).astype(np.float32),
                coltura.astype(np.float32), orient, strada, boscaglia.astype(np.float32), paese.astype(np.float32))


def a_fasce(suolo, x0, z0, passo, n, fascia=128):
    """Calcola a strisce di righe (memoria) e rimette insieme."""
    pezzi = []
    for j in range(0, n, fascia):
        x, z = centri(x0, z0, passo, n, slice(j, min(j + fascia, n)))
        pezzi.append(suolo(x, z))
    return tuple(np.concatenate(p) for p in zip(*pezzi))


def media(a, k):
    s = a.shape
    return a.reshape((s[0] // k, k, s[1] // k, k) + s[2:]).mean(axis=(1, 3))


# ---------------------------------------------------------------- uscite
def salva(nome, a, perdita=False):
    im = Image.fromarray(a)
    via = DATI / (nome + ".webp")
    if perdita:
        im.save(via, quality=90, method=5)
    else:
        im.save(via, lossless=True, quality=90, method=4, exact=True)
    f = DATI / (nome + ".webp.import")
    if not f.exists():
        alta = "false" if perdita else "true"
        f.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n'
                     f'compress/high_quality={alta}\nmipmaps/generate=true\ndetect_3d/compress_to=0\n'
                     'process/fix_alpha_border=false\n')


def scrivi(via, dati):
    with open(via, "wb") as grezzo, gzip.GzipFile(filename="", fileobj=grezzo, mode="wb", compresslevel=9, mtime=0) as f:
        f.write(np.ascontiguousarray(dati).tobytes())


def byte(a):
    return np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)


def maschera(chiome, coltura, orient, strada):
    """R strade (0,5 = bordo, ±16 m), G chiome, B coltura (0,5 ananas, 1 canna), A verso delle file / 180°."""
    return np.stack([byte(0.5 + strada / 32.0), byte(chiome), byte(coltura), byte(orient / np.pi)], -1)


def orizzonte(h):
    """L'angolo sopra cui deve stare il sole del mattino per vedere ogni punto (per le ombre delle creste)."""
    a = np.radians(SOLE_AZIMUT)
    dx, dz = np.sin(a), -np.cos(a)
    alto = np.zeros(h.shape, np.float32)
    distanza = 48.0
    while distanza < 7000.0:
        oltre = ndimage.shift(h, (-dz * distanza / PASSO, -dx * distanza / PASSO), order=1, mode="nearest")
        alto = np.maximum(alto, (oltre - h) / distanza)
        distanza = distanza * 1.13 + 8.0
    return np.arctan(np.maximum(alto, 0.0))


def normali(t):
    passo = LATO / NORMALI_N
    x, z = centri(X0, Z0, passo, NORMALI_N)
    hx = (t.q(x + 24.0, z) - t.q(x - 24.0, z)) / 48.0
    hz = (t.q(x, z + 24.0) - t.q(x, z - 24.0)) / 48.0
    lun = np.sqrt(hx * hx + hz * hz + 1.0)
    ombra = Griglia(orizzonte(t.h))(x, z) / ORIZZONTE_MASSIMO
    return np.stack([byte(0.5 - hx / lun * 0.5), byte(0.5 - hz / lun * 0.5), byte(ombra)], -1)


def albero(h):
    """Per ogni riquadro dell'albero: quota minima, massima ed errore (quanto il riquadro disegnato con CELLE celle si
    allontana dalle quote vere). In decimetri, livello per livello, righe da nord."""
    uscita = []
    g = Griglia(h)
    for liv in range(LIVELLI):
        quanti = 1 << liv
        campioni = N // quanti
        cella = LATO / quanti / CELLE
        v = X0 + np.arange(quanti * CELLE + 1) * cella
        x, z = np.meshgrid(v, v)
        vertici = g(x, z)
        u = (np.arange(N) + 0.5) * PASSO / cella
        ricostruita = ndimage.map_coordinates(vertici, np.meshgrid(u, u, indexing="ij"), order=1)
        a_nodi = lambda m: m.reshape(quanti, campioni, quanti, campioni)
        minimi = a_nodi(h).min(axis=(1, 3))
        massimi = a_nodi(h).max(axis=(1, 3))
        errori = a_nodi(np.abs(h - ricostruita)).max(axis=(1, 3))
        uscita.append(np.stack([np.floor(minimi * 10), np.ceil(massimi * 10), np.ceil(errori * 10)], -1).astype("<i2").ravel())
    return np.concatenate(uscita)


def fondale(t):
    """Per il mare: quota, distanza dalla riva e corallo (vedi rumore.fondale_byte). Che nei porti non ci sia risacca lo
    decide il gioco dal mare che ogni riva ha davanti (oceano/barriera.gd), non questa mappa."""
    passo = LATO / FONDALE_N
    x, z = centri(X0, Z0, passo, FONDALE_N)
    h = t.q(x, z)
    d = t.costa(x, z)
    largo = t.piattaforma(x, z)
    p = np.maximum(-d, 0.0) / largo
    macchie = liscio(-0.4, 1.2, t.n["sasso"](x * 0.5, z * 0.5))
    corallo = np.interp(p, [0.0, 0.08, 0.35, 1.0, 1.5, 2.2], [0.05, 0.12, 0.55, 0.8, 0.45, 0.0]) * (0.55 + 0.45 * macchie)
    corallo *= (1.0 - t.porto(x, z)) * (d < 0)
    return fondale_byte(h, -d, corallo, passo, porto=t.porto(x, z) > 0.3)


def piante(t, nome, x0, z0, passo, n, chiome, coltura, strada, boscaglia, paese):
    """Che cosa cresce in ogni punto di un'area: 0 niente, 1 canna, 2 foresta, 3 boscaglia, 4 palme, 5 alberi di paese."""
    x, z = centri(x0, z0, passo, n)
    d = t.costa(x, z)
    pend = Griglia(np.hypot(*np.gradient(ndimage.gaussian_filter(t.h, 1.0), PASSO)))(x, z)
    caso = Campo(330 + len(nome), 700, n=512, beta=1.2, minimo=4.0, massimo=60)(x, z)
    q = np.zeros(x.shape, np.uint8)
    q[(paese > 0.3)] = 5
    q[(boscaglia > 0.5) & (chiome > 0.35)] = 3
    q[(chiome > 0.72) & (boscaglia < 0.4) & (pend < 0.9)] = 2
    q[(coltura > 0.9) & (strada < -7.0)] = 1
    q[(d > 14.0) & (d < 90.0) & (caso > 0.7)] = 4
    q[(d < 14.0) | (strada > -4.0)] = 0
    # attorno al prato di Wheeler e alle linee di volo niente alberi: solo filari ai margini, sul lato di Schofield
    for centro, rotta, lungo, largo, _q, _s in SPIANATE:
        s = rettangolo(x, z, centro, verso(rotta), lungo, largo)
        q[s > -12.0] = 0
        filare = (s <= -12.0) & (s > -40.0) & (caso > -0.3) & (d > 40.0)
        q[filare] = 5
    # i boschetti attorno alle basi (gli stessi dipinti a terra)
    q[(boschetti_basi(x, z, Campo(347, 2900, n=512, beta=0.9, minimo=2.0, massimo=40)(x, z)) > 0.35) & (d > 40.0) & (strada < -5.0)] = 5
    # gli alberi dietro la linea degli hangar di Wheeler, verso le caserme
    s = rettangolo(x, z, _WN * 500.0, verso(60.0), 850.0, 85.0)
    q[(s > 0.0) & (caso > -0.6)] = 5
    # piste e piazzali per ultimi: niente ci cresce sopra, nemmeno i filari
    for p in PISTE:
        s = rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2, p["larghezza"] / 2)
        q[s > -35.0] = 0
    return q


def cuoci_area(s, t, nome, largo):
    """Colori, maschere e piante di un'area fitta; la sua media entra nei colori larghi. Ritorna la riga per isole.json."""
    x0, z0, n, passo = AREE[nome]
    c, chiome, coltura, orient, strada, boscaglia, paese = a_fasce(s, x0, z0, passo, n)
    salva("albedo_" + nome, np.round(c).astype(np.uint8), perdita=True)
    salva("maschera_" + nome, maschera(chiome, coltura, orient, strada))
    lato = int(round(n * passo / PASSO))
    i, j = int((x0 - X0) / PASSO), int((z0 - Z0) / PASSO)
    largo[j:j + lato, i:i + lato] = np.asarray(Image.fromarray(np.round(c).astype(np.uint8)).resize((lato, lato), Image.BOX))
    scrivi(DATI / ("piante_" + nome + ".bin"), piante(t, nome, x0, z0, passo, n, chiome, coltura, strada, boscaglia, paese))
    return {"x0": x0, "z0": z0, "lati": [n, n], "passo": passo}


def terra_cotta():
    """La terra con le quote del file già cotto."""
    t = Terra()
    grezzi = (MAPPE / "oahu.bin").read_bytes()
    grezzi = gzip.decompress(grezzi) if grezzi[:2] == b"\x1f\x8b" else grezzi
    vere = QUOTA_MIN + np.frombuffer(grezzi, "<u2").reshape(N, N).astype(np.float32) / 65535.0 * (QUOTA_MAX - QUOTA_MIN)
    print("quote rifatte e quote del file: scarto massimo %.2f m" % np.abs(t.h - vere).max())
    t.h = vere.astype(np.float32)
    t.q = Griglia(t.h)
    return t


def piante_larghe(t, chiome, coltura, strada, boscaglia, paese):
    """Gli alberi fuori dalle aree fitte: un codice per punto della mappa, l'infittimento lo fa vegetazione_alta.gd."""
    scrivi(DATI / "piante_largo.bin", piante(t, "largo", X0, Z0, PASSO, N, *(media(v, 2) for v in (chiome, coltura, strada, boscaglia, paese))))


def solo_largo():
    t = terra_cotta()
    _c, chiome, coltura, _o, strada, boscaglia, paese = a_fasce(Suolo(t), X0, Z0, PASSO / 2, N * 2)
    piante_larghe(t, chiome, coltura, strada, boscaglia, paese)
    info = json.loads((DATI / "isole.json").read_text())
    info["piante_largo"] = N
    (DATI / "isole.json").write_text(json.dumps(info, indent=1) + "\n")


def solo_area(nome):
    """Aggiunge o rifà un'area su una mappa già cotta: le quote sono quelle del file."""
    t = terra_cotta()
    largo = np.array(Image.open(DATI / "albedo_largo.webp").convert("RGB"), np.float32)
    info = json.loads((DATI / "isole.json").read_text())
    info["aree"][nome] = cuoci_area(Suolo(t), t, nome, largo)
    salva("albedo_largo", np.round(largo).astype(np.uint8), perdita=True)
    (DATI / "isole.json").write_text(json.dumps(info, indent=1) + "\n")
    filari.fai("oahu")


def main():
    DATI.mkdir(parents=True, exist_ok=True)
    t = Terra()
    s = Suolo(t)

    # ---- la mappa del contratto, a passi di 10 cm (comprime meglio in git) ----
    h = np.round(t.h * 10.0) / 10.0
    interi = np.round((h - QUOTA_MIN) / (QUOTA_MAX - QUOTA_MIN) * 65535.0).astype("<u2")
    (MAPPE / "oahu.bin").write_bytes(interi.tobytes())
    t.h = (QUOTA_MIN + interi.astype(np.float32) / 65535.0 * (QUOTA_MAX - QUOTA_MIN)).astype(np.float32)
    t.q = Griglia(t.h)

    # ---- colori e maschere: la mappa larga calcolata a 16 m e mediata, poi le aree fitte (e la loro media dentro la larga)
    c, chiome, coltura, orient, strada, boscaglia, paese = a_fasce(s, X0, Z0, PASSO / 2, N * 2)
    largo = media(c, 2)
    del c
    m_largo = maschera(media(chiome, 4), media(coltura, 4), orient[2::4, 2::4], np.full((MASCHERA_N, MASCHERA_N), -50.0))
    piante_larghe(t, chiome, coltura, strada, boscaglia, paese)
    del chiome, coltura, orient, strada, boscaglia, paese
    aree = {}
    for nome in AREE:
        aree[nome] = cuoci_area(s, t, nome, largo)
    salva("albedo_largo", np.round(largo).astype(np.uint8), perdita=True)
    salva("maschera_largo", m_largo)
    salva("normali_largo", normali(t))
    scrivi(DATI / "fondale.bin", fondale(t))
    scrivi(DATI / "albero.bin", albero(t.h))
    info = {"nota": "Scritto da isole/cuoci/cuoci_oahu.py: non modificare a mano.", "aree": aree,
            "fondale": {"lati": [FONDALE_N, FONDALE_N]}, "albero": {"livelli": LIVELLI, "celle": CELLE},
            "orizzonte": {"azimut": SOLE_AZIMUT, "massimo": ORIZZONTE_MASSIMO},
            "piante_largo": N, "foresta": [2.6, 2.4, 1.75]}      # il tono degli alberi veri, preso dalla foresta dipinta a terra
    (DATI / "isole.json").write_text(json.dumps(info, indent=1) + "\n")

    # ---- il json della mappa ----
    q = lambda x, z: round(float(max(t.q(np.array([x], float), np.array([z], float))[0], 0.0)), 1)
    punti = {nome: [x, q(x, z), z] for nome, x, z in (
        ("wheeler", 0, 0), ("wahiawa", 1630, -2150), ("haleiwa", -6300, -13230), ("ewa", -1070, 17015),
        ("barbers", -6870, 20600), ("forte", 5670, 18350), ("hickam", 9500, 16740), ("ford", 8150, 13300),
        ("pearlcity", 6900, 9400), ("honolulu", 18600, 19200), ("diamond_head", 23640, 24740),
        ("kaala", -10650, -2580), ("kolekole", -7334, 1572))}
    mappa = {"id": "oahu", "tipo": "alta", "rettangolo": [X0, Z0, LATO, LATO], "passo": PASSO, "lati": [N, N],
             "quota_min": QUOTA_MIN, "quota_max": QUOTA_MAX, "file": "oahu.bin",
             "origine": {"lat": LAT0, "lon": LON0},
             "nota": "Oahu, 7 dicembre 1941. x est, z sud, metri. Quota = quota_min + u16/65535 * (quota_max - quota_min). "
                     "Quote dal mosaico Terrain Tiles (USGS NED e SRTM, pubblico dominio), costa e porto ritoccati a mano; "
                     "piste, campi e strade del 1941 ricostruiti [DA VERIFICARE].",
             "piste": PISTE, "punti": punti, "strade": {k: v[1] for k, v in C.STRADE.items()}}
    (MAPPE / "oahu.json").write_text(json.dumps(mappa, indent=1) + "\n")
    filari.fai("oahu")
    for nome, v in punti.items():
        print(f"{nome:13s} {v}")
    for p in PISTE:
        x, z = np.array([p["centro"][0]]), np.array([p["centro"][1]])
        print(f"pista {p['nome']:16s} centro {p['centro']} quota {t.q(x, z)[0]:.1f} costa {t.costa(x, z)[0]:.0f}")


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "area":
        solo_area(sys.argv[2])
    elif sys.argv[1:] == ["largo"]:
        solo_largo()
    else:
        main()
