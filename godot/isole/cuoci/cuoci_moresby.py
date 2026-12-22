"""Cuoce Port Moresby com'era nell'aprile 1943: la rada, la barriera corallina, le colline secche d'erba kunai e le sei basi
alleate (Kila, Wards, Jackson, Berry, Schwimmer, Durand), con gli Owen Stanley dietro. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_moresby.py"""
from alta import Alta, ovale, pista

JACKSON, WARDS, KILA = (2251.0, 164.0), (-1600.0, -1200.0), (-720.0, 5620.0)
SCHWIMMER, BERRY, DURAND = (3563.0, -7325.0), (4967.0, -5660.0), (-1800.0, -9300.0)


def accanto(centro, rotta, metri):
    """Il centro di una pista parallela, `metri` a destra di chi guarda lungo la rotta."""
    from alta import verso
    d = verso(rotta)
    return (float(centro[0] - d[1] * metri), float(centro[1] + d[0] * metri))


class Moresby(Alta):
    ID, NOME = "moresby", "Port Moresby e le sue piste, aprile 1943"
    LAT, LON = -9.44, 147.20
    X0, Z0 = -40960.0, -40960.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 3600.0
    SOGLIA = 2.0
    SEME = 4410
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 61.0                           # il 12 aprile alle 10
    FONDALE_N = 1024
    AREE = {"basi": (-6400.0, -2560.0, 1280, 8.0), "laloki": (-3840.0, -12800.0, 1280, 8.0), "rada": (-16640.0, -2560.0, 1024, 10.0)}
    PISTE = [
        pista("jackson", "asfalto", JACKSON, 148.4, 1143.0, 46.0, 37.0), pista("jackson_caccia", "asfalto", accanto(JACKSON, 148.4, 130.0), 148.4, 914.0, 30.0, 37.0),
        pista("jackson_emergenza", "corallo", accanto(JACKSON, 148.4, 260.0), 148.4, 2286.0, 30.0, 37.0),
        pista("wards", "asfalto", accanto(WARDS, 150.0, -110.0), 150.0, 1829.0, 30.0, 42.0), pista("wards_2", "asfalto", accanto(WARDS, 150.0, 110.0), 150.0, 1829.0, 30.0, 42.0),
        pista("kila", "asfalto", KILA, 108.0, 1524.0, 30.0, 18.0), pista("schwimmer", "asfalto", SCHWIMMER, 105.0, 1615.0, 30.0, 24.0),
        pista("berry", "corallo", BERRY, 150.0, 1372.0, 46.0, 34.0), pista("durand", "corallo", DURAND, 140.0, 1600.0, 30.0, 17.0),
    ]
    SPIANATE = [(accanto(JACKSON, 148.4, 130.0), 148.4, 1190.0, 210.0, 37.0, 260.0), (WARDS, 150.0, 960.0, 190.0, 42.0, 220.0), (KILA, 108.0, 800.0, 70.0, 18.0, 200.0),
                (SCHWIMMER, 105.0, 850.0, 110.0, 24.0, 200.0), (BERRY, 150.0, 730.0, 110.0, 34.0, 200.0), (DURAND, 140.0, 840.0, 90.0, 17.0, 200.0)]
    PUNTI = {
        "jackson": JACKSON, "wards": WARDS, "kila": KILA, "schwimmer": SCHWIMMER, "berry": BERRY, "durand": DURAND, "citta": (-5400.0, 4150.0), "rada": (-7700.0, 3300.0), "fairfax": (-7600.0, 200.0),
        "paga": (-6100.0, 4600.0), "daugo": (-15300.0, 8500.0), "bootless": (6300.0, 6300.0), "rouna": (14000.0, -2500.0), "sogeri": (22000.0, -3000.0), "laloki": (0.0, -11500.0),
        "passo_basilisk": (-6600.0, 10800.0), "largo": (-8000.0, 20000.0), "arrivo_nemici": (12000.0, -24000.0), "monti_nord": (20000.0, -30000.0),
    }
    ZONE = {
        "porto": [ovale(-8800, 700, 3300, 4400, 0)],
        "mangrovia": [ovale(-10500, -1900, 3400, 900, 0), ovale(5200, 4900, 1600, 800, 0), ovale(9000, 8200, 1200, 900, 0), ovale(-21000, -12500, 2600, 5200, 0), ovale(-29000, -27000, 6500, 10000, 0)],
        "palmeto_riva": [ovale(-17500, -5000, 2200, 3500, 0), ovale(18500, 18000, 3500, 1800, 45)],
        "palmeto": [[(-3900, 4600), (-3300, 4500), (-3000, 4900), (-3500, 5100)]],
        "kunai": [[(-30000, -14000), (-14000, -22000), (-3000, -15500), (6500, -11500), (11500, -4500), (13500, 1500), (20000, 8000), (30000, 19000), (41000, 32000), (41000, 41000), (20000, 41000),
                   (0, 20000), (-24000, 12000)], ovale(22500, -3200, 3500, 1600, 10)],
        "radura": [ovale(12500, -13500, 2200, 1000, 40), ovale(17500, 2500, 2400, 1100, 30)],
    }
    RADURA_MOSSA = (220.0, 420.0)
    SFUMA_ZONE = 1.6
    GALLERIA = 70.0
    KUNAI_GOLE = 2.6                             # savana secca: gli alberi restano solo nelle gole più fonde
    BARRIERE = [(170.0, [(-30000, 4500), (-22500, 9300), (-15500, 9900), (-9500, 10100), (-4500, 11400), (1500, 13800), (8000, 17500), (15000, 23000), (23000, 31000), (30000, 39500)],
                 [(-6600.0, 10800.0, 520.0), (11500.0, 20200.0, 450.0)])]
    STRADE = {
        "rouna": (3.4, [(-5300, 4200), (-4200, 3500), (-3100, 2400), (-2400, 900), (-2300, -500), (-900, -2100), (900, -2200), (2600, -3500), (4300, -4700), (6200, -5100), (9000, -3800), (13000, -2300),
                        (16500, -2600), (22000, -3000)]),
        "kila": (2.8, [(-5300, 4200), (-3900, 4550), (-2700, 5000), (-1700, 5250), (-300, 5500), (1500, 6200)]), "jackson": (3.0, [(900, -2200), (1500, -1200), (2700, -400), (3700, 900)]),
        "laloki": (3.0, [(2600, -3500), (2700, -5600), (2500, -7000), (900, -8300), (-900, -8900), (-1500, -10200)]),
    }
    PAESI = [(-5350.0, 4100.0, 620.0, 0.75), (-5900.0, 1600.0, 260.0, 0.6), (-1500.0, 6300.0, 330.0, 0.5), (900.0, -900.0, 380.0, 0.5), (-2500.0, -1900.0, 330.0, 0.45), (4100.0, -7700.0, 280.0, 0.4)]
    FIUMI_DA, FIUMI_LARGHI = 22.0, 3.2
    SPIAGGIA = 18.0
    TERRA_STRADE = (0.330, 0.225, 0.135)
    TINTE = {"kunai": (150, 144, 86), "kunai2": (124, 130, 68), "kunai_secca": (172, 152, 100), "erba": (124, 128, 70), "erba2": (142, 136, 82), "terra": (160, 124, 88), "terra2": (130, 100, 70),
             "chiara": (92, 104, 54)}
    DA_VERIFICARE = ["verso di Kila, Schwimmer, Berry e Durand e posto esatto di Wards e Durand (qui sulle parti piane più vicine)", "distanza fra le piste parallele di Jackson e Wards",
                     "barriera corallina e passaggio Basilisk disegnati a mano", "strade, villaggi e vegetazione disegnati a mano"]


if __name__ == "__main__":
    Moresby().cuoci()
