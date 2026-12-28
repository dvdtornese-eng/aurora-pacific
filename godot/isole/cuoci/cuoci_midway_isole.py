"""Cuoce le isole inventate attorno a Midway, solo per la Battaglia aperta (Davide, 25/12: «metti delle isolette, dei vulcani»,
e basi avversarie su alcune). Si posano sopra l'atollo vero senza toccarlo (`ambiente.contorno` nello scenario): vulcano che fuma
a ovest, cono spento a est, isola di monti a sud, faraglioni e tre isolette con la spianata per una base. Non esistono: sono una
scelta di gioco. Non si scaricano quote: le forme sono tutte qui, con un seme fisso. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_midway_isole.py"""
import json

import numpy as np
from scipy import ndimage

from alta import MAPPE, Alta, Griglia, Zona, ovale, pista
from rumore import Campo, liscio

# centro, raggio x, raggio z, quanto è frastagliata la costa (parte del raggio)
VULCANO = ((-15000.0, -2000.0), 2500.0, 2300.0, 0.21)
CONO = ((11800.0, -2600.0), 2000.0, 1800.0, 0.23)
MONTI = ((4500.0, 9800.0), 2300.0, 1600.0, 0.18)
BASE_OVEST = ((-8600.0, -3480.0), 1200.0, 780.0, 0.11)
BASE_SUD = ((2200.0, 7000.0), 860.0, 590.0, 0.11)
BASE_EST = ((9500.0, 500.0), 560.0, 420.0, 0.13)
ISOLE = [VULCANO, CONO, MONTI, BASE_OVEST, BASE_SUD, BASE_EST]
# isolette sullo sfondo (x, z, mezzo largo, mezzo lungo, altezza): la maggior parte in cerchio attorno al confine della battaglia
# (18,7 km dal suo centro), per far vedere dove finisce; due più vicine
ISOLETTE = [(-300.0, -23600.0, 700.0, 520.0, 230.0), (-7000.0, -21800.0, 520.0, 420.0, 170.0), (6500.0, -22300.0, 820.0, 560.0, 300.0),
            (12500.0, -18500.0, 560.0, 640.0, 200.0), (17800.0, -5000.0, 620.0, 900.0, 280.0), (16800.0, 3800.0, 480.0, 420.0, 150.0),
            (12000.0, 9800.0, 900.0, 620.0, 330.0), (-1800.0, 13500.0, 760.0, 480.0, 210.0), (-10500.0, 10500.0, 620.0, 720.0, 260.0),
            (-17000.0, 6000.0, 850.0, 600.0, 310.0), (-18500.0, -9500.0, 540.0, 760.0, 240.0), (-13500.0, -19500.0, 700.0, 520.0, 270.0),
            (-5500.0, 9000.0, 380.0, 300.0, 120.0), (13500.0, -7500.0, 420.0, 340.0, 140.0)]
# faraglioni (x, z, raggio, altezza) e scogli al largo delle isole grandi
FARAGLIONI = [(7600.0, -1400.0, 150.0, 210.0), (7880.0, -1150.0, 95.0, 130.0), (7360.0, -1080.0, 75.0, 85.0), (7960.0, -1600.0, 110.0, 110.0),
              (7180.0, -1660.0, 60.0, 55.0), (-12350.0, -500.0, 160.0, 160.0), (-12060.0, -180.0, 80.0, 70.0), (2000.0, 10950.0, 170.0, 150.0),
              (6900.0, 8500.0, 110.0, 95.0), (10150.0, -900.0, 120.0, 70.0),
              (1100.0, -23200.0, 150.0, 130.0), (7900.0, -21600.0, 130.0, 110.0), (17300.0, -3600.0, 170.0, 160.0), (13300.0, 9000.0, 140.0, 120.0),
              (-9500.0, 11500.0, 160.0, 150.0), (-18100.0, -8300.0, 140.0, 130.0), (-16000.0, 6900.0, 120.0, 90.0)]
CRATERE_VULCANO, CRATERE_CONO = (-15000.0, -2000.0), (11800.0, -2600.0)


class Contorno(Alta):
    ID, NOME = "midway_isole", "Isole attorno a Midway (inventate)"
    LAT, LON = 28.2075, -177.35                  # lo stesso zero di Midway
    N, PASSO, LIVELLI = 1024, 40.0, 7
    X0, Z0 = -20480.0, -24576.0
    QUOTA_MAX = 1000.0
    SEME = 6472
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 284.0                          # le 17:05 del 4 giugno: il sole è a ovest
    FONDALE_N, NORMALI_N, MASCHERA_N = 1024, 1536, 1024
    RIPIDO = 2.4                                 # faraglioni e fianchi cadono in mare
    SPIAGGIA = 30.0
    MONTE = 0.92
    TONO_FORESTA = (1.4, 1.65, 1.0)
    ALBERI_ALMENO = 2600.0                       # isole che si guardano tutte da fuori
    AREE = {
        "vulcano": (-17920.0, -4736.0, 720, 8.0),
        "cono": (9600.0, -4736.0, 640, 8.0),
        "monti": (1920.0, 7424.0, 640, 8.0),
        "ovest": (-10240.0, -4736.0, 640, 5.0),
        "sud": (640.0, 6144.0, 512, 5.0),
        "est": (8320.0, -256.0, 512, 5.0),
        "faraglioni": (7040.0, -2176.0, 256, 5.0),
    }
    PISTE = [pista("ovest", "corallo", (-8200.0, -3500.0), 90.0, 1200.0, 60.0, 3.0)]
    SPIANATE = [((-8200.0, -3500.0), 90.0, 660.0, 60.0, 3.0, 110.0), ((-8200.0, -3730.0), 90.0, 170.0, 120.0, 3.0, 80.0),
                ((2400.0, 6950.0), 90.0, 150.0, 120.0, 4.0, 110.0), ((9400.0, 500.0), 0.0, 150.0, 120.0, 4.0, 110.0)]
    PUNTI = {
        "vulcano": CRATERE_VULCANO, "cono": CRATERE_CONO, "monti": MONTI[0], "faraglioni": (7600.0, -1400.0),
        "base_ovest": (-8200.0, -3500.0), "base_sud": (2500.0, 7000.0), "base_sud_spiaggia": (2950.0, 7100.0), "base_sud_largo": (3650.0, 7250.0),
        "base_est": (9500.0, 500.0), "base_est_spiaggia": (9940.0, 500.0), "base_est_largo": (10650.0, 500.0),
    }
    ZONE = {
        "radura": [ovale(-8200, -3500, 700, 130), ovale(-8200, -3730, 230, 170), ovale(2400, 6950, 210, 180), ovale(9400, 500, 190, 200)],
        "palmeto": [ovale(-8900, -3380, 200, 260), ovale(-7560, -3330, 170, 250), ovale(2750, 7180, 260, 170), ovale(9760, 660, 240, 180)],
        # il cono di cenere del vulcano e due colate che scendono al mare
        "nuda": [ovale(-15000, -2000, 1080, 990), [(-14300, -1900), (-13600, -1500), (-12900, -1250), (-12750, -1000), (-13700, -1150), (-14400, -1600)], [(-14800, -2250), (-14200, -2500), (-13500, -3000), (-12800, -3150), (-12600, -2900), (-13400, -2650), (-14200, -2150), (-14800, -1850)],
                 [(-15200, -1700), (-15500, -900), (-15350, -100), (-15700, 300), (-15950, 200), (-15750, -500), (-15800, -1200), (-15350, -1950)]],
        "kunai": [ovale(4200, 10200, 900, 500), ovale(12400, -1900, 700, 500)],
    }
    PAESI = []
    TINTE = {"nuda": (128, 102, 82), "nuda2": (78, 62, 54), "roccia": (112, 100, 86), "roccia2": (66, 59, 52),
             "sabbia": (196, 182, 142), "sabbia2": (170, 154, 116)}
    FONTI = "Isole inventate per la Battaglia aperta: forme generate da isole/cuoci/cuoci_midway_isole.py"
    DA_VERIFICARE = []

    def _json(self):
        super()._json()
        # la bocca del vulcano, da cui sale il fumo (isole/fumo_vulcano.gd)
        via = MAPPE / (self.ID + ".json")
        mappa = json.loads(via.read_text())
        x, z = CRATERE_VULCANO
        mappa["fumi"] = [[x, round(float(self.q(np.array([x]), np.array([z]))[0]), 1), z]]
        via.write_text(json.dumps(mappa, indent=1, ensure_ascii=False) + "\n")

    # ---------------------------------------------------------------- le forme
    def _raggio(self, x, z, isola, caso):
        """Distanza dal centro in raggi (1 = costa), con la costa mossa a baie e promontori."""
        (cx, cz), rx, rz, mossa = isola
        r = np.hypot((x - cx) / rx, (z - cz) / rz)
        return r + mossa * np.clip(caso["baie"](x + cx, z - cz), -1.6, 1.6) + 0.35 * mossa * caso["denti"](x, z)

    def prepara(self):
        """Come alta.prepara, ma la terra e le quote non vengono dalle tessere: le disegniamo qui."""
        self.nr = {k: Campo(self.SEME + s, m * v, n=2048, minimo=2.0 * v, massimo=min(m / 10.0 * v, 900.0)) for k, s, m, v in
                   (("largo", 1, 4300, 6), ("riva", 2, 420, 16), ("sasso", 3, 160, 24))}
        self.zone = {k: [Zona(p) for p in v] for k, v in self.ZONE.items()}
        self.lagune = []
        caso = {"baie": Campo(self.SEME + 41, 9000.0, n=1024, beta=1.6, minimo=260.0, massimo=1500.0),
                "denti": Campo(self.SEME + 42, 3000.0, n=1024, beta=1.2, minimo=40.0, massimo=240.0),
                "creste": Campo(self.SEME + 43, 6000.0, n=1024, beta=1.5, minimo=150.0, massimo=900.0),
                "sassi": Campo(self.SEME + 44, 2000.0, n=1024, beta=1.1, minimo=60.0, massimo=250.0)}
        n16, p16 = 4096, self.LATO / 4096
        x, z = self.centri(self.X0, self.Z0, p16, n16)
        terra = np.zeros(x.shape, bool)
        for isola in ISOLE + [((x_, z_), a_, b_, 0.2) for x_, z_, a_, b_, _ in ISOLETTE]:
            (cx, cz), rx, rz, _ = isola
            vicino = (np.abs(x - cx) < 1.7 * rx) & (np.abs(z - cz) < 1.7 * rz)
            terra[vicino] |= self._raggio(x[vicino], z[vicino], isola, caso) < 1.0
        for fx, fz, fr, _ in FARAGLIONI:
            vicino = (np.abs(x - fx) < 2.0 * fr) & (np.abs(z - fz) < 2.0 * fr)
            terra[vicino] |= np.hypot(x[vicino] - fx, z[vicino] - fz) < fr * (1.0 + 0.22 * np.clip(caso["denti"](x[vicino] * 3.0, z[vicino] * 3.0), -1.5, 1.5))
        pezzi, _ = ndimage.label(terra)
        terra &= (np.bincount(pezzi.ravel()) >= 12)[pezzi]
        d = (ndimage.distance_transform_edt(terra) - ndimage.distance_transform_edt(~terra)).astype(np.float32) * p16
        d -= np.sign(d) * p16 / 2
        self.costa = Griglia(ndimage.gaussian_filter(d, self.COSTA_LISCIA), self.X0, self.Z0, p16)
        del x, z, d, terra, pezzi
        x, z = self.centri(self.X0, self.Z0, self.PASSO, self.N)
        self.h = self._quote(x, z, self._rilievo(x, z, caso))
        self._legge_quote()

    def _rilievo(self, x, z, caso):
        h = 2.0 + 1.6 * caso["sassi"](x, z)
        h = np.maximum(h, self._vulcano(x, z, caso, VULCANO, 920.0, 300.0, 200.0, 13))
        h = np.maximum(h, self._vulcano(x, z, caso, CONO, 540.0, 240.0, 110.0, 9))
        # l'isola dei monti: tre cime unite da una cresta, con valli
        r = self._raggio(x, z, MONTI, caso)
        dentro = np.clip(1.0 - r, 0.0, 1.0)
        m = np.zeros(x.shape, np.float32)
        for cx, cz, larga, alta in ((3900.0, 9700.0, 900.0, 610.0), (5200.0, 10100.0, 750.0, 450.0), (5900.0, 9300.0, 520.0, 300.0)):
            m = np.maximum(m, alta * np.exp(-(np.hypot(x - cx, z - cz) / larga) ** 1.6))
        gole = np.abs(caso["creste"](x, z))
        m = m * (1.0 - 0.24 * liscio(0.9, 0.0, gole)) * liscio(0.0, 0.45, dentro) + 26.0 * liscio(0.0, 0.2, dentro)
        h = np.maximum(h, m * (r < 1.25))
        # le isolette dello sfondo: una schiena sola, con le sue gole
        for cx, cz, rx, rz, alta in ISOLETTE:
            vicino = (np.abs(x - cx) < 1.7 * rx) & (np.abs(z - cz) < 1.7 * rz)
            r = self._raggio(x[vicino], z[vicino], ((cx, cz), rx, rz, 0.2), caso)
            gole = np.abs(caso["creste"](x[vicino] * 2.0, z[vicino] * 2.0))
            m = alta * np.clip(1.0 - r, 0.0, 1.0) ** 0.8 * (1.0 - 0.28 * liscio(0.9, 0.0, gole)) + 9.0 * liscio(1.0, 0.75, r)
            h[vicino] = np.maximum(h[vicino], m)
        # le colline delle tre isolette delle basi: il resto resta basso, per piste, edifici e sbarchi
        for cx, cz, rx, rz, alta in ((-8350.0, -3150.0, 260.0, 120.0, 62.0), (-9150.0, -3980.0, 330.0, 170.0, 105.0), (1650.0, 7020.0, 230.0, 300.0, 112.0), (-7950.0, -3120.0, 170.0, 110.0, 44.0),
                                     (2130.0, 6880.0, 150.0, 190.0, 74.0), (9130.0, 380.0, 150.0, 200.0, 68.0)):
            u = np.hypot((x - cx) / rx, (z - cz) / rz)
            h = np.maximum(h, alta * np.exp(-u ** 2.2) * (1.0 + 0.14 * np.clip(caso["sassi"](x, z), -1.5, 1.5)))
        # faraglioni: torri con la cima rotta
        for fx, fz, fr, fa in FARAGLIONI:
            u = np.hypot(x - fx, z - fz) / fr
            h = np.maximum(h, fa * liscio(1.25, 0.25, u) * (1.0 + 0.2 * np.clip(caso["sassi"](x * 2.0, z * 2.0), -1.5, 1.5)))
        return h.astype(np.float32)

    def _vulcano(self, x, z, caso, isola, cima, bocca, fonda, costole):
        """Un cono con il cratere aperto, costole e canaloni che scendono a raggiera."""
        (cx, cz), rx, rz, _ = isola
        r = self._raggio(x, z, isola, caso)
        d = np.hypot(x - cx, z - cz)
        lato = 0.5 * (rx + rz)
        sale = np.clip(1.0 - (d - bocca) / (lato - bocca), 0.0, 1.0)
        h = 14.0 + cima * (0.16 * sale + 0.84 * sale ** 2.1)
        angolo = np.arctan2(z - cz, x - cx) + 0.35 * caso["creste"](x, z) * liscio(bocca, lato, d)
        canali = np.abs(np.sin(angolo * costole * 0.5))
        h = h * (1.0 - 0.17 * liscio(0.55, 0.0, canali) * liscio(0.04, 0.35, sale) * liscio(1.0, 0.75, sale))
        h += 11.0 * np.clip(caso["sassi"](x, z), -1.6, 1.6) * liscio(0.05, 0.4, sale)
        # il cratere, con l'orlo sbrecciato verso il mare a sud-est
        orlo = cima * (1.0 - 0.14 * np.clip(np.cos(np.arctan2(z - cz, x - cx) - 0.75), 0.0, 1.0) ** 6)
        dentro = orlo - fonda * np.clip(1.0 - (d / bocca) ** 2, 0.0, 1.0)
        h = np.where(d < bocca, dentro, np.minimum(h, orlo + 6.0))
        return (h * liscio(1.06, 0.88, r)).astype(np.float32)

    def dal_bordo(self, x, z):
        return np.full(x.shape, 1.0e5, np.float32)          # nessuna isola tocca il bordo

    def piattaforma(self, x, z):
        """Attorno alle basi un bassofondo largo e chiaro, come negli atolli; i vulcani cadono nel blu."""
        largo = 90.0 + 0.0 * x
        for (cx, cz), rx, _, _ in (BASE_OVEST, BASE_SUD, BASE_EST):
            largo = largo + 170.0 * liscio(rx + 900.0, rx + 100.0, np.hypot(x - cx, z - cz))
        return np.maximum(largo * (1.0 + 0.30 * self.nr["largo"](x, z)), 45.0)


if __name__ == "__main__":
    Contorno().cuoci()
