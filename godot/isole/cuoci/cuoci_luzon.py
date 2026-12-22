"""Cuoce Luzon centrale com'era nel 1941-44: Clark Field con zero in mezzo alla pista, la piana di risaie e canna, il monte
Arayat, i Zambales col Pinatubo ancora intero, il golfo di Lingayen a nord e la baia di Manila a sud. È larga quasi 200 km
perché da 5.000 m si vedono tutte e due le coste. Legge le tessere pubbliche delle quote; la parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_luzon.py"""
import numpy as np

from alta import Alta, pista
from rumore import liscio

LAT, LON = 15.186, 120.56
QUOTA_CLARK = 148.0


def ll(*coppie):
    """Da gradi (lat, lon, lat, lon, …) a punti in metri: in una piana così le strade si scrivono con le città."""
    s = np.sin(np.radians(LAT))
    mla, mlo = 110574.0 + 1120.0 * s * s, 111320.0 * np.cos(np.radians(LAT))
    return [(round((lo - LON) * mlo), round(-(la - LAT) * mla)) for la, lo in zip(coppie[::2], coppie[1::2])]


CITTA = {
    "angeles": (15.145, 120.588, 900), "mabalacat": (15.222, 120.573, 420), "bamban": (15.274, 120.567, 380), "capas": (15.331, 120.590, 450),
    "tarlac": (15.486, 120.589, 1000), "gerona": (15.606, 120.600, 480), "paniqui": (15.668, 120.588, 520), "san_fernando": (15.029, 120.690, 900),
    "guagua": (14.966, 120.633, 600), "malolos": (14.843, 120.811, 800), "magalang": (15.215, 120.662, 380), "arayat": (15.150, 120.769, 420),
    "concepcion": (15.325, 120.655, 460), "porac": (15.071, 120.542, 350), "floridablanca": (14.975, 120.529, 420), "la_paz": (15.443, 120.729, 380),
    "cabanatuan": (15.486, 120.967, 900), "gapan": (15.308, 120.946, 500), "dagupan": (16.043, 120.335, 900), "manila": (14.590, 120.985, 4200),
    "baliuag": (14.955, 120.898, 600), "victoria": (15.578, 120.682, 400), "san_miguel": (15.146, 120.978, 400), "mexico": (15.065, 120.720, 380),
}


class Luzon(Alta):
    ID, NOME = "luzon", "Luzon centrale: Clark Field, dal golfo di Lingayen alla baia di Manila"
    LAT, LON = LAT, LON
    PASSO = 96.0
    X0, Z0 = -89088.0, -119808.0                 # multipli di 3.072 m (il sessantaquattresimo del lato)
    QUOTA_MAX = 2700.0
    ZOOM = 11                                    # quattro punti di tessera per punto: basta a 96 m
    SEME = 4112
    SOLE_AZIMUT = 150.0                          # fra il mezzogiorno di dicembre (op1-g1) e il mattino di novembre (op9-g2)
    FONDALE_N = 1024
    AREE = {"piana": (-24576.0, -30720.0, 2048, 24.0, True), "clark": (-6144.0, -6144.0, 1536, 8.0)}
    PISTE = [pista("clark", "erba", (0.0, 0.0), 20.4, 1500.0, 190.0, QUOTA_CLARK),
             pista("clark_piazzale", "corallo", (-330.0, 90.0), 20.4, 620.0, 60.0, QUOTA_CLARK)]
    SPIANATE = [((0.0, 0.0), 20.4, 1000.0, 620.0, QUOTA_CLARK, 1100.0)]
    PUNTI = {"clark": (0.0, 0.0), "stotsenburg": (-1900.0, 350.0), "arayat": (19728.0, -2160.0), "pinatubo": (-22600.0, 4800.0),
             **{k: ll(*CITTA[k][:2])[0] for k in ("angeles", "mabalacat", "bamban", "tarlac", "san_fernando", "manila", "dagupan")},
             "lingayen": ll(16.12, 120.25)[0], "baia_manila": ll(14.70, 120.75)[0]}
    KUNAI_VIVO, KUNAI_GOLE = 1.0, 3.0
    ALBERI_ENTRO = 38000.0
    GRANA_LONTANA = (40000.0, 1.0, 3.0)          # 196 km di lato: senza, le quote pesano 5,3 MB invece di 3,5
    TERRA_STRADE = (0.300, 0.225, 0.140)
    TONO_FORESTA = (1.45, 1.55, 1.0)
    TINTE = {"erba": (122, 122, 66), "erba2": (142, 132, 80), "foresta": (54, 66, 32), "foresta2": (40, 54, 26), "chiara": (88, 96, 48),
             "crinale": (120, 116, 66), "kunai": (156, 146, 88), "kunai2": (128, 130, 68), "kunai_secca": (176, 154, 104),
             "terra": (162, 134, 98), "terra2": (132, 106, 76), "sabbia": (168, 154, 124), "sabbia2": (132, 120, 96), "fiume": (124, 116, 86),
             "ghiaia": (178, 168, 146), "roccia": (120, 108, 86)}
    PIANA = (0.02, 0.07)
    FIUMI_DA, FIUMI_LARGHI, FIUMI_MASSIMO, GALLERIA, BOSCHETTI, SFUMA_ZONE = 45.0, 2.6, 140.0, 130.0, 1.35, 4.0
    # la piana: risaie quasi mature o già mietute, canna fra Angeles e San Fernando; campi piccoli con argini d'erba
    ZONE = {
        "campi": [ll(16.02, 120.20, 16.05, 120.60, 15.90, 120.75, 15.72, 120.98, 15.50, 121.05, 15.15, 121.03, 14.90, 120.98, 14.74, 120.92,
                     14.80, 120.70, 14.86, 120.52, 15.02, 120.50, 15.09, 120.545, 15.155, 120.570, 15.20, 120.580, 15.30, 120.592, 15.42, 120.53, 15.62, 120.44,
                     15.85, 120.30)],
        # attorno a Clark e ai piedi dei monti: cogon e talahib, erba alta e secca
        "kunai": [ll(15.26, 120.42, 15.31, 120.61, 15.21, 120.60, 15.12, 120.585, 15.02, 120.52, 14.93, 120.45, 15.06, 120.42, 15.16, 120.44),
                  ll(15.45, 120.36, 15.45, 120.55, 15.31, 120.58, 15.28, 120.42)],
        "mangrovia": [ll(14.90, 120.52, 14.93, 120.72, 14.86, 120.86, 14.74, 120.96, 14.70, 120.90, 14.74, 120.56)],
        "porto": [],
    }
    CAMPO_ALTO, CAMPO_LARGO, CAMPI_ANGOLI = 150.0, 230.0, (8.0, -20.0, 34.0)
    CAMPI_TONI = [(144, 126, 88), (154, 140, 94), (156, 144, 92), (146, 140, 84), (134, 135, 78), (120, 127, 70), (108, 118, 62)]
    CAMPI_COLTURA, CAMPI_VIOTTOLI, CAMPI_PENDENZA, CAMPI_QUOTA = 0.0, 0.0, 0.035, 190.0
    STRADE = {
        "statale_3": (4.0, ll(14.62, 120.98, 14.76, 120.93, 14.843, 120.811, 14.916, 120.764, 15.029, 120.690, 15.145, 120.588, 15.222, 120.573,
                              15.274, 120.567, 15.331, 120.590, 15.486, 120.589, 15.606, 120.600, 15.668, 120.588, 15.733, 120.567, 15.89, 120.60,
                              16.02, 120.52)),
        "ferrovia": (2.6, ll(14.62, 120.97, 14.85, 120.80, 14.91, 120.76, 15.035, 120.683, 15.142, 120.594, 15.219, 120.580, 15.276, 120.572,
                             15.333, 120.596, 15.484, 120.597, 15.666, 120.594, 15.735, 120.560, 15.85, 120.43, 16.040, 120.340)),
        "stotsenburg": (3.4, [(3000, 4540), (1500, 2600), (-700, 1500), (-1900, 350), (-2500, -900)]),
        "clark_ovest": (3.0, [(-1100, 1200), (-560, 180), (-260, -650), (100, -1500), (1400, -3980)]),
        "magalang": (2.8, ll(15.145, 120.588, 15.215, 120.662, 15.325, 120.655, 15.331, 120.590)),
        "arayat": (2.8, ll(15.029, 120.690, 15.065, 120.720, 15.150, 120.769, 15.308, 120.946, 15.486, 120.967)),
        "olongapo": (2.8, ll(15.029, 120.690, 14.966, 120.633, 14.975, 120.529, 14.89, 120.47)),
        "porac": (2.6, ll(15.145, 120.588, 15.071, 120.542, 14.975, 120.529)),
        "la_paz": (2.6, ll(15.486, 120.589, 15.443, 120.729, 15.486, 120.967)),
    }
    PAESI = [(*ll(la, lo)[0], float(r), 0.75) for la, lo, r in CITTA.values()] + [(-1900.0, 250.0, 700.0, 0.35), (-700.0, 620.0, 260.0, 0.45)]
    SPIAGGIA = 60.0
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS e, al largo, ETOPO1 della NOAA, pubblico dominio)"
    DA_VERIFICARE = ["misure e verso del campo in erba di Clark nel 1941 (qui sull'asse delle piste di oggi) e posto degli hangar",
                     "cima del Pinatubo prima del 1991 rifatta a mano a 1.745 m", "risaie, canna e praterie disegnate a mano",
                     "la costa a est di Cabanatuan è anticipata per finire nella mappa"]

    def ritocca_quote(self, x, z, h):
        # il Pinatubo prima dell'eruzione del 1991: niente caldera né lago, una cupola boscosa di 1.745 m
        r = np.hypot(x - self.PUNTI["pinatubo"][0], z - self.PUNTI["pinatubo"][1])
        cupola = 1745.0 - 0.10 * r - 0.00016 * r * r + 26.0 * self.nr["riva"](x * 0.3, z * 0.3)
        return np.where(r < 2600.0, np.maximum(h, cupola * liscio(2600.0, 1700.0, r)), h)

    def copertura(self, s):
        # la piana è quasi tutta aperta, i monti boscosi con molte creste d'erba (bruciate ogni anno)
        monti = liscio(90.0, 380.0, s.h + 60.0 * s.medio + 500.0 * s.pend)
        rada = liscio(1.7 - 2.6 * monti, 2.4 - 2.6 * monti, 0.7 * s.medio + 0.5 * s.fine + 0.3 * s.minuto - 0.35 * liscio(1.0, 9.0, s.conca))
        return np.maximum(rada, liscio(-3.0, -12.0, s.conca)) * np.ones(s.x.shape, np.float32)


if __name__ == "__main__":
    Luzon().cuoci()
