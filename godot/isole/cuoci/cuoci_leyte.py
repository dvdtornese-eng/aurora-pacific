"""Cuoce il golfo di Leyte com'era fra ottobre e novembre 1944: la pista di Tacloban sulla penisola di Cataisan, i campi di Dulag
e Burauen nella piana di risaie, Samar a nord, Homonhon e Dinagat che chiudono il golfo. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_leyte.py"""
from alta import Alta, ovale, pista, striscia

TACLOBAN, DULAG = (-18930.0, -25050.0), (-20741.0, 5069.0)
SAN_PABLO, BURI, BAYUG = (-30043.0, 1827.0), (-32521.0, 919.0), (-31972.0, 2168.0)


class Leyte(Alta):
    ID, NOME = "leyte", "Golfo di Leyte: Tacloban e Dulag, ottobre-novembre 1944"
    LAT, LON = 11.0, 125.2
    PASSO = 80.0
    X0, Z0 = -71680.0, -71680.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 1500.0
    ZOOM = 12
    SEME = 4419
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 215.0                          # il primo pomeriggio di novembre (op9-s2)
    FONDALE_N = 1024
    AREE = {"piana": (-37120.0, -5120.0, 1920, 10.0), "tacloban": (-23040.0, -30720.0, 1280, 8.0)}
    PISTE = [pista("tacloban", "corallo", TACLOBAN, 3.0, 1500.0, 45.0, 3.0), pista("dulag", "erba", DULAG, 92.0, 1500.0, 50.0, 8.0, usura=0.85), pista("san_pablo", "erba", SAN_PABLO, 90.0, 1500.0, 50.0, 36.0, usura=0.75),
             pista("buri", "erba", BURI, 90.0, 1520.0, 45.0, 57.0, usura=0.75), pista("bayug", "erba", BAYUG, 90.0, 1500.0, 45.0, 45.0, usura=0.75)]
    SPIANATE = [((-18950.0, -25050.0), 3.0, 800.0, 150.0, 3.0, 120.0), (DULAG, 92.0, 800.0, 130.0, 8.0, 300.0), (SAN_PABLO, 90.0, 800.0, 110.0, 36.0, 300.0), (BURI, 90.0, 800.0, 100.0, 57.0, 300.0),
                (BAYUG, 90.0, 790.0, 100.0, 45.0, 260.0)]
    PUNTI = {
        "tacloban": TACLOBAN, "dulag": DULAG, "san_pablo": SAN_PABLO, "buri": BURI, "bayug": BAYUG, "citta": (-21000.0, -27000.0), "palo": (-22950.0, -17480.0), "burauen": (-33660.0, 2770.0),
        "rada": (-14500.0, -23500.0), "spiaggia_rossa": (-20320.0, -19420.0), "golfo": (10000.0, 14000.0), "golfo_sud": (20000.0, 30000.0), "convoglio": (12000.0, 26000.0), "homonhon": (55500.0, 28500.0),
        "hibuson": (31000.0, 61500.0), "dinagat": (48000.0, 66000.0), "arrivo_ovest": (-42000.0, -22000.0), "arrivo_nord": (-13000.0, -46000.0), "arrivo_sud": (6000.0, 62000.0), "monti_ovest": (-48000.0, -2000.0),
    }
    TERRE = [striscia(TACLOBAN, 3.0, 1700.0, 260.0)]        # allora la pista stava tutta su terra: oggi ci passano due calette
    ZONE = {
        "campi": [[(-52000, -34000), (-38500, -34000), (-29000, -21000), (-25500, -13500), (-20500, -14500), (-18500, -5000), (-19000, 7000), (-22000, 17000), (-22000, 28500), (-25500, 28500), (-28500, 15000),
                   (-34500, 6500), (-38500, -4500), (-41500, -14500), (-51500, -25500)],
                  [(-19000, -36500), (-6000, -36000), (-5000, -32000), (-15000, -32500)]],
        "palmeti": [[(-24000, -21500), (-19000, -23000), (-18800, -6000), (-17800, 5000), (-20500, 18000), (-21000, 29500), (-24000, 29500), (-24500, 12000), (-22500, 0), (-23500, -12000)],
                    [(-20500, -31500), (-5500, -30800), (-3800, -27000), (-20000, -29500)], ovale(55500, 28000, 8000, 6000, 20)],
        "palmeto_riva": [ovale(8000, -13500, 22000, 5000, 0), ovale(48000, -9000, 14000, 14000, 0), ovale(-19000, 45000, 16000, 24000, 0), ovale(45000, 66000, 14000, 16000, 0)],
        "mangrovia": [ovale(-22600, -29300, 1300, 900, 0), ovale(-19600, -24600, 260, 900, 0), ovale(-25000, -39000, 2500, 6000, 0)],
        "kunai": [ovale(-35500, -1500, 3200, 1500, 20), ovale(-30500, 5200, 2600, 1100, -10), ovale(-27000, -20500, 1800, 1300, 30)],
        "radura": [ovale(-19000, -25100, 260, 1500, 3), ovale(-20700, 5000, 1300, 420, 2)],
    }
    CAMPO_ALTO, CAMPO_LARGO, CAMPI_ANGOLI = 120.0, 190.0, (12.0, -16.0, 40.0)
    # stagione delle piogge: riso verde di età diverse, vasche appena allagate, fango
    CAMPI_TONI = [(98, 100, 70), (112, 104, 74), (104, 122, 62), (92, 116, 54), (118, 130, 66), (84, 106, 48), (130, 132, 78)]
    CAMPI_COLTURA, CAMPI_VIOTTOLI, CAMPI_PENDENZA, CAMPI_QUOTA, BOSCHETTI = 0.0, 0.0, 0.03, 95.0, 0.55
    FIUMI_DA, FIUMI_LARGHI, FIUMI_MASSIMO, GALLERIA = 24.0, 3.0, 60.0, 90.0
    STRADE = {
        "costa": (3.4, [(-21600, -26600), (-22600, -22300), (-22900, -17500), (-20900, -14800), (-19900, -12200), (-18500, -6600), (-18000, -1500), (-18500, 5000), (-19300, 11500), (-21500, 19500), (-20700, 28200)]),
        "campo": (3.0, [(-22600, -22300), (-20200, -23100), (-19300, -23700), (-19150, -25000), (-19200, -26200)]), "carigara": (3.2, [(-22900, -17500), (-27500, -18500), (-31500, -22500), (-43000, -26000), (-52000, -31500)]),
        "burauen": (3.2, [(-18500, 4600), (-21500, 4400), (-25500, 3300), (-29500, 2700), (-33660, 2770)]), "piana": (2.8, [(-22900, -17500), (-28000, -10500), (-31500, -4000), (-33660, 2770)]),
        "samar": (2.8, [(-20000, -30800), (-14000, -31200), (-6000, -30500), (-2500, -24000), (1500, -14500), (4000, -11500)]),
    }
    PAESI = [(-21000.0, -27000.0, 850.0, 0.8), (-22950.0, -17480.0, 420.0, 0.65), (-19700.0, -12100.0, 420.0, 0.65), (-18300.0, -6600.0, 330.0, 0.6), (-18600.0, 4800.0, 400.0, 0.65), (-33660.0, 2770.0, 420.0, 0.6),
             (-20600.0, 28300.0, 420.0, 0.6), (-15100.0, -31000.0, 420.0, 0.6), (-28500.0, -18300.0, 300.0, 0.5), (59000.0, -3300.0, 500.0, 0.6), (-27000.0, 3000.0, 240.0, 0.5), (-31500.0, -22500.0, 350.0, 0.5)]
    SPIAGGIA = 26.0
    TERRA_STRADE = (0.300, 0.225, 0.145)
    TINTE = {"kunai": (138, 142, 78), "kunai2": (112, 128, 60), "erba": (110, 122, 62), "erba2": (126, 130, 74), "terra": (138, 112, 82), "terra2": (108, 86, 64)}
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS e, al largo, ETOPO1 della NOAA, pubblico dominio)"
    DA_VERIFICARE = ["posto, verso e misure delle piste di Tacloban, Dulag, San Pablo, Buri e Bayug nell'autunno 1944", "la penisola di Cataisan di oggi è un poco più larga (aeroporto moderno)",
                     "risaie, palmeti, villaggi e strade disegnati a mano"]


if __name__ == "__main__":
    Leyte().cuoci()
