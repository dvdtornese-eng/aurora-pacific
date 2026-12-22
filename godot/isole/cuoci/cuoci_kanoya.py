"""Cuoce Kanoya e il sud del Kyushu com'erano nel maggio 1945: le basi della Marina sulla terrazza di cenere (Kanoya, Kasanohara,
Kushira), la baia di Kagoshima, il vulcano Sakurajima e il Kaimon. La campagna giapponese è in giappone.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_kanoya.py"""
import numpy as np

from alta import ovale, pista, sopra
from giappone import Giappone
from rumore import liscio

KANOYA, KASANOHARA, KUSHIRA = (-560.0, -10.0), (4277.0, -2029.0), (8000.0, -3450.0)
SAKURAJIMA = (-17870.0, -25092.0)


class Kanoya(Giappone):
    ID, NOME = "kanoya", "Kanoya e la baia di Kagoshima, maggio 1945"
    LAT, LON = 31.3667, 130.845
    X0, Z0 = -40960.0, -35840.0
    QUOTA_MAX = 1300.0
    SEME = 4421
    SOLE_AZIMUT = 105.0                          # metà mattina di maggio
    FONDALE_N = 1024
    AREE = {"terrazza": (-6400.0, -8960.0, 2048, 10.0), "kanoya": (-3840.0, -2560.0, 1280, 4.0)}
    PISTE = [pista("kanoya", "cemento", KANOYA, 79.0, 1760.0, 50.0, 62.0), pista("kanoya_2", "cemento", (-640.0, -430.0), 84.0, 1700.0, 50.0, 62.0),
             pista("kasanohara", "erba", KASANOHARA, 90.0, 1500.0, 60.0, 53.0, usura=0.8), pista("kasanohara_2", "erba", (4400.0, -2050.0), 0.0, 1300.0, 60.0, 53.0, usura=0.8),
             pista("kushira", "cemento", KUSHIRA, 88.0, 1300.0, 50.0, 52.0), pista("kushira_2", "cemento", (7900.0, -3900.0), 60.0, 1200.0, 50.0, 52.0)]
    SPIANATE = [((-600.0, -220.0), 81.0, 1060.0, 420.0, 62.0, 420.0), ((4330.0, -2040.0), 90.0, 860.0, 720.0, 53.0, 380.0), ((7950.0, -3650.0), 78.0, 780.0, 480.0, 52.0, 300.0)]
    PUNTI = {
        "kanoya": KANOYA, "hangar": (-700.0, -780.0), "kasanohara": KASANOHARA, "kushira": KUSHIRA, "citta": (800.0, -1900.0), "sakurajima": SAKURAJIMA, "kagoshima": (-27300.0, -25000.0), "kaimon": (-30131.0, 20701.0),
        "sata": (-17500.0, 40500.0), "baia": (-12000.0, 4000.0), "shibushi": (23000.0, -4000.0), "costa_est": (17000.0, -2500.0), "arrivo_est": (34000.0, 9000.0), "largo_sud": (14000.0, 38000.0), "uscita": (30000.0, 16000.0),
        "monti_takakuma": (-3500.0, -13000.0), "monti_kimotsuki": (9000.0, 14000.0),
    }
    ZONE = {
        "campi": [[(-45000, -40000), (45000, -40000), (45000, 50000), (-45000, 50000)]],
        "citta": [[(-29800, -23500), (-28500, -28500), (-26000, -28500), (-25800, -24000), (-27000, -20500), (-29500, -21000)], ovale(900, -1950, 900, 520, 20)],
        "officine": [ovale(-750, -850, 620, 150, -9)],
        "nuda": [ovale(SAKURAJIMA[0], SAKURAJIMA[1], 2600, 2700, 0)],
        "porto": [ovale(-22000, -18000, 9000, 20000, 0)],
        "radura": [], "crateri": [ovale(-600, -220, 1050, 430, -9)],
    }
    CRATERI = 0.16                               # le bombe dei mesi prima: poche buche, non un paesaggio lunare
    TERRAZZE, COLLINE, BOSCO_DA = (22.0, 34.0), (150.0, 260.0), (0.10, 0.17)
    FIUMI_DA, FIUMI_LARGHI, FIUMI_MASSIMO, GALLERIA = 18.0, 2.6, 45.0, 55.0
    CAMPO_ALTO, CAMPO_LARGO, CAMPI_ANGOLI = 110.0, 180.0, (9.0, -24.0, 38.0)
    CAMPI_COLTURA, CAMPI_VIOTTOLI, CAMPI_PENDENZA, CAMPI_QUOTA, BOSCHETTI = 0.0, 0.0, 0.10, 330.0, 1.5
    # maggio: orzo maturo e patate dolci sulle terrazze, risaie ancora in secca o appena allagate in basso
    CAMPI_TONI = [(118, 112, 78), (104, 112, 66), (96, 104, 84), (112, 124, 64), (100, 116, 56), (128, 118, 80), (92, 110, 54)]
    ALTOPIANO = np.array([(170, 148, 88), (112, 96, 76), (102, 122, 58), (156, 140, 84), (90, 114, 50), (124, 104, 80), (110, 126, 62)], np.float32)
    STRADE = {
        "kanoya": (3.2, [(-4700, 2600), (-2600, 1500), (-900, 900), (500, -900), (1100, -1900), (3200, -3100), (6200, -4300), (9500, -4600), (14500, -3800), (17000, -7500), (20500, -11000), (26000, -13500)]),
        "baia": (3.0, [(-4700, 2600), (-6000, -3500), (-9500, -9000), (-14000, -11500), (-13500, -18500)]), "sud": (3.0, [(-4700, 2600), (-5500, 9500), (-6800, 15000), (-8300, 21000), (-10500, 27500), (-15500, 32000)]),
        "kagoshima": (3.6, [(-27000, -28000), (-26800, -22500), (-29500, -16000), (-30800, -10000), (-29800, -2500), (-27000, 5500), (-21500, 10500), (-20000, 14500)]), "campo": (2.8, [(1100, -1900), (400, -1150), (-700, -900), (-1900, -650)]),
        "tarumizu": (2.6, [(1100, -1900), (2500, -7000), (4000, -14000)]), "kimotsuki": (2.8, [(3200, -3100), (5200, -300), (8500, 1300), (12500, 1200), (15200, 500)]),
    }
    PAESI = [(x, z, r, 0.8) for x, z, r in ((9300, -4700, 420), (-4700, 2500, 380), (-13800, -12000, 480), (-19800, 13800, 650), (-21500, -17500, 200), (24000, -12200, 700), (12500, 1000, 420), (5200, -300, 300),
                                           (-6800, 15800, 420), (-37600, -500, 500), (36500, -11500, 500), (2700, -7100, 260), (6300, -8300, 260), (13500, -7200, 380), (-30500, -10500, 420), (-24600, 20800, 380))]
    TINTE = {
        "erba": (112, 122, 62), "erba2": (132, 134, 76), "foresta": (50, 68, 32), "foresta2": (38, 56, 26), "chiara": (82, 100, 46), "crinale": (66, 84, 38), "vallone": (26, 40, 18), "nebbiosa": (62, 74, 44),
        "terra": (146, 126, 98), "terra2": (112, 96, 74), "sabbia": (178, 162, 130), "sabbia2": (136, 122, 98), "fiume": (78, 92, 76), "ghiaia": (160, 150, 128), "tetto": (112, 113, 114), "tetto2": (84, 85, 88),
        "nuda": (98, 90, 82), "nuda2": (70, 64, 60), "roccia": (112, 102, 88), "roccia2": (76, 70, 62), "muschio": (72, 82, 46),
    }
    TERRA_STRADE = (0.300, 0.250, 0.185)
    TONO_FORESTA = (1.35, 1.6, 1.0)
    SPIAGGIA = 30.0
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS e, al largo, ETOPO1 della NOAA, pubblico dominio)"
    DA_VERIFICARE = ["posto, verso e misure delle due piste di Kanoya, di Kasanohara e di Kushira", "posto degli hangar", "la costa di Kagoshima è quella di oggi, con qualche terrapieno venuto dopo", "campi, paesi e strade disegnati a mano"]

    STRATI = ("bosco", "kunai", "campi", "nuda", "parete", "mangrovia", "citta", "fiumi", "strade", "paesi", "prati", "crateri", "rive")

    def strato_nuda(self, s):
        """La cenere del Sakurajima finisce a lingue lungo i canaloni, più in alto."""
        prima = [getattr(s, k).copy() for k in ("c", "chiome", "bosco")]
        super().strato_nuda(s)
        alto = liscio(330.0, 620.0, s.h + 90.0 * s.fine + 6.0 * s.conca)
        s.c = sopra(prima[0], s.c, alto)
        s.chiome, s.bosco = (a + (b - a) * alto for a, b in zip(prima[1:], (s.chiome, s.bosco)))


if __name__ == "__main__":
    Kanoya().cuoci()
