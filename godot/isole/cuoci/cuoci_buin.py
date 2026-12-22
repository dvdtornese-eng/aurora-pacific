"""Cuoce il sud di Bougainville e le Shortland com'erano fra febbraio e aprile 1943: Kahili (Buin), Ballale, l'ancoraggio di
Tonolei e quello di Faisi, la giungla e le paludi di punta Moila, il vulcano Taroka. Kara non c'è: nascerà a settembre.
La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_buin.py"""
from alta import Alta, fascia, ovale, pista

KAHILI, BALLALE = (14670.0, -4778.0), (26180.0, 17800.0)


class Buin(Alta):
    ID, NOME = "buin", "Sud di Bougainville e isole Shortland, primavera 1943"
    LAT, LON = -6.83, 155.65
    X0, Z0 = -40960.0, -46080.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 2400.0
    SOGLIA = 2.5
    SEME = 4405
    SOLE_AZIMUT = 72.0                           # il 18 aprile alle 9.34
    FONDALE_N = 1024
    AREE = {"buin": (8960.0, -10240.0, 1280, 8.0), "ballale": (23040.0, 15360.0, 640, 8.0), "faisi": (21760.0, 26880.0, 640, 10.0),
            "moila": (-15360.0, -6400.0, 1024, 10.0)}
    PISTE = [
        pista("kahili", "corallo", KAHILI, 62.0, 1433.0, 91.0, 6.0),
        pista("kahili_piazzale", "corallo", (13870.0, -4238.0), 62.0, 420.0, 220.0, 6.0),
        pista("ballale", "corallo", BALLALE, 45.0, 1430.0, 70.0, 5.0),
    ]
    SPIANATE = [(KAHILI, 62.0, 760.0, 110.0, 6.0, 200.0), ((13870.0, -4238.0), 62.0, 230.0, 130.0, 6.0, 120.0), (BALLALE, 45.0, 740.0, 70.0, 5.0, 90.0)]
    TERRE = [fascia(BALLALE, 45.0, 770.0, 120.0)]
    PUNTI = {
        "kahili": KAHILI, "ballale": BALLALE, "buin": (3500.0, -10800.0), "kangu": (10700.0, -1000.0), "moila": (6100.0, 4900.0), "schianto": (-10830.0, -4975.0),
        "tonolei": (28700.0, -9300.0), "faisi": (24600.0, 30500.0), "shortland": (12500.0, 22000.0), "fauro": (39000.0, -3300.0), "taroka": (-3300.0, -34000.0),
        "erventa": (20600.0, 2400.0), "rada_buin": (18500.0, -1000.0), "rada_faisi": (27500.0, 29300.0), "canale": (14000.0, 8000.0), "mare_ovest": (-26000.0, 8000.0),
        "imbocco_tonolei": (26500.0, -3000.0), "costa_sud_ovest": (-14500.0, 600.0),
    }
    ZONE = {
        "mangrovia": [ovale(5500, 2200, 2600, 2900, 0), ovale(13500, -5600, 900, 500, -30), ovale(31500, -17000, 2600, 1800, 0), ovale(18500, 30000, 3500, 1300, 0),
                      ovale(-9000, 700, 5500, 700, 14)],
        "palmeto": [[(25400, 17250), (26500, 16900), (27100, 17600), (27000, 18900), (26300, 18900), (25000, 18200)], [(24200, 29900), (25000, 29800), (25100, 31500), (24300, 31600)],
                    [(16600, -6700), (17700, -7500), (18200, -7200), (16900, -6000)]],
        "palmeto_riva": [[(9000, 500), (13000, -4500), (23000, -10000), (24000, -7000), (15000, -2000), (10000, 2500)], [(2000, 13000), (24000, 13000), (29000, 25000), (28000, 34000), (4000, 33000), (-3000, 27000)]],
        "radura": [ovale(2500, -12500, 2600, 1500, -30), ovale(-4500, -11500, 2200, 1300, 10), ovale(-15500, -13500, 2600, 1500, 20), ovale(9500, -9500, 1300, 900, 0), ovale(12600, -6400, 900, 500, -30)],
        "kunai": [ovale(-3300, -34500, 1500, 1500, 0)],
    }
    RADURA_MOSSA = (260.0, 520.0)
    STRADE = {
        "costa": (2.8, [(9300, -3500), (10300, -2750), (11500, -2350), (12900, -3500), (14000, -4600), (15300, -5600), (16600, -6600), (18600, -7900)]),
        "interno": (2.6, [(13200, -4900), (10500, -7300), (7000, -9400), (3500, -10800), (-1500, -11600), (-8500, -12200), (-15000, -13500)]),
        "kangu": (2.4, [(9500, 700), (9600, -900), (9300, -3500), (7000, -9400)]),
    }
    PAESI = [(13500.0, -5300.0, 330.0, 0.5), (3500.0, -10800.0, 420.0, 0.5), (24650.0, 30600.0, 300.0, 0.6), (26750.0, 18500.0, 220.0, 0.4), (16100.0, -5900.0, 260.0, 0.5)]
    GALLERIA = 90.0
    FIUMI_DA, FIUMI_LARGHI = 22.0, 4.2
    SPIAGGIA = 20.0
    TERRA_STRADE = (0.255, 0.200, 0.140)
    TINTE = {"sabbia": (158, 146, 122), "sabbia2": (118, 108, 92)}
    DA_VERIFICARE = ["posto e verso di Kahili (qui parallela alla costa)", "punto in cui cadde l'aereo di Yamamoto", "strade, villaggi, piantagioni e campi",
                     "la costa inventata a nord e a ovest: Torokina ha la sua mappa"]


if __name__ == "__main__":
    Buin().cuoci()
