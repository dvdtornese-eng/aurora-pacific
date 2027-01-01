"""Parti comuni per cuocere un'isola alta e grande, ricavate da cuoci_oahu.py (Oahu resta com'era): quote vere dalle tessere
pubbliche, costa, bordi della mappa, fondale, campi d'aviazione, copertura del suolo, piante, albero dei riquadri.
Ogni mappa è una classe che deriva da `Alta` e dice dove sta, che cosa c'era nel giorno delle sue missioni e di che colore è
la sua terra (cuoci_guadalcanal.py e le altre). Seme fisso: stessi byte a ogni giro. Coordinate: x est, z sud, metri, mare a 0.
Le tessere si scaricano una volta sola, fuori da git, nella cartella QUOTE_DEM (di partenza /tmp/dem)."""
import concurrent.futures as cf
import gzip
import heapq
import io
import json
import math
import multiprocessing as mp
import os
import pathlib
import urllib.request

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

from rumore import Campo, fondale_byte, liscio

QUI = pathlib.Path(__file__).resolve().parent
GIOCO = QUI.parent.parent
MAPPE = GIOCO / "dati" / "mappe"
INDIRIZZO = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"
TESSERE = pathlib.Path(os.environ.get("QUOTE_DEM", "/tmp/dem"))
CELLE = 16                                       # celle per lato di una piastrella, per l'errore dell'albero
ORIZZONTE_MASSIMO = 0.6                          # radianti: l'angolo più alto scritto nella mappa delle normali
# che cosa cresce in un punto (gli stessi numeri di vegetazione_alta.gd)
NIENTE, CANNA, FORESTA, BOSCAGLIA, PALME, PAESE, PALMETO, KUNAI = range(8)
ROCCE = 9                                        # pendii nudi e qualche tratto di riva: il gioco non ci mette niente (sassi posati sul ripido restavano a mezz'aria)


# ---------------------------------------------------------------- geometria
def colore(*c):
    return np.array(c, np.float32)


def sopra(base, c, w):
    w = np.clip(w, 0.0, 1.0)[..., None].astype(np.float32)
    return base * (1.0 - w) + c * w


def piano(c, forma):
    return np.broadcast_to(colore(*c), forma + (3,)).copy()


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


def spezzata(x, z, punti, raggio):
    """Distanza da una spezzata; oltre `raggio` vale 1e9 (si guardano solo i punti attorno a ogni tratto)."""
    d = np.full(x.shape, 1e9, np.float32)
    for a, b in zip(punti[:-1], punti[1:]):
        sel = ((x > min(a[0], b[0]) - raggio) & (x < max(a[0], b[0]) + raggio)
               & (z > min(a[1], b[1]) - raggio) & (z < max(a[1], b[1]) + raggio))
        if not sel.any():
            continue
        dx, dz = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x[sel] - a[0]) * dx + (z[sel] - a[1]) * dz) / max(dx * dx + dz * dz, 1e-9), 0.0, 1.0)
        d[sel] = np.minimum(d[sel], np.hypot(x[sel] - a[0] - dx * t, z[sel] - a[1] - dz * t))
    return d


def pista(nome, tipo, centro, rotta, lunga, larga, quota, pendenza=0.0, usura=0.0):
    """`quota` al centro; `pendenza` = metri che si salgono per ogni metro lungo la rotta (solo per i campi in salita, come Wau);
    `usura` (0..0,95) = quanto le ruote hanno consumato il centro di una pista d'erba: da lontano è ciò che la fa trovare."""
    d = verso(rotta)
    altro = {k: float(v) for k, v in (("pendenza", pendenza), ("usura", usura)) if v}
    return {"nome": nome, "tipo": tipo, "centro": [round(float(centro[0]), 1), round(float(centro[1]), 1)],
            "direzione": [round(float(d[0]), 5), round(float(d[1]), 5)], "lunghezza": float(lunga), "larghezza": float(larga),
            "quota": float(quota), **altro}


class Griglia:
    """Una mappa n x n a passo fisso, letta per bilineare in qualunque punto (come la scheda grafica)."""

    def __init__(self, a, x0, z0, passo):
        self.a, self.x0, self.z0, self.passo = a.astype(np.float32), x0, z0, passo

    def __call__(self, x, z):
        return ndimage.map_coordinates(self.a, [(z - self.z0) / self.passo - 0.5, (x - self.x0) / self.passo - 0.5],
                                       order=1, mode="nearest")


class Zona:
    """Un poligono dal bordo morbido: distanza con segno (positiva dentro), calcolata sul suo riquadro e poi letta."""

    def __init__(self, punti, passo=20.0, orlo=600.0):
        p = np.array(punti, float)
        self.x0, self.z0 = p.min(0) - orlo
        nx, nz = (np.ceil((p.max(0) + orlo - (self.x0, self.z0)) / passo)).astype(int)
        im = Image.new("1", (int(nx), int(nz)), 0)
        ImageDraw.Draw(im).polygon([((u - self.x0) / passo, (v - self.z0) / passo) for u, v in punti], fill=1)
        a = np.array(im)
        self.passo, self.orlo = passo, orlo
        self.d = ((ndimage.distance_transform_edt(a) - ndimage.distance_transform_edt(~a)) * passo).astype(np.float32)

    def __call__(self, x, z):
        return ndimage.map_coordinates(self.d, [(z - self.z0) / self.passo - 0.5, (x - self.x0) / self.passo - 0.5],
                                       order=1, mode="constant", cval=-self.orlo)


def fascia(centro, rotta, lungo, largo):
    """Il rettangolo attorno a una pista (metà lunghezza e metà larghezza): la terra riempita fino al mare."""
    d = verso(rotta)
    n = np.array([-d[1], d[0]])
    return [tuple(float(v) for v in np.array(centro) + d * a * lungo + n * b * largo) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def ovale(cx, cz, rx, rz, giro=0.0, n=28):
    """I punti di un ovale girato di `giro` gradi (senso orario): comodo per una macchia, un paese, una radura."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    g = np.radians(giro)
    u, v = rx * np.cos(a), rz * np.sin(a)
    return [(cx + p * np.cos(g) - q * np.sin(g), cz + p * np.sin(g) + q * np.cos(g)) for p, q in zip(u, v)]


def striscia(centro, rotta, lungo, largo):
    """Il terreno sotto una pista che corre sulla riva (da mettere in TERRE): un rettangolo con le testate smussate."""
    r = verso(rotta)
    t = np.array([-r[1], r[0]])
    c = np.array(centro)
    return [tuple(c + r * u * lungo / 2 + t * v * largo / 2) for u, v in ((-1, -0.45), (-0.93, -1), (0.93, -1), (1, -0.45), (1, 0.45), (0.93, 1), (-0.93, 1), (-1, 0.45))]


# ---------------------------------------------------------------- le quote pubbliche
def _scarica(z, x, y):
    via = TESSERE / f"{z}_{x}_{y}.png"
    if not via.exists():
        for giro in range(4):
            try:
                with urllib.request.urlopen(INDIRIZZO.format(z=z, x=x, y=y), timeout=40) as r:
                    dati = r.read()
                Image.open(io.BytesIO(dati)).verify()
                break
            except OSError:
                if giro == 3:
                    raise
        prima = via.with_suffix(f".{os.getpid()}")
        prima.write_bytes(dati)
        prima.rename(via)
    return via


class Quote:
    """Il mosaico «terrarium» di Terrain Tiles in metri dallo zero della mappa, letto per bilineare."""

    def __init__(self, m, zoom):
        TESSERE.mkdir(parents=True, exist_ok=True)
        self.m, self.zoom = m, zoom
        ax, ay = self._tessera(m.X0, m.Z0)
        bx, by = self._tessera(m.X0 + m.LATO, m.Z0 + m.LATO)
        self.tx, self.ty = int(ax), int(ay)
        nx, ny = int(bx) - self.tx + 1, int(by) - self.ty + 1
        voglio = [(zoom, self.tx + i, self.ty + j) for j in range(ny) for i in range(nx)]
        with cf.ThreadPoolExecutor(16) as giro:
            vie = list(giro.map(lambda t: _scarica(*t), voglio))
        self.q = np.zeros((ny * 256, nx * 256), np.float32)
        for (_, x, y), via in zip(voglio, vie):
            a = np.asarray(Image.open(via).convert("RGB")).astype(np.float32)
            j, i = (y - self.ty) * 256, (x - self.tx) * 256
            self.q[j:j + 256, i:i + 256] = a[..., 0] * 256.0 + a[..., 1] + a[..., 2] / 256.0 - 32768.0

    def _tessera(self, x, z):
        lat, lon = self.m.latlon(x, z)
        n = 2 ** self.zoom
        return (lon + 180.0) / 360.0 * n, (1.0 - np.arcsinh(np.tan(np.radians(lat))) / math.pi) / 2.0 * n

    def __call__(self, x, z):
        u, v = self._tessera(x, z)
        return ndimage.map_coordinates(self.q, [(v - self.ty) * 256.0 - 0.5, (u - self.tx) * 256.0 - 0.5], order=1, mode="nearest")


# ---------------------------------------------------------------- i fiumi, dalle quote
def corsi_d_acqua(h, terra, x0, z0, passo, soglia):
    """I fiumi che le quote disegnano: si riempiono le conche partendo dal mare, ogni punto scola in quello da cui è stato
    raggiunto, si sommano le superfici. Restituisce le spezzate dei corsi che raccolgono più di `soglia` km², dalla foce in
    su: [(punti n x 2, km² raccolti n)]."""
    n = h.shape[0]
    q, asciutto = h.ravel().tolist(), terra.ravel().tolist()
    verso_valle = [-1] * (n * n)
    visto = bytearray(n * n)
    coda = []
    mare_vicino = ndimage.binary_dilation(~terra) & terra
    for k in np.flatnonzero(mare_vicino.ravel()).tolist():
        visto[k] = 1
        coda.append((q[k], k))
    heapq.heapify(coda)
    ordine = []
    vicini = (-n, n, -1, 1, -n - 1, -n + 1, n - 1, n + 1)
    while coda:
        alto, k = heapq.heappop(coda)
        ordine.append(k)
        i = k % n
        for v in vicini:
            m = k + v
            if m < 0 or m >= n * n or visto[m] or not asciutto[m] or abs(m % n - i) > 1:
                continue
            visto[m] = 1
            verso_valle[m] = k
            # in diagonale costa un poco di più: i fiumi non fanno le scale
            heapq.heappush(coda, (max(q[m], alto + (0.02 if abs(v) in (1, n) else 0.03)), m))
    raccolti = np.ones(n * n, np.float64) * (passo / 1000.0) ** 2
    for k in reversed(ordine):
        if verso_valle[k] >= 0:
            raccolti[verso_valle[k]] += raccolti[k]
    # da ogni foce si risale sempre l'affluente più grande; gli altri diventano corsi loro
    monte = {}
    for k in ordine:
        if raccolti[k] >= soglia and verso_valle[k] >= 0:
            monte.setdefault(verso_valle[k], []).append(k)
    capi = [k for k in ordine if raccolti[k] >= soglia and verso_valle[k] < 0]
    corsi = []
    while capi:
        k = capi.pop()
        via = [verso_valle[k], k] if verso_valle[k] >= 0 else [k]
        while k in monte:
            su = sorted(monte[k], key=lambda m: raccolti[m])
            capi.extend(su[:-1])
            k = su[-1]
            via.append(k)
        if len(via) < 6:
            continue
        p = np.stack([x0 + (np.array(via) % n + 0.5) * passo, z0 + (np.array(via) // n + 0.5) * passo], -1)
        p = np.stack([ndimage.gaussian_filter1d(p[:, c], 1.6, mode="nearest") for c in (0, 1)], -1)
        corsi.append((p, raccolti[via]))
    return corsi


# ---------------------------------------------------------------- i colori di partenza (giungla delle Salomone)
TINTE = {
    "erba": (104, 116, 56), "erba2": (128, 128, 70),                     # radure, orti, ricrescita bassa
    "kunai": (150, 150, 82), "kunai2": (122, 136, 66), "kunai_secca": (170, 156, 100),
    "bruciato": (74, 66, 48), "erba_fresca": (112, 134, 62),
    "foresta": (48, 61, 28), "foresta2": (35, 49, 22), "chiara": (76, 89, 42),
    "crinale": (92, 104, 48), "vallone": (18, 32, 14), "nebbiosa": (40, 60, 34),
    "roccia": (112, 98, 76), "roccia2": (66, 58, 45), "muschio": (52, 72, 34),
    "palmeto": (74, 92, 42), "palmeto2": (96, 108, 54),
    "mangrovia": (44, 62, 30), "fango": (86, 80, 56),
    "sabbia": (196, 180, 142), "sabbia2": (150, 134, 104),
    "terra": (142, 112, 78), "terra2": (112, 88, 62),                    # terreno smosso, strade
    "fiume": (96, 100, 66), "ghiaia": (176, 166, 138),
    "tetto": (178, 168, 148), "tetto2": (120, 110, 92),
    "nuda": (120, 108, 92), "nuda2": (86, 78, 68),                       # cenere e lava
}


class Stato:
    """Ciò che si sa di un gruppo di punti mentre si dipinge."""


def senza_guglie(h, passo, limite=100.0):
    """Le quote pubbliche hanno qualche torre falsa (nuvole o buchi del radar riempiti male): una cima più alta di `limite` metri
    di tutto ciò che sta a 160 m da lei. Si toglie e al suo posto va la quota media di ciò che la circonda."""
    k = max(1, round(160.0 / passo))
    gz, gx = np.mgrid[-k - 1:k + 2, -k - 1:k + 2]
    disco = np.hypot(gx, gz) <= k + 1.2
    for _ in range(12):
        b = np.pad(h, k, mode="edge")
        n, m = h.shape
        anello = np.max([b[k + dz:k + dz + n, k + dx:k + dx + m] for dz in (-k, 0, k) for dx in (-k, 0, k) if dz or dx], axis=0)
        cime = (h - anello > limite) & (h == ndimage.maximum_filter(h, 3))
        if not cime.any():
            break
        print("torri false tolte:", int(cime.sum()))
        corpo = ndimage.binary_dilation(cime, disco)
        fuori = np.where(corpo, 0.0, 1.0).astype(np.float32)
        media = ndimage.gaussian_filter(h * fuori, 0.8 * k) / np.maximum(ndimage.gaussian_filter(fuori, 0.8 * k), 1e-4)
        h = np.where(corpo, media, h).astype(np.float32)
    return h


def serpeggia(punti, quanto, passo=110.0):
    """La spezzata rifatta a tratti corti, spostati di lato a onde. Lo spostamento dipende solo dal posto: due piste che si
    incontrano si spostano insieme e restano attaccate."""
    nuovi = []
    for (ax, az), (bx, bz) in zip(punti[:-1], punti[1:]):
        n = max(int(math.hypot(bx - ax, bz - az) / passo), 1)
        nuovi += [(ax + (bx - ax) * i / n, az + (bz - az) * i / n) for i in range(n)]
    nuovi.append(tuple(punti[-1]))
    return [(round(x + quanto * (0.7 * math.sin(z / 145.0 + 0.6 * math.sin(x / 310.0)) + 0.3 * math.sin(z / 61.0 + x / 97.0)), 1),
             round(z + quanto * (0.7 * math.sin(x / 160.0 + 0.6 * math.sin(z / 280.0)) + 0.3 * math.sin(x / 67.0 - z / 89.0)), 1))
            for x, z in nuovi]


class Alta:
    """Le mappe derivano da qui e dicono almeno: ID NOME DATA LAT LON X0 Z0 QUOTA_MAX AREE PISTE SPIANATE PUNTI.
    LATO deve essere N * PASSO e le aree fitte devono stare sui multipli di LATO / 64 (la prova lo controlla)."""

    N, PASSO, LIVELLI = 2048, 40.0, 8
    QUOTA_MIN = -60.0
    COSTA_LISCIA = 1.0                           # quanto si leviga la riva, in punti da LATO / 4096
    ZOOM = 13                                    # tessere da circa 19 m all'equatore: le quote vere (SRTM) sono a 30 m
    SOGLIA = 1.5                                 # sotto questa quota le tessere non distinguono la terra dal mare
    FONDALE_N, NORMALI_N, MASCHERA_N = 768, 1536, 1024
    SOLE_AZIMUT = 80.0                           # il sole per cui sono cotte le ombre delle creste
    SEME = 4200
    TINTE = {}                                   # ciò che cambia rispetto a TINTE qui sopra
    TERRA_STRADE = (0.215, 0.150, 0.092)         # colore (lineare) di strade e bordi delle piste, per lo shader
    TONO_FORESTA = (1.35, 1.7, 1.05)             # tinta degli alberi veri rispetto a quelli di Oahu (vedi vegetazione_alta.gd)
    MONTE = 1.0                                  # quanto è fitta la foresta dove nessuna zona dice altro (0..1)
    BORDO, BORDO_SFUMA = 2400.0, 5000.0          # la terra che esce dalla mappa finisce prima, in una costa inventata
    PIANA = (0.03, 0.12)                         # pendenze fra cui si tolgono i bitorzoli degli alberi misurati dal radar
    AREE, PISTE, SPIANATE, PUNTI = {}, [], [], {}
    ACQUE, TERRE, PORTI, TOGLI = [], [], [], []  # poligoni: acqua, terra, acqua calma senza risacca, isole da togliere
    ISOLETTE = []                                # (x, z, raggio x, raggio z, giro, altezza): scogli e isole che le quote non hanno
    SAGOME = []                                  # coste disegnate a mano, a ±SAGOMA_ORLO: le tessere dicono dove passa la riva vera
    SAGOMA_ORLO = 260.0
    SAGOME_FINO = None                           # se le tessere sono sporche solo a nord di una certa z: a sud vale la soglia semplice
    RADURA_MOSSA = (80.0, 70.0)                  # orlo e mossa delle radure (le grandi vogliono orli più frastagliati)
    LAGUNE = []                                  # (poligono, profondità): acqua bassa fra la riva e la scogliera
    KUNAI_GOLE = 0.0                             # quanto l'erba alta scende nelle gole al posto degli alberi (0 = foresta in ogni gola)
    KUNAI_VIVO = 0.0                             # quanto l'erba alta è mossa da ruscelli alberati, macchie, bruciature e sentieri (0..1)
    ANSE_STRADE = 0.0                            # metri: le piste di terra serpeggiano invece di tirare diritte per chilometri
    BARRIERE = []                                # scogliere al largo: (mezza larghezza, [punti], [(x, z, mezza larghezza del passaggio)])
    FIUMI_DA, FIUMI_LARGHI = 18.0, 3.4           # km² raccolti da cui un fiume si vede; mezza larghezza = LARGHI * radice(km²) / 2
    GALLERIA = 0.0                               # larghezza degli alberi lungo i corsi d'acqua dove il resto è coltivato, metri
    FIUMI_MASSIMO = 60.0                         # mezza larghezza più grande, metri
    CORSI = []                                   # fiumi disegnati a mano, dove le quote non li guidano: (mezza larghezza, punti)
    RIPIDO = 0.8                                 # metri di quota al massimo per ogni metro dalla riva: oltre sono scogliere a picco
    FIUMI_SOPRA = -100.0                         # sotto questa quota i fiumi trovati dalle quote non si disegnano (pianure con i fiumi a mano)
    STRADE = {}                                  # nome: (mezza larghezza, punti)
    ZONE = {}                                    # nome: [poligoni]; i nomi li leggono gli strati di `Suolo`
    PAESI = []                                   # (x, z, raggio, quanto pieno)
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS, pubblico dominio)"
    DA_VERIFICARE = []

    # ---- coordinate ----
    @property
    def LATO(self):
        return self.N * self.PASSO

    def metri(self):
        s = math.sin(math.radians(self.LAT))
        return 110574.0 + 1120.0 * s * s, 111320.0 * math.cos(math.radians(self.LAT))

    def latlon(self, x, z):
        mla, mlo = self.metri()
        return self.LAT - z / mla, self.LON + x / mlo

    def xz(self, lat, lon):
        mla, mlo = self.metri()
        return ((lon - self.LON) * mlo, -(lat - self.LAT) * mla)

    def centri(self, x0, z0, passo, n, fascia=None):
        u = x0 + (np.arange(n) + 0.5) * passo
        v = z0 + (np.arange(n) + 0.5) * passo
        return np.meshgrid(u, v if fascia is None else v[fascia])

    def _poligono(self, punti, n, passo):
        im = Image.new("1", (n, n), 0)
        ImageDraw.Draw(im).polygon([((x - self.X0) / passo, (z - self.Z0) / passo) for x, z in punti], fill=1)
        return np.array(im)

    # ---- terra e mare ----
    def _dentro_le_sagome(self, quote, terra, n, passo):
        """Dove il radar non ha misure, le tessere riempiono il mare con quote larghe e tonde (ETOPO1) che fingono terra attaccata
        alla costa. Fra le due resta un solco basso, che è la riva vera: lo si trova allagando dai due lati di una sagoma a mano."""
        a_mano = np.zeros((n, n), bool)
        for p in self.SAGOME:
            a_mano |= self._poligono(p, n, passo)
        k = self.SAGOMA_ORLO / passo
        semi = np.zeros((n, n), np.int8)
        semi[ndimage.distance_transform_edt(a_mano) > k] = 1
        semi[ndimage.distance_transform_edt(~a_mano) > k] = 2
        costo = np.clip(4000.0 - 20.0 * ndimage.gaussian_filter(quote, 0.6), 0.0, 60000.0).astype(np.uint16)
        costo[~terra] = 65000
        dentro = terra & (ndimage.watershed_ift(costo, semi) == 1)
        if self.SAGOME_FINO is not None:
            riga = int((self.SAGOME_FINO - self.Z0) / passo)
            dentro[riga:] = terra[riga:]
        return dentro

    def prepara(self):
        """Costa, quote e fondale di tutta la mappa."""
        n16, p16 = 4096, self.LATO / 4096
        self.nr = {k: Campo(self.SEME + s, m) for k, s, m in (("largo", 1, 4300), ("riva", 2, 420), ("sasso", 3, 160), ("bordo", 4, 47000))}
        if self.SENZA_RIPETERE:                      # le stesse forme in campi molto più grandi: il corallo non torna uguale ogni 160 metri
            for k, s, m, volte, n in (("largo", 1, 4300, 6, 2048), ("riva", 2, 420, 16, 2048), ("sasso", 3, 160, 24, 2048)):
                self.nr[k] = Campo(self.SEME + s, m * volte, n=n, minimo=2.0 * volte, massimo=min(m / 10.0 * volte, 0.45 * n))
        self.zone = {k: [Zona(p) for p in v] for k, v in self.ZONE.items()}
        self.lagune = [(Zona(p), fonda) for p, fonda in self.LAGUNE]
        dem = Quote(self, self.ZOOM)
        x, z = self.centri(self.X0, self.Z0, p16, n16)
        d16 = dem(x, z)
        terra = self._dentro_le_sagome(d16, d16 > self.SOGLIA, n16, p16) if self.SAGOME else d16 > self.SOGLIA
        for p in self.TOGLI:
            terra &= ~self._poligono(p, n16, p16)
        terra = ndimage.binary_opening(ndimage.binary_closing(terra, np.ones((3, 3))), np.ones((2, 2)))
        terra = ndimage.binary_fill_holes(terra)
        for p in self.TERRE:
            terra |= self._poligono(p, n16, p16)
        for p in self.ACQUE:
            terra &= ~self._poligono(p, n16, p16)
        for cx, cz, rx, rz, giro, _alta in self.ISOLETTE:
            terra |= self._poligono(ovale(cx, cz, rx, rz, giro), n16, p16)
        # briciole di pochi pixel: errori del radar, non scogli
        pezzi, quanti = ndimage.label(terra)
        conta = np.bincount(pezzi.ravel())
        terra &= (conta >= 6)[pezzi]
        # la terra che continua oltre la mappa finisce in una costa mossa, prima del bordo
        bordo = self.dal_bordo(x, z)
        terra &= bordo > 0.0
        d = (ndimage.distance_transform_edt(terra) - ndimage.distance_transform_edt(~terra)).astype(np.float32) * p16
        d -= np.sign(d) * p16 / 2
        d = ndimage.gaussian_filter(d, self.COSTA_LISCIA)          # la riva non segue i quadretti dei punti
        self.costa = Griglia(d, self.X0, self.Z0, p16)
        del x, z, d16, terra, bordo, pezzi
        x, z = self.centri(self.X0, self.Z0, self.PASSO, self.N)
        # le quote pubbliche contano le cime degli alberi: in pianura resta una buccia d'arancia che si toglie
        h = senza_guglie(dem(x, z), self.PASSO)
        molle = ndimage.gaussian_filter(h, 2.0)
        pend = np.hypot(*np.gradient(ndimage.gaussian_filter(h, 3.0), self.PASSO))
        h = molle + (h - molle) * liscio(self.PIANA[0], self.PIANA[1], pend)
        h = self.ritocca_quote(x, z, h)
        self.h = self._quote(x, z, h)
        self._legge_quote()

    def _legge_quote(self):
        self.q = Griglia(self.h, self.X0, self.Z0, self.PASSO)

    def ritocca_quote(self, x, z, h):
        """Per chi deve rimettere un monte o togliere una cava moderna."""
        return h

    def dal_bordo(self, x, z):
        d = np.minimum(np.minimum(x - self.X0, self.X0 + self.LATO - x), np.minimum(z - self.Z0, self.Z0 + self.LATO - z))
        # baie e promontori di ogni misura: con un rumore solo la costa inventata pareva dentellata
        return (d - self.BORDO + 1100.0 * np.clip(self.nr["bordo"](x, z), -1.8, 1.4) + 170.0 * self.nr["largo"](x + 0.37 * z, z - 0.37 * x)
                + 45.0 * self.nr["riva"](x, z))

    def in_porto(self, x, z):
        w = np.zeros(x.shape, np.float32)
        for p in self.zone.get("porto", []):
            w = np.maximum(w, liscio(-300.0, 300.0, p(x, z)))
        return w

    def piattaforma(self, x, z):
        """Quanto è largo il bassofondo (metri dalla riva al ciglio)."""
        return np.maximum(110.0 * (1.0 + 0.35 * self.nr["riva"](x, z) + 0.30 * self.nr["largo"](x, z)), 45.0)

    def barriera(self, x, z):
        """Le scogliere al largo: per ogni punto la distanza dalla più vicina, in mezze larghezze (0 = in cima, > 4 = lontano)."""
        p = np.full(x.shape, 9.0, np.float32)
        for mezza, punti, passaggi in self.BARRIERE:
            sx, sz = x + 260.0 * self.nr["largo"](x, z), z + 260.0 * self.nr["largo"](z, x)
            d = spezzata(sx, sz, punti, 5.0 * mezza) / (mezza * np.maximum(1.0 + 0.30 * self.nr["largo"](x * 0.7, z * 0.7) + 0.16 * self.nr["riva"](x, z), 0.35))
            for px, pz, largo in passaggi:
                d = d + 4.0 * liscio(largo + 260.0, largo, np.hypot(x - px, z - pz))
            p = np.minimum(p, d)
        return p

    def fondo(self, x, z, fuori, h):
        """Quota del mare a `fuori` metri dalla riva: piattaforma, ciglio, scarpata."""
        largo = self.piattaforma(x, z)
        p = fuori / largo
        mare = -np.interp(p, [0.0, 0.04, 0.2, 1.0, 1.35, 2.1, 3.6], [0.1, 0.7, 1.7, 2.6, 14.0, 36.0, 60.0])
        mare += 0.55 * self.nr["sasso"](x, z) * liscio(10.0, 80.0, fuori) * (p < 1.1)
        mare = np.where(p > 3.6, -60.0, np.minimum(mare, -0.1))
        if self.BARRIERE:
            mare = np.maximum(mare, -np.interp(self.barriera(x, z), [0.0, 0.5, 1.0, 1.3, 2.0, 3.2], [0.45, 0.7, 2.2, 10.0, 30.0, 60.0]))
        for zona, fonda in self.lagune:
            w = liscio(-90.0, 60.0, zona(x, z) + 60.0 * self.nr["riva"](x, z))
            bassa = -np.minimum(0.3 + fuori * 0.02, fonda * (1.0 + 0.35 * self.nr["largo"](x * 1.7, z * 1.7)) + 0.4 * self.nr["sasso"](x, z))
            mare = np.maximum(mare, bassa * w - 60.0 * (1.0 - w))
        porto = self.in_porto(x, z)
        return mare * (1.0 - porto) - np.interp(fuori, [0, 16, 60, 220, 600], [0.8, 3.0, 9.0, 18.0, 30.0]) * porto

    def corallo(self, x, z, fuori):
        """Quanto fondale chiaro e corallo si vede (0..1)."""
        p = fuori / self.piattaforma(x, z)
        macchie = liscio(-0.4, 1.2, self.nr["sasso"](x * 0.5, z * 0.5))
        c = np.interp(p, [0.0, 0.08, 0.35, 1.0, 1.5, 2.2], [0.05, 0.12, 0.55, 0.8, 0.45, 0.0]) * (0.55 + 0.45 * macchie)
        if self.BARRIERE:
            c = np.maximum(c, np.interp(self.barriera(x, z), [0.0, 0.7, 1.1, 1.6], [0.75, 0.85, 0.5, 0.0]) * (0.6 + 0.4 * macchie))
        for zona, fonda in self.lagune:              # sabbia chiara con teste di corallo: più è basso, più è chiaro
            w = liscio(-90.0, 60.0, zona(x, z) + 60.0 * self.nr["riva"](x, z))
            c = np.maximum(c, w * np.interp(fonda, [1.0, 4.0, 15.0], [0.85, 0.65, 0.25]) * (0.45 + 0.55 * macchie))
        return c * (1.0 - self.in_porto(x, z)) * (fuori > 0.0)

    def _quote(self, x, z, h):
        d = self.costa(x, z)
        h = h * liscio(0.0, self.BORDO_SFUMA, self.dal_bordo(x, z))
        for cx, cz, rx, rz, giro, alta in self.ISOLETTE:
            g = np.radians(giro)
            u = ((x - cx) * np.cos(g) + (z - cz) * np.sin(g)) / rx
            v = (-(x - cx) * np.sin(g) + (z - cz) * np.cos(g)) / rz
            h = np.maximum(h, alta * np.sqrt(np.clip(1.0 - u * u - v * v, 0.0, 1.0)))
        # la riva sale piano (mai sotto il mare), poi le quote vere
        su = np.minimum(np.maximum(h, 0.3 + np.minimum(np.maximum(d, 0.0), 30.0) * 0.05), 0.6 + np.maximum(d, 0.0) * self.RIPIDO)
        h = np.where(d > 0.0, su, self.fondo(x, z, np.maximum(-d, 0.0), h))
        # sulla riva la quota va con la distanza, da tutte e due le parti: la linea dell'acqua segue la costa vera e non fa la scala
        riva = liscio(1.75 * self.PASSO, 0.75 * self.PASSO, np.abs(d))
        h = h * (1.0 - riva) + d * 0.07 * riva
        for centro, rotta, lungo, largo, quota, sfuma in self.SPIANATE:
            s = rettangolo(x, z, centro, verso(rotta), lungo, largo)
            w = liscio(-sfuma, 0.0, s) * liscio(0.0, 40.0, d)
            if isinstance(quota, tuple):             # (quota al centro, pendenza lungo la rotta): i campi in salita
                r = verso(rotta)
                quota = quota[0] + quota[1] * np.clip((x - centro[0]) * r[0] + (z - centro[1]) * r[1], -lungo, lungo)
            h = h * (1.0 - w) + quota * w
        return np.clip(h, self.QUOTA_MIN, self.QUOTA_MAX).astype(np.float32)

    # ---------------------------------------------------------------- che cosa c'è per terra
    def prepara_suolo(self):
        h, passo = self.h, self.PASSO
        g = lambda a: Griglia(a, self.X0, self.Z0, passo)
        gz, gx = np.gradient(ndimage.gaussian_filter(h, 1.0), passo)
        self.pendenza = g(np.hypot(gx, gz))
        self.conca = g(h - ndimage.gaussian_filter(h, 5.0))              # negativo nelle gole, positivo sui crinali
        gz, gx = np.gradient(ndimage.gaussian_filter(h, 3.0), passo)
        lun = np.hypot(gx, gz) + 1e-5
        self.verso_x, self.verso_z = g(gx / lun), g(gz / lun)
        # sulle mappe larghe i rumori si ripetono più di rado (stesse forme, periodo più lungo): se no le macchie fanno un reticolo
        lento = max(self.PASSO / 40.0, 1.0)
        n = 1024 if lento < 1.5 else 2048
        self.n = {k: Campo(self.SEME + s, m * lento, n=n, beta=b, minimo=2.0 * lento, massimo=1024 / (m / f) * lento) for k, s, m, b, f in
                  (("vasto", 11, 23000, 2.2, 400), ("medio", 12, 9700, 1.9, 90), ("fine", 13, 6100, 1.6, 30),
                   ("minuto", 14, 3700, 1.3, 14), ("storto_x", 15, 5300, 2.4, 120), ("storto_z", 16, 5900, 2.4, 120),
                   ("coste", 17, 8300, 1.4, 45), ("gruppi", 18, 13000, 2.4, 1300), ("cespi", 19, 2900, 0.9, 40))}
        self.n["radure"] = Campo(self.SEME + 22, 2600.0, n=1024, beta=1.2, minimo=7.0, massimo=22)       # forme fra 120 e 370 metri: più piccole, sulla mappa larga diventano grana
        if self.KUNAI_VIVO > 0.0:                      # forme fra 200 e 700 m, anse comprese: non dipendono da quanto è larga la mappa
            self.n["savana"] = Campo(self.SEME + 20, 5200, n=1024, beta=1.3, minimo=7.0, massimo=26)
            self.n["orlo"] = Campo(self.SEME + 21, 2100, n=512, beta=1.1, minimo=6.0, massimo=130)     # orli sfrangiati, da 16 a 350 m
        caso = np.random.default_rng(self.SEME + 7)
        self.sorte = caso.random((4096, 4)).astype(np.float32)
        self.sposta = (caso.random(4096) - 0.5).astype(np.float32)
        self.t = {**TINTE, **self.TINTE}
        self._prepara_fiumi()

    def _prepara_fiumi(self):
        """I corsi d'acqua come punti fitti, con la loro mezza larghezza: chi dipinge cerca il più vicino."""
        k = 2                                        # a passo doppio basta e costa un quarto
        n, passo = self.N // k, self.PASSO * k
        h = self.h.reshape(n, k, n, k).min(axis=(1, 3))
        x, z = self.centri(self.X0, self.Z0, passo, n)
        punti, mezze = [], []
        for p, km2 in corsi_d_acqua(ndimage.gaussian_filter(h, 0.7), self.costa(x, z) > 0.0, self.X0, self.Z0, passo, self.FIUMI_DA):
            if self.SENZA_RIPETERE:                      # in piano le quote non guidano l'acqua e il corso viene dritto: lì fa le anse
                p = np.asarray(p, np.float32)
                piano_qui = 1.0 - liscio(0.012, 0.05, self.pendenza(p[:, 0], p[:, 1]))
                anse = [230.0 * self.nr["largo"](p[:, 0] * 1.3 + g, p[:, 1] * 1.3 - g) + 45.0 * self.nr["riva"](p[:, 0] + g, p[:, 1]) for g in (0.0, 9100.0)]
                p = p + np.stack(anse, 1) * piano_qui[:, None]
            for (a, b, ka) in zip(p[:-1], p[1:], km2):
                if self.q(a[:1], a[1:])[0] < self.FIUMI_SOPRA:
                    continue
                m = max(int(np.hypot(*(b - a)) / 5.0), 1)
                t = np.arange(m)[:, None] / m
                punti.append(a + (b - a) * t)
                mezze.append(np.full(m, min(self.FIUMI_LARGHI * math.sqrt(ka) / 2.0, self.FIUMI_MASSIMO)))
        for mezza, corso in self.CORSI:
            corso = np.asarray(corso, float)
            p = np.concatenate([a + (b - a) * np.linspace(0.0, 1.0, max(int(np.hypot(*(b - a)) / 4.0), 2))[:, None] for a, b in zip(corso[:-1], corso[1:])])
            anse = [240.0 * self.nr["largo"](p[:, 0] * 1.2 + g, p[:, 1] * 1.2 - g) + 60.0 * self.nr["riva"](p[:, 0] + g, p[:, 1]) for g in (0.0, 9100.0)]
            punti.append(p + np.stack(anse, 1) * liscio(300.0, 3500.0, self.costa(p[:, 0], p[:, 1]))[:, None])      # alla foce arriva dove deve
            mezze.append(np.full(len(p), mezza))
        self.fiumi = (cKDTree(np.concatenate(punti)), np.concatenate(mezze)) if punti else None

    def tinta(self, s, a, b, w):
        """Due tinte mescolate secondo `w`."""
        return sopra(piano(self.t[a], s.x.shape), colore(*self.t[b]), w)

    SENZA_RIPETERE = False                       # vero nelle mappe nuove: in pianura le macchie della giungla non tornano uguali

    def macchie(self, nome, x, z):
        """Un rumore del suolo. Ogni campo si ripete dopo pochi chilometri: sommato a se stesso girato di un angolo qualunque, no."""
        a = self.n[nome](x, z)
        if not self.SENZA_RIPETERE:
            return a
        c, s = math.cos(0.63), math.sin(0.63)
        return ((a + self.n[nome](c * x - s * z + 3137.0, s * x + c * z - 911.0)) * 0.7071).astype(np.float32)

    SFUMA_ZONE = 1.0                             # quante volte più larghi (e più mossi) gli orli delle zone sulle mappe larghe

    def dentro(self, s, nome, sfuma=80.0, mosso=70.0):
        """Quanto si sta dentro le zone di quel nome (0..1); l'orlo segue i rumori, non il righello."""
        w = np.zeros(s.x.shape, np.float32)
        sfuma, mosso = sfuma * self.SFUMA_ZONE, mosso * self.SFUMA_ZONE
        for zona in self.zone.get(nome, []):
            d = zona(s.x, s.z)
            rumore = mosso * s.fine + 0.6 * mosso * s.medio
            if sfuma + 1.6 * mosso > 0.5 * zona.orlo:            # un orlo molto mosso non deve far nascere macchie lontano dalla zona
                rumore = rumore * liscio(-0.95 * zona.orlo, -0.5 * zona.orlo, d)
            w = np.maximum(w, liscio(-sfuma, sfuma, d + rumore))
        return w

    def suolo(self, x, z):
        """Colore e maschere in un punto qualunque: lo stesso calcolo per la mappa larga e per le aree fitte."""
        s = self.stato(x, z)
        return (np.clip(s.c, 0, 255).astype(np.float32), np.clip(s.chiome, 0, 1).astype(np.float32), s.coltura.astype(np.float32),
                s.orient.astype(np.float32), s.strada, s.boscaglia, s.paese, s.palmeto, s.erbalta)

    def stato(self, x, z):
        """Tutto ciò che si sa di quei punti, dopo ogni strato."""
        s = Stato()
        s.x, s.z = x, z
        n = self.n
        s.d, s.h = self.costa(x, z), self.q(x, z)
        # i confini fra un paesaggio e l'altro non sono tirati col righello
        s.sx, s.sz = x + 55.0 * n["storto_x"](x, z), z + 55.0 * n["storto_z"](x, z)
        s.pend, s.conca = self.pendenza(s.sx, s.sz), self.conca(s.sx, s.sz)
        s.vasto, s.medio, s.fine, s.minuto = (self.macchie(k, x, z) for k in ("vasto", "medio", "fine", "minuto"))
        zero = lambda: np.zeros(x.shape, np.float32)
        s.chiome, s.coltura, s.orient, s.boscaglia, s.paese, s.palmeto, s.erbalta, s.porto = (zero() for _ in range(8))
        s.strada = np.full(x.shape, -50.0, np.float32)
        s.c = self.tinta(s, "erba", "erba2", liscio(-0.6, 0.9, s.medio + 0.4 * s.fine))
        for strato in self.STRATI:
            getattr(self, "strato_" + strato)(s)
        s.c = s.c * (1.0 + 0.045 * s.minuto + 0.03 * s.fine)[..., None]
        return s

    STRATI = ("bosco", "kunai", "nuda", "parete", "campi", "palmeto", "varieta", "mangrovia", "fiumi", "strade", "paesi", "prati", "crateri", "rive")

    def copertura(self, s):
        """Quanto è foresta un punto (0..1): i pendii sempre, il resto secondo MONTE e i rumori."""
        rada = liscio(1.0 - 2.4 * self.MONTE, 2.0 - 2.4 * self.MONTE, 0.7 * s.medio + 0.5 * s.fine) if self.MONTE < 1.0 else 1.0
        return np.maximum(liscio(0.16, 0.34, s.pend + 0.035 * s.fine), rada) * np.ones(s.x.shape, np.float32)

    def strato_bosco(self, s):
        s.bosco = np.clip(self.copertura(s), 0, 1) * (1.0 - self.dentro(s, "radura", *self.RADURA_MOSSA))
        verde = self.tinta(s, "foresta", "foresta2", liscio(-1.0, 0.8, s.fine + 0.6 * s.medio))
        verde = sopra(verde, colore(*self.t["chiara"]), liscio(0.3, 1.7, s.medio + 0.7 * s.minuto) * 0.75)
        verde = sopra(verde, colore(*self.t["nebbiosa"]), liscio(800.0, 1500.0, s.h) * 0.7)
        verde = sopra(verde, colore(*self.t["crinale"]), liscio(2.0, 11.0, s.conca) * 0.6)
        verde = sopra(verde, colore(*self.t["vallone"]), liscio(-2.0, -13.0, s.conca) * 0.75)
        # macchie più larghe: la giungla vista dall'alto non è un tappeto
        verde = verde * (1.0 + 0.10 * s.vasto)[..., None]
        if self.KUNAI_VIVO > 0.0:                    # radure, chiome più chiare e vuoti d'ombra a orli sfrangiati
            orlo = self.n["orlo"](s.x - 400.0, s.z + 300.0)
            verde = sopra(verde, colore(*self.t["chiara"]), liscio(0.7, 1.5, orlo + 0.45 * self.n["savana"](s.x, s.z)) * 0.55)
            verde = verde * (1.0 - 0.20 * liscio(0.6, 1.4, -orlo))[..., None]
        s.c = sopra(s.c, verde, s.bosco)
        s.chiome = np.maximum(s.chiome, s.bosco)

    def strato_kunai(self, s):
        """L'erba alta: riempie le zone «kunai» sui crinali e in piano, con lembi di foresta nelle gole."""
        w = self.dentro(s, "kunai", 250.0, 160.0)
        if not w.any():
            return
        alto = liscio(-2.5, 1.5, s.conca + 1.6 * s.medio + 0.9 * s.fine + 1.2 * (s.pend < 0.05) + self.KUNAI_GOLE)
        w = w * alto
        if self.KUNAI_VIVO > 0.0:                    # il limite fra giungla e prateria è una linea frastagliata, non una sfumatura
            w = liscio(0.42, 0.58, w + 0.14 * self.n["orlo"](s.x, s.z) * (w > 0.02))
        erba = self.tinta(s, "kunai2", "kunai", liscio(-0.7, 0.9, s.fine + 0.5 * s.medio))
        cespi = self.n["cespi"](s.x, s.z)
        erba = sopra(erba, colore(*self.t["kunai_secca"]), liscio(0.4, 2.0, 0.7 * s.minuto + 0.5 * s.fine + 0.6 * cespi) * 0.6)
        erba = sopra(erba, colore(*self.t["terra"]), liscio(1.9, 2.9, 0.8 * s.minuto + 0.5 * s.fine + 0.7 * cespi) * 0.45)
        erba = sopra(erba, colore(*self.t["chiara"]), liscio(1.0, 2.0, cespi - 0.5 * s.minuto) * 0.35)
        alberi = 0.0
        if self.KUNAI_VIVO > 0.0:
            # la savana vera non è un tappeto: bruciature della stagione secca con l'orlo netto, ricrescite verdi, sentieri che
            # girano, ruscelli asciutti segnati dagli alberi e macchie di piante fitte (stesse chiome che il gioco fa crescere davvero)
            largo = 0.5 * float(s.x[0, 1] - s.x[0, 0])
            orlo = self.n["orlo"](s.x, s.z)
            filo = lambda k, dx, dz, mosso, m: np.abs(self.n["savana"](s.x * k + dx, s.z * k + dz) + mosso * orlo) * m
            bruciato = liscio(1.34, 1.66, self.n["savana"](s.x * 1.0 + 900.0, s.z * 1.0) + 0.30 * orlo)
            fresco = liscio(1.05, 1.13, self.n["savana"](s.x * 0.8 - 5100.0, s.z * 0.8 + 700.0) + 0.42 * orlo)
            erba = sopra(erba, colore(*self.t["bruciato"]) * (1.0 + 0.10 * s.minuto)[..., None], bruciato * 0.45)
            erba = sopra(erba, colore(*self.t["erba_fresca"]), fresco * (1.0 - bruciato) * 0.6)
            sentiero = liscio(3.0 + largo, 1.5, filo(0.6, 7700.0, -3100.0, 0.02, 200.0)) * min(1.0, 5.0 / (3.0 + largo))
            erba = sopra(erba, colore(*self.t["kunai_secca"]) * 1.08, sentiero * 0.8)
            rada = self.n["savana"](s.x * 0.7 - 2000.0, s.z * 0.7 + 6000.0)
            ruscelli = liscio(24.0, 13.0, filo(0.45, 300.0, 4400.0, 0.03, 300.0) - 9.0 * orlo) * liscio(-0.5, -0.2, rada + 0.8 * orlo)
            macchie = liscio(1.55, 1.68, 0.55 * cespi + 0.85 * orlo + 0.45 * rada)
            alberi = np.maximum(ruscelli, macchie) * self.KUNAI_VIVO
            verde = self.tinta(s, "foresta", "chiara", liscio(-0.9, 1.6, orlo) * 0.8)
            erba = sopra(erba, verde, alberi)
        s.c = sopra(s.c, erba, w)
        s.chiome = s.chiome * (1.0 - w) + w * alberi
        s.bosco = s.bosco * (1.0 - w) + w * alberi
        s.erbalta = np.maximum(s.erbalta, w * (1.0 - alberi))

    def strato_nuda(self, s):
        """Cenere, lava, sabbia nera: niente ci cresce."""
        w = self.dentro(s, "nuda", 150.0, 90.0)
        if not w.any():
            return
        c = self.tinta(s, "nuda", "nuda2", liscio(-0.5, 0.9, s.fine + 0.6 * self.n["coste"](s.x * 2.0, s.z * 2.0)))
        s.c = sopra(s.c, c, w)
        s.chiome *= 1.0 - w
        s.bosco = s.bosco * (1.0 - w)
        s.erbalta *= 1.0 - w

    def strato_parete(self, s):
        """Le pareti a pieghe verticali (righe lungo la massima pendenza): nude solo dove sono davvero ripide."""
        parete = liscio(0.80, 1.35, s.pend + 0.14 * s.minuto + 0.08 * s.fine)
        tx, tz = -self.verso_z(s.sx, s.sz), self.verso_x(s.sx, s.sz)
        piega = self.n["coste"]((s.x * tx + s.z * tz) * 4.5, s.h * 0.6 + 40.0 * s.fine)
        roccia = self.tinta(s, "roccia", "roccia2", liscio(-0.2, 1.0, piega))
        roccia = sopra(roccia, colore(*self.t["muschio"]), liscio(-0.9, 0.4, -piega + 0.5 * s.medio))
        s.c = sopra(s.c, roccia, parete * 0.7)
        s.chiome *= 1.0 - 0.5 * parete

    # ---- campi coltivati ----
    CAMPO_ALTO, CAMPO_LARGO, CAMPI_ANGOLI = 330.0, 520.0, (24.0, -12.0, 62.0)
    CAMPI_TONI = [(166, 142, 98), (140, 100, 72), (134, 130, 76), (108, 120, 60), (90, 106, 50), (76, 93, 44), (100, 116, 56)]
    CAMPI_COLTURA = 1.0                          # 1 = canna (file e cartoncini), 0 = risaie e orti senza file
    CAMPI_PENDENZA, CAMPI_QUOTA = 0.12, 320.0
    BOSCHETTI = 9.0                              # da questo valore del rumore in su, un boschetto fra i campi (9 = mai)
    FRANGIVENTO = 0.0                            # quanta parte dei campi ha attorno una fila d'alberi (0..1)
    CAMPI_VIOTTOLI = 2.8                         # mezza larghezza delle stradine fra i campi; 0 = argini d'erba (risaie)

    def riquadri(self, x, z):
        """Per ogni punto: quale campo, quanto dista dal suo bordo (m) e il verso delle file (radianti)."""
        zona = self.n["gruppi"](x + 3000.0, z - 2000.0)
        a, b, c = self.CAMPI_ANGOLI
        angolo = np.radians(np.where(zona > 0.45, b, np.where(zona < -0.55, c, a))).astype(np.float32)
        u = x * np.cos(angolo) + z * np.sin(angolo) + 14.0 * self.n["storto_x"](x, z)
        v = -x * np.sin(angolo) + z * np.cos(angolo) + 14.0 * self.n["storto_z"](x, z)
        alta, larga = self.CAMPO_ALTO, self.CAMPO_LARGO
        riga = np.floor(v / alta).astype(np.int64)
        lungo = u / larga + 7.0 * self.sposta[np.mod(riga * 131, 4096)]
        col = np.floor(lungo).astype(np.int64)
        di = lambda k: k + 0.66 * self.sposta[np.mod(k * 7919 + riga * 104729, 4096)]
        col = np.where(lungo < di(col), col - 1, col)
        col = np.where(lungo >= di(col + 1), col + 1, col)
        bordo = np.minimum((lungo - di(col)) * larga, (di(col + 1) - lungo) * larga)
        bordo = np.minimum(bordo, (0.5 - np.abs(v / alta - riga - 0.5)) * alta)
        return np.mod(col * 3571 + riga * 7127, 4096), bordo.astype(np.float32), angolo

    def tono_dei_campi(self, s, scelta, toni):
        """Per chi ha campi diversi in posti diversi (risaie in basso, grano sull'altopiano)."""
        return toni[scelta]

    def strato_campi(self, s):
        w = self.dentro(s, "campi", 150.0, 120.0)
        if not w.any():
            return
        p = self.CAMPI_PENDENZA
        w = w * (1.0 - liscio(p, p * 1.8, s.pend + 0.02 * s.fine)) * liscio(self.CAMPI_QUOTA * 1.2, self.CAMPI_QUOTA, s.h)
        w = w * liscio(60.0, 160.0, s.d) * (1.0 - liscio(-2.5, -9.0, s.conca + 2.0 * s.minuto) * (s.h > 15.0))
        w = liscio(0.35, 0.6, w + 0.12 * s.medio * (w > 0.02))
        cella, bordo, angolo = self.riquadri(s.x, s.z)
        r = self.sorte[cella]
        toni = np.array(self.CAMPI_TONI, np.float32)
        quale = np.clip(0.55 + 0.22 * self.n["gruppi"](s.x, s.z) + (r[..., 0] - 0.5) * 0.85, 0.0, 0.999)
        scelta = (quale * len(toni)).astype(int)
        campo = self.tono_dei_campi(s, scelta, toni) * (0.90 + 0.20 * r[..., 2])[..., None] * (1.0 + 0.055 * s.minuto + 0.035 * s.fine)[..., None]
        s.c = sopra(s.c, campo, w)
        s.chiome *= 1.0 - w
        s.bosco = s.bosco * (1.0 - w)
        s.erbalta *= 1.0 - w
        if self.FRANGIVENTO > 0.0:                   # file d'alberi sui confini di certi campi
            w2 = liscio(11.0, 5.0, bordo) * (self.sorte[cella, 1] < self.FRANGIVENTO) * w
            s.c = sopra(s.c, self.tinta(s, "foresta", "chiara", liscio(-0.6, 1.0, s.minuto)), w2 * 0.9)
            s.chiome = np.maximum(s.chiome, w2 * 0.9)
            w = w * (1.0 - w2)
        if self.BOSCHETTI < 9.0:                     # villaggi e macchie d'alberi sparsi fra i campi
            b = liscio(self.BOSCHETTI, self.BOSCHETTI + 0.5, self.n["cespi"](s.x * 0.7, s.z * 0.7) + (0.35 * s.fine if self.KUNAI_VIVO <= 0.0 else 0.55 * self.n["orlo"](s.x, s.z))) * w
            s.c = sopra(s.c, self.tinta(s, "foresta", "chiara", liscio(-0.6, 1.0, s.minuto)), b * 0.85)
            s.chiome = np.maximum(s.chiome, b * 0.8)
            w = w * (1.0 - b)
        s.coltura = self.CAMPI_COLTURA * (scelta > 1) * (w > 0.5) * (bordo > 6.0)
        s.orient = np.mod(angolo + np.where(r[..., 3] < 0.6, 0.0, np.pi / 2), np.pi)
        if self.CAMPI_VIOTTOLI > 0.0:
            s.strada = np.maximum(s.strada, np.where(w > 0.5, self.CAMPI_VIOTTOLI - bordo, -50.0).astype(np.float32))
        else:
            orlo = max((s.x[0, 1] - s.x[0, 0]) * 0.5, 3.0)
            s.c = sopra(s.c, colore(*self.t["chiara"]), liscio(3.0 + orlo, 2.0, bordo) * w * min(6.0 / orlo, 1.0) * 0.8)

    def strato_palmeto(self, s):
        """Piantagioni di cocco: chiome in file regolari su erba bassa, tagliate da stradine."""
        # «palmeto» = dentro il poligono; «palmeto_riva» = nel poligono, ma solo la striscia lungo il mare
        striscia = self.dentro(s, "palmeto_riva", 120.0, 60.0) * liscio(520.0, 340.0, s.d + 130.0 * s.medio + 60.0 * s.fine)
        striscia = striscia * liscio(-1.3, -0.7, s.medio + 0.5 * s.fine)
        if "palmeti" in self.zone:                   # tante piantagioni vicine, con la foresta che resta in mezzo
            sparsi = self.dentro(s, "palmeti", 120.0, 330.0) * liscio(-0.75, -0.45, s.medio + 0.45 * s.fine + 0.25 * s.minuto)
            striscia = np.maximum(striscia, sparsi)
        w = np.maximum(self.dentro(s, "palmeto", 40.0, 26.0), striscia) * liscio(0.22, 0.12, s.pend) * liscio(14.0, 34.0, s.d)
        if not w.any():
            return
        c = self.tinta(s, "palmeto", "palmeto2", liscio(-0.6, 1.1, s.minuto + 0.5 * s.fine))
        c = sopra(c, colore(*self.t["erba2"]), liscio(1.0, 2.0, s.fine + 0.7 * s.minuto) * 0.6)
        s.c = sopra(s.c, c, w)
        s.chiome = s.chiome * (1.0 - w) + 0.62 * w
        s.bosco = s.bosco * (1.0 - w)
        s.erbalta *= 1.0 - w
        s.palmeto = w

    # ---- niente tappeti (23/12: «mica solo palme allineate e coperte per km»): appezzamenti, stradine, radure ----
    APPEZZAMENTI = 260.0                         # lato medio di un appezzamento di piantagione, metri
    RADURE = 1.35                                # da questo valore del rumore in su si apre una radura nel bosco (9 = mai)

    def appezzamenti(self, x, z):
        """Poligoni irregolari (celle di Voronoi su una griglia mossa): per ogni punto un numero 0..1, uguale in tutto il suo
        appezzamento, e la distanza in metri dal confine. Seme fisso: sempre gli stessi."""
        lato = self.APPEZZAMENTI
        px = x + 38.0 * self.n["storto_x"](x * 5.0, z * 5.0)
        pz = z + 38.0 * self.n["storto_z"](x * 5.0, z * 5.0)
        ix, iz = np.floor(px / lato).astype(np.int64), np.floor(pz / lato).astype(np.int64)
        d1 = np.full(x.shape, 1e9, np.float32)
        d2 = d1.copy()
        v = np.zeros(x.shape, np.float32)
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                k = np.mod((ix + a) * 7919 + (iz + b) * 104729, 4096)
                d = np.hypot(px - (ix + a + 0.1 + 0.8 * self.sorte[k, 0]) * lato,
                             pz - (iz + b + 0.1 + 0.8 * self.sorte[k, 1]) * lato).astype(np.float32)
                meglio = d < d1
                d2 = np.where(meglio, d1, np.minimum(d2, d))
                v = np.where(meglio, self.sorte[k, 2], v)
                d1 = np.where(meglio, d, d1)
        return v, (d2 - d1) * 0.5

    def strato_varieta(self, s):
        """La piantagione è fatta di appezzamenti diversi: qualcuno tornato bosco, qualcuno tagliato a erba, stradine in mezzo e
        buchi; il bosco ha radure d'erba e terra. Così dall'alto si legge un mosaico e non una tinta sola."""
        mezzo = 0.5 * float(s.x[0, 1] - s.x[0, 0])                # mezzo passo dei pixel: le linee sottili restano, più chiare
        rumore = self.n["radure"](s.x, s.z)
        dentro = liscio(0.30, 0.55, s.palmeto)
        if dentro.max() > 0.0:
            v, orlo = self.appezzamenti(s.x, s.z)
            incolto = dentro * (v < 0.17)
            prato = dentro * ((v >= 0.17) & (v < 0.29))
            buco = dentro * liscio(1.05, 1.22, rumore) * (incolto <= 0.0)
            prato = np.maximum(prato, buco)
            sentiero = dentro * liscio(7.0 + mezzo, 3.0, orlo) * min(1.0, 9.0 / (mezzo + 5.0))
            # gli appezzamenti restano distinguibili anche da lontano: tinte un poco diverse
            s.c = s.c * (1.0 + dentro * (0.40 * (v - 0.5) + 0.05 * s.fine))[..., None]
            s.c = sopra(s.c, self.tinta(s, "foresta", "foresta2", liscio(-0.8, 0.9, s.fine + 0.5 * s.minuto)), incolto * 0.85)
            s.c = sopra(s.c, self.tinta(s, "erba", "kunai_secca", liscio(-0.7, 0.9, s.fine + 0.7 * s.minuto)), prato * 0.8)
            s.c = sopra(s.c, colore(*self.t["terra"]), sentiero * 0.75)
            s.chiome = s.chiome * (1.0 - prato) + 0.08 * prato
            s.chiome = s.chiome * (1.0 - incolto) + 0.80 * incolto
            s.bosco = s.bosco * (1.0 - incolto) + 0.80 * incolto
            s.erbalta = np.maximum(s.erbalta, prato * (sentiero < 0.3))
            s.chiome *= 1.0 - 0.8 * sentiero
            s.erbalta *= 1.0 - sentiero
            s.palmeto = np.where((incolto > 0.5) | (prato > 0.5) | (sentiero > 0.45), 0.0, s.palmeto)
        # radure nel bosco: erba e terra al posto delle chiome (non nella savana, che è già a macchie, né sulle pareti)
        radura = (liscio(self.RADURE, self.RADURE + 0.22, rumore) * liscio(0.55, 0.75, s.chiome) * (s.palmeto < 0.3)
                  * (s.erbalta < 0.3) * liscio(0.75, 0.55, s.pend))
        # le radure stanno a gruppi, con lunghi tratti di bosco fitto in mezzo: sparse dappertutto dall'alto sembrano macchie di malattia
        radura *= liscio(-0.1, 0.7, self.n["radure"](s.x * 0.23 + 911.0, s.z * 0.23 - 377.0))
        if radura.max() > 0.0:
            erba = self.tinta(s, "erba", "erba2", liscio(-0.7, 0.9, s.minuto + 0.5 * s.fine))
            erba = sopra(erba, colore(*self.t["terra"]), liscio(0.7, 1.7, s.fine - 0.6 * s.minuto) * 0.5)
            s.c = sopra(s.c, erba, radura * 0.68)      # non del tutto erba: da lontano resta un verde vicino al bosco
            s.chiome *= 1.0 - radura
            s.bosco = s.bosco * (1.0 - radura)
            s.erbalta = np.maximum(s.erbalta, radura * liscio(0.2, 1.1, s.fine + 0.4 * s.minuto))

    def strato_mangrovia(self, s):
        """Rive basse e fangose: alberi scuri fino nell'acqua, niente spiaggia."""
        s.mangrovia = self.dentro(s, "mangrovia", 60.0, 50.0) * liscio(7.0, 2.5, s.h)
        c = self.tinta(s, "mangrovia", "fango", liscio(0.9, 1.9, s.minuto + 0.4 * s.fine) * 0.7)
        s.c = sopra(s.c, c, s.mangrovia)
        s.chiome = np.maximum(s.chiome, s.mangrovia * 0.85)

    def strato_fiumi(self, s):
        if self.fiumi is None:
            return
        albero, mezze = self.fiumi
        # la corrente serpeggia: si sposta il punto, non la linea
        p = np.stack([s.x + 26.0 * self.n["storto_x"](s.x * 6.0, s.z * 6.0) + 6.0 * s.minuto,
                      s.z + 26.0 * self.n["storto_z"](s.x * 6.0, s.z * 6.0)], -1)
        dist, quale = albero.query(p, distance_upper_bound=220.0)
        fuori = quale >= len(mezze)
        dist = np.where(fuori, 1e6, dist).astype(np.float32)
        mezza = np.where(fuori, 1.0, mezze[np.minimum(quale, len(mezze) - 1)]).astype(np.float32)
        orlo = max((s.x[0, 1] - s.x[0, 0]) * 0.5, 3.0)
        ghiaia = liscio(mezza * 2.2 + 4.0, mezza * 1.3, dist + 0.3 * mezza * s.fine) * liscio(-0.3, 1.0, s.fine + 0.6 * s.minuto) * (mezza > 9.0)
        acqua = liscio(mezza + orlo, mezza - orlo, dist) * liscio(0.6, 5.0, mezza)
        s.acqua = np.maximum(acqua, ghiaia)
        if self.GALLERIA > 0.0:                      # nelle piane coltivate gli alberi restano lungo l'acqua
            riva = liscio(self.GALLERIA, 0.35 * self.GALLERIA, dist - mezza + 0.35 * self.GALLERIA * (s.fine + s.minuto)) * liscio(12.0, 40.0, s.d)
            s.c = sopra(s.c, self.tinta(s, "foresta", "chiara", liscio(-0.6, 1.0, s.minuto)), riva * 0.9)
            s.chiome = np.maximum(s.chiome, riva * 0.85)
            s.coltura = s.coltura * (riva < 0.3)
        s.c = sopra(s.c, colore(*self.t["ghiaia"]), ghiaia * 0.8)
        s.c = sopra(s.c, colore(*self.t["fiume"]), acqua * 0.95)
        libero = 1.0 - np.maximum(acqua, ghiaia)
        for nome in ("chiome", "palmeto", "erbalta", "bosco", "mangrovia"):
            setattr(s, nome, getattr(s, nome) * libero)
        s.coltura = s.coltura * (libero > 0.5)
        s.strada = np.where(acqua > 0.3, -50.0, s.strada).astype(np.float32)

    def strato_strade(self, s):
        for mezza, punti in self.STRADE.values():
            dist = spezzata(s.x + 7.0 * s.minuto, s.z + 7.0 * s.fine, punti, 80.0)
            s.strada = np.maximum(s.strada, np.maximum(mezza - dist, -50.0))
        s.strada = np.where(s.d > 12.0, s.strada, -50.0).astype(np.float32)

    def strato_paesi(self, s):
        for px, pz, r, pieno in self.PAESI:
            s.paese = np.maximum(s.paese, liscio(r, r * 0.45, np.hypot(s.x - px, s.z - pz) + 0.25 * r * s.fine) * pieno)
        s.paese = (s.paese * liscio(10.0, 40.0, s.d)).astype(np.float32)
        if not s.paese.any():
            return
        # case da una ventina di metri l'una con orti e alberi in mezzo, in isolati un poco storti; più rade verso il bordo
        u, v = s.x * 0.94 + s.z * 0.34 + 9.0 * s.fine, -s.x * 0.34 + s.z * 0.94 + 9.0 * s.minuto
        i, j = np.floor(u / 24.0).astype(np.int64), np.floor(v / 19.0).astype(np.int64)
        r = self.sorte[np.mod(i * 7919 + j * 104729, 4096)]
        via = (np.mod(i, 5) == 0) | (np.mod(j, 7) == 0)
        case = self.tinta(s, "foresta", "erba", liscio(0.25, 0.75, r[..., 1]))
        case = sopra(case, sopra(self.tinta(s, "tetto2", "tetto", r[..., 2]), colore(*self.t["terra2"]), 0.35 * r[..., 3]),
                     (r[..., 0] < 0.55 * np.clip(s.paese * 1.6, 0.0, 1.0)) * 0.9)
        case = sopra(case, colore(*self.t["terra"]), via * 0.7)
        s.c = sopra(s.c, case, s.paese)
        s.chiome = s.chiome * (1.0 - s.paese) + 0.35 * s.paese
        s.coltura = s.coltura * (s.paese < 0.2)
        s.palmeto *= 1.0 - s.paese
        s.erbalta *= 1.0 - s.paese

    def spiazzi(self):
        """Dove non cresce niente (centro, rotta, mezzo lungo, mezzo largo): di solito tutto ciò che è spianato."""
        return [v[:4] for v in self.SPIANATE]

    def strato_prati(self, s):
        """Campi d'aviazione: erba rasa e terra pestata attorno alle piste."""
        prati = np.zeros(s.x.shape, np.float32)
        for centro, rotta, lungo, largo in self.spiazzi():
            prati = np.maximum(prati, liscio(-70.0, 25.0, rettangolo(s.x, s.z, centro, verso(rotta), lungo, largo)
                                             + 50.0 * s.fine + 22.0 * s.minuto))
        prati *= liscio(8.0, 40.0, s.d)
        erba = self.tinta(s, "erba", "erba2", liscio(-0.5, 0.9, s.fine))
        nuda = liscio(0.2, 1.3, s.minuto + 0.6 * s.fine) * 0.75
        if self.KUNAI_VIVO > 0.0:                    # chiazze pestate a orli sfrangiati, non una macchia sola
            orlo = self.n["orlo"](s.x + 700.0, s.z)
            nuda = liscio(0.75, 1.15, 0.8 * orlo + 0.35 * s.minuto) * 0.6
            erba = sopra(erba, colore(*self.t["erba_fresca"]), liscio(0.55, 0.95, self.n["orlo"](s.x, s.z + 900.0) - 0.3 * orlo) * 0.45)
        erba = sopra(erba, self.tinta(s, "terra", "terra2", liscio(-0.6, 0.8, s.minuto)), nuda)
        s.c = sopra(s.c, erba, prati)
        for nome in ("chiome", "palmeto", "erbalta", "bosco", "mangrovia", "paese"):
            setattr(s, nome, getattr(s, nome) * (1.0 - prati))
        s.coltura = s.coltura * (prati < 0.1)
        s.strada = np.where(prati > 0.6, np.minimum(s.strada, 3.0), s.strada).astype(np.float32)
        s.prati = prati

    CRATERI = 0.55                               # quante celle di 34 metri hanno un cratere, dentro le zone «crateri»
    ORLO = 0.05                                  # parte del lato di un'area fitta che sfuma nei colori attorno
    CRATERI_SPOGLIANO = 0.75                     # quanta vegetazione tolgono i bombardamenti dove ci sono i crateri

    def strato_crateri(self, s):
        """Terreno battuto da settimane di bombe: buche con l'orlo chiaro e il fondo scuro. La pista resta riparata."""
        w = self.dentro(s, "crateri", 60.0, 60.0)
        if not w.any():
            return
        libera = np.ones(s.x.shape, np.float32)
        for p in self.PISTE:
            libera *= liscio(2.0, 10.0, -rettangolo(s.x, s.z, p["centro"], p["direzione"], p["lunghezza"] / 2, p["larghezza"] / 2))
        orlo = max((s.x[0, 1] - s.x[0, 0]) * 0.5, 1.0)
        s.c = sopra(s.c, self.tinta(s, "terra", "terra2", liscio(-0.6, 0.8, s.minuto)), w * libera * liscio(-0.6, 0.9, s.fine + 0.6 * s.minuto) * 0.6)
        i, j = np.floor(s.x / 34.0).astype(np.int64), np.floor(s.z / 34.0).astype(np.int64)
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                r = self.sorte[np.mod((i + di) * 7919 + (j + dj) * 104729 + 57, 4096)]
                raggio = 3.5 + 9.0 * r[..., 2] ** 3
                q = np.hypot(s.x - (i + di + r[..., 0]) * 34.0, s.z - (j + dj + r[..., 1]) * 34.0)
                c = w * libera * (r[..., 3] < self.CRATERI) * min(4.0 / orlo, 1.0)
                s.c = sopra(s.c, colore(*self.t["terra"]) * 1.12, c * liscio(raggio * 1.7 + orlo, raggio * 1.1, q) * 0.8)
                s.c = sopra(s.c, colore(*self.t["terra2"]) * 0.62, c * liscio(raggio + 0.5 * orlo, raggio * 0.45, q) * 0.85)
        for nome in ("chiome", "palmeto", "erbalta", "bosco", "paese"):
            setattr(s, nome, getattr(s, nome) * (1.0 - self.CRATERI_SPOGLIANO * w))

    SPIAGGIA = 26.0                              # larghezza media della sabbia, metri

    def strato_rive(self, s):
        k = self.SPIAGGIA
        spiaggia = liscio(k * 1.5, k * 0.6, s.d + 0.45 * k * s.minuto + 0.4 * k * s.medio) * liscio(8.0, 3.5, s.h) * (s.d > -40.0)
        spiaggia = spiaggia * (1.0 - s.mangrovia) * (1.0 - liscio(0.35, 0.7, s.pend))
        c = self.tinta(s, "sabbia", "sabbia2", liscio(-0.3, 1.2, s.minuto))
        s.c = sopra(s.c, c, spiaggia)
        for nome in ("chiome", "palmeto", "erbalta"):
            setattr(s, nome, getattr(s, nome) * (1.0 - spiaggia))
        s.coltura = s.coltura * (spiaggia < 0.2)
        s.spiaggia = spiaggia
        # sott'acqua il colore della riva (il terreno non si vede oltre i 75 cm)
        s.c = sopra(s.c, colore(132, 130, 100), liscio(0.0, -24.0, s.d))
        s.c = sopra(s.c, self.tinta(s, "terra", "terra2", liscio(-0.6, 0.9, s.minuto)), liscio(-4.0, 4.0, s.strada) * 0.92)

    # ---------------------------------------------------------------- piante vere, solo nelle aree fitte
    PALME_IN_RIVA = 0.35                         # da questo valore del rumore in su, sulla riva crescono palme

    def piante(self, x, z, chiome, coltura, strada, boscaglia, paese, palmeto, erbalta):
        d = self.costa(x, z)
        pend = self.pendenza(x, z)
        caso = Campo(self.SEME + 31, 700, n=512, beta=1.2, minimo=4.0, massimo=60)(x, z)
        rocce = Campo(self.SEME + 33, 900, n=512, beta=0.9, minimo=3.0, massimo=40)(x, z)
        q = np.zeros(x.shape, np.uint8)
        q[paese > 0.3] = PAESE
        q[(erbalta > 0.55) & (caso > -1.2)] = KUNAI
        q[(boscaglia > 0.5) & (chiome > 0.35)] = BOSCAGLIA
        q[(chiome > 0.66) & (pend < 0.95)] = FORESTA
        q[(coltura > 0.9) & (strada < -7.0)] = CANNA
        q[palmeto > 0.6] = PALMETO
        q[(d > 10.0) & (d < 70.0) & (caso > self.PALME_IN_RIVA) & (palmeto < 0.5) & (pend < 0.4)] = PALME
        q[(pend > 0.55) & (rocce > 0.7)] = ROCCE                        # pendii nudi: pietre al posto degli alberi
        q[(d < 10.0) | (strada > -4.0)] = NIENTE
        q[(d > 2.0) & (d < 14.0) & (rocce > 1.8) & (strada < -4.0)] = ROCCE      # qualche tratto di riva ha i suoi sassi
        for centro, rotta, lungo, largo in self.spiazzi():
            q[rettangolo(x, z, centro, verso(rotta), lungo, largo) > -8.0] = NIENTE
        for p in self.PISTE:
            q[rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2, p["larghezza"] / 2) > -35.0] = NIENTE
        return q

    CASE = ""                                    # il .glb delle case vere da spargere nei paesi, se la mappa le ha
    CENTRO = ""                                  # e quello dei palazzi in muratura per la zona «uffici»

    def case(self):
        """Scrive gli isolati di case vere e dice a isole.json che cosa ha scritto; niente se la mappa non ne ha."""
        return None

    ALBERI_ALMENO = 0.0                          # fin dove si vedono almeno gli alberi lontani: per un'isola piccola che si guarda tutta da fuori
    ALBERI_ENTRO = None                          # metri dallo zero: oltre, su una mappa molto larga, niente alberi veri (si vola entro 30 km)
    GRANA_LONTANA = None                         # (raggio, pianura, monti): oltre `raggio` metri le quote vanno a passi più grossi

    def grana_quote(self):
        """A passi di quanti metri si scrivono le quote: 10 cm, ma su una mappa molto larga il fondo non li mostra e pesa."""
        if self.GRANA_LONTANA is None:
            return 0.1
        raggio, pianura, monti = self.GRANA_LONTANA
        x, z = self.centri(self.X0, self.Z0, self.PASSO, self.N)
        g = np.where(np.hypot(x, z) < raggio, 0.1, np.where(self.h > 150.0, monti, pianura))
        return np.where((self.h > 150.0) & (g < 0.5), 0.5, np.where(np.abs(self.h) < 2.0, 0.1, g))      # la riva resta fine

    # ---------------------------------------------------------------- uscite
    def cuoci(self):
        self.dati = QUI.parent / "dati" / self.ID
        self.dati.mkdir(parents=True, exist_ok=True)
        MAPPE.mkdir(parents=True, exist_ok=True)
        if self.ANSE_STRADE > 0.0:                   # una volta sola, prima di tutto: disegno, mappa e gioco leggono la stessa linea
            self.STRADE = {nome: (mezza, serpeggia(punti, self.ANSE_STRADE)) for nome, (mezza, punti) in self.STRADE.items()}
        self.prepara()
        # la mappa del contratto, a passi di 10 cm (comprime meglio in git): da qui in poi tutti leggono quella
        campo = self.QUOTA_MAX - self.QUOTA_MIN
        g = self.grana_quote()
        interi = np.round((np.round(self.h / g) * g - self.QUOTA_MIN) / campo * 65535.0).astype("<u2")
        scrivi(MAPPE / (self.ID + ".bin"), interi)
        self.h = (self.QUOTA_MIN + interi.astype(np.float32) / 65535.0 * campo).astype(np.float32)
        self._legge_quote()
        self.prepara_suolo()

        c, chiome, coltura, orient, *altro = self._a_fasce(self.X0, self.Z0, self.PASSO / 2, self.N * 2)
        largo = _media(c, 2)
        k = self.N * 2 // self.MASCHERA_N
        m_largo = maschera(_media(chiome, k), _media(coltura, k), orient[k // 2::k, k // 2::k],
                           np.full((self.MASCHERA_N, self.MASCHERA_N), -50.0))
        # gli alberi fuori dalle aree fitte: un codice per punto della mappa, l'infittimento lo fa vegetazione_alta.gd
        x, z = (v[::2, ::2] for v in self.centri(self.X0, self.Z0, self.PASSO / 2, self.N * 2))
        alberi = self.piante(x, z, *(v[::2, ::2] for v in (chiome, coltura, *altro)))
        if self.ALBERI_ENTRO is not None:
            alberi[np.hypot(x, z) > self.ALBERI_ENTRO] = NIENTE
        scrivi(self.dati / "piante_largo.bin", alberi)
        del c, chiome, coltura, orient, altro, x, z
        aree, fatte = {}, []
        for nome, (x0, z0, n, passo, *larga) in self.AREE.items():       # una quinta voce = area larga: solo colori, maschera a metà
            c, chiome, coltura, orient, strada, boscaglia, paese, palmeto, erbalta = self._a_fasce(x0, z0, passo, n)
            c = self._sfuma_orlo(c, x0, z0, n, passo, largo, fatte)
            fatte.append((x0, z0, n * passo, c))
            self._salva("albedo_" + nome, c, perdita=True)
            if larga:
                strada = np.minimum(strada, 8.0)
                self._salva("maschera_" + nome, maschera(_media(chiome, 2), _media(coltura, 2), orient[::2, ::2], _media(strada, 2)))
            else:
                self._salva("maschera_" + nome, maschera(chiome, coltura, orient, strada))
            lato = int(round(n * passo / self.PASSO))
            i, j = int(round((x0 - self.X0) / self.PASSO)), int(round((z0 - self.Z0) / self.PASSO))
            largo[j:j + lato, i:i + lato] = np.asarray(Image.fromarray(c).resize((lato, lato), Image.BOX))
            aree[nome] = {"x0": x0, "z0": z0, "lati": [n, n], "passo": passo}
            if larga:
                aree[nome]["piante"] = False
                continue
            x, z = self.centri(x0, z0, passo, n)
            scrivi(self.dati / ("piante_" + nome + ".bin"), self.piante(x, z, chiome, coltura, strada, boscaglia, paese, palmeto, erbalta))
        self._salva("albedo_largo", np.round(largo).astype(np.uint8), perdita=True)
        self._salva("maschera_largo", m_largo)
        self._salva("normali_largo", self._normali())
        scrivi(self.dati / "fondale.bin", self._fondale())
        scrivi(self.dati / "albero.bin", self._albero())
        info = {"nota": f"Scritto da isole/cuoci/cuoci_{self.ID}.py: non modificare a mano.", "aree": aree,
                "fondale": {"lati": [self.FONDALE_N, self.FONDALE_N]}, "albero": {"livelli": self.LIVELLI, "celle": CELLE, "unita": self.unita_albero()},
                "orizzonte": {"azimut": self.SOLE_AZIMUT, "massimo": ORIZZONTE_MASSIMO}, "terra": list(self.TERRA_STRADE), "foresta": list(self.TONO_FORESTA), "piante_largo": self.N}
        if self.ALBERI_ALMENO > 0.0:
            info["alberi_almeno"] = self.ALBERI_ALMENO
        case = self.case()
        if case:
            info["case"] = case
        (self.dati / "isole.json").write_text(json.dumps(info, indent=1) + "\n")
        self._json()

    def _sfuma_orlo(self, c, x0, z0, n, passo, largo, fatte):
        """Un'area fitta finiva con un taglio dritto (la città di Tokyo): verso l'orlo prende i colori di ciò che ha attorno."""
        lato, tela, tx, tz, tp = n * passo, np.round(largo).astype(np.uint8), self.X0, self.Z0, self.PASSO
        for ax, az, al, ac in fatte:                 # se sta dentro un'area già fatta, attorno ha quella e non il largo
            if ax <= x0 and az <= z0 and ax + al >= x0 + lato and az + al >= z0 + lato:
                tela, tx, tz, tp = ac, ax, az, al / ac.shape[0]
        i, j = (x0 - tx) / tp, (z0 - tz) / tp
        fuori = np.asarray(Image.fromarray(tela).resize((n, n), Image.BILINEAR, box=(i, j, i + lato / tp, j + lato / tp)), np.float32)
        x, z = self.centri(x0, z0, passo, n)
        orlo = np.minimum(np.minimum(x - x0, x0 + lato - x), np.minimum(z - z0, z0 + lato - z))
        quanto = self.ORLO * lato
        for p in self.PISTE:
            px, pz = p["centro"]
            dentro = min(px - x0, x0 + lato - px, pz - z0, z0 + lato - pz) - p["lunghezza"] / 2
            if -p["lunghezza"] / 2 < dentro < quanto:
                print(f"ATTENZIONE: la pista {p['nome']} è a {dentro:.0f} m dall'orlo dell'area, sfumato per {quanto:.0f}")
        w = np.maximum(liscio(quanto, 0.2 * quanto, orlo + 0.3 * quanto * np.clip(self.nr["riva"](x, z), -1.5, 1.5)), liscio(0.15 * quanto, 0.0, orlo))
        return np.round(sopra(c, fuori, w)).astype(np.uint8)

    def _json(self):
        q = lambda x, z: round(float(max(self.q(np.array([x], float), np.array([z], float))[0], 0.0)), 1)
        punti = {nome: [x, q(x, z), z] for nome, (x, z) in self.PUNTI.items()}
        mappa = {"id": self.ID, "nome": self.NOME, "tipo": "alta", "rettangolo": [self.X0, self.Z0, self.LATO, self.LATO],
                 "passo": self.PASSO, "lati": [self.N, self.N], "quota_min": self.QUOTA_MIN, "quota_max": self.QUOTA_MAX,
                 "file": self.ID + ".bin", "origine": {"lat": self.LAT, "lon": self.LON},
                 "nota": "x est, z sud, metri. Quota = quota_min + u16/65535 * (quota_max - quota_min). " + self.FONTI
                         + "; piste, strade e coltivi di allora ricostruiti [DA VERIFICARE].",
                 "piste": self.PISTE, "punti": punti, "strade": {k: [list(p) for p in v[1]] for k, v in self.STRADE.items()},
                 "da_verificare": self.DA_VERIFICARE}
        if self.CASE:
            mappa["case"] = [self.CASE] + ([self.CENTRO] if self.CENTRO else [])      # i modelli che servono con la mappa (nel browser arrivano con lei: Pacchetti)
        (MAPPE / (self.ID + ".json")).write_text(json.dumps(mappa, indent=1, ensure_ascii=False) + "\n")
        for nome, v in punti.items():
            x, z = np.array([v[0]], float), np.array([v[2]], float)
            print(f"{nome:16s} {v}  quota vera {self.q(x, z)[0]:.1f}  dalla costa {self.costa(x, z)[0]:.0f}")
        for p in self.PISTE:
            x, z = np.array([p["centro"][0]]), np.array([p["centro"][1]])
            print(f"pista {p['nome']:16s} centro {p['centro']} quota {self.q(x, z)[0]:.1f} costa {self.costa(x, z)[0]:.0f}")

    def _salva(self, nome, a, perdita=False):
        im = Image.fromarray(a)
        via = self.dati / (nome + ".webp")
        if perdita:
            im.save(via, quality=90, method=5)
        else:
            im.save(via, lossless=True, quality=90, method=4, exact=True)
        f = self.dati / (nome + ".webp.import")
        if not f.exists():
            f.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n'
                         f'compress/high_quality={"false" if perdita else "true"}\nmipmaps/generate=true\n'
                         'detect_3d/compress_to=0\nprocess/fix_alpha_border=false\n')

    def _a_fasce(self, x0, z0, passo, n, fascia=128):
        """A strisce di righe, sui processori che ci sono: il risultato non dipende da quanti sono."""
        lavori = [(x0, z0, passo, n, j, min(j + fascia, n)) for j in range(0, n, fascia)]
        global _MAPPA
        _MAPPA = self
        with mp.get_context("fork").Pool(min(4, os.cpu_count() or 1)) as giro:
            pezzi = giro.map(_striscia, lavori, chunksize=1)
        return tuple(np.concatenate(p) for p in zip(*pezzi))

    def _orizzonte(self):
        """L'angolo sopra cui deve stare il sole per vedere ogni punto (per le ombre delle creste)."""
        a = np.radians(self.SOLE_AZIMUT)
        dx, dz = np.sin(a), -np.cos(a)
        alto = np.zeros(self.h.shape, np.float32)
        distanza = self.PASSO * 1.5
        while distanza < 8000.0:
            oltre = ndimage.shift(self.h, (-dz * distanza / self.PASSO, -dx * distanza / self.PASSO), order=1, mode="nearest")
            alto = np.maximum(alto, (oltre - self.h) / distanza)
            distanza = distanza * 1.13 + 8.0
        return np.arctan(np.maximum(alto, 0.0))

    def _normali(self):
        passo = self.LATO / self.NORMALI_N
        x, z = self.centri(self.X0, self.Z0, passo, self.NORMALI_N)
        e = self.PASSO * 0.75
        hx = (self.q(x + e, z) - self.q(x - e, z)) / (2 * e)
        hz = (self.q(x, z + e) - self.q(x, z - e)) / (2 * e)
        lun = np.sqrt(hx * hx + hz * hz + 1.0)
        ombra = Griglia(self._orizzonte(), self.X0, self.Z0, self.PASSO)(x, z) / ORIZZONTE_MASSIMO
        return np.stack([byte(0.5 - hx / lun * 0.5), byte(0.5 - hz / lun * 0.5), byte(ombra)], -1)

    def unita_albero(self):
        """I numeri dell'albero stanno in 16 bit: in decimetri arrivano a 3.276 m, un monte più alto li fa diventare negativi."""
        return 0.1 if self.h.max() < 3270.0 else 0.2

    def _albero(self):
        """Per ogni riquadro: quota minima, massima ed errore (quanto il riquadro disegnato con CELLE celle si allontana
        dalle quote vere). In `unita_albero` metri, livello per livello, righe da nord."""
        uscita = []
        volte = 1.0 / self.unita_albero()
        for liv in range(self.LIVELLI):
            quanti = 1 << liv
            campioni = self.N // quanti
            cella = self.LATO / quanti / CELLE
            x, z = np.meshgrid(self.X0 + np.arange(quanti * CELLE + 1) * cella, self.Z0 + np.arange(quanti * CELLE + 1) * cella)
            vertici = self.q(x, z)
            u = (np.arange(self.N) + 0.5) * self.PASSO / cella
            ricostruita = ndimage.map_coordinates(vertici, np.meshgrid(u, u, indexing="ij"), order=1)
            a_nodi = lambda m: m.reshape(quanti, campioni, quanti, campioni)
            uscita.append(np.stack([np.floor(a_nodi(self.h).min(axis=(1, 3)) * volte), np.ceil(a_nodi(self.h).max(axis=(1, 3)) * volte),
                                    np.ceil(a_nodi(np.abs(self.h - ricostruita)).max(axis=(1, 3)) * volte)], -1).astype("<i2").ravel())
        return np.concatenate(uscita)

    def _fondale(self):
        """Per il mare: quota, distanza dalla riva, corallo e mare aperto davanti (vedi rumore.fondale_byte)."""
        passo = self.LATO / self.FONDALE_N
        x, z = self.centri(self.X0, self.Z0, passo, self.FONDALE_N)
        h, d = self.q(x, z), self.costa(x, z)
        corallo = np.clip(self.corallo(x, z, np.maximum(-d, 0.0)), 0, 1)
        fuori = -d
        if self.BARRIERE:                            # sulla cresta della scogliera l'onda si rompe come su una riva
            fuori = np.where(d < 0.0, np.minimum(fuori, 4.0 + 160.0 * self.barriera(x, z)), fuori)
        return fondale_byte(h, fuori, corallo, passo, porto=self.in_porto(x, z) > 0.3)


_MAPPA = None


def _striscia(lavoro):
    x0, z0, passo, n, da, a = lavoro
    x, z = _MAPPA.centri(x0, z0, passo, n, slice(da, a))
    return _MAPPA.suolo(x, z)


def _media(a, k):
    s = a.shape
    return a.reshape((s[0] // k, k, s[1] // k, k) + s[2:]).mean(axis=(1, 3))


def byte(a):
    return np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)


def maschera(chiome, coltura, orient, strada):
    """R strade (0,5 = bordo, ±16 m), G chiome, B coltura (0,5 ananas, 1 canna), A verso delle file / 180°."""
    return np.stack([byte(0.5 + strada / 32.0), byte(chiome), byte(coltura), byte(orient / np.pi)], -1)


def scrivi(via, dati):
    with open(via, "wb") as grezzo, gzip.GzipFile(filename="", fileobj=grezzo, mode="wb", compresslevel=9, mtime=0) as f:
        f.write(np.ascontiguousarray(dati).tobytes())
