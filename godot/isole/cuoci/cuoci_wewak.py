"""Cuoce la costa di Wewak com'era nell'agosto 1943: le quattro piste giapponesi (Boram, Wewak, Dagua e But) in fila lungo la
riva, i palmeti, i monti Prince Alexander coperti di foresta, Kairiru e Muschu al largo. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_wewak.py"""
from alta import Alta, ovale, pista

BORAM, WEWAK, DAGUA, BUT = (24333.0, 7058.0), (21000.0, 5980.0), (-15895.0, -13085.0), (-23000.0, -13780.0)


class Wewak(Alta):
    ID, NOME = "wewak", "Costa di Wewak: Boram, Wewak, Dagua e But, agosto 1943"
    LAT, LON = -3.52, 143.45
    X0, Z0 = -40960.0, -40960.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 1500.0
    SOGLIA = 1.5
    SEME = 4407
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 70.0                           # il 17 agosto alle 9
    FONDALE_N = 1024
    AREE = {"wewak": (17920.0, 0.0, 1280, 8.0), "dagua": (-28160.0, -17920.0, 1280, 8.0), "costa": (-17920.0, -15360.0, 1024, 10.0)}
    PISTE = [
        pista("boram", "corallo", BORAM, 103.9, 1402.0, 80.0, 5.0), pista("wewak", "corallo", WEWAK, 115.0, 1219.0, 90.0, 5.0),
        pista("dagua", "erba", DAGUA, 100.0, 2042.0, 80.0, 6.0, usura=0.8), pista("but", "erba", BUT, 96.0, 1200.0, 80.0, 6.0, usura=0.8),
    ]
    SPIANATE = [(BORAM, 103.9, 740.0, 90.0, 5.0, 180.0), (WEWAK, 115.0, 640.0, 80.0, 5.0, 130.0), (DAGUA, 100.0, 1060.0, 90.0, 6.0, 160.0), (BUT, 96.0, 640.0, 80.0, 6.0, 150.0)]
    PUNTI = {
        "boram": BORAM, "wewak": WEWAK, "dagua": DAGUA, "but": BUT, "punta_wewak": (19800.0, 3300.0), "punta_missione": (23430.0, 5500.0), "moem": (27200.0, 4700.0),
        "kairiru": (13000.0, -19800.0), "muschu": (14500.0, -12500.0), "monti": (-5000.0, 0.0), "dietro_boram": (22000.0, 17000.0), "rada_wewak": (22500.0, 3500.0),
        "mare_boram": (31000.0, 2000.0), "mare_dagua": (-16000.0, -20000.0), "mare_nord": (0.0, -25000.0), "uscita_est": (30000.0, -8000.0),
    }
    ZONE = {
        "mangrovia": [ovale(10800, -3300, 5200, 900, 52), ovale(26800, 6000, 700, 1600, 0), ovale(33500, 11500, 2600, 900, 30)],
        "palmeto": [[(22700, 6350), (23600, 6350), (25600, 6750), (25400, 6950), (23500, 6550), (22700, 6500)], [(18300, 4700), (19600, 4500), (20700, 5450), (20400, 5750), (18600, 5600)],
                    [(-20500, -13600), (-17200, -13450), (-17200, -13000), (-20400, -13100)]],
        "palmeto_riva": [[(-30000, -20000), (-22000, -16000), (-5000, -14000), (6000, -11000), (22000, 2000), (34000, 8000), (34000, 12000), (16000, 7500), (2000, -7000), (-30000, -11500)]],
        "kunai": [ovale(20300, 8600, 5200, 1500, 14), ovale(-14500, -11600, 5200, 700, 6), ovale(3500, -6200, 3400, 900, 35),
                  ovale(-24000, 33500, 5200, 1700, 12), ovale(-9000, 31500, 4200, 1500, -14), ovale(4500, 34500, 6000, 1500, 8), ovale(16500, 31000, 2600, 1100, -20)],
        "radura": [ovale(28500, 9800, 1500, 700, 20), ovale(-23500, -12900, 1100, 350, 5), ovale(8000, 1500, 1500, 800, 30)],
    }
    RADURA_MOSSA = (200.0, 380.0)
    GALLERIA = 80.0
    STRADE = {"costa": (3.0, [(-26000, -14700), (-23700, -13500), (-22000, -13500), (-17500, -12900), (-14500, -12500), (-12300, -11500), (-4300, -11400), (-700, -10100), (2000, -8400),
                              (5500, -8500), (7300, -7600), (9300, -5200), (11700, -3800), (13200, -1000), (15000, 700), (17400, 4200), (19500, 5700), (21000, 6300), (23000, 6850), (25500, 7600), (28000, 8200)])}
    PAESI = [(19000.0, 4900.0, 380.0, 0.5), (23500.0, 7500.0, 350.0, 0.5), (-17500.0, -12500.0, 320.0, 0.5), (-22000.0, -13250.0, 260.0, 0.5), (19850.0, 3400.0, 280.0, 0.5)]
    FIUMI_DA, FIUMI_LARGHI = 16.0, 4.6
    SPIAGGIA = 24.0
    TERRA_STRADE = (0.270, 0.205, 0.135)
    DA_VERIFICARE = ["lunghezza di Dagua il 17 agosto 1943 (qui quella di settembre)", "posto esatto di But e di Wewak e verso di tutte le piste (qui parallele alla costa)",
                     "strade, villaggi, piantagioni e prati disegnati a mano"]


if __name__ == "__main__":
    Wewak().cuoci()
