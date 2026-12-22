"""Cuoce Buna e Dobodura com'erano a fine dicembre 1942: le due piste contese (Old Strip e New Strip), il palmeto di Duropa, le
paludi della costa fino a Gona, le strisce nell'erba kunai di Dobodura e Popondetta. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_buna.py"""
from alta import Alta, ovale, pista

VECCHIA, NUOVA, DOBO, DOBO2, POPON = (4150.0, -4380.0), (5350.0, -3330.0), (-1700.0, 4980.0), (-3100.0, 5100.0), (-16065.0, 5198.0)


class Buna(Alta):
    ID, NOME = "buna", "Buna, Sanananda, Gona e Dobodura, dicembre 1942"
    LAT, LON = -8.72, 148.38
    X0, Z0 = -40960.0, -40960.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 2200.0
    SOGLIA = 2.0
    SEME = 4408
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 100.0
    FONDALE_N = 1024
    AREE = {"buna": (0.0, -10240.0, 1280, 8.0), "dobodura": (-10240.0, 0.0, 1280, 8.0), "sanananda": (-10240.0, -14080.0, 1024, 10.0)}
    PISTE = [
        pista("buna_vecchia", "erba", VECCHIA, 125.0, 1189.0, 82.0, 5.0, usura=0.45), pista("buna_nuova", "erba", NUOVA, 105.0, 1000.0, 80.0, 7.0, usura=0.7),
        pista("dobodura", "erba", DOBO, 40.0, 1280.0, 45.0, 41.0, usura=0.9), pista("dobodura_2", "erba", DOBO2, 40.0, 1100.0, 45.0, 44.0, usura=0.9),
        pista("popondetta", "erba", POPON, 5.0, 1000.0, 45.0, 106.0, usura=0.6),
    ]
    SPIANATE = [(VECCHIA, 125.0, 620.0, 80.0, 5.0, 150.0), (NUOVA, 105.0, 520.0, 75.0, 7.0, 150.0), (DOBO, 40.0, 700.0, 110.0, 41.0, 260.0), (DOBO2, 40.0, 610.0, 100.0, 44.0, 260.0),
                (POPON, 5.0, 560.0, 100.0, 106.0, 240.0)]
    PUNTI = {
        "buna_vecchia": VECCHIA, "buna_nuova": NUOVA, "dobodura": DOBO, "dobodura_2": DOBO2, "popondetta": POPON, "buna": (1900.0, -5700.0), "giropa": (3000.0, -5450.0),
        "endaiadere": (6050.0, -4300.0), "sanananda": (-3300.0, -10150.0), "gona": (-10700.0, -10500.0), "oro_bay": (12400.0, 18900.0), "monti_idrografi": (2000.0, 27000.0),
        "rada_buna": (4500.0, -8500.0), "mare_nord": (5000.0, -20000.0), "mare_est": (20000.0, -4000.0), "arrivo_nemici": (14000.0, -24000.0), "fuga": (24000.0, -18000.0),
    }
    ZONE = {
        "mangrovia": [ovale(-5500, -10300, 7500, 1300, 14), ovale(2000, -5000, 2200, 700, 40), ovale(9300, 1600, 2600, 900, 55), ovale(-18500, -21000, 1800, 5500, 0), ovale(12000, 17000, 1100, 1900, 0)],
        "palmeto": [[(4850, -4560), (6000, -4500), (6350, -3700), (6900, -2650), (6500, -2500), (5950, -3450), (4950, -4050)], [(2550, -5950), (3900, -5150), (3600, -4850), (2300, -5450)],
                    [(1500, -6050), (2300, -5950), (2200, -5550), (1500, -5500)]],
        "palmeto_riva": [ovale(-10500, -11000, 2200, 1200, 20), ovale(-2500, -11500, 2500, 900, 20), ovale(9500, 500, 1500, 800, 50)],
        "kunai": [ovale(-2600, 5100, 3900, 2300, -35), ovale(-7600, 8900, 3200, 2000, -30), ovale(-16300, 5300, 3300, 2300, 0), ovale(3000, -3400, 1500, 500, 25)],
        "radura": [ovale(4900, -3850, 1500, 500, 30), ovale(700, -4500, 700, 400, 20), ovale(-10500, -1500, 1600, 900, 0)],
    }
    RADURA_MOSSA = (180.0, 320.0)
    GALLERIA = 70.0
    STRADE = {
        "buna_dobodura": (2.2, [(1900, -5500), (700, -3600), (-300, -1000), (-800, 1500), (-1300, 4200)]), "capo": (2.0, [(6200, -4100), (6000, -3200), (6900, -1700), (8300, 500)]),
        "sanananda": (2.2, [(-3300, -10150), (-4600, -7500), (-6500, -4200), (-9500, -500), (-12500, 2500), (-15700, 4300)]), "popondetta": (2.4, [(-1900, 5700), (-5500, 6600), (-10500, 6200), (-15900, 5900)]),
        "simemi": (1.8, [(4900, -3700), (3500, -1500), (1500, 1200), (-600, 4300)]),
    }
    PAESI = [(1900.0, -5750.0, 260.0, 0.45), (-3350.0, -10100.0, 200.0, 0.4), (-10700.0, -10450.0, 220.0, 0.4), (-15300.0, 5300.0, 260.0, 0.45), (-900.0, 5700.0, 300.0, 0.4)]
    FIUMI_DA, FIUMI_LARGHI = 16.0, 4.2
    SPIAGGIA = 16.0
    TERRA_STRADE = (0.215, 0.165, 0.110)
    TINTE = {"sabbia": (134, 122, 100), "sabbia2": (98, 88, 72)}
    DA_VERIFICARE = ["posto e verso delle due piste di Buna, disegnati dalle descrizioni", "numero, posto e verso delle strisce di Dobodura a dicembre 1942",
                     "sentieri, paludi, palmeti ed erba kunai disegnati a mano"]


if __name__ == "__main__":
    Buna().cuoci()
