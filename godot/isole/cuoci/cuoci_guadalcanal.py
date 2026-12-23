"""Cuoce Guadalcanal e le isole Florida com'erano nel 1942: Henderson Field, Lunga, la rada di Tulagi, Gavutu e Tanambogo,
la costa di Tassafaronga, Savo, i monti dietro. Zero in mezzo allo stretto, a metà fra Henderson e Tulagi, così tutte e due
stanno nel quadrato di una missione. Legge le tessere pubbliche delle quote; la parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_guadalcanal.py"""
import numpy as np

from alta import Alta, ovale, pista
from rumore import liscio

HENDERSON = (-5230.0, 17862.0)


class Guadalcanal(Alta):
    KUNAI_VIVO = 0.8
    ANSE_STRADE = 24.0                           # a righello dall'alto parevano graffi sul terreno
    ID, NOME = "guadalcanal", "Guadalcanal, Tulagi e lo stretto, 1942"
    LAT, LON = -9.2665, 160.1024
    X0, Z0 = -48640.0, -32000.0
    QUOTA_MAX = 2400.0
    SEME = 4208
    SOLE_AZIMUT = 72.0                           # fra il mattino di maggio (op2-m2) e l'alba di ottobre (op4-s1)
    AREE = {"lunga": (-11520.0, 12800.0, 1280, 8.0), "tulagi": (2560.0, -23040.0, 1280, 8.0),
            "tassafaronga": (-29440.0, 7680.0, 1024, 10.0)}
    PISTE = [
        # la pista di allora: 3.778 x 150 piedi, sullo stesso asse di quella di oggi (rotta vera 68)
        pista("henderson", "corallo", HENDERSON, 68.0, 1152.0, 46.0, 9.0),
        pista("henderson_piazzale", "corallo", (-5330.0, 17740.0), 68.0, 420.0, 70.0, 9.0),
        pista("fighter_one", "erba", (-3560.0, 18560.0), 64.0, 1400.0, 91.0, 8.0),
    ]
    SPIANATE = [
        (HENDERSON, 68.0, 760.0, 230.0, 9.0, 260.0),
        ((-3560.0, 18560.0), 64.0, 780.0, 100.0, 8.0, 200.0),
    ]
    PUNTI = {
        "henderson": HENDERSON, "fighter_one": (-3560.0, 18560.0), "pagoda": (-5480.0, 17640.0), "deposito": (-4700.0, 17330.0),
        "lunga": (-7450.0, 15900.0), "kukum": (-9900.0, 17150.0), "cresta": (-6060.0, 20500.0), "monte_austen": (-12620.0, 23980.0),
        "matanikau": (-16100.0, 18300.0), "kokumbona": (-22300.0, 16480.0), "tassafaronga": (-25600.0, 12420.0),
        "doma": (-33900.0, 4900.0), "esperance": (-44200.0, -1400.0), "savo": (-31000.0, -14500.0), "koli": (7600.0, 15850.0),
        "tulagi": (5620.0, -17660.0), "sesapi": (4300.0, -18900.0), "gavutu": (9420.0, -16650.0), "tanambogo": (9080.0, -17160.0),
        "rada": (7600.0, -18000.0), "florida": (9000.0, -23000.0),
    }
    # l'argine fra Gavutu e Tanambogo e l'isolotto di Gaomi
    TERRE = [[(9130, -17020), (9330, -16860), (9390, -16900), (9190, -17060)]]
    ISOLETTE = [(9420.0, -16600.0, 130.0, 240.0, 12.0, 45.0), (9070.0, -17180.0, 125.0, 110.0, 0.0, 37.0),
                (9500.0, -17290.0, 60.0, 45.0, 0.0, 4.0)]
    ZONE = {
        "porto": [[(3300, -19400), (6400, -17000), (9000, -16500), (10400, -17000), (10300, -20400), (3400, -20800)]],
        "kunai": [
            # le creste d'erba dietro il perimetro, fra Lunga e Kokumbona
            [(-22500, 16200), (-16500, 18800), (-11500, 18900), (-7300, 19300), (-5000, 19300), (-4700, 21800), (-8000, 23800),
             (-13500, 24000), (-19000, 21500), (-23500, 18500)],
            # la piana a est, dal Tenaru a Tetere
            [(-2600, 19300), (3000, 19600), (9000, 18600), (17000, 18800), (26500, 21500), (27000, 27000), (17500, 28500), (7500, 26000),
             (-1500, 23000)],
            # pendii d'erba sulla costa di nord-ovest
            [(-41500, 1200), (-35500, 6400), (-29500, 10800), (-26000, 13200), (-27500, 15500), (-34000, 11500), (-41500, 6000)],
            ovale(-31200, -14800, 2300, 1500, 20),
        ],
        "palmeto": [
            [(-10700, 17250), (-8700, 15300), (-7300, 15200), (-4300, 16500), (-3300, 16900), (-3400, 17350), (-6500, 16950), (-8000, 17200),
             (-9900, 18100)],
            [(-2900, 17000), (1200, 18000), (2600, 17400), (2900, 18900), (-300, 19400), (-2500, 18500)],
            [(6200, 15900), (9200, 15900), (9800, 18000), (6400, 18200)], [(14500, 16500), (19000, 16800), (19000, 18700), (14500, 18700)],
        ],
        "palmeto_riva": [[(-46000, -5000), (-36000, -3000), (-24000, 9000), (-15000, 16500), (-11000, 16500), (-11000, 18900),
                          (-17500, 19000), (-26500, 14500), (-37500, 6500), (-46500, 2500)],
                         [(11000, -14000), (24000, -14000), (24000, -24000), (13000, -21000)]],
        "mangrovia": [[(3300, -22500), (5400, -22500), (5900, -19600), (3600, -19500)], [(6400, -20600), (9900, -20600), (9900, -19000), (6400, -19000)],
                      [(10200, -21500), (17000, -22500), (17000, -17500), (12500, -16500), (10900, -17500)],
                      [(-9000, -29000), (3000, -29000), (2000, -22500), (-6000, -22500)]],
    }
    STRADE = {
        # la strada costiera (la «Government Track»), poi quelle del perimetro
        "costa": (3.2, [(-44000, -700), (-38500, 2900), (-33200, 7600), (-28800, 10300), (-25000, 12400), (-21400, 15200), (-18000, 17600),
                        (-16000, 18500), (-12400, 18150), (-10200, 17750), (-8300, 17250), (-6700, 16700), (-4500, 17000), (-2600, 17950),
                        (400, 18900), (4000, 18000), (8000, 17800), (13000, 18600), (19000, 18900), (27000, 21000)]),
        "campo": (3.4, [(-7300, 16950), (-6400, 17450), (-5700, 17620), (-4700, 17330), (-4300, 17050)]),
        "caccia": (3.0, [(-4550, 17650), (-4150, 18150), (-3300, 18350)]),
        "cresta": (2.6, [(-5900, 18150), (-5950, 18900), (-5980, 19700), (-6060, 20500), (-5900, 21300)]),
        "tulagi": (2.4, [(6050, -17300), (5700, -17800), (5250, -18250), (4700, -18700), (4000, -19050)]),
    }
    PAESI = [(5800.0, -17700.0, 260.0, 0.8), (4300.0, -18900.0, 130.0, 0.6), (9430.0, -16560.0, 170.0, 0.5), (-10000.0, 17500.0, 200.0, 0.4)]
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS e, al largo, ETOPO1 della NOAA, pubblico dominio)"
    DA_VERIFICARE = ["posto esatto di Fighter One, della Pagoda e del deposito", "piantagioni e praterie disegnate a mano",
                     "strade del perimetro", "la costa sud e quella a est di Tetere sono anticipate di qualche chilometro per finire nella mappa"]

    def piattaforma(self, x, z):
        # coralli larghi attorno a Tulagi e alle Florida, quasi niente davanti alle spiagge scure di Guadalcanal
        nord = liscio(-8000.0, -12000.0, z) * liscio(-14000.0, -9000.0, x)
        w = (65.0 + 130.0 * nord) * (1.0 + 0.35 * self.nr["riva"](x, z) + 0.30 * self.nr["largo"](x, z))
        return np.maximum(w, 40.0)


if __name__ == "__main__":
    Guadalcanal().cuoci()
