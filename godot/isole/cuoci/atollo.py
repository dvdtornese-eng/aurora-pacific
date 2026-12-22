"""Parti comuni per cuocere un atollo, ricavate da cuoci_midway.py: coste dai poligoni, piste, strade, lavori di terra,
maschere del terreno, fondale per il mare, posti delle piante e i file del contratto (sezione 6). Ogni mappa è una classe
che deriva da `Atollo` e dice le proprie misure, il profilo di terra e mare e la sua vegetazione (cuoci_wake.py,
cuoci_roi.py). Seme fisso: stessi byte a ogni giro. Coordinate: x est, z sud (nord = -z), metri, mare a 0."""
import gzip
import json
import pathlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

from rumore import Campo, liscio

QUI = pathlib.Path(__file__).resolve().parent
GIOCO = QUI.parent.parent
MAPPE = GIOCO / "dati" / "mappe"
QUOTA_MIN, QUOTA_MAX = -60.0, 20.0          # le stesse di Midway (isole.gd le usa per il fondale)
FONDALE_N = 1024
CELLA_PIANTE = 128.0
CASUARINA, CESPUGLIO, ERBA, PALMA, ROCCIA = range(5)
PIAZZOLA_R = 17.0
TERRAPIENO_R, TERRAPIENO_MEZZO, TERRAPIENO_ALTO = 25.0, 7.0, 2.2
POSTAZIONE_R, POSTAZIONE_MEZZO, POSTAZIONE_ALTA = 5.5, 3.0, 1.0
STRADA_MEZZA = 3.6


# ---------------------------------------------------------------- geometria
def griglia(x0, z0, passo, nx, nz):
    return np.meshgrid(x0 + (np.arange(nx) + 0.5) * passo, z0 + (np.arange(nz) + 0.5) * passo)


def segmento(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / max(dx * dx + dz * dz, 1e-9), 0.0, 1.0)
    return np.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


def spezzata(x, z, p):
    d = np.full(x.shape, 1e9)
    for a, b in zip(p[:-1], p[1:]):
        d = np.minimum(d, segmento(x, z, a, b))
    return d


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


def rettangolo(x, z, centro, direzione, mezzo_lungo, mezzo_largo):
    """Distanza con segno da un rettangolo girato: positiva dentro."""
    px, pz = x - centro[0], z - centro[1]
    u = np.abs(px * direzione[0] + pz * direzione[1]) - mezzo_lungo
    v = np.abs(-px * direzione[1] + pz * direzione[0]) - mezzo_largo
    fuori = np.hypot(np.maximum(u, 0.0), np.maximum(v, 0.0))
    return -(fuori + np.minimum(np.maximum(u, v), 0.0))


def vicino_a(x, z, centro, raggio):
    return (np.abs(x - centro[0]) < raggio) & (np.abs(z - centro[1]) < raggio)


def pista(nome, p0, p1, larga, quota):
    """Una pista di corallo battuto fra due testate. «tipo» dice che non è asfalto (la stessa chiave di Oahu)."""
    a, b = np.array(p0, float), np.array(p1, float)
    d = (b - a) / np.linalg.norm(b - a)
    c = (a + b) / 2
    return {"nome": nome, "centro": [round(float(c[0]), 1), round(float(c[1]), 1)],
            "direzione": [round(float(d[0]), 5), round(float(d[1]), 5)], "lunghezza": round(float(np.linalg.norm(b - a))),
            "larghezza": larga, "quota": quota, "tipo": "corallo"}


class Coste:
    """Distanza con segno (positiva dentro) da un insieme di poligoni, calcolata su una griglia da cui poi si legge."""

    def __init__(self, poligoni, riquadro, passo, frastagli=None, almeno=None):
        x0, z0, x1, z1 = riquadro
        self.x0, self.z0, self.passo = x0, z0, passo
        self.nx, self.nz = int((x1 - x0) / passo), int((z1 - z0) / passo)
        maschera = Image.new("1", (self.nx, self.nz), 0)
        disegno = ImageDraw.Draw(maschera)
        bordi = []
        for p in poligoni:
            disegno.polygon([((u - x0) / passo, (v - z0) / passo) for u, v in p], fill=1)
            p = np.array(list(p) + [p[0]], float)
            for a, b in zip(p[:-1], p[1:]):
                k = max(int(np.hypot(*(b - a)) / 0.5), 1)
                bordi.append(a + (b - a) * (np.arange(k)[:, None] / k))
        dentro = np.array(maschera)
        d = (ndimage.distance_transform_edt(dentro) - ndimage.distance_transform_edt(~dentro)).astype(np.float32) * passo
        j, i = np.nonzero(np.abs(d) < 60.0)          # vicino al bordo la distanza esatta: niente gradini
        punti = np.stack([x0 + (i + 0.5) * passo, z0 + (j + 0.5) * passo], -1)
        d[j, i] = cKDTree(np.concatenate(bordi)).query(punti)[0] * np.where(dentro[j, i], 1.0, -1.0)
        if frastagli is not None or almeno is not None:
            for r in range(0, self.nz, 400):
                x, z = griglia(x0, z0 + r * passo, passo, self.nx, min(400, self.nz - r))
                pezzo = d[r:r + 400]
                if frastagli is not None:
                    pezzo += frastagli(x, z)
                if almeno is not None:
                    pezzo[:] = np.maximum(pezzo, almeno(x, z))
        self.d = d

    def __call__(self, x, z):
        u = (x - self.x0) / self.passo - 0.5
        v = (z - self.z0) / self.passo - 0.5
        d = ndimage.map_coordinates(self.d, [v, u], order=1, mode="nearest")
        fuori = np.hypot(np.maximum(np.maximum(-u, u - self.nx + 1), 0), np.maximum(np.maximum(-v, v - self.nz + 1), 0))
        return d - fuori * self.passo


class Frastagli:
    """La riva vera non è liscia: insenature di decine di metri e orli di pochi metri."""

    def __init__(self, seme, quanto=1.0):
        self.a, self.b, self.c = Campo(seme, 340), Campo(seme + 1, 90), Campo(seme + 2, 40)
        self.quanto = quanto

    def __call__(self, x, z):
        return self.quanto * (5.0 * self.a(x, z) + 1.6 * self.b(x, z) + 0.5 * self.c(x, z))


def banda(seme, piccolo, grande):
    """Un rumore con forme fra `piccolo` e `grande` metri, che si ripete solo ogni 5 km (più largo di ogni isola)."""
    lato = 5000.0
    return Campo(seme, lato, n=2048, beta=1.3, minimo=lato / grande, massimo=lato / piccolo)


# ---------------------------------------------------------------- file
def scrivi(via, dati):
    with open(via, "wb") as grezzo, gzip.GzipFile(filename="", fileobj=grezzo, mode="wb", compresslevel=9, mtime=0) as f:
        f.write(np.ascontiguousarray(dati).tobytes())


def in_interi(h):
    q = np.round(np.clip(h, QUOTA_MIN, QUOTA_MAX) / 0.02) * 0.02
    return np.round((q - QUOTA_MIN) / (QUOTA_MAX - QUOTA_MIN) * 65535.0).astype("<u2")


def a_fasce(funzione, x, z, fascia=200):
    pezzi = [funzione(x[j:j + fascia], z[j:j + fascia]) for j in range(0, x.shape[0], fascia)]
    return tuple(np.concatenate(c).astype(np.float32) for c in zip(*pezzi))


def leggi_griglia(a, x0, z0, passo, x, z):
    return ndimage.map_coordinates(a, [(z - z0) / passo - 0.5, (x - x0) / passo - 0.5], order=1, mode="nearest")


def disco(a, x0, z0, passo, c, r, valore):
    """Stampa sul campo `a` un cespuglio tondo dal bordo morbido."""
    k = int((r + 2.0) / passo) + 1
    i, j = int((c[0] - x0) / passo), int((c[1] - z0) / passo)
    i0, i1, j0, j1 = max(i - k, 0), min(i + k + 1, a.shape[1]), max(j - k, 0), min(j + k + 1, a.shape[0])
    if i0 >= i1 or j0 >= j1:
        return
    u = x0 + (np.arange(i0, i1) + 0.5) * passo - c[0]
    v = z0 + (np.arange(j0, j1) + 0.5) * passo - c[1]
    w = liscio(r + 0.65 * passo, r - 0.65 * passo, np.hypot(u[None, :], v[:, None])) * valore
    a[j0:j1, i0:i1] = np.maximum(a[j0:j1, i0:i1], w)


def sparsi(caso, x0, z0, largo, lungo, passo):
    """Un punto a caso in ogni maglia di lato `passo`."""
    i, j = np.meshgrid(np.arange(int(largo / passo)), np.arange(int(lungo / passo)))
    x = x0 + (i + 0.05 + 0.9 * caso.random(i.shape)) * passo
    z = z0 + (j + 0.05 + 0.9 * caso.random(i.shape)) * passo
    return x.ravel(), z.ravel()


# ---------------------------------------------------------------- l'atollo
class Atollo:
    """Le mappe derivano da qui. Attributi: ID NOME LAT LON X0 Z0 LATO PASSO RIQUADRI{nome:(x0,z0,x1,z1,passo)}
    PISTE PUNTI{nome:(x,z,raggio,quota)} IN_ACQUA{nome:(x,z)} STRADE PIAZZOLE[(x,z,ux,uz,terrapieno)] POSTAZIONI[(x,z)]
    PIAZZALE(centro,direzione,lunghezza,larghezza) BARRIERA CANALE DA_VERIFICARE SEME.
    Metodi: terra(x,z,d) quota della terra; mare(x,z,d) -> (quota, corallo); vegetazione(suolo); piante(cuocitore)."""

    PIAZZOLE, POSTAZIONI, STRADE, IN_ACQUA = [], [], [], {}
    USURA = 1.0                                  # quanto si vede che una pista è usata (0 = liscia)

    # ---- quote ----
    def su_pista(self, x, z, margine):
        s = np.full(x.shape, -1e9)
        for p in self.PISTE:
            s = np.maximum(s, rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2 + margine,
                                         p["larghezza"] / 2 + margine))
        return s

    def anelli(self):
        """Terrapieni e postazioni: (centro, raggio, mezza base, altezza, verso dell'apertura, coseno da cui si apre)."""
        anelli = [((x, z), TERRAPIENO_R, TERRAPIENO_MEZZO, TERRAPIENO_ALTO, (ux, uz), 0.50)
                  for x, z, ux, uz, chiude in self.PIAZZOLE if chiude]
        for k, p in enumerate(self.POSTAZIONI):
            a = k * 2.39996
            anelli.append((p, POSTAZIONE_R, POSTAZIONE_MEZZO, POSTAZIONE_ALTA, (np.cos(a), np.sin(a)), 0.70))
        return anelli

    def lavori(self, x, z):
        """Quanto i terrapieni e i sacchi alzano il suolo, e la loro impronta (0..1)."""
        su, impronta = np.zeros(x.shape), np.zeros(x.shape)
        for c, r, mezzo, alto, uscita, aperto in self.anelli():
            sel = vicino_a(x, z, c, r + mezzo + 4)
            if not sel.any():
                continue
            dx, dz = x[sel] - c[0], z[sel] - c[1]
            q = np.hypot(dx, dz)
            verso = (dx * uscita[0] + dz * uscita[1]) / np.maximum(q, 0.1)
            apre = liscio(aperto + 0.22, aperto - 0.12, verso)
            su[sel] = np.maximum(su[sel], alto * liscio(mezzo, 0.0, np.abs(q - r)) * apre)
            impronta[sel] = np.maximum(impronta[sel], liscio(mezzo + 3.0, mezzo - 2.0, np.abs(q - r)) * apre)
        return su, impronta

    def __call__(self, x, z):
        """Quota, distanza dalla costa (positiva a terra) e corallo (0..1)."""
        d = self.coste(x, z)
        h = self.terra(x, z, d)
        # spianati: punti della missione, poi le piste (che vincono), piazzale, piazzole
        for px, pz, r, quota in self.PUNTI.values():
            w = liscio(r + 40.0, r, np.hypot(x - px, z - pz)) * liscio(3.0, 22.0, d)
            h = h * (1 - w) + quota * w
        for p in self.PISTE:
            s = rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2 + 14, p["larghezza"] / 2 + 14)
            w = liscio(-30.0, 0.0, s)
            h = h * (1 - w) + p["quota"] * w
        c, direz, lungo, largo = self.PIAZZALE
        w = liscio(-24.0, 0.0, rettangolo(x, z, c, direz, lungo / 2, largo / 2)) * liscio(-2.0, 14.0, d)
        h = h * (1 - w) + self.QUOTA_PIAZZALE * w
        for px, pz, *_ in self.PIAZZOLE:
            sel = vicino_a(x, z, (px, pz), 60.0)
            if sel.any():
                w = liscio(42.0, 24.0, np.hypot(x[sel] - px, z[sel] - pz)) * liscio(4.0, 30.0, d[sel])
                h[sel] = h[sel] * (1 - w) + self.QUOTA_PIAZZOLA * w
        h = h + self.lavori(x, z)[0] * liscio(6.0, 14.0, d)
        mare, corallo = self.mare(x, z, d)
        fuori = np.maximum(-d, 0.0)
        # attaccato alla riva il mare resta sotto zero; al largo la barriera può affiorare
        sotto = np.minimum(mare, -0.02 - np.minimum(fuori, 12.0) * 0.05 + 30.0 * liscio(20.0, 80.0, fuori))
        h = np.where(d > 0.0, h, sotto)
        h = self.ritocchi(x, z, h)
        return np.minimum(h, QUOTA_MAX), d, np.clip(corallo, 0.0, 1.0)

    def ritocchi(self, x, z, h):
        return h

    # ---- copertura del suolo ----
    def strade_e_spiazzi(self, x, z):
        """Distanza con segno (positiva dentro) da piste di corallo, strade, spiazzi, piazzole e piazzale."""
        s = np.full(x.shape, -1e9)
        mosso = 1.2 * self.mosso(x * 4, z * 4)
        s = np.maximum(s, STRADA_MEZZA - distanza_cammini(x, z, self.STRADE, 16.0) + mosso * 0.6)
        for px, pz, r in self.spiazzi():
            sel = vicino_a(x, z, (px, pz), r + 30.0)
            s[sel] = np.maximum(s[sel], r - np.hypot(x[sel] - px, z[sel] - pz) + 6.0 * self.mosso(x[sel], z[sel]))
        for px, pz, ux, uz, _ in self.PIAZZOLE:
            sel = vicino_a(x, z, (px, pz), 140.0)
            s[sel] = np.maximum(s[sel], PIAZZOLA_R - np.hypot(x[sel] - px, z[sel] - pz) + mosso[sel] * 2)
            s[sel] = np.maximum(s[sel], 5.0 - segmento(x[sel], z[sel], (px, pz), (px + ux * 70, pz + uz * 70)) + mosso[sel])
        for c, r, mezzo, _alto, uscita, aperto in self.anelli():          # corallo fresco sui sacchi: si legge dall'alto
            sel = vicino_a(x, z, c, r + mezzo)
            dx, dz = x[sel] - c[0], z[sel] - c[1]
            q = np.hypot(dx, dz)
            chiuso = (dx * uscita[0] + dz * uscita[1]) / np.maximum(q, 0.1) < aperto
            s[sel] = np.maximum(s[sel], np.where(chiuso, 0.3 * mezzo - np.abs(q - r) + mosso[sel] * 0.6, -1e9))
        for p in self.PISTE:
            r = rettangolo(x, z, p["centro"], p["direzione"], p["lunghezza"] / 2, p["larghezza"] / 2)
            sel = r > -8.0
            if not sel.any():
                continue
            # il corallo battuto non è uniforme: strisce lunghe più rade e i due solchi delle ruote
            dx, dz = x[sel] - p["centro"][0], z[sel] - p["centro"][1]
            u = dx * p["direzione"][0] + dz * p["direzione"][1]
            v = -dx * p["direzione"][1] + dz * p["direzione"][0]
            dentro = (2.7 + self.USURA * (0.9 * self.mosso(u * 0.16, v * 1.4) + 0.5 * self.mosso(u * 0.7 + 900, v * 0.7)
                                          - 1.0 * np.exp(-((np.abs(v) - 8.0) / 3.5) ** 2)))
            # il bordo di una pista di corallo non è tirato col righello
            s[sel] = np.maximum(s[sel], np.minimum(r[sel] + mosso[sel] * 0.9, dentro))
        c, direz, lungo, largo = self.PIAZZALE
        return np.maximum(s, rettangolo(x, z, c, direz, lungo / 2, largo / 2))

    def spiazzi(self):
        return []

    # ---- cottura ----
    def cuoci(self):
        self.dati = QUI.parent / "dati" / self.ID
        MAPPE.mkdir(parents=True, exist_ok=True)
        self.dati.mkdir(parents=True, exist_ok=True)
        self.mosso = Campo(self.SEME + 28, 120)
        self.prepara()
        affiora = self._mappa_e_affiora()
        self._fondale()
        suoli, isole = {}, {}
        for nome, riquadro in self.RIQUADRI.items():
            suoli[nome] = Suolo(self, nome, riquadro)
            isole[nome] = suoli[nome].scrivi(self.dati)
        piante = self._piante(suoli)
        self._json()
        info = {"isole": isole, "piante": piante, "fondale": {"lati": [FONDALE_N, FONDALE_N]}, "affiora": affiora}
        (self.dati / "isole.json").write_text(json.dumps(info, separators=(",", ":")) + "\n")

    def _mappa_e_affiora(self):
        n = int(round(self.LATO / self.PASSO))
        x, z = griglia(self.X0, self.Z0, self.PASSO, n, n)
        h, _, _ = a_fasce(self, x, z)
        in_interi(np.round(h * 20) / 20).tofile(MAPPE / (self.ID + ".bin"))
        # i riquadri (64 x 64) dove la barriera affiora fuori dalle isole: solo lì il disegno mette il terreno
        m = h > -0.3
        for x0, z0, x1, z1, _ in self.RIQUADRI.values():
            m &= ~((x > x0) & (x < x1) & (z > z0) & (z < z1))
        j, i = np.nonzero(m)
        blocchi = sorted(set(zip((i * 64 // n).tolist(), (j * 64 // n).tolist())))
        return [list(b) for b in blocchi] or [[0, 0]]

    def _fondale(self):
        passo = self.LATO / FONDALE_N
        x, z = griglia(self.X0, self.Z0, passo, FONDALE_N, FONDALE_N)
        h, d, cor = a_fasce(self, x, z)
        terra = h > 0.12
        mare = (ndimage.distance_transform_edt(~terra) - ndimage.distance_transform_edt(terra)).astype(np.float32) * passo
        dist = np.where(terra, mare, np.minimum(np.maximum(-d, 0.0), np.maximum(mare, 0.0)))
        a_passi = lambda v, k: np.round(v * k) / k
        fine = np.where(h > -6.0, a_passi(h, 25), a_passi(h, 4))          # al largo bastano passi di 25 cm
        rgba = np.stack([(fine - QUOTA_MIN) / (QUOTA_MAX - QUOTA_MIN), a_passi(np.clip(0.5 + dist / 1024.0, 0, 1), 1024),
                         a_passi(cor, 48), np.zeros_like(cor)], -1)
        scrivi(self.dati / "fondale.bin", rgba.astype("<f2"))

    def _piante(self, suoli):
        """A gruppi per specie e cella: [specie, cella x, cella z, quante] (int32), poi x, y, z, scala, caso (float32)."""
        caso = np.random.default_rng(self.SEME + 43)
        gruppi = {}

        def metti(specie, x, z, y, scala):
            a_passi = lambda a, k: np.round(a * k) / k
            v = np.stack([a_passi(x, 8), a_passi(y, 32), a_passi(z, 8), a_passi(scala, 64),
                          a_passi(caso.random(len(x)), 256)], -1).astype(np.float32)
            cx, cz = np.floor(x / CELLA_PIANTE).astype(int), np.floor(z / CELLA_PIANTE).astype(int)
            for chiave in sorted(set(zip(cx.tolist(), cz.tolist()))):
                sel = (cx == chiave[0]) & (cz == chiave[1])
                gruppi.setdefault((specie, chiave[0], chiave[1]), []).append(v[sel])

        self.piante(caso, suoli, metti)
        conta = [0] * 5
        pezzi = []
        for (specie, cx, cz), v in sorted(gruppi.items()):
            v = np.concatenate(v)
            v = v[caso.permutation(len(v))]          # così togliere la coda (densità) dirada in modo uniforme
            pezzi.append(np.array([specie, cx, cz, len(v)], "<i4").tobytes() + v.astype("<f4").tobytes())
            conta[specie] += len(v)
        scrivi(self.dati / "piante.bin", np.frombuffer(b"".join(pezzi), np.uint8))
        print("casuarine %d, scaevola %d, ciuffi %d, palme %d, blocchi %d" % tuple(conta))
        return {"cella": CELLA_PIANTE}

    def quota_in(self, px, pz):
        return round(float(self(np.array([[px]], float), np.array([[pz]], float))[0][0, 0]), 2)

    def _json(self):
        punti = {n: [float(x), self.quota_in(x, z), float(z)] for n, (x, z, _, _) in self.PUNTI.items()}
        punti.update({n: [float(x), self.quota_in(x, z), float(z)] for n, (x, z) in self.IN_ACQUA.items()})
        c, direz, lungo, largo = self.PIAZZALE
        mappa = {
            "id": self.ID,
            "nome": self.NOME,
            "nota": "metri; x est, z sud (nord = -z). %s.bin: interi a 16 bit senza segno, byte basso prima, righe da nord a "
                    "sud; il campione (i, j) sta in x0 + (i + 0.5) * passo, z0 + (j + 0.5) * passo; quota = quota_min + v / 65535 "
                    "* (quota_max - quota_min). Fuori dal rettangolo vale quota_min. Piste: rettangoli (centro x z, direzione)." % self.ID,
            "origine_geografica": {"lat": self.LAT, "lon": self.LON},
            "rettangolo": [self.X0, self.Z0, self.LATO, self.LATO],
            "passo": self.PASSO,
            "lati": [int(round(self.LATO / self.PASSO))] * 2,
            "quota_min": QUOTA_MIN,
            "quota_max": QUOTA_MAX,
            "file": self.ID + ".bin",
            "piste": self.PISTE,
            "punti": punti,
            "strade": [[[round(float(a), 1), round(float(b), 1)] for a, b in p] for p in self.STRADE],
            "piazzole": [{"centro": [x, self.quota_in(x, z), z], "raggio": PIAZZOLA_R, "uscita": [round(ux, 3), round(uz, 3)],
                          "terrapieno": chiude} for x, z, ux, uz, chiude in self.PIAZZOLE],
            "postazioni": [[x, self.quota_in(x, z), z] for x, z in self.POSTAZIONI],
            "trincee": [],
            "piazzale": {"centro": list(c), "direzione": list(direz), "lunghezza": lungo, "larghezza": largo},
            "barriera": self.BARRIERA,
            "canale": self.CANALE,
            "da_verificare": self.DA_VERIFICARE,
        }
        (MAPPE / (self.ID + ".json")).write_text(json.dumps(mappa, ensure_ascii=False, indent=1) + "\n")
        print("punti", {n: v[1] for n, v in punti.items()})


class Suolo:
    """Che cosa c'è sul terreno di un riquadro di dettaglio: quote, riva, strade, macchia (con i posti dei cespugli), erba
    secca, terra consumata. La macchia dipinta e le piante vere nascono da qui."""

    def __init__(self, m, nome, riquadro):
        x0, z0, x1, z1, passo = riquadro
        nx, nz = int(np.ceil((x1 - x0) / passo)), int(np.ceil((z1 - z0) / passo))
        self.nome, self.area, self.passo = nome, (x0, z0, nx, nz), passo
        x, z = griglia(x0, z0, passo, nx, nz)
        self.x, self.z = x, z
        self.h, self.d, _ = a_fasce(m, x, z)
        self.s = m.strade_e_spiazzi(x, z).astype(np.float32)
        self.d_pista = (-m.su_pista(x, z, 0.0)).astype(np.float32)        # metri fuori dalle piste
        self.impronta = m.lavori(x, z)[1].astype(np.float32)
        self.caso = np.random.default_rng(m.SEME + 100 + list(m.RIQUADRI).index(nome))
        m.vegetazione(self)          # scrive coperto, prob, erba, usata
        self._cespugli(m)
        del self.x, self.z

    def leggi(self, a, x, z):
        return leggi_griglia(a, self.area[0], self.area[1], self.passo, x, z)

    def _cespugli(self, m):
        """I cespugli singoli: fitti al bordo delle macchie, radi lontano. Sono i bordi sfumati."""
        x0, z0, nx, nz = self.area
        macchia = self.coperto.astype(np.float32)
        x, z = sparsi(self.caso, x0, z0, nx * self.passo, nz * self.passo, 6.4)
        u = self.caso.random(len(x))
        raggio = 1.5 + 3.3 * self.caso.random(len(x)) ** 2.6
        sel = ((u < self.leggi(self.prob, x, z)) & (self.leggi(self.d, x, z) > 14) & (self.leggi(macchia, x, z) < 0.6)
               & (self.leggi(self.s, x, z) < -raggio * 0.6 - 1.0) & (self.leggi(self.d_pista, x, z) > raggio + 6)
               & (self.leggi(self.impronta, x, z) < 0.15))
        self.cespugli = np.stack([x[sel], z[sel], raggio[sel]], -1)
        for px, pz, r in self.cespugli:
            disco(macchia, x0, z0, self.passo, (px, pz), r, 0.78)
        self.macchia = macchia * liscio(-0.5, -2.5, self.s).astype(np.float32)

    def libero(self, x, z, margine):
        """Dove una pianta può stare: sulla terra, fuori da piste, strade e lavori."""
        return ((self.leggi(self.h, x, z) > 0.75) & (self.leggi(self.d, x, z) > 9) & (self.leggi(self.s, x, z) < -margine)
                & (self.leggi(self.d_pista, x, z) > margine) & (self.leggi(self.impronta, x, z) < 0.15))

    def scrivi(self, cartella):
        x0, z0, nx, nz = self.area
        u8 = lambda v: np.clip(v * 255.0 + 0.5, 0, 255).astype(np.uint8)
        # lontano da riva il fondale va sotto la soglia di disegno: niente piastrelle per ciò che il mare copre
        h = np.where((self.d < -60.0) & (self.h < 0.0), np.minimum(self.h, -1.5), self.h)
        # al largo il fondo del riquadro non si vede: a gradini (mezzo metro in laguna, dieci nel profondo) pesa meno
        largo = (self.d < -120.0) & (h < -1.5)
        h = np.where(largo, np.where(h < -12.0, np.floor(h / 10.0) * 10.0, np.round(h * 2.0) / 2.0), h)
        a = 0.5 + 0.5 * np.round(self.erba * 16) / 16 - 0.5 * np.round(self.usata * 16) / 16
        maschere = np.stack([u8(0.5 + np.round(np.clip(self.d, -64, 64) * 2) / 256.0), u8(np.round(self.macchia * 32) / 32),
                             u8(0.5 + self.s / 8.0), u8(a)], -1)
        maschere[self.d < -40.0] = (0, 0, 0, 128)                       # mare: niente da ricordare
        scrivi(cartella / (self.nome + "_quote.bin"), in_interi(h))
        scrivi(cartella / (self.nome + "_maschere.bin"), maschere)
        terra = max(int((self.d > 0).sum()), 1)
        print("%s: %d x %d a %.1f m, macchia sul %.0f%% della terra" % (self.nome, nx, nz, self.passo,
              100.0 * float((self.macchia > 0.5).sum()) / terra))
        return {"x0": x0, "z0": z0, "passo": self.passo, "lati": [nx, nz]}
