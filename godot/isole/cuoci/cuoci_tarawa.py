"""Cuoce l'atollo di Tarawa com'era il 20 novembre 1943: Betio a forma d'uccello con la sua pista di corallo, il molo lungo, il
bassofondo che fermò i mezzi da sbarco, la laguna e la fila di isole coperte di palme. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_tarawa.py"""
import numpy as np

from alta import Alta, ovale, pista

BETIO = (-100.0, 70.0)
# la Betio di allora: quella di oggi ha un porto su terra di riporto davanti alla costa nord
RIVA_1943 = [(-1330, -470), (-1080, -500), (-940, -380), (-760, -230), (-520, -190), (-230, -265), (120, -300), (480, -245), (900, -30), (1350, 210), (1800, 520), (2150, 800), (2430, 1040), (2330, 1090), (1850, 900), (1300, 680),
             (720, 440), (0, 340), (-650, 370), (-1230, 400), (-1340, 100)]


def riva_viva(punti, giri=3, storta=11.0):
    """Una costa disegnata a mano: angoli smussati e la riva mossa di qualche metro, se no pare tagliata con le forbici."""
    p = np.asarray(punti, np.float64)
    for _ in range(giri):
        dopo = np.roll(p, -1, axis=0)
        p = np.stack([0.75 * p + 0.25 * dopo, 0.25 * p + 0.75 * dopo], 1).reshape(-1, 2)
    strada = np.cumsum(np.hypot(*(p - np.roll(p, 1, axis=0)).T))
    via = np.roll(p, -1, axis=0) - np.roll(p, 1, axis=0)
    fuori = np.stack([-via[:, 1], via[:, 0]], 1) / (np.hypot(*via.T)[:, None] + 1e-6)
    onda = np.sin(strada / 71.0) + 0.7 * np.sin(strada / 29.0 + 1.3) + 0.5 * np.sin(strada / 163.0 + 0.4)
    return [tuple(q) for q in p + fuori * (onda * storta)[:, None]]


class Tarawa(Alta):
    ID, NOME = "tarawa", "Tarawa e Betio, 20 novembre 1943"
    LAT, LON = 1.3562, 172.93
    PASSO = 20.0
    X0, Z0 = -10240.0, -34560.0
    QUOTA_MAX = 40.0
    ZOOM = 14
    SEME = 4422
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 250.0                          # il tramonto del 20 novembre
    FONDALE_N = 1536
    AREE = {"betio": (-2560.0, -2560.0, 1280, 4.0)}
    PISTE = [pista("betio", "corallo", BETIO, 96.0, 1340.0, 56.0, 3.0)]
    SPIANATE = [(BETIO, 96.0, 700.0, 60.0, 3.0, 90.0)]
    PUNTI = {
        "betio": BETIO, "molo": (150.0, -420.0), "spiaggia_rossa_1": (-800.0, -200.0), "spiaggia_rossa_2": (-200.0, -230.0), "spiaggia_rossa_3": (420.0, -215.0), "spiaggia_verde": (-1290.0, 0.0), "bairiki": (6010.0, 2960.0),
        "bonriki": (24600.0, -1600.0), "buariki": (3500.0, -28500.0), "laguna": (6500.0, -9000.0), "passo": (-3500.0, -6500.0), "trasporti": (-9000.0, -9500.0), "largo_ovest": (-9800.0, 2500.0), "largo_sud": (1000.0, 6000.0),
    }
    TOGLI = [ovale(500, 0, 2600, 1700, 25)]
    TERRE = [riva_viva(RIVA_1943), [(135, -330), (160, -330), (178, -800), (153, -800)]]
    LAGUNE = [([(-1500, -600), (-3300, -5000), (-2800, -12000), (300, -20000), (2300, -28000), (4200, -24500), (8300, -16500), (13500, -10000), (20500, -4000), (24000, -800), (13000, 300), (9000, 2300), (5000, 2700), (2300, 850), (0, -200)], 13.0),
              ([(-2100, -300), (-1700, -1050), (-300, -1000), (800, -950), (1900, -250), (2900, 700), (4300, 1900), (4900, 3000), (3000, 1900), (1900, 1050), (600, 640), (-1300, 620), (-1900, 300)], 1.1)]
    BARRIERE = [(260.0, [(-1700, -500), (-3100, -3500), (-3700, -8000), (-2900, -13000), (-400, -19500), (1700, -26500), (2300, -30000)], [(-3550.0, -6500.0, 420.0)])]
    ZONE = {
        "palmeto": [[(1500, -31800), (6000, -31800), (9000, -21000), (14000, -14000), (27500, -3500), (27500, 600), (13000, 1000), (9500, 3600), (4600, 3600), (4600, 2300), (12500, -900), (22000, -1500), (12000, -10500), (6000, -21000)], ovale(300, 300, 2600, 1500, 20)],
        "radura": [ovale(-80, 80, 1250, 240, 6)],
        "crateri": [ovale(200, 130, 2500, 900, 20)],
    }
    CRATERI = 0.8
    CRATERI_SPOGLIANO = 0.25                     # le palme di Betio restarono in piedi, spezzate ma tante
    STRADE = {"giro_nord": (4.0, [(-740, -10), (-560, -110), (-150, -150), (280, -60), (560, 130)]), "giro_sud": (4.0, [(-740, -10), (-480, 130), (-60, 200), (330, 220), (560, 130)]),
              "coda": (2.4, [(560, 130), (1100, 330), (1650, 650), (2200, 960)]), "molo": (4.0, [(148, -320), (100, -240), (20, -140)]), "sud": (2.2, [(5000, 2900), (8000, 2700), (11500, 900), (14500, -200), (20000, -900), (25200, -900)])}
    PAESI = [(6010.0, 2960.0, 160.0, 0.5), (25300.0, -1500.0, 260.0, 0.45), (3700.0, -28600.0, 240.0, 0.5)]
    MONTE = 0.35
    SPIAGGIA = 22.0
    BORDO, BORDO_SFUMA = 500.0, 1200.0
    TINTE = {"terra": (206, 192, 158), "terra2": (164, 148, 116), "sabbia": (222, 212, 184), "sabbia2": (190, 176, 144), "erba": (128, 134, 78), "erba2": (158, 154, 104)}
    TERRA_STRADE = (0.540, 0.480, 0.360)
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS, pubblico dominio)"
    DA_VERIFICARE = ["riva di Betio nel 1943 disegnata a mano", "posto e verso esatti della pista e dei raccordi", "scogliera a ovest, passaggio e fondali della laguna disegnati a mano", "larghezza del molo (qui un argine)"]

    def ritocca_quote(self, x, z, h):
        """Il radar misura le chiome delle palme: un atollo vero sta a tre o quattro metri."""
        return np.minimum(h, 3.0 + 0.2 * np.maximum(h - 3.0, 0.0))


if __name__ == "__main__":
    Tarawa().cuoci()
