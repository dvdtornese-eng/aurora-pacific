"""Cuoce l'atollo di Midway com'era il 4 giugno 1942: quote, piste, strade, maschere del terreno, mappa del fondale per
il mare e posti delle piante. Legge solo midway_contorni.json: non serve rete. Seme fisso: stessi byte a ogni giro.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_midway.py     (meno di un minuto)
Scrive:  dati/mappe/midway.json + midway.bin   (le quote che leggono anche la simulazione e il disegno)
         isole/dati/midway/*.bin               (dettaglio delle isole, fondale del mare, piante; compressi con gzip)
Coordinate: x est, z sud (nord = -z), metri, mare a 0; origine 28,2075 N 177,35 O.
Nel json ci sono anche «piazzole» (centro x quota z, verso d'uscita, se ha il terrapieno), «postazioni» e «trincee»."""
import gzip
import json
import pathlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

from rumore import Campo, fondale_byte, liscio

QUI = pathlib.Path(__file__).resolve().parent
GIOCO = QUI.parent.parent
MAPPE = GIOCO / "dati" / "mappe"
DATI = QUI.parent / "dati" / "midway"

# --- misure comuni ----------------------------------------------------------------------------------------------
X0, Z0, LATO = -7300.0, -9500.0, 12800.0          # il rettangolo della mappa (tutto l'atollo e la scarpata)
PASSO = 8.0
QUOTA_MIN, QUOTA_MAX = -60.0, 20.0
FONDALE_N = 1024                                  # mappa per il mare: 12,5 m per punto
# riquadri di dettaglio delle isole (x0, z0, colonne, righe) a 2 m per punto
PASSO_ISOLA = 2.0
RIQUADRI = {"sand": (-3820.0, -1140.0, 1280, 1200), "eastern": (780.0, -1210.0, 1024, 856), "spit": (-250.0, -160.0, 296, 320)}

# --- l'atollo ---------------------------------------------------------------------------------------------------
ATOLLO_C = (-900.0, -3200.0)
RAGGIO = 5300.0
# canale dragato: entra da sud fra Sand ed Eastern, fondo 9 m, largo 91 m
CANALE = [(-640, 3000), (-620, 1500), (-650, 200), (-730, -800), (-900, -1500)]
CANALE_MEZZO, CANALE_QUOTA = 45.5, -9.0

# --- Eastern: tre piste d'asfalto di 300 piedi, lunghe 5.300, 4.500 e 3.250 piedi [orientamenti DA VERIFICARE] ----
PISTA_LARGA, PISTA_QUOTA = 91.0, 3.0


def _pista(nome, p0, direzione, t, lunga):
    d = np.array(direzione, float)
    d /= np.linalg.norm(d)
    c = np.array(p0, float) + d * t
    return {"nome": nome, "centro": [round(float(c[0]), 1), round(float(c[1]), 1)],
            "direzione": [round(float(d[0]), 5), round(float(d[1]), 5)], "lunghezza": lunga, "larghezza": PISTA_LARGA,
            "quota": PISTA_QUOTA}


PISTE = [_pista("sud", (1872, 75), (0.998, -0.060), 0.0, 1615.0), _pista("nordovest", (1029, 35), (0.771, -0.637), 690.0, 1372.0),
         _pista("est", (2111, -994), (0.370, 0.929), 640.0, 990.0)]

# --- Sand: idroscalo a sud-est (nessuna pista asfaltata il 4 giugno 1942) --------------------------------------
HANGAR = np.array([-2513.0, 179.0])
LUNGO_RIVA = np.array([0.842, -0.540])            # la riva di sud-est corre da sud-ovest a nord-est
VERSO_MARE = np.array([0.540, 0.842])
COLLINA = (-2900.0, -430.0, 9.9, 115.0)           # la collinetta di 42 piedi (12,8 m in cima)

PUNTI = {                                         # nome: (x, z, raggio spianato)
    "hangar": (-2513, 179, 55), "serbatoi": (-3169, 973, 60), "deposito": (-3402, -171, 60),
    "centrale": (2200, -250, 45), "mensa": (2050, -700, 45), "comando": (1850, -400, 45),
}

STRADE = [  # corallo battuto, larghe 7 m
    [(-2513, 179), (-2700, 400), (-2950, 720), (-3169, 973)],
    [(-2513, 179), (-2850, 60), (-3150, -130), (-3402, -171)],
    [(-2513, 179), (-2150, 90), (-1750, -130), (-1620, -460), (-2000, -700), (-2560, -730), (-3100, -520), (-3402, -171),
     (-3460, 380), (-3169, 973)],
    [(-2850, 60), (-2900, -250), (-2900, -430)],
    [(1850, -400), (1960, -550), (2050, -700)],
    [(2050, -700), (2150, -470), (2200, -250)],
    [(2200, -250), (2010, -330), (1850, -400)],
    [(1850, -400), (1760, -200), (1690, 30)],
    [(2200, -250), (2330, -300), (2385, -330)],
]
# piazzole di dispersione degli aerei a Eastern: (indice della pista, distanza lungo la pista dal centro, lato, scostamento)
PIAZZOLE = [(0, -470, -1, 95), (0, -320, -1, 100), (0, 180, -1, 95), (0, 330, -1, 100), (0, 470, -1, 92),
            (1, -260, 1, 92), (1, -110, 1, 98), (1, 190, 1, 92), (2, -170, 1, 92), (2, 40, 1, 98), (2, 210, 1, 92),
            (0, -620, -1, 150), (0, -130, -1, 165), (0, 90, -1, 100), (0, 610, -1, 130), (1, -420, 1, 105), (1, 40, 1, 160),
            (1, 340, 1, 110), (2, -330, 1, 105), (2, -60, 1, 165), (2, 340, 1, 100), (1, -40, -1, 110), (0, -300, -1, 215)]
# --- il campo «usato»: lavori di terra (quote vere, scritti anche nel json perché ci si posino aerei e cannoni) ----------
PIAZZOLA_R = 17.0
# terrapieno a U attorno a una piazzola: raggio della cresta, mezza base, altezza (m)
TERRAPIENO_R, TERRAPIENO_MEZZO, TERRAPIENO_ALTO = 25.0, 7.0, 2.2
# postazione di sacchi (cannoni e mitragliere): raggio dell'anello, mezza base, altezza
POSTAZIONE_R, POSTAZIONE_MEZZO, POSTAZIONE_ALTA = 5.5, 3.0, 1.0
TRINCEA_FONDA = 0.9


def griglia(x0, z0, passo, nx, nz):
    return np.meshgrid(x0 + (np.arange(nx) + 0.5) * passo, z0 + (np.arange(nz) + 0.5) * passo)


def segmento(x, z, a, b):
    ax, az = a
    dx, dz = b[0] - ax, b[1] - az
    t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
    return np.hypot(x - ax - dx * t, z - az - dz * t)


def spezzata(x, z, p):
    d = np.full(x.shape, 1e9)
    for a, b in zip(p[:-1], p[1:]):
        d = np.minimum(d, segmento(x, z, a, b))
    return d


def rettangolo(x, z, centro, direzione, mezzo_lungo, mezzo_largo):
    """Distanza con segno da un rettangolo girato: positiva dentro."""
    px, pz = x - centro[0], z - centro[1]
    u = np.abs(px * direzione[0] + pz * direzione[1]) - mezzo_lungo
    v = np.abs(-px * direzione[1] + pz * direzione[0]) - mezzo_largo
    fuori = np.hypot(np.maximum(u, 0.0), np.maximum(v, 0.0))
    return -(fuori + np.minimum(np.maximum(u, v), 0.0))


def su_pista(x, z, margine):
    """Distanza con segno dalla più vicina pista allargata di `margine`: positiva dentro."""
    s = np.full(x.shape, -1e9)
    for p in PISTE:
        s = np.maximum(s, rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2 + margine, p["larghezza"] / 2 + margine))
    return s


# ---------------------------------------------------------------- la distanza dalla costa delle isole
class Coste:
    """Distanza con segno (positiva a terra) dalle coste delle isole, su una griglia fine da cui poi si legge."""
    X0, Z0, PASSO, NX, NZ = -4800.0, -2100.0, 2.0, 4200, 2100

    def __init__(self):
        contorni = json.loads((QUI / "midway_contorni.json").read_text())["isole"]
        maschera = Image.new("1", (self.NX, self.NZ), 0)
        disegno = ImageDraw.Draw(maschera)
        bordi = []
        for p in contorni.values():
            disegno.polygon([((u - self.X0) / self.PASSO, (v - self.Z0) / self.PASSO) for u, v in p], fill=1)
            p = np.array(p + p[:1])
            for a, b in zip(p[:-1], p[1:]):
                k = max(int(np.hypot(*(b - a)) / 0.5), 1)
                bordi.append(a + (b - a) * (np.arange(k)[:, None] / k))
        dentro = np.array(maschera)
        d = (ndimage.distance_transform_edt(dentro) - ndimage.distance_transform_edt(~dentro)).astype(np.float32) * self.PASSO
        # vicino alla riva la distanza esatta dal contorno: niente gradini
        j, i = np.nonzero(np.abs(d) < 90.0)
        punti = np.stack([self.X0 + (i + 0.5) * self.PASSO, self.Z0 + (j + 0.5) * self.PASSO], -1)
        d[j, i] = cKDTree(np.concatenate(bordi)).query(punti)[0] * np.where(dentro[j, i], 1.0, -1.0)
        x, z = griglia(self.X0, self.Z0, self.PASSO, self.NX, self.NZ)
        # la riva vera non è liscia: insenature di decine di metri e frastagli
        d += 5.0 * Campo(11, 340)(x, z) + 1.6 * Campo(12, 90)(x, z) + 0.5 * Campo(13, 40)(x, z)
        # dove stanno le piste l'isola arriva almeno 45 m oltre il bordo dell'asfalto
        d = np.maximum(d, su_pista(x, z, 45.0).astype(np.float32))
        self.d = d.astype(np.float32)

    def __call__(self, x, z):
        u = (x - self.X0) / self.PASSO - 0.5
        v = (z - self.Z0) / self.PASSO - 0.5
        d = ndimage.map_coordinates(self.d, [v, u], order=1, mode="nearest")
        fuori = np.hypot(np.maximum(np.maximum(-u, u - self.NX + 1), 0), np.maximum(np.maximum(-v, v - self.NZ + 1), 0))
        return d - fuori * self.PASSO


def idroscalo(coste):
    """Il piazzale degli idrovolanti e lo scivolo che scende in acqua, partendo dall'hangar verso sud-est."""
    t = np.arange(0.0, 900.0, 1.0)
    p = HANGAR + t[:, None] * VERSO_MARE
    riva = float(t[np.argmax(coste(p[:, 0], p[:, 1]) < 0.0)])
    centro = HANGAR + VERSO_MARE * (riva - 88.0)
    return {"piazzale": centro, "mezzo": (120.0, 62.0), "riva": HANGAR + VERSO_MARE * riva,
            "cima": HANGAR + VERSO_MARE * (riva - 40.0), "fondo": HANGAR + VERSO_MARE * (riva + 40.0)}


# ---------------------------------------------------------------- il campo com'era occupato
def _spezza_cammino(caso, a, b, passo, storto):
    """Un sentiero da a a b: punti ogni `passo` metri, spostati di lato a caso (cammino che ondeggia)."""
    a, b = np.array(a, float), np.array(b, float)
    n = max(int(np.hypot(*(b - a)) / passo), 1)
    lato = np.array([-(b - a)[1], (b - a)[0]]) / max(np.hypot(*(b - a)), 1.0)
    punti, scosta = [], 0.0
    for k in range(n + 1):
        t = k / n
        scosta = scosta * 0.6 + float(caso.normal(0.0, storto))
        punti.append(a + (b - a) * t + lato * scosta * np.sin(np.pi * t) ** 0.5)
    return [[round(float(u), 1), round(float(v), 1)] for u, v in punti]


def ondeggia(strade, seme=81):
    """Le strade di corallo seguono il terreno: a ogni venti metri si scostano un poco dal tracciato dritto."""
    caso = np.random.default_rng(seme)
    nuove = []
    for p in strade:
        punti = []
        for a, b in zip(p[:-1], p[1:]):
            punti += _spezza_cammino(caso, a, b, 22.0, 3.0)[:-1]
        nuove.append(punti + [[float(p[-1][0]), float(p[-1][1])]])
    return nuove


def disponi(coste):
    """Piazzole di dispersione, terrapieni, postazioni, trincee, sentieri e tracce di ruote. Tutto con seme fisso."""
    caso = np.random.default_rng(604)
    uno = lambda f, p: float(f(np.array([p[0]], float), np.array([p[1]], float))[0])
    a_terra = lambda p: uno(coste, p)
    lontano_pista = lambda p: -uno(lambda x, z: su_pista(x, z, 0.0), p)
    piazzole = []
    for k, (i, lungo, lato, scosto) in enumerate(PIAZZOLE):
        pista = PISTE[i]
        c, d = np.array(pista["centro"]), np.array(pista["direzione"])
        nrm = np.array([-d[1], d[0]]) * lato
        piede = c + d * lungo
        p = piede + nrm * scosto
        if a_terra(p) < PIAZZOLA_R + 22 or lontano_pista(p) < PIAZZOLA_R + 14:
            continue
        if any(np.hypot(*(p - q["p"])) < 62.0 for q in piazzole):
            continue
        u = (piede - p) / np.linalg.norm(piede - p)
        chiude = (k % 3 != 2) and a_terra(p) > TERRAPIENO_R + 16 and lontano_pista(p) > TERRAPIENO_R + 12
        piazzole.append({"p": p, "piede": piede + nrm * 40.0, "uscita": u, "terrapieno": bool(chiude)})

    def libero(p, margine):
        return (lontano_pista(p) > margine and all(np.hypot(*(np.array(p) - q["p"])) > margine + 22 for q in piazzole)
                and all(np.hypot(p[0] - px, p[1] - pz) > r + margine for px, pz, r in PUNTI.values()))

    # lungo le rive: postazioni di sacchi e pezzi di trincea a zig-zag, a una trentina di metri dall'acqua
    postazioni, trincee = [], []
    for x0, z0, x1, z1, n_post, n_trin in ((-3700, -1000, -1350, 1150, 16, 9), (870, -1150, 2750, 360, 12, 7)):
        giri = 0
        while (n_post or n_trin) and giri < 40000:
            giri += 1
            p = np.array([caso.uniform(x0, x1), caso.uniform(z0, z1)])
            vuole = 30.0 if n_trin else 24.0
            if abs(a_terra(p) - vuole) > 4.0 or not libero(p, 28.0):
                continue
            if any(np.hypot(*(p - np.array(q))) < 130.0 for q in postazioni):
                continue
            if any(np.hypot(*(p - np.array(t[len(t) // 2]))) < 110.0 for t in trincee):
                continue
            if n_trin:
                g = np.array([a_terra(p + (8, 0)) - a_terra(p - (8, 0)), a_terra(p + (0, 8)) - a_terra(p - (0, 8))])
                g /= max(np.linalg.norm(g), 1e-6)
                lungo = np.array([-g[1], g[0]])
                punti = [p + lungo * (k - 3) * 11.0 + g * (3.5 if k % 2 else -3.5) for k in range(7)]
                if all(a_terra(q) > 17.0 and libero(q, 12.0) for q in punti):
                    trincee.append([[round(float(u), 1), round(float(v), 1)] for u, v in punti])
                    n_trin -= 1
            else:
                postazioni.append([round(float(p[0]), 1), round(float(p[1]), 1)])
                n_post -= 1
    # sentieri a piedi (nella macchia) e tracce di ruote (fra piazzole, edifici e piste)
    sentieri, tracce = [], []
    for x0, z0, x1, z1, quanti in ((-3550, -900, -1500, 1000, 26), (1000, -1050, 2550, 250, 8)):
        capi = [(px, pz) for px, pz, _ in PUNTI.values() if x0 - 150 < px < x1 + 150] + \
            [tuple(q) for q in postazioni if x0 - 100 < q[0] < x1 + 100]
        fatti = 0
        while fatti < quanti:
            a = capi[int(caso.integers(len(capi)))]
            b = (a[0] + caso.uniform(-230, 230), a[1] + caso.uniform(-230, 230))
            if a_terra(b) < 12.0 or lontano_pista(b) < 4.0:
                continue
            sentieri.append(_spezza_cammino(caso, a, b, 28.0, 6.0))
            fatti += 1
    for q in piazzole:
        # due o tre passaggi dalla pista alla piazzola, mai uguali
        for _ in range(int(caso.integers(2, 4))):
            a = q["piede"] + np.array([-q["uscita"][1], q["uscita"][0]]) * caso.uniform(-45, 45)
            tracce.append(_spezza_cammino(caso, a, q["p"] + caso.uniform(-6, 6, 2), 16.0, 2.5))
    for a, b in zip(piazzole[:-1], piazzole[1:]):
        if np.hypot(*(a["p"] - b["p"])) < 330.0:
            tracce.append(_spezza_cammino(caso, a["piede"], b["piede"], 30.0, 5.0))
    for px, pz, r in PUNTI.values():
        for _ in range(2):
            a = caso.uniform(0, 2 * np.pi)
            b = (px + np.cos(a) * (r + 60), pz + np.sin(a) * (r + 60))
            if a_terra(b) > 12.0:
                tracce.append(_spezza_cammino(caso, (px, pz), b, 18.0, 4.0))
    return {"strade": ondeggia(STRADE), "piazzole": piazzole, "postazioni": postazioni, "trincee": trincee,
            "sentieri": sentieri, "tracce": tracce}


def vicino_a(x, z, centro, raggio):
    """Maschera dei punti entro `raggio` (per non calcolare su tutta la griglia)."""
    return (np.abs(x - centro[0]) < raggio) & (np.abs(z - centro[1]) < raggio)


def distanza_cammini(x, z, cammini, raggio):
    """Distanza dalla più vicina spezzata (a pezzi: ogni tratto guarda solo i punti attorno)."""
    d = np.full(x.shape, 1e9)
    for p in cammini:
        for a, b in zip(p[:-1], p[1:]):
            sel = ((x > min(a[0], b[0]) - raggio) & (x < max(a[0], b[0]) + raggio) &
                   (z > min(a[1], b[1]) - raggio) & (z < max(a[1], b[1]) + raggio))
            if sel.any():
                d[sel] = np.minimum(d[sel], segmento(x[sel], z[sel], a, b))
    return d


def lavori(campo, x, z):
    """Quanto i lavori di terra alzano (terrapieni, sacchi) o abbassano (trincee) il suolo, e la loro impronta (0..1)."""
    su = np.zeros(x.shape)
    impronta = np.zeros(x.shape)
    for c, r, mezzo, alto, uscita, aperto in anelli_di_terra(campo):
        sel = vicino_a(x, z, c, r + mezzo + 4)
        if not sel.any():
            continue
        dx, dz = x[sel] - c[0], z[sel] - c[1]
        q = np.hypot(dx, dz)
        verso = (dx * uscita[0] + dz * uscita[1]) / np.maximum(q, 0.1)
        forma = liscio(mezzo, 0.0, np.abs(q - r)) * liscio(aperto + 0.22, aperto - 0.12, verso)
        su[sel] = np.maximum(su[sel], alto * forma)
        impronta[sel] = np.maximum(impronta[sel], liscio(mezzo + 3.0, mezzo - 2.0, np.abs(q - r)) * liscio(aperto + 0.22, aperto - 0.12, verso))
    if campo["trincee"]:
        t = distanza_cammini(x, z, campo["trincee"], 16.0)
        su = su - TRINCEA_FONDA * liscio(2.8, 0.6, t) + 0.35 * np.exp(-((t - 4.0) / 1.3) ** 2)
        impronta = np.maximum(impronta, liscio(6.0, 3.0, t))
    return su, impronta


# ---------------------------------------------------------------- il terreno
class Terreno:
    def __init__(self):
        self.coste = Coste()
        self.idro = idroscalo(self.coste)
        self.campo = disponi(self.coste)
        self.n = {k: Campo(s, m) for k, s, m in (("dune", 21, 180), ("terra", 22, 620), ("fine", 23, 150), ("anello", 24, 2600),
                                                  ("lag", 25, 7000), ("lag2", 26, 2400), ("orlo", 27, 420), ("sasso", 28, 120),
                                                  ("macchia", 29, 1500), ("chiazza", 30, 700), ("vena", 31, 2100))}
        # le secche fra le due isole: chiazze di 60-500 m che non si ripetono prima di 5 km (con un rumore corto letto
        # fitto dall'alto si vedeva una griglia di macchie ai lati del canale)
        self.n["secche"] = Campo(32, 5200, n=1024, beta=1.7, minimo=10.0, massimo=90.0)
        self.teste = self._teste_di_corallo()

    def _teste_di_corallo(self):
        """Secche di corallo sparse nella laguna: (x, z, raggio, quota della cima)."""
        caso = np.random.default_rng(1942)
        teste = []
        while len(teste) < 260:
            a, r = caso.random() * 2 * np.pi, np.sqrt(caso.random()) * (RAGGIO - 800)
            x, z = ATOLLO_C[0] + r * np.cos(a), ATOLLO_C[1] + r * np.sin(a)
            unx, unz = np.array([x]), np.array([z])
            if self.coste(unx, unz)[0] < -350 and spezzata(unx, unz, CANALE)[0] > 150:
                teste.append((x, z, 14.0 + 55.0 * caso.random() ** 2.5, -1.3 - 2.2 * caso.random()))
        return teste

    def __call__(self, x, z):
        """Quota, distanza dalla costa (positiva a terra) e corallo (0..1) nei punti dati."""
        n = self.n
        d = self.coste(x, z)
        # ---- terra: spiaggia, ripiano basso, piccole dune dietro la riva, collinetta di Sand ----
        h = np.interp(d, [0, 3, 9, 20, 40, 90, 300], [0.0, 0.35, 1.05, 1.8, 2.3, 2.8, 3.1])
        h += 0.55 * n["dune"](x, z) * liscio(20, 70, d) + 0.18 * n["fine"](x, z) * liscio(8, 25, d)
        h += 0.8 * np.exp(-((d - 19.0) / 8.0) ** 2) * liscio(-0.6, 1.2, n["terra"](x * 1.7, z * 1.7))
        h = np.where(x > 700, np.minimum(h, 3.9), h)                                  # Eastern è piatta: 2-4 m
        h = np.where((x > -300) & (x < 400), h * 0.65, h)                             # lo scoglio di Spit è più basso
        cx, cz, alta, largo = COLLINA
        h += alta * np.exp(-((x - cx) ** 2 + (z - cz) ** 2) / (2 * largo ** 2)) * liscio(10, 60, d)
        # ---- spianati: edifici, poi le piste (che vincono), idroscalo ----
        for px, pz, r in PUNTI.values():
            w = liscio(r + 45.0, r, np.hypot(x - px, z - pz)) * liscio(4.0, 30.0, d)
            h = h * (1 - w) + quota_punto(px) * w
        w = liscio(-30.0, 0.0, su_pista(x, z, 14.0))
        h = h * (1 - w) + PISTA_QUOTA * w
        i = self.idro
        s = rettangolo(x, z, i["piazzale"], LUNGO_RIVA, *i["mezzo"])
        w = liscio(-28.0, 0.0, s) * liscio(-2.0, 18.0, d)
        h = h * (1 - w) + 2.0 * w
        # ---- piazzole spianate, poi i lavori di terra ----
        for q in self.campo["piazzole"]:
            sel = vicino_a(x, z, q["p"], 60.0)
            if sel.any():
                w = liscio(42.0, 24.0, np.hypot(x[sel] - q["p"][0], z[sel] - q["p"][1])) * liscio(4.0, 30.0, d[sel])
                h[sel] = h[sel] * (1 - w) + 2.9 * w
        h = h + lavori(self.campo, x, z)[0] * liscio(6.0, 14.0, d)
        # ---- il mare: basso fondale attorno alle isole, laguna, corona, scarpata ----
        fuori = np.maximum(-d, 0.0)
        vicino = -np.interp(fuori, [0, 8, 25, 70, 180, 420], [0.0, 0.55, 1.0, 1.5, 2.1, 3.4])
        fondo, corallo = self._atollo(x, z)
        peso = liscio(60.0, 520.0, fuori)
        mare = vicino * (1 - peso) + fondo * peso
        # fra Sand ed Eastern il fondo è basso (3-5 m): lì il canale è stato scavato
        c = spezzata(x, z, CANALE) + 3.0 * n["sasso"](x, z)
        porto = liscio(750.0, 300.0, c) * liscio(-2400.0, -900.0, z) * liscio(2000.0, 1400.0, z)
        mare = mare * (1 - porto) + np.maximum(mare, -4.3 + 0.75 * n["secche"](x * 1.4, z * 0.8)) * porto
        corallo = corallo * liscio(25.0, 260.0, fuori)
        # il canale dragato taglia tutto
        w = liscio(CANALE_MEZZO + 9.0, CANALE_MEZZO, c)
        mare = mare * (1 - w) + np.minimum(mare, CANALE_QUOTA) * w
        corallo *= 1.0 - liscio(CANALE_MEZZO + 40.0, CANALE_MEZZO, c)
        # attaccato alla riva il mare resta sotto zero; al largo la corona può affiorare
        h = np.where(d > 0.0, h, np.minimum(mare, -0.02 - np.minimum(fuori, 12.0) * 0.05 + 30.0 * liscio(20.0, 80.0, fuori)))
        # lo scivolo: cemento in pendenza dal piazzale fin dentro l'acqua
        a, b = i["cima"], i["fondo"]
        lungo = np.clip((x - a[0]) * VERSO_MARE[0] + (z - a[1]) * VERSO_MARE[1], 0.0, np.linalg.norm(b - a))
        w = liscio(24.0, 15.0, segmento(x, z, a, b))
        h = h * (1 - w) + (2.0 - lungo * (3.6 / np.linalg.norm(b - a))) * w
        return h, d, np.clip(corallo, 0.0, 1.0)

    def _atollo(self, x, z):
        """Fondo e corallo lontano dalle isole: laguna, ripiano di scogliera, cresta, scarpata."""
        n = self.n
        dx, dz = x - ATOLLO_C[0], z - ATOLLO_C[1]
        r = np.hypot(dx, dz)
        az = np.degrees(np.arctan2(dz, dx)) % 360.0                       # 0 est, 90 sud, 180 ovest, 270 nord
        u = r - (RAGGIO + 190.0 * n["anello"](x, z) + 26.0 * n["orlo"](x, z))     # negativo dentro la corona
        ovest = liscio(150.0, 175.0, az) * liscio(245.0, 215.0, az)        # lato aperto e più profondo
        # la corona emersa: a nord, a est, a nord-ovest
        emersa = np.maximum(liscio(200.0, 235.0, az), liscio(75.0, 45.0, az)) * (1 - ovest)
        # laguna: 2-15 m, forme larghe; risale verso la corona
        lag = -np.clip(8.5 + 3.2 * n["lag"](x, z) + 1.7 * n["lag2"](x, z), 3.0, 14.5)
        w = liscio(-850.0, -330.0, u)
        piatta = -1.35 + 0.28 * n["secche"](x, z) - 5.0 * ovest
        h = lag * (1 - w) + piatta * w
        secche = np.zeros_like(h)
        for tx, tz, raggio, cima in self.teste:
            sel = (np.abs(x - tx) < raggio * 2.2) & (np.abs(z - tz) < raggio * 2.2)
            if not sel.any():
                continue
            q = np.hypot(x[sel] - tx, z[sel] - tz) / raggio + 0.22 * n["sasso"](x[sel] * 1.3, z[sel] * 1.3)
            m = liscio(1.7, 0.5, q)
            h[sel] = h[sel] * (1 - m) + np.maximum(h[sel], cima) * m
            secche[sel] = np.maximum(secche[sel], m)
        # la cresta: a pelo d'acqua dove è emersa, con canaletti
        cresta = -0.22 + 0.42 * n["sasso"](x, z) + 0.22 * n["sasso"](x * 3.1, z * 3.1)
        cresta = np.clip(cresta, -0.9, 0.55) * emersa + (-0.85 + 0.2 * n["sasso"](x, z)) * (1 - emersa) - 4.5 * ovest
        m = liscio(-95.0, -35.0, u) * liscio(75.0, 30.0, u)
        h = h * (1 - m) + cresta * m
        # la scarpata esterna: cade in fretta [DA VERIFICARE]
        scarpa = -np.interp(u, [35, 70, 115, 200, 340, 540], [0.9, 9.0, 27.0, 44.0, 54.0, 60.0]) - 4.0 * ovest
        h = np.where(u > 35.0, np.minimum(h, scarpa), h)
        # ---- corallo: macchie larghe e morbide, canali di sabbia chiara ----
        macchie = liscio(-0.3, 1.7, n["macchia"](x, z) + 0.45 * n["chiazza"](x, z))
        canali = liscio(0.04, 0.45, np.abs(n["vena"](x, z * 1.6)))
        cor = 0.5 * macchie * canali
        cor = np.maximum(cor, secche * 0.75)
        cor = cor * (1 - w) + (0.22 + 0.45 * macchie) * canali * w
        cor = cor * (1 - m) + 0.85 * m
        cor = np.where(u > 35.0, np.interp(u, [35, 80, 190], [0.85, 0.4, 0.0]), cor)
        return np.minimum(h, QUOTA_MAX), cor


def quota_punto(x):
    return 2.7 if x > 0 else 3.0


def a_fasce(funzione, x, z, fascia=200):
    """Calcola a strisce di righe per non riempire la memoria."""
    pezzi = [funzione(x[j:j + fascia], z[j:j + fascia]) for j in range(0, x.shape[0], fascia)]
    return tuple(np.concatenate(c).astype(np.float32) for c in zip(*pezzi))


def scrivi(via, dati):
    with open(via, "wb") as grezzo, gzip.GzipFile(filename="", fileobj=grezzo, mode="wb", compresslevel=9, mtime=0) as f:
        f.write(np.ascontiguousarray(dati).tobytes())


def in_interi(h):
    """Quote in interi a 16 bit fra QUOTA_MIN e QUOTA_MAX, a passi di 2 cm (comprimono meglio)."""
    q = np.round(np.clip(h, QUOTA_MIN, QUOTA_MAX) / 0.02) * 0.02
    return np.round((q - QUOTA_MIN) / (QUOTA_MAX - QUOTA_MIN) * 65535.0).astype("<u2")


# ---------------------------------------------------------------- maschere e piante
def anelli_di_terra(campo):
    """Terrapieni e postazioni: (centro, raggio, mezza base, altezza, verso dell'apertura, coseno da cui si apre)."""
    anelli = [(q["p"], TERRAPIENO_R, TERRAPIENO_MEZZO, TERRAPIENO_ALTO, q["uscita"], 0.50)
              for q in campo["piazzole"] if q["terrapieno"]]
    for k, p in enumerate(campo["postazioni"]):
        a = k * 2.39996
        anelli.append((p, POSTAZIONE_R, POSTAZIONE_MEZZO, POSTAZIONE_ALTA, (np.cos(a), np.sin(a)), 0.70))
    return anelli


def strade_e_spiazzi(t, x, z):
    """Distanza con segno (positiva dentro) da strade di corallo, spiazzi, piazzole e piazzale."""
    s = np.full(x.shape, -1e9)
    mosso = 1.2 * t.n["sasso"](x * 4, z * 4)
    s = np.maximum(s, 3.6 - distanza_cammini(x, z, t.campo["strade"], 16.0) + mosso * 0.6)
    for px, pz, r in PUNTI.values():
        s = np.maximum(s, r * 0.72 - np.hypot(x - px, z - pz) + 7.0 * t.n["sasso"](x, z))
    for q in t.campo["piazzole"]:
        sel = vicino_a(x, z, q["p"], 140.0)
        px, pz = q["p"]
        s[sel] = np.maximum(s[sel], PIAZZOLA_R - np.hypot(x[sel] - px, z[sel] - pz) + mosso[sel] * 2)
        s[sel] = np.maximum(s[sel], 5.0 - segmento(x[sel], z[sel], q["piede"], q["p"]) + mosso[sel])
    # la cresta di corallo fresco dei terrapieni e dei sacchi: chiara, si legge anche dall'alto
    for c, r, mezzo, _alto, uscita, aperto in anelli_di_terra(t.campo):
        sel = vicino_a(x, z, c, r + mezzo)
        dx, dz = x[sel] - c[0], z[sel] - c[1]
        q = np.hypot(dx, dz)
        chiuso = (dx * uscita[0] + dz * uscita[1]) / np.maximum(q, 0.1) < aperto
        s[sel] = np.maximum(s[sel], np.where(chiuso, 0.3 * mezzo - np.abs(q - r) + mosso[sel] * 0.6, -1e9))
    s = np.maximum(s, 1.7 - distanza_cammini(x, z, t.campo["tracce"], 12.0) + mosso * 0.5)
    s = np.maximum(s, 1.4 - distanza_cammini(x, z, t.campo["sentieri"], 12.0) + mosso * 0.4)
    s = np.maximum(s, rettangolo(x, z, t.idro["piazzale"], LUNGO_RIVA, *t.idro["mezzo"]))
    s = np.maximum(s, 15.0 - segmento(x, z, t.idro["piazzale"], t.idro["fondo"]))
    return s


def boschetti():
    """Le casuarine a gruppi, solo su Sand: (x, z, raggio)."""
    caso = np.random.default_rng(77)
    fissi = [(-2720, 250, 70), (-2620, 20, 60), (-2330, -20, 55), (-2900, 300, 80), (-3050, -20, 75), (-2450, -420, 95),
             (-2150, -520, 70), (-1900, -350, 60), (-2700, -760, 85), (-3250, 250, 65), (-3000, 560, 55), (-2250, 180, 50),
             (-1720, -620, 45), (-3380, -420, 55), (-2050, 0, 60)]
    altri = [(float(caso.uniform(-3450, -1650)), float(caso.uniform(-800, 700)), float(caso.uniform(18, 40))) for _ in range(34)]
    return fissi + altri


def banda(seme, piccolo, grande):
    """Un rumore con forme fra `piccolo` e `grande` metri, che si ripete solo ogni 5 km (più largo di ogni isola)."""
    lato = 5000.0
    return Campo(seme, lato, n=2048, beta=1.3, minimo=lato / grande, massimo=lato / piccolo)


def disco(a, x0, z0, c, r, valore):
    """Stampa sul campo `a` (passo PASSO_ISOLA) un cespuglio tondo dal bordo morbido."""
    k = int((r + 2.0) / PASSO_ISOLA) + 1
    i, j = int((c[0] - x0) / PASSO_ISOLA), int((c[1] - z0) / PASSO_ISOLA)
    i0, i1, j0, j1 = max(i - k, 0), min(i + k + 1, a.shape[1]), max(j - k, 0), min(j + k + 1, a.shape[0])
    if i0 >= i1 or j0 >= j1:
        return
    u = x0 + (np.arange(i0, i1) + 0.5) * PASSO_ISOLA - c[0]
    v = z0 + (np.arange(j0, j1) + 0.5) * PASSO_ISOLA - c[1]
    w = liscio(r + 1.3, r - 1.3, np.hypot(u[None, :], v[:, None])) * valore
    a[j0:j1, i0:i1] = np.maximum(a[j0:j1, i0:i1], w)


class Suolo:
    """Che cosa c'è sul terreno di un'isola, a 2 m: quote, riva, strade, macchia (con i posti dei cespugli), erba secca,
    terra consumata. La macchia dipinta e le piante vere nascono da qui, così stanno negli stessi posti."""

    def __init__(self, t, nome):
        x0, z0, nx, nz = RIQUADRI[nome]
        self.area = (x0, z0, nx, nz)
        x, z = griglia(x0, z0, PASSO_ISOLA, nx, nz)
        self.h, self.d, _ = a_fasce(t, x, z)
        s = strade_e_spiazzi(t, x, z)
        self.s = s.astype(np.float32)
        d = self.d
        d_pista = -su_pista(x, z, 0.0)                               # metri fuori dalle piste
        impronta = lavori(t.campo, x, z)[1]
        caso = np.random.default_rng(4100 + list(RIQUADRI).index(nome))

        # rumori: forme storte (le macchie non sono tonde), da 400 m fino a pochi metri
        # ogni rumore si ripete su un lato molto più grande delle sue forme: se si ripetesse ogni pochi metri si vedrebbe
        # la stessa macchia a timbro
        a, b = banda(41, 300.0, 900.0), banda(42, 90.0, 260.0)
        c, e = banda(43, 35.0, 95.0), banda(44, 11.0, 32.0)
        storto_x, storto_z = banda(47, 60.0, 150.0), banda(48, 60.0, 150.0)
        wx = x + 22.0 * storto_x(x, z) + 7.0 * e(x + 500, z)
        wz = z + 22.0 * storto_z(x, z) + 7.0 * e(x, z + 500)
        v = 1.00 * a(wx, wz) + 0.90 * b(wx, wz) + 0.42 * c(wx, wz) + 0.18 * e(wx, wz)
        est = x > 700
        # Sand è più coperta di Eastern, che è un campo d'aviazione
        soglia = np.where(est, 1.10, 0.15)
        fitta = liscio(soglia - 0.20, soglia + 0.42, v)
        radure = liscio(0.95, 1.40, banda(45, 40.0, 120.0)(wx, wz) + 0.25 * e(wx + 310, wz))
        fitta *= 1.0 - radure
        # la fascia fitta dietro la duna della spiaggia, con dei varchi
        dd = d + 9.0 * c(x * 1.6, z * 1.6) + 4.0 * e(x, z)
        fascia = np.exp(-((dd - 33.0) / 12.0) ** 2) * liscio(-0.9, 0.1, banda(46, 70.0, 200.0)(x, z) + 0.3 * e(wx, wz))
        fitta = np.maximum(fitta, liscio(0.42, 0.72, fascia) * np.where(est, 0.85, 1.0))
        for gx, gz, r in boschetti():                                # sotto le casuarine: ombra e aghi
            k = liscio(r * 1.15, r * 0.45, np.hypot(wx - gx, wz - gz))
            fitta = np.maximum(fitta, k * 0.62)

        # dove non cresce niente, e dove lo sfalcio e il passaggio la diradano
        duro = (liscio(13.0, 20.0, d) * liscio(-1.0, -4.0, s) * liscio(12.0, 22.0, d_pista) * (1.0 - impronta))
        rado = liscio(18.0, 85.0, d_pista + 22.0 * c(x, z))
        for px, pz, r in PUNTI.values():
            q = np.hypot(x - px, z - pz)
            duro *= liscio(r, r + 12.0, q)
            rado *= 0.15 + 0.85 * liscio(r, r + 45.0, q + 18.0 * c(x, z))
        for p in t.campo["piazzole"]:
            sel = vicino_a(x, z, p["p"], 80.0)
            q = np.hypot(x[sel] - p["p"][0], z[sel] - p["p"][1])
            duro[sel] *= liscio(TERRAPIENO_R + 8.0, TERRAPIENO_R + 14.0, q)
            rado[sel] *= liscio(TERRAPIENO_R + 8.0, TERRAPIENO_R + 40.0, q)
        for p in t.campo["postazioni"]:
            sel = vicino_a(x, z, p, 24.0)
            duro[sel] *= liscio(9.0, 14.0, np.hypot(x[sel] - p[0], z[sel] - p[1]))
        duro *= liscio(5.0, 25.0, -rettangolo(x, z, t.idro["piazzale"], LUNGO_RIVA, *t.idro["mezzo"]))
        coperto = fitta * duro * (0.35 + 0.65 * liscio(0.1, 0.6, rado))

        # i cespugli singoli: fitti al bordo delle macchie, radi lontano. Sono i bordi sfumati
        prob = (0.66 * liscio(soglia - 0.95, soglia, v) + 0.025 + 0.35 * liscio(0.1, 0.5, fascia)) * (1.0 - 0.7 * radure)
        prob = (prob * (0.2 + 0.8 * rado)).astype(np.float32)
        macchia = (coperto * 1.0).astype(np.float32)
        passo = 6.4
        i, j = np.meshgrid(np.arange(int(nx * PASSO_ISOLA / passo)), np.arange(int(nz * PASSO_ISOLA / passo)))
        cx = (x0 + (i + 0.05 + 0.9 * caso.random(i.shape)) * passo).ravel()
        cz = (z0 + (j + 0.05 + 0.9 * caso.random(i.shape)) * passo).ravel()
        leggi = lambda m: leggi_griglia(m, x0, z0, PASSO_ISOLA, cx, cz)
        u = caso.random(len(cx))
        raggio = 1.5 + 3.3 * caso.random(len(cx)) ** 2.6
        raggio = np.where(caso.random(len(cx)) > 0.975, raggio + 2.5, raggio)
        sel = (u < leggi(prob)) & (leggi(duro) > 0.9) & (leggi(d) > 16) & (leggi(macchia) < 0.6) & (leggi(s) < -raggio * 0.6 - 1.0)
        self.cespugli = np.stack([cx[sel], cz[sel], raggio[sel]], -1)
        for px, pz, r in self.cespugli:
            disco(macchia, x0, z0, (px, pz), r, 0.78)
        self.macchia = macchia * liscio(-0.5, -2.5, s).astype(np.float32)
        self.fitta = coperto.astype(np.float32)

        # erba secca: chiazze larghe che sfumano nella sabbia
        erba = liscio(-1.0, 1.3, a(x + 3000, z) * 0.7 + b(x, z + 900) * 0.7 + c(x, z + 300) * 0.35 + np.where(est, 1.1, 0.0))
        erba *= liscio(14.0, 34.0, d)
        # terra consumata: attorno alle piazzole, ai lati delle piste, agli edifici, lungo le tracce, sugli scavi
        usata = 0.85 * liscio(26.0, 6.0, d_pista + 9.0 * c(x * 2, z * 2) + 5.0 * e(x * 2, z * 2))
        usata = np.maximum(usata, 0.55 * liscio(9.0, 1.5, distanza_cammini(x, z, t.campo["tracce"], 14.0)))
        for px, pz, r in PUNTI.values():
            usata = np.maximum(usata, 0.55 * liscio(r + 10.0, r - 22.0, np.hypot(x - px, z - pz) + 16.0 * c(x * 2, z * 2)))
        for p in t.campo["piazzole"]:
            sel = vicino_a(x, z, p["p"], 80.0)
            q = np.hypot(x[sel] - p["p"][0], z[sel] - p["p"][1]) + 8.0 * e(x[sel] * 1.5, z[sel] * 1.5)
            usata[sel] = np.maximum(usata[sel], liscio(36.0, 14.0, q))
        usata = np.maximum(usata, impronta)
        usata *= liscio(10.0, 18.0, d)
        self.erba = (erba * (1.0 - usata)).astype(np.float32)
        self.usata = usata.astype(np.float32)


def cuoci_isola(suolo, nome):
    x0, z0, nx, nz = suolo.area
    u8 = lambda v: np.clip(v * 255.0 + 0.5, 0, 255).astype(np.uint8)
    # A: sopra metà erba secca, sotto metà terra consumata (dove uno c'è l'altro no). Distanza dalla costa a passi di
    # mezzo metro. Le strade come copertura con un bordo di 8 m: così anche nelle mipmap, da lontano, restano (una
    # distanza con segno piena le farebbe sparire)
    a = 0.5 + 0.5 * np.round(suolo.erba * 16) / 16 - 0.5 * np.round(suolo.usata * 16) / 16
    maschere = np.stack([u8(0.5 + suolo.d / 128.0), u8(np.round(suolo.macchia * 32) / 32), u8(0.5 + suolo.s / 8.0), u8(a)], -1)
    scrivi(DATI / (nome + "_quote.bin"), in_interi(suolo.h))
    scrivi(DATI / (nome + "_maschere.bin"), maschere)
    print("%s: macchia sul %.0f%% della terra" % (nome, 100.0 * float((suolo.macchia > 0.5).sum()) / max(int((suolo.d > 0).sum()), 1)))
    return {"x0": x0, "z0": z0, "passo": PASSO_ISOLA, "lati": [nx, nz]}


def leggi_griglia(a, x0, z0, passo, x, z):
    return ndimage.map_coordinates(a, [(z - z0) / passo - 0.5, (x - x0) / passo - 0.5], order=1, mode="nearest")


def cuoci_piante(t, suoli):
    """Posti delle piante, a gruppi per specie e cella: [specie, cella x, cella z, quante] (int32) e poi, per ognuna,
    x, y, z, scala, caso (float32). Mai su piste, strade, spiaggia bagnata o mare (lo controlla la prova)."""
    CELLA = 128.0
    caso = np.random.default_rng(1943)
    gruppi = {}

    def sparse(x0, z0, largo, lungo, passo):
        i, j = np.meshgrid(np.arange(int(largo / passo)), np.arange(int(lungo / passo)))
        x = x0 + (i + 0.05 + 0.9 * caso.random(i.shape)) * passo
        z = z0 + (j + 0.05 + 0.9 * caso.random(i.shape)) * passo
        return x.ravel(), z.ravel()

    def metti(specie, x, z, y, scala):
        a_passi = lambda a, k: np.round(a * k) / k
        v = np.stack([a_passi(x, 8), a_passi(y, 32), a_passi(z, 8), a_passi(scala, 64), a_passi(caso.random(len(x)), 256)], -1).astype(np.float32)
        cx, cz = np.floor(x / CELLA).astype(int), np.floor(z / CELLA).astype(int)
        for chiave in sorted(set(zip(cx.tolist(), cz.tolist()))):
            sel = (cx == chiave[0]) & (cz == chiave[1])
            gruppi.setdefault((specie, chiave[0], chiave[1]), []).append(v[sel])

    for nome, (x0, z0, nx, nz) in RIQUADRI.items():
        largo, lungo = nx * PASSO_ISOLA, nz * PASSO_ISOLA
        suolo = suoli[nome]
        h, d, sd = suolo.h, suolo.d, suolo.s
        veg, erba = suolo.macchia, suolo.erba
        leggi = lambda a, x, z: leggi_griglia(a, x0, z0, PASSO_ISOLA, x, z)
        scavi = lambda x, z: lavori(t.campo, x, z)[1]

        def libero(x, z, margine):
            return ((leggi(h, x, z) > 0.7) & (leggi(d, x, z) > 9) & (leggi(sd, x, z) < -margine) & (su_pista(x, z, margine) < 0)
                    & (scavi(x, z) < 0.15))

        # casuarine: alte 12-18 m, a gruppi, solo su Sand
        if nome == "sand":
            # gruppi radi dal bordo frastagliato, con gli alberi alti in mezzo, e qualche albero solo
            tx, tz, ts = [], [], []
            orlo = Campo(61, 90)
            for bx, bz, r in boschetti():
                x, z = sparse(bx - r * 1.3, bz - r * 1.3, 2.6 * r, 2.6 * r, 13.5)
                q = np.hypot(x - bx, z - bz) / r + 0.35 * orlo(x, z)
                sel = (q < 1.0) & (caso.random(len(x)) < 0.8 - 0.35 * q) & libero(x, z, 5.0) & (leggi(d, x, z) > 25)
                tx.append(x[sel])
                tz.append(z[sel])
                ts.append(np.clip(1.5 - 0.42 * np.clip(q[sel], 0, 1) - 0.22 * caso.random(int(sel.sum())), 0.98, 1.45))
            x, z = sparse(x0, z0, largo, lungo, 75.0)
            sel = (caso.random(len(x)) < 0.35) & libero(x, z, 6.0) & (leggi(d, x, z) > 40)
            tx.append(x[sel])
            tz.append(z[sel])
            ts.append(1.05 + 0.3 * caso.random(int(sel.sum())))
            x, z = np.concatenate(tx), np.concatenate(tz)
            metti(0, x, z, leggi(h, x, z) - 0.3, np.concatenate(ts))
            # pochissime palme, attorno alla base
            x, z = sparse(-2850, -80, 550, 450, 45.0)
            sel = libero(x, z, 4.0) & (caso.random(len(x)) < 0.16)
            metti(3, x[sel], z[sel], leggi(h, x[sel], z[sel]) - 0.2, 0.7 + 0.3 * caso.random(int(sel.sum())))
        # scaevola: un cespuglio vero in ogni cespuglio dipinto, più il folto delle macchie
        c = suolo.cespugli
        x, z, r = c[:, 0], c[:, 1], c[:, 2]
        sel = libero(x, z, 2.0)
        metti(1, x[sel], z[sel], leggi(h, x[sel], z[sel]) - 0.2, np.clip(r[sel] / 2.2, 0.6, 1.7))
        x, z = sparse(x0, z0, largo, lungo, 5.4)
        v = leggi(suolo.fitta, x, z)
        sel = (caso.random(len(x)) < liscio(0.55, 0.95, v) * 0.85) & (leggi(veg, x, z) > 0.6) & libero(x, z, 2.5)
        metti(1, x[sel], z[sel], leggi(h, x[sel], z[sel]) - 0.2, 0.65 + 0.85 * caso.random(int(sel.sum())) ** 1.6)
        # ciuffi d'erba secca: al massimo 0,8 m, solo dove la maschera dice erba
        x, z = sparse(x0, z0, largo, lungo, 4.6)
        sel = (caso.random(len(x)) < leggi(erba, x, z) * 0.55) & (leggi(veg, x, z) < 0.4) & libero(x, z, 2.0)
        metti(2, x[sel], z[sel], leggi(h, x[sel], z[sel]) - 0.04, 0.35 + 0.45 * caso.random(int(sel.sum())))
        # qualche blocco di corallo morto sulle rive del nord
        x, z = sparse(x0, z0, largo, lungo, 9.0)
        dd = leggi(d, x, z)
        sel = (dd > -5) & (dd < 3) & (caso.random(len(x)) < 0.05) & (leggi(sd, x, z) < -4)
        metti(4, x[sel], z[sel], leggi(h, x[sel], z[sel]) - 0.25, 0.12 + 0.3 * caso.random(int(sel.sum())) ** 2)
    # i blocchi sulla cresta della barriera, dove affiora
    a = caso.random(14000) * 2 * np.pi
    r = RAGGIO + caso.uniform(-280, 280, len(a))
    x, z = ATOLLO_C[0] + r * np.cos(a), ATOLLO_C[1] + r * np.sin(a)
    h, _, _ = t(x, z)
    sel = (h > -0.15) & (h < 0.6)
    metti(4, x[sel], z[sel], h[sel] - 0.3, 0.2 + 0.55 * caso.random(int(sel.sum())) ** 2)

    conta = [0] * 5
    pezzi = []
    for (specie, cx, cz), v in sorted(gruppi.items()):
        v = np.concatenate(v)
        v = v[caso.permutation(len(v))]        # così togliere la coda (densità) dirada in modo uniforme
        pezzi.append(np.array([specie, cx, cz, len(v)], "<i4").tobytes() + v.astype("<f4").tobytes())
        conta[specie] += len(v)
    scrivi(DATI / "piante.bin", np.frombuffer(b"".join(pezzi), np.uint8))
    print("casuarine %d, scaevola %d, ciuffi %d, palme %d, blocchi %d" % tuple(conta))
    return {"cella": CELLA}


def blocchi_che_affiorano(h, x, z, lati=64):
    """I riquadri (64 x 64 sul rettangolo della mappa) dove la corona affiora fuori dalle isole: solo lì il disegno
    mette il terreno."""
    m = h > -0.3
    for x0, z0, nx, nz in RIQUADRI.values():
        m &= ~((x > x0) & (x < x0 + nx * PASSO_ISOLA) & (z > z0) & (z < z0 + nz * PASSO_ISOLA))
    k = m.shape[0] // lati
    blocchi = m.reshape(lati, k, lati, k).any(axis=(1, 3))
    return [[int(i), int(j)] for j, i in zip(*np.nonzero(blocchi))]


def main():
    MAPPE.mkdir(parents=True, exist_ok=True)
    DATI.mkdir(parents=True, exist_ok=True)
    t = Terreno()

    # ---- la mappa del contratto (sim e disegno) ----
    n = int(LATO / PASSO)
    x, z = griglia(X0, Z0, PASSO, n, n)
    h, d, _ = a_fasce(t, x, z)
    # (a passi di 5 cm: per la simulazione e per la corona bastano, e il file pesa meno in git)
    in_interi(np.round(h * 20) / 20).tofile(MAPPE / "midway.bin")
    affiora = blocchi_che_affiorano(h, x, z)

    # ---- il fondale per il mare: R quota, G distanza dalla costa (>0,5 = in mare), B corallo ----
    passo = LATO / FONDALE_N
    fx, fz = griglia(X0, Z0, passo, FONDALE_N, FONDALE_N)
    fh, fd, cor = a_fasce(t, fx, fz)
    terra = fh > 0.12                  # conta come riva anche la corona che affiora: lì il mare mette la risacca
    mare = (ndimage.distance_transform_edt(~terra) - ndimage.distance_transform_edt(terra)).astype(np.float32) * passo
    dist = np.where(terra, mare, np.minimum(np.maximum(-fd, 0.0), np.maximum(mare, 0.0)))
    # valori a gradini fini (2 cm, mezzo metro, 1/64): il mare non li vede e il file si comprime meglio
    scrivi(DATI / "fondale.bin", fondale_byte(fh, dist, cor, passo))

    suoli = {nome: Suolo(t, nome) for nome in RIQUADRI}
    isole = {nome: cuoci_isola(suoli[nome], nome) for nome in RIQUADRI}
    piante = cuoci_piante(t, suoli)

    # ---- il json della mappa ----
    def q(px, pz):
        return round(float(t(np.array([[px]], float), np.array([[pz]], float))[0][0, 0]), 2)

    i = t.idro
    punti = {nome: [float(px), q(px, pz), float(pz)] for nome, (px, pz, _) in PUNTI.items()}
    for nome, p in (("piazzale", i["piazzale"]), ("scivolo", i["cima"]), ("scivolo_acqua", i["fondo"]),
                    ("collina", np.array(COLLINA[:2]))):
        punti[nome] = [round(float(p[0]), 1), q(float(p[0]), float(p[1])), round(float(p[1]), 1)]
    piazzole = [{"centro": [round(float(p["p"][0]), 1), q(*p["p"]), round(float(p["p"][1]), 1)], "raggio": PIAZZOLA_R,
                 "uscita": [round(float(p["uscita"][0]), 3), round(float(p["uscita"][1]), 3)], "terrapieno": p["terrapieno"]}
                for p in t.campo["piazzole"]]
    mappa = {
        "id": "midway",
        "nome": "Atollo di Midway, 4 giugno 1942",
        "nota": "metri; x est, z sud (nord = -z). midway.bin: interi a 16 bit senza segno, byte basso prima, righe da nord a "
                "sud; il campione (i, j) sta in x0 + (i + 0.5) * passo, z0 + (j + 0.5) * passo; quota = quota_min + v / 65535 "
                "* (quota_max - quota_min). Fuori dal rettangolo vale quota_min. Piste: rettangoli (centro x z, direzione).",
        "origine_geografica": {"lat": 28.2075, "lon": -177.35},
        "rettangolo": [X0, Z0, LATO, LATO],
        "passo": PASSO,
        "lati": [n, n],
        "quota_min": QUOTA_MIN,
        "quota_max": QUOTA_MAX,
        "file": "midway.bin",
        "piste": PISTE,
        "punti": punti,
        "strade": t.campo["strade"],
        "piazzole": piazzole,
        "postazioni": [[p[0], q(*p), p[1]] for p in t.campo["postazioni"]],
        "trincee": t.campo["trincee"],
        "piazzale": {"centro": [round(float(v), 1) for v in i["piazzale"]], "direzione": [float(v) for v in LUNGO_RIVA],
                     "lunghezza": i["mezzo"][0] * 2, "larghezza": i["mezzo"][1] * 2},
        "barriera": {"centro": list(ATOLLO_C), "raggio": RAGGIO},
        "canale": {"punti": CANALE, "larghezza": CANALE_MEZZO * 2, "quota": CANALE_QUOTA},
        "da_verificare": ["contorni del 1942 di Sand Island", "orientamento e posizione delle tre piste",
                          "profondità di laguna, corona e scarpata", "tracciato di strade, piazzole e piazzale"],
    }
    (MAPPE / "midway.json").write_text(json.dumps(mappa, ensure_ascii=False, indent=1) + "\n")
    info = {"isole": isole, "piante": piante, "fondale": {"lati": [FONDALE_N, FONDALE_N]}, "affiora": affiora}
    (DATI / "isole.json").write_text(json.dumps(info, separators=(",", ":")) + "\n")
    print("punti", punti)


if __name__ == "__main__":
    main()
