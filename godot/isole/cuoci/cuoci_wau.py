"""Cuoce la valle di Wau com'era nel febbraio 1943: la pista d'erba in salita verso il monte Kaindi, la conca di kunai, il fiume
Bulolo, i passi verso Salamaua e la foresta di montagna. La parte comune è in alta.py.

Le quote sono abbassate: a Wau la valle sta a 1.090 m, più in alto della base delle nuvole del gioco. I primi 900 m sono
schiacciati in 110, da lì in su le montagne sono alte quanto quelle vere sopra la valle.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_wau.py"""
import numpy as np

from alta import Alta, ovale, pista

WAU, BULOLO = (67.0, 62.0), (-7500.0, -14200.0)
QUOTA_WAU, SALITA = 300.0, -0.085                # la rotta va verso nord-est, in discesa


class Wau(Alta):
    ID, NOME = "wau", "Valle di Wau e Bulolo, febbraio 1943 (quote abbassate di 790 m)"
    LAT, LON = -7.345, 146.718
    X0, Z0 = -40960.0, -40960.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 3200.0
    SOGLIA = 2.5
    SEME = 4411
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 104.0                          # il 6 febbraio alle 9
    FONDALE_N = 768
    AREE = {"wau": (-5120.0, -5120.0, 1280, 8.0), "bulolo": (-12800.0, -19200.0, 1024, 10.0), "passo": (5120.0, -5120.0, 1024, 10.0)}
    PISTE = [pista("wau", "erba", WAU, 55.0, 945.0, 90.0, QUOTA_WAU, SALITA, usura=0.8), pista("bulolo", "erba", BULOLO, 155.0, 1100.0, 60.0, 86.0, usura=0.8)]
    SPIANATE = [(WAU, 55.0, 510.0, 80.0, (QUOTA_WAU, SALITA), 160.0), (BULOLO, 155.0, 600.0, 80.0, 86.0, 200.0)]
    PUNTI = {
        "wau": WAU, "bulolo": BULOLO, "testa_pista": (-300.0, 330.0), "soglia_pista": (440.0, -200.0), "kaindi": (-4300.0, 1700.0), "valle_nord": (1500.0, -4300.0), "finale": (3000.0, -2000.0),
        "passo_est": (9000.0, -4500.0), "crinale_sud": (3000.0, 9000.0), "arrivo_nemici": (16000.0, -16000.0), "arrivo_trasporti": (4000.0, 24000.0), "salamaua": (36500.0, -31500.0),
    }
    ZONE = {
        "kunai": [ovale(1500, -900, 2500, 2100, -20), ovale(1700, -4200, 900, 1600, 10), ovale(-7600, -13800, 1700, 4300, -22), ovale(-3800, -9000, 700, 1500, -30)],
        "radura": [ovale(3500, 1300, 450, 260, 60), ovale(-1200, -2300, 700, 350, 40)],
    }
    RADURA_MOSSA = (120.0, 200.0)
    GALLERIA = 90.0
    STRADE = {
        "bulolo": (2.8, [(500, -900), (900, -2600), (700, -4300), (-300, -5800), (-1900, -7300), (-3600, -8800), (-5200, -10600), (-6300, -12600), (-7000, -14500)]),
        "edie_creek": (2.2, [(-100, 500), (-900, 900), (-1700, 500), (-2500, 1200), (-3300, 700)]), "paese": (2.6, [(-450, 250), (-200, -150), (500, -900), (1700, -700), (2900, 300)]),
    }
    PAESI = [(250.0, -650.0, 420.0, 0.55), (-6700.0, -13700.0, 420.0, 0.55), (2500.0, 0.0, 260.0, 0.35)]
    FIUMI_DA, FIUMI_LARGHI = 14.0, 3.0
    TERRA_STRADE = (0.290, 0.205, 0.130)
    DA_VERIFICARE = ["pendenza della pista: le fonti dicono dal 5 al 12 per cento, le misure del 2000 l'8,5", "verso della pista di Bulolo", "strade, case e prati di kunai disegnati a mano"]

    def ritocca_quote(self, x, z, h):
        return np.where(h < 900.0, 20.0 + 0.1 * h, h - 790.0)


if __name__ == "__main__":
    Wau().cuoci()
