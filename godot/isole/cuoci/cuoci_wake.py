"""Cuoce l'atollo di Wake com'era l'11 dicembre 1941: tre isole basse e secche (Wake a V, Wilkes, Peale) attorno a una
laguna chiara, barriera stretta e subito il mare profondo; una sola pista di corallo battuto, la base Pan American su
Peale, il canale nuovo di Wilkes scavato a metà. Legge solo wake_contorni.json: non serve rete. Seme fisso.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_wake.py
Tutto ciò che non viene dalle quote (pista, strade, campi, batterie, barriera, fondali) è verosimile [DA VERIFICARE]."""
import json

import numpy as np

from atollo import (Atollo, CESPUGLIO, ERBA, QUI, ROCCIA, Coste, Frastagli, banda, distanza_cammini, pista, sparsi,
                    spezzata)
from rumore import Campo, liscio

# la laguna: il giro dentro i bracci e, a nord-ovest, la barriera che la chiude
BARRIERA_NO = [(-4050, -2160), (-3420, -2980), (-2860, -3620), (-2270, -4030)]
LAGUNA = BARRIERA_NO + [(-1400, -3300), (-500, -2560), (300, -2700), (850, -2560), (1000, -1800), (1150, -500), (850, 150),
                        (0, -40), (-900, -420), (-2000, -1020), (-2900, -1530)]
CENTRO = (-700.0, -1500.0)
# larghezza del ripiano di scogliera secondo la direzione dal centro (0 est, 90 sud, 270 nord)
LARGHEZZE = ([0, 45, 90, 135, 180, 225, 270, 315, 360], [110, 70, 85, 140, 300, 480, 240, 130, 110])
PISTA_QUOTA = 3.0


class Wake(Atollo):
    ID, NOME = "wake", "Atollo di Wake, 11 dicembre 1941"
    LAT, LON = 19.2825, 166.6367
    X0, Z0, LATO, PASSO = -5600.0, -5600.0, 8960.0, 10.0
    SEME = 1941
    # tre riquadri di dettaglio (lo shader ne ritaglia al massimo tre): nord = Peale, sud = la V, ovest = Wilkes
    RIQUADRI = {"nord": (-2500.0, -4300.0, 1600.0, -2300.0, 3.0), "sud": (-2000.0, -2300.0, 2500.0, 1800.0, 3.0),
                "wilkes": (-4400.0, -2700.0, -2000.0, 100.0, 3.0)}
    # una sola pista, sul braccio sud: 1.500 x 60 m, rozza [DA VERIFICARE lunghezza e orientamento]
    PISTE = [pista("principale", (-716, -232), (716, 232), 60.0, PISTA_QUOTA)]
    QUOTA_PIAZZOLA, QUOTA_PIAZZALE = 2.9, 2.0
    STRADE = [
        [(-1780, -900), (-1300, -720), (-800, -480), (-300, -235), (150, -110), (700, 40), (1150, 120), (1350, -350),
         (1280, -1000), (1050, -1650), (940, -2200), (900, -2650), (500, -2850), (100, -2780), (-240, -2620)],
        [(-240, -2620), (-460, -2520), (-800, -2720), (-1100, -2900), (-1500, -3250), (-1800, -3580), (-2100, -3870)],
        [(-800, -2720), (-1200, -2620)],
        [(-2250, -1040), (-2700, -1360), (-3200, -1660), (-3550, -1880), (-3860, -2060)],
        [(1150, 120), (1450, 600), (1900, 1220)],
        [(-300, -235), (-130, 90), (-80, 150)],
    ]
    PIAZZOLE = [(x, z, -0.309, 0.951, k % 2 == 0) for k, (x, z) in enumerate(
        [(-405, -214), (-262, -168), (-120, -122), (165, -30), (310, 17)])]
    POSTAZIONI = [
        (1945, 1285), (1880, 1235), (1975, 1205),            # batteria A, Peacock Point
        (-2140, -3920), (-2080, -3880), (-2190, -3860),      # batteria B, Toki Point
        (-3900, -2050), (-3835, -2015), (-3880, -1985),      # batteria L, Kuku Point (Wilkes)
        (-150, 150), (-85, 180), (-60, 120),                 # contraerea a sud della pista
        (1060, -2980), (1000, -2930),                        # Heel Point
    ]
    BARRIERA = {"centro": list(CENTRO), "raggio": 3000.0}
    CANALE = {"punti": [(-1800, -1360), (-2180, -690)], "larghezza": 84.0, "quota": -3.0}
    DA_VERIFICARE = ["lunghezza, orientamento e posto della pista", "larghezza dei canali e canale nuovo di Wilkes",
                     "strade, campi, base Pan American, piazzole e batterie", "larghezza della barriera e fondali"]

    def prepara(self):
        isole = json.loads((QUI / "wake_contorni.json").read_text())["isole"]
        orli = Frastagli(self.SEME + 1)
        pista_sotto = lambda x, z: self.su_pista(x, z, 40.0).astype(np.float32)
        self.coste = Coste(isole.values(), (-4700.0, -4600.0, 2800.0, 2100.0), 2.0, orli, pista_sotto)
        self.laguna = Coste([LAGUNA], (-5600.0, -5600.0, 3360.0, 3360.0), 10.0)
        self.n = {k: Campo(self.SEME + s, m) for k, s, m in (("dune", 3, 190), ("fine", 4, 90), ("orlo", 5, 420),
                                                              ("sasso", 6, 110), ("lago", 8, 2200), ("largo", 9, 1600))}
        # le teste di corallo: un rumore che non si ripete dentro l'atollo, se no si vede la griglia
        self.n["teste"] = banda(self.SEME + 7, 45.0, 260.0)
        # i punti della missione che stanno sulla riva si leggono sulla riva vera
        riva_sud = self._riva((-300.0, 0.0), 1.0)
        riva_panam = self._riva((-1220.0, -2640.0), 1.0)
        panam = riva_panam - 45.0
        self.PIAZZALE = ((-1220.0, round(panam, 1)), (1.0, 0.0), 70.0, 46.0)
        self.PUNTI = {
            "pista": (0.0, 0.0, 30.0, PISTA_QUOTA),
            "spiaggia": (-300.0, round(riva_sud - 16.0), 12.0, 1.7),
            "panam": (-1220.0, round(panam - 90.0), 60.0, 2.4),
            "piazzale": (-1220.0, round(panam), 30.0, 2.0),
            "scivolo": (-1220.0, round(panam + 20.0), 10.0, 1.8),
            "campo_civili": (-1500.0, -800.0, 70.0, 2.6),
            "campo_marine": (620.0, -110.0, 60.0, 2.8),
            "batteria_a": (1900.0, 1215.0, 20.0, 3.4),
            "batteria_b": (-2120.0, -3875.0, 20.0, 3.0),
            "batteria_l": (-3850.0, -2035.0, 20.0, 3.0),
        }
        self.IN_ACQUA = {"scivolo_acqua": (-1220.0, round(riva_panam + 22.0)),
                         "pontile": (-1150.0, round(riva_panam + 260.0))}

    def _riva(self, da, verso_z):
        """La z dove, scendendo (verso_z = 1) da un punto a terra, comincia l'acqua."""
        z = da[1] + verso_z * np.arange(0.0, 1200.0)
        return float(z[np.argmax(self.coste(np.full(z.shape, da[0]), z) < 0.0)])

    def spiazzi(self):
        return [(-1220, self.PUNTI["panam"][1], 52), (-1500, -800, 62), (-1420, -740, 40), (620, -110, 46),
                (-150, 150, 16), (1900, 1215, 26), (-2120, -3875, 24), (-3850, -2035, 24)]

    def terra(self, x, z, d):
        """Sul lato dell'oceano un argine di sassi di corallo buttati su dalle mareggiate, verso la laguna sabbia che sale
        piano. Al massimo 6 metri."""
        oceano = liscio(70.0, -110.0, self.laguna(x, z))
        fuori = np.interp(d, [0, 4, 12, 26, 48, 95, 400], [0.0, 0.7, 2.3, 4.2, 3.6, 3.1, 3.4])
        dentro = np.interp(d, [0, 3, 10, 30, 80, 300], [0.0, 0.35, 1.1, 1.9, 2.4, 2.9])
        h = dentro + (fuori - dentro) * oceano
        h += 0.8 * self.n["dune"](x, z) * liscio(18, 60, d) + 0.25 * self.n["fine"](x, z) * liscio(8, 25, d)
        return np.minimum(h, 6.0)

    def mare(self, x, z, d):
        n = self.n
        fuori = np.maximum(-d, 0.0)
        in_laguna = self.laguna(x, z)                       # positivo dentro la laguna
        al_cordone = spezzata(x, z, BARRIERA_NO) + 30.0 * n["orlo"](x, z)
        # ---- laguna: bassa e chiara, con teste di corallo ----
        lago = -np.interp(fuori, [0, 12, 45, 130, 320, 900], [0.1, 0.8, 1.6, 2.4, 3.2, 3.8]) + 0.8 * n["lago"](x, z)
        lago = np.clip(lago, -5.0, -0.25 - np.minimum(fuori, 20.0) * 0.02)
        teste = liscio(0.9, 1.8, n["teste"](x, z) + 0.45 * n["sasso"](x, z))
        lago = lago + teste * (-1.1 - lago) * 0.8
        cordone = liscio(260.0, 90.0, al_cordone)
        lago = lago * (1 - cordone) + (-0.8 + 0.3 * n["sasso"](x, z)) * cordone
        cor_lago = np.clip(0.12 + 0.55 * teste + 0.45 * cordone, 0.0, 1.0)
        # ---- fuori: il ripiano di scogliera e poi la scarpata che cade subito ----
        az = np.degrees(np.arctan2(z - CENTRO[1], x - CENTRO[0])) % 360.0
        largo = np.interp(az, *LARGHEZZE) * (1.0 + 0.3 * n["largo"](x, z))
        largo = np.clip(largo, 30.0, 900.0)
        u = np.minimum(fuori, al_cordone)
        t = u / largo
        piatta = -np.interp(t, [0.0, 0.15, 0.6, 0.88, 1.0], [0.2, 1.0, 1.35, 0.45, 0.8]) + 0.22 * n["sasso"](x * 2, z * 2)
        scarpa = -np.interp(u - largo, [0, 25, 70, 160, 340], [0.8, 8.0, 24.0, 46.0, 60.0])
        oceano = np.where(u < largo, piatta, scarpa)
        cor_fuori = np.where(u < largo, 0.55 + 0.35 * liscio(-0.6, 1.0, n["teste"](x * 2.3, z * 2.3)),
                             np.interp(u - largo, [0, 40, 130], [0.85, 0.35, 0.0]))
        # sul cordone di nord-ovest qualche roccia affiora
        sul_cordone = liscio(75.0, 20.0, al_cordone) * liscio(20.0, 80.0, fuori)
        oceano = oceano + sul_cordone * (np.clip(-0.35 + 0.55 * n["sasso"](x * 1.7, z * 1.7), -1.2, 0.45) - oceano)
        w = liscio(-25.0, 45.0, in_laguna)
        h = oceano * (1 - w) + lago * w
        cor = cor_fuori * (1 - w) + cor_lago * w
        return h, cor * liscio(8.0, 50.0, fuori)

    def vegetazione(self, s):
        """Macchia bassa e fitta quasi ovunque, sassi nudi verso l'oceano, pochi ciuffi secchi; pista e campi spogli."""
        x, z, d = s.x, s.z, s.d
        a, b = banda(self.SEME + 21, 260.0, 800.0), banda(self.SEME + 22, 90.0, 260.0)
        c, e = banda(self.SEME + 23, 32.0, 95.0), banda(self.SEME + 24, 10.0, 30.0)
        wx = x + 22.0 * b(x + 700, z) + 7.0 * e(x + 500, z)
        wz = z + 22.0 * b(x, z + 700) + 7.0 * e(x, z + 500)
        v = a(wx, wz) + 0.9 * b(wx, wz) + 0.45 * c(wx, wz) + 0.2 * e(wx, wz)
        radure = liscio(1.0, 1.55, banda(self.SEME + 25, 40.0, 120.0)(wx, wz) + 0.25 * e(wx + 310, wz))
        oceano = liscio(70.0, -110.0, self.laguna(x, z))
        nudo = 15.0 + 22.0 * oceano
        duro = (liscio(nudo - 4.0, nudo + 8.0, d + 7.0 * c(x * 1.6, z * 1.6) + 3.0 * e(x, z)) * liscio(-1.0, -4.0, s.s)
                * liscio(12.0, 26.0, s.d_pista + 6.0 * e(x * 1.4, z)) * (1.0 - s.impronta))
        for px, pz, r in self.spiazzi():
            duro = duro * liscio(r + 6.0, r + 60.0, np.hypot(x - px, z - pz) + 20.0 * c(x, z))
        fitta = liscio(-0.75, -0.1, v) * (1.0 - radure)
        s.coperto = (fitta * duro).astype(np.float32)
        s.prob = ((0.55 * liscio(-1.6, -0.6, v) + 0.05) * (1.0 - 0.7 * radure) * duro).astype(np.float32)
        erba = liscio(-0.4, 1.4, a(x + 3000, z) * 0.6 + b(x, z + 900) * 0.7 + c(x, z + 300) * 0.4) * liscio(12.0, 32.0, d)
        usata = 0.8 * liscio(20.0, 4.0, s.d_pista + 8.0 * c(x * 2, z * 2) + 4.0 * e(x * 2, z * 2))
        usata = np.maximum(usata, 0.5 * liscio(9.0, 1.5, distanza_cammini(x, z, self.STRADE, 14.0)))
        for px, pz, r in self.spiazzi():
            usata = np.maximum(usata, 0.7 * liscio(r + 35.0, r - 10.0, np.hypot(x - px, z - pz) + 14.0 * c(x * 2, z * 2)))
        usata = np.maximum(usata, s.impronta) * liscio(9.0, 16.0, d)
        s.erba = (0.75 * erba * (1.0 - usata)).astype(np.float32)
        s.usata = usata.astype(np.float32)

    def piante(self, caso, suoli, metti):
        for s in suoli.values():
            x0, z0, nx, nz = s.area
            largo, lungo = nx * s.passo, nz * s.passo
            # un cespuglio vero in ogni cespuglio dipinto
            c = s.cespugli
            x, z, r = c[:, 0], c[:, 1], c[:, 2]
            sel = s.libero(x, z, 2.0) & (caso.random(len(x)) < 0.75)
            metti(CESPUGLIO, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.2, np.clip(r[sel] / 2.0, 0.7, 1.7))
            # il folto delle macchie
            x, z = sparsi(caso, x0, z0, largo, lungo, 8.6)
            v = s.leggi(s.coperto, x, z)
            sel = (caso.random(len(x)) < liscio(0.5, 0.95, v) * 0.85) & s.libero(x, z, 2.5)
            metti(CESPUGLIO, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.2,
                  0.9 + 0.8 * caso.random(int(sel.sum())) ** 1.6)
            # gli alberelli contorti: gruppi fitti di chiome alte il doppio (al massimo 4 m)
            gx, gz = sparsi(caso, x0, z0, largo, lungo, 120.0)
            scelti = (s.leggi(s.coperto, gx, gz) > 0.75) & (caso.random(len(gx)) < 0.55)
            for px, pz in zip(gx[scelti], gz[scelti]):
                n = int(caso.integers(5, 13))
                x, z = px + caso.normal(0.0, 8.0, n), pz + caso.normal(0.0, 8.0, n)
                sel = s.libero(x, z, 3.0)
                metti(CESPUGLIO, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.25, 1.7 + 0.65 * caso.random(int(sel.sum())))
            # ciuffi secchi, sotto gli 0,8 m
            x, z = sparsi(caso, x0, z0, largo, lungo, 5.6)
            sel = (caso.random(len(x)) < s.leggi(s.erba, x, z) * 0.5) & (s.leggi(s.macchia, x, z) < 0.4) & s.libero(x, z, 2.0)
            metti(ERBA, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.04, 0.3 + 0.45 * caso.random(int(sel.sum())))
            # sassi di corallo sulle spiagge dell'oceano: fitti a sud
            x, z = sparsi(caso, x0, z0, largo, lungo, 6.5)
            dd = s.leggi(s.d, x, z)
            vicini = (dd > -2.0) & (dd < 22.0)
            x, z, dd = x[vicini], z[vicini], dd[vicini]
            sud = (z > -600.0) | (x < -2200.0)
            sel = ((self.laguna(x, z) < -60.0) & (caso.random(len(x)) < np.where(sud & (x > -2000), 0.42, 0.14))
                   & (s.leggi(s.s, x, z) < -3.0) & (s.leggi(s.d_pista, x, z) > 8.0))
            metti(ROCCIA, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.12,
                  0.16 + 0.55 * caso.random(int(sel.sum())) ** 2)
        # le rocce che affiorano sul cordone di nord-ovest
        a = caso.random(5000)
        k = (a * (len(BARRIERA_NO) - 1)).astype(int)
        f = a * (len(BARRIERA_NO) - 1) - k
        p = np.array(BARRIERA_NO, float)
        punti = p[k] + (p[k + 1] - p[k]) * f[:, None] + caso.normal(0.0, 35.0, (len(a), 2))
        x, z = punti[:, 0], punti[:, 1]
        h = self(x[None, :], z[None, :])[0][0]
        sel = (h > -0.2) & (h < 0.6) & (self.coste(x, z) < -20.0)
        metti(ROCCIA, x[sel], z[sel], h[sel] - 0.25, 0.25 + 0.5 * caso.random(int(sel.sum())) ** 2)


if __name__ == "__main__":
    Wake().cuoci()
