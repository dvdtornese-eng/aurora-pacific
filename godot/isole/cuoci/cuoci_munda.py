"""Cuoce Munda, in Nuova Georgia, com'era a fine luglio 1943: la pista di corallo bombardata ogni giorno, le colline di Kokengolo
e Bibilo, la laguna di Roviana, Rendova di fronte e il vulcano di Kolombangara a nord-ovest. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_munda.py"""
import numpy as np

from alta import Alta, ovale, pista
from rumore import liscio

MUNDA = (-4100.0, -220.0)


class Munda(Alta):
    ID, NOME = "munda", "Munda e Rendova, Nuova Georgia, luglio 1943"
    LAT, LON = -8.33, 157.30
    X0, Z0 = -46080.0, -51200.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 1900.0
    SEME = 4420
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 312.0                          # il 25 luglio nel pomeriggio
    FONDALE_N = 1024
    AREE = {"dintorni": (-8960.0, -6400.0, 1280, 8.0), "munda": (-6400.0, -3840.0, 1280, 4.0)}
    PISTE = [pista("munda", "corallo", MUNDA, 78.9, 1430.0, 46.0, 4.5)]
    SPIANATE = [(MUNDA, 78.9, 760.0, 85.0, 4.5, 130.0)]
    PUNTI = {
        "munda": MUNDA, "kokengolo": (-4250.0, -590.0), "bibilo": (-2750.0, -1300.0), "bibilo_ovest": (-3150.0, -1180.0), "bibilo_est": (-2350.0, -1480.0), "lambeti": (-1900.0, 120.0), "punta_munda": (-5450.0, 0.0),
        "linee": (-1150.0, -650.0), "zanana": (7000.0, -2090.0), "rendova": (4500.0, 9500.0), "porto_rendova": (2700.0, 8300.0), "bairoko": (-9300.0, -11800.0), "kolombangara": (-26400.0, -37600.0),
        "largo_munda": (-6000.0, 5500.0), "arrivo_mare": (-14000.0, 12000.0), "arrivo_nemici": (-30000.0, -8000.0), "uscita": (-12000.0, 6500.0),
    }
    LAGUNE = [([(-7000, 200), (-1500, 900), (-300, -500), (1500, -1800), (4000, -3300), (13000, -5300), (17500, -5500), (15800, -2300), (5200, -1500), (4200, 2500), (-900, 3600), (-4500, 3100), (-8500, 5000)], 5.0),
              ([(-22000, -7500), (-11500, -7000), (-8500, -3000), (-6700, -1700), (-7000, 300), (-12500, 1000), (-21500, 500)], 4.0)]
    ZONE = {
        "palmeto": [[(-6000, -1250), (-5300, -950), (-4900, -420), (-5700, 130)], [(-2900, -20), (-2100, -480), (-1300, -260), (-650, 300), (-1400, 850), (-2300, 480)]],
        "palmeto_riva": [ovale(1500, 8200, 4000, 1500, 0), ovale(-9000, -500, 4000, 3500, 0)],
        "radura": [ovale(-4100, -300, 1050, 330, -11), ovale(-2750, -1300, 700, 330, 10), ovale(-1500, -700, 700, 420, 30)],
        "crateri": [ovale(-4050, -300, 1250, 480, -11), ovale(-2750, -1280, 850, 480, 10), ovale(-1500, -600, 900, 600, 30)],
        "kunai": [ovale(-2750, -1300, 420, 170, 10)],
    }
    STRADE = {"munda": (2.6, [(-5400, 40), (-4900, -200), (-4000, -430), (-3200, -380), (-2500, -80), (-1700, 200), (-1000, -200)]), "bibilo": (2.4, [(-3300, -420), (-3000, -900), (-2750, -1250), (-2350, -1420), (-1500, -1250)]),
              "bairoko": (1.8, [(-3000, -900), (-3600, -2500), (-4600, -5000), (-6500, -8200), (-9000, -11500)])}
    PAESI = []
    FIUMI_DA = 14.0
    TINTE = {"terra": (176, 160, 126), "terra2": (138, 118, 88)}         # il suolo smosso qui è corallo
    TERRA_STRADE = (0.420, 0.360, 0.260)
    DA_VERIFICARE = ["lunghezza della pista a fine luglio 1943 (1.000 m più un allungamento di circa 450)", "forma e altezza di Kokengolo; quali siano le tre cime di Bibilo", "posto delle linee americane il 25 luglio",
                     "piantagioni, sentieri e crateri disegnati a mano"]

    def ritocca_quote(self, x, z, h):
        kx, kz = self.PUNTI["kokengolo"]
        r = np.hypot((x - kx) / 1.7, z - kz)
        h = np.maximum(h, 24.0 * liscio(190.0, 40.0, r))
        for nome, alta in (("bibilo", 66.0), ("bibilo_ovest", 54.0), ("bibilo_est", 60.0)):
            bx, bz = self.PUNTI[nome]
            h = np.maximum(h, alta * liscio(420.0, 30.0, np.hypot(x - bx, z - bz)))
        return h


if __name__ == "__main__":
    Munda().cuoci()
