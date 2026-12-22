"""Cuoce Truk com'era nel febbraio 1944: le isole alte (Moen, Dublon, Eten, Fefan, Uman, Param, Udot, Tol), le quattro piste
giapponesi, gli ancoraggi e l'anello della barriera con i suoi passaggi. Le quote pubbliche hanno le isole e gli isolotti ma
non la scogliera a fior d'acqua: quella è una linea disegnata a mano sugli isolotti veri. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_truk.py"""
import numpy as np

from alta import Alta, fascia, ovale, pista
from rumore import liscio

ETEN, MOEN1, MOEN2, PARAM = (11640.0, 7020.0), (7025.0, -4565.0), (7120.0, 395.0), (1130.0, 6930.0)


class Truk(Alta):
    ID, NOME = "truk", "Laguna di Truk, febbraio 1944"
    LAT, LON = 7.42, 151.78
    X0, Z0 = -46080.0, -40960.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 500.0
    SOGLIA = 3.0
    SEME = 4402
    SOLE_AZIMUT = 105.0                          # il mattino del 17 febbraio, verso le 8
    FONDALE_N = 1024
    AREE = {"moen": (3840.0, -6400.0, 1280, 8.0), "dublon": (3840.0, 3840.0, 1280, 8.0), "param": (-6400.0, 2560.0, 1024, 10.0)}
    PISTE = [
        pista("eten", "cemento", ETEN, 50.5, 1050.0, 82.0, 3.0),
        pista("moen_1", "cemento", MOEN1, 46.0, 1200.0, 80.0, 3.0),
        pista("moen_2", "corallo", MOEN2, 158.0, 1000.0, 75.0, 3.0),
        pista("param", "corallo", PARAM, 62.0, 1190.0, 100.0, 3.0),
        pista("idroscalo_dublon", "cemento", (10950.0, 6120.0), 88.0, 420.0, 90.0, 2.5),
        pista("idroscalo_moen", "cemento", (6830.0, -480.0), 175.0, 260.0, 80.0, 2.5),
    ]
    SPIANATE = [(ETEN, 50.5, 560.0, 72.0, 3.0, 45.0), (MOEN1, 46.0, 640.0, 75.0, 3.0, 90.0), (MOEN2, 158.0, 540.0, 65.0, 3.0, 90.0),
                (PARAM, 62.0, 620.0, 70.0, 3.0, 80.0), ((10950.0, 6120.0), 88.0, 220.0, 55.0, 2.5, 60.0), ((6830.0, -480.0), 175.0, 140.0, 50.0, 2.5, 50.0)]
    # la striscia di riva riempita dai giapponesi per le piste (Eten è murata tutto attorno) e gli scivoli
    TERRE = [fascia(ETEN, 50.5, 590.0, 130.0), fascia(MOEN1, 46.0, 670.0, 115.0), fascia(MOEN2, 158.0, 570.0, 110.0), fascia(PARAM, 62.0, 670.0, 125.0),
             fascia((10950.0, 6120.0), 88.0, 280.0, 115.0), fascia((6830.0, -480.0), 175.0, 200.0, 110.0)]
    PUNTI = {
        "eten": ETEN, "moen_1": MOEN1, "moen_2": MOEN2, "param": PARAM, "moen": (8900.0, -2300.0), "dublon": (10500.0, 5700.0),
        "fefan": (6900.0, 7600.0), "uman": (11000.0, 13400.0), "udot": (-7700.0, 4600.0), "tol": (-18000.0, 9400.0),
        "rada_eten": (13400.0, 7700.0), "rada_combinata": (3300.0, 1700.0), "rada_moen": (4300.0, -2300.0), "passo_nord": (-4600.0, -29900.0),
        "passo_nordest": (22200.0, -8800.0), "passo_salat": (27100.0, 13600.0), "passo_otta": (14600.0, 31300.0), "passo_sud": (1100.0, 21100.0),
        "passo_piaanu": (-37600.0, 700.0),
    }
    # l'anello: passa per gli isolotti che le quote hanno, altrove segue il ciglio del fondale (ETOPO1)
    BARRIERE = [(330.0, [(-10000, -30500), (-1700, -29300), (1900, -29600), (5700, -28700), (9700, -27300), (14000, -24600), (18300, -21000), (21000, -15500),
                         (22000, -12000), (22600, -6000), (24500, -400), (26200, 5500), (27200, 11300), (26700, 17000), (25500, 20800), (23600, 24600),
                         (21500, 26700), (18800, 28500), (15500, 30800), (12000, 30600), (7000, 26500), (3500, 21900), (-1000, 21100), (-8000, 21000),
                         (-13000, 20000), (-16500, 22300), (-20000, 18000), (-24500, 14500), (-33000, 13700), (-37500, 10500), (-38500, 4000),
                         (-36300, -1200), (-27000, -5700), (-21500, -10500), (-14700, -20500), (-12000, -27500), (-10000, -30500)],
                 [(-4600, -29900, 700), (22200, -8800, 650), (27100, 13600, 600), (14300, 31000, 750), (1100, 21100, 600), (-37600, 700, 800), (-17800, -16100, 500)])]
    ZONE = {
        "kunai": [ovale(9300, -2100, 1900, 700, -22), ovale(10700, 4700, 1100, 700, 0), ovale(6100, 7100, 1100, 600, 20), ovale(7300, 9400, 420, 1500, 0),
                  ovale(11100, 13300, 500, 900, 0), ovale(-5600, 4900, 700, 350, 0), ovale(-18500, 9300, 2200, 900, 0)],
        "mangrovia": [ovale(6900, -2200, 700, 1000, 0), ovale(9700, 6300, 700, 260, 0), ovale(5600, 6200, 900, 500, 0), ovale(-16500, 6500, 2500, 1500, 0)],
        "palmeto_riva": [[(-45000, -40000), (35000, -40000), (35000, 40000), (-45000, 40000)]],
    }
    STRADE = {
        "dublon": (3.0, [(9500, 5000), (9600, 5750), (10300, 6060), (11000, 6000), (11500, 5400), (12500, 5250), (13200, 4700)]),
        "dublon_nord": (2.6, [(9500, 5000), (9450, 4100), (10000, 3600), (10900, 3500), (12200, 3560)]),
        "moen": (2.8, [(7550, -4900), (6950, -3600), (6900, -2200), (6950, -900), (7150, 300), (8100, 250), (9000, -500), (9700, -1350), (11200, -2700)]),
        "eten": (3.2, [(11330, 7430), (11620, 7270), (11980, 6930), (12080, 6760)]),
        "param": (2.6, [(620, 7050), (1050, 6780), (1600, 6500)]),
    }
    PAESI = [(10250.0, 5900.0, 620.0, 0.9), (11350.0, 5550.0, 420.0, 0.8), (12650.0, 5050.0, 420.0, 0.6), (9500.0, 4600.0, 420.0, 0.6),
             (7050.0, -3300.0, 380.0, 0.5), (7000.0, -300.0, 300.0, 0.6), (11900.0, 7150.0, 260.0, 0.6), (7700.0, 7500.0, 320.0, 0.4)]
    TINTE = {"sabbia": (214, 200, 164), "sabbia2": (176, 160, 126)}
    SPIAGGIA = 18.0
    PALME_IN_RIVA = -0.25
    FIUMI_DA = 400.0                             # niente fiumi che si vedano da un aereo
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS e, al largo, ETOPO1 della NOAA, pubblico dominio)"
    DA_VERIFICARE = ["linea della barriera fra un isolotto e l'altro e larghezza dei passaggi", "verso e posto esatto di Moen 2 e Param",
                     "strade, abitato di Dublon e idroscali", "l'atollo di Kuop, a sud, non c'è"]

    def piattaforma(self, x, z):
        # attorno alle isole alte la scogliera di frangia è larga e irregolare
        mosso = 0.40 * self.nr["largo"](x, z) + 0.30 * self.nr["largo"](z * 2.3, x * 2.3) + 0.12 * self.nr["riva"](x, z)
        return np.maximum(230.0 * (1.0 + mosso), 70.0)


if __name__ == "__main__":
    Truk().cuoci()
