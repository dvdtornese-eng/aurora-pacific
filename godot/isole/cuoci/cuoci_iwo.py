"""Cuoce Iwo Jima com'era il mattino del 19 febbraio 1945: il Suribachi, le spiagge di cenere nera, i tre campi di Motoyama,
l'altopiano scavato da settimane di bombe. La parte comune è in alta.py.   Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_iwo.py"""
import numpy as np

from alta import Alta, colore, ovale, pista, sopra
from rumore import liscio

SURIBACHI = (-3133.0, 3257.0)
CAMPO_1, CAMPO_2, CAMPO_3 = (-1500.0, 1430.0), (-420.0, 130.0), (-250.0, -1350.0)


class Iwo(Alta):
    ID, NOME = "iwo", "Iwo Jima, 19 febbraio 1945"
    LAT, LON = 24.78, 141.32
    PASSO = 10.0
    X0, Z0 = -10240.0, -10240.0
    QUOTA_MAX = 220.0
    ZOOM = 14
    SEME = 4423
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 110.0
    AREE = {"isola": (-5120.0, -5120.0, 2048, 5.0)}
    PISTE = [pista("campo_1", "corallo", CAMPO_1, 41.0, 1390.0, 76.0, 80.0), pista("campo_1_nord", "corallo", (-1640.0, 1380.0), 2.0, 1130.0, 90.0, 80.0), pista("campo_1_traverso", "corallo", (-1560.0, 1560.0), 128.0, 730.0, 76.0, 80.0),
             pista("campo_2", "corallo", CAMPO_2, 45.0, 1450.0, 76.0, 94.0), pista("campo_2_traverso", "corallo", (-330.0, 100.0), 95.0, 1190.0, 60.0, 94.0), pista("campo_3", "corallo", CAMPO_3, 92.0, 1160.0, 110.0, 108.0)]
    SPIANATE = [(CAMPO_1, 41.0, 740.0, 120.0, 80.0, 160.0), ((-1640.0, 1380.0), 2.0, 600.0, 90.0, 80.0, 140.0), ((-1560.0, 1560.0), 128.0, 400.0, 80.0, 80.0, 140.0), (CAMPO_2, 45.0, 770.0, 120.0, 94.0, 180.0),
                ((-330.0, 100.0), 95.0, 640.0, 70.0, 94.0, 180.0), (CAMPO_3, 92.0, 620.0, 90.0, 108.0, 180.0)]
    PUNTI = {
        "suribachi": SURIBACHI, "campo_1": CAMPO_1, "campo_2": CAMPO_2, "campo_3": CAMPO_3, "spiaggia_verde": (-2480.0, 2780.0), "spiaggia_rossa": (-1980.0, 2480.0), "spiaggia_gialla": (-1230.0, 2040.0), "spiaggia_blu": (-420.0, 1570.0),
        "cava": (330.0, 830.0), "quota_382": (915.0, -325.0), "kitano": (450.0, -3350.0), "motoyama": (300.0, -900.0), "batteria_nord": (900.0, 500.0), "batteria_suribachi": (-2850.0, 2950.0),
        "linea_di_partenza": (-300.0, 5200.0), "mezzi_da_sbarco": (-900.0, 3900.0), "navi": (2500.0, 7500.0), "largo_ovest": (-7000.0, 0.0), "arrivo": (5000.0, 9000.0),
    }
    TERRE = [[(-2980, 3400), (-2700, 3370), (-2715, 3450), (-2790, 3500), (-2860, 3550), (-2960, 3570)]]      # il porticciolo di oggi non c'era
    ZONE = {
        "nuda": [[(-4000, 4200), (-3700, 2200), (-2950, 400), (-2500, -700), (-1000, -900), (400, 300), (900, 1000), (600, 1500), (-1500, 2700), (-2500, 3500)]],
        "radura": [ovale(CAMPO_1[0], CAMPO_1[1], 900, 420, -49), ovale(CAMPO_2[0], CAMPO_2[1], 950, 450, -45), ovale(CAMPO_3[0], CAMPO_3[1], 800, 260, 2)],
        "crateri": [ovale(-300, 200, 5200, 3600, -42)],
    }
    CRATERI = 0.72
    MONTE = 0.42
    SPIAGGIA = 75.0
    BORDO, BORDO_SFUMA = 500.0, 1200.0           # l'isola finisce da sola: con la sfumatura larga i monti si abbassavano
    RIPIDO = 1.5                                 # il Suribachi cade in mare quasi a picco
    STRADE = {"tomba": (2.6, [(-2750, 2650), (-2250, 2000), (-1700, 1250), (-1100, 600), (-600, -150), (0, -700), (350, -1000), (500, -2000), (450, -3000)]), "est": (2.4, [(0, -700), (900, -500), (1700, -300), (2200, 0)]),
              "ovest": (2.2, [(-1700, 1250), (-2100, 500), (-1700, -400), (-900, -1300), (-250, -2000), (450, -2700)]), "spiaggia": (2.0, [(-1500, 2000), (-1350, 1700), (-900, 1000), (330, 760), (900, 420)])}
    PAESI = [(300.0, -900.0, 170.0, 0.5), (-600.0, -2100.0, 130.0, 0.4), (1300.0, 200.0, 120.0, 0.4)]
    TINTE = {
        "erba": (116, 110, 74), "erba2": (134, 124, 88), "foresta": (70, 76, 44), "foresta2": (56, 62, 36), "chiara": (98, 100, 60), "crinale": (118, 112, 80), "nuda": (92, 84, 76), "nuda2": (66, 60, 55),
        "terra": (134, 120, 100), "terra2": (92, 80, 68), "sabbia": (70, 64, 58), "sabbia2": (52, 48, 44), "roccia": (124, 112, 94), "roccia2": (72, 64, 55), "muschio": (84, 86, 54), "tetto": (128, 120, 108), "tetto2": (86, 78, 70),
    }
    TERRA_STRADE = (0.230, 0.195, 0.155)
    FIUMI_DA = 900.0
    TONO_FORESTA = (1.45, 1.4, 0.95)
    PALME_IN_RIVA = 99.0
    FONTI = "Quote dal mosaico Terrain Tiles (qui SRTM dell'USGS, pubblico dominio)"
    DA_VERIFICARE = ["la costa è quella di oggi: dal 1945 l'isola si è alzata di qualche metro e si è allargata", "posto esatto e verso dei tre campi", "quale parte del terzo campo fosse già spianata", "posto delle batterie, strade, villaggi e crateri"]

    def ritocca_quote(self, x, z, h):
        # il Suribachi misurato dal radar perde la cresta: torna a 169 m, con il cratere aperto
        r = np.hypot(x - SURIBACHI[0], z - SURIBACHI[1])
        h = h * (0.86 + 0.24 * liscio(620.0, 240.0, r))              # dal 1945 l'altopiano si è alzato: quota 382 era a 116 m
        fianco = 164.0 - (r - 125.0) * 0.62                                          # dall'orlo in giù, fino al terreno vero
        return np.where(r < 125.0, np.minimum(np.maximum(h, 108.0), 169.0 - (125.0 - r) * 0.5), np.maximum(h, fianco))

    def copertura(self, s):
        """Cespugli bassi e qualche boschetto stento sull'altopiano: il resto è cenere ed erba secca."""
        return liscio(0.55, 1.15, 0.7 * s.medio + 0.6 * s.fine + 0.35 * s.minuto - 0.2 * liscio(1.0, 6.0, s.conca)) * np.ones(s.x.shape, np.float32)

    def corallo(self, x, z, fuori):
        """Fondo di cenere: attorno all'isola l'acqua resta scura."""
        return super().corallo(x, z, fuori) * 0.12

    def strato_prati(self, s):
        """Attorno alle piste niente erba: cenere e terra pestata."""
        super().strato_prati(s)
        cenere = sopra(self.tinta(s, "nuda", "nuda2", liscio(-0.6, 0.8, s.fine)), self.tinta(s, "terra", "terra2", liscio(-0.5, 0.9, s.minuto)), liscio(-0.2, 1.2, s.medio + 0.5 * s.minuto) * 0.7)
        s.c = sopra(s.c, cenere, s.prati * 0.92)

    def strato_nuda(self, s):
        super().strato_nuda(s)
        # i gradoni di cenere dietro le spiagge, alti due o tre metri
        gradoni = liscio(0.55, 0.9, np.abs(np.mod((s.d + 14.0 * s.minuto) / 46.0, 1.0) - 0.5) * 2.0) * liscio(230.0, 150.0, s.d) * liscio(30.0, 60.0, s.d)
        s.c = sopra(s.c, colore(*self.t["nuda2"]) * 0.8, gradoni * 0.55)


if __name__ == "__main__":
    Iwo().cuoci()
