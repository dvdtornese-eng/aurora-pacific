"""Cuoce Roi-Namur e il nord dell'atollo di Kwajalein com'erano il 1° febbraio 1942: Roi piatta e spoglia con tre piste
chiare a triangolo, Namur coperta di palme, la barriera che continua a sud-ovest e a sud-est con isolotti piccoli, la
laguna grande e profonda a sud, l'oceano a nord. Da 4.000 metri le isole devono somigliarsi: Roi si riconosce solo per
le righe dritte delle piste. Legge solo roi_contorni.json: non serve rete. Seme fisso.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_roi.py
Contorni del 1942, piste, strade e fondali sono ricostruiti [DA VERIFICARE]."""
import json

import numpy as np

from atollo import (Atollo, CESPUGLIO, ERBA, PALMA, QUI, ROCCIA, Coste, Frastagli, banda, distanza_cammini, pista,
                    segmento, sparsi, spezzata)
from rumore import Campo, liscio

# il filo della barriera: l'oceano sta a nord e a est/ovest di fuori, la laguna sta a sud
RIFF = [(-6600, 6700), (-5050, 5850), (-3900, 4220), (-2600, 2600), (-1500, 1440), (-640, 380), (-260, -360), (460, -400),
        (1150, -220), (1520, 320), (1850, 1340), (2290, 2440), (2700, 3420), (3230, 4840), (3660, 5680), (4220, 6850),
        (4480, 7860), (5300, 9700)]
LAGUNA = RIFF + [(5500, 30000), (-7000, 30000)]
PISTA_QUOTA, LARGA = 2.4, 60.0
PONTE = ((515, -90), (800, -95))          # la strada rialzata fra Roi e Namur
# (x0, z0, x1, z1) dove l'isola è spoglia come Roi: il resto è verde
SPOGLIE = [(-800.0, -800.0, 660.0, 750.0), (-3050.0, 2150.0, -2150.0, 3050.0)]


class Roi(Atollo):
    ID, NOME = "roi", "Roi-Namur, atollo di Kwajalein, 1 febbraio 1942"
    LAT, LON = 9.3969, 167.4708
    X0, Z0, LATO, PASSO = -6400.0, -2400.0, 11520.0, 10.0
    SEME = 1942
    # tre riquadri di dettaglio: Roi e Namur, la catena di sud-ovest, la catena di sud-est
    RIQUADRI = {"roi": (-800.0, -800.0, 1760.0, 720.0, 2.0), "ovest": (-5700.0, 1150.0, -1150.0, 6300.0, 4.0),
                "est": (1350.0, 800.0, 4950.0, 8300.0, 4.0)}
    PISTE = [pista("nord", (-515, -327), (300, -440), LARGA, PISTA_QUOTA),
             pista("ovest", (-512, -378), (-290, 488), LARGA, PISTA_QUOTA),
             pista("est", (250, -463), (-305, 458), LARGA, PISTA_QUOTA)]
    QUOTA_PIAZZOLA, QUOTA_PIAZZALE = 2.4, 2.4
    USURA = 0.45                                 # le righe devono restare nette anche da 4.000 metri
    # il piazzale di cemento fra i due hangar (bersagli della missione): corto, se no sembra una quarta pista
    PIAZZALE = ((362.0, -95.0), (-0.09, 0.996), 140.0, 56.0)
    PUNTI = {                                   # nome: (x, z, raggio spianato, quota)
        "pista": (0.0, 0.0, 30.0, PISTA_QUOTA),
        "isolotto": (-2600.0, 2600.0, 40.0, 2.2),
        "namur": (1150.0, 0.0, 40.0, 3.0),
        "hangar_nord": (340.0, -230.0, 55.0, 2.4), "hangar_sud": (370.0, 40.0, 55.0, 2.4),
        "fila": (170.0, -80.0, 50.0, 2.4), "radio": (1250.0, 60.0, 40.0, 3.0),
        "munizioni": (40.0, 440.0, 50.0, 2.3), "magazzini": (190.0, 400.0, 60.0, 2.3),
        "bimotore": (-330.0, 120.0, 40.0, 2.4),
        "roi_nord": (60.0, -500.0, 16.0, 2.4), "roi_ovest": (-480.0, 260.0, 16.0, 2.4),
        "namur_nord": (1300.0, -280.0, 16.0, 2.8),
        "piazzale": (362.0, -95.0, 30.0, 2.4),
    }
    IN_ACQUA = {"scivolo_acqua": (362.0, -94.0)}        # a Roi non c'è scivolo: un metro dentro il piazzale
    STRADE = [
        [(-430, -440), (-150, -500), (60, -470), (330, -470), (440, -330), (450, -90), (460, 200), (400, 380), (190, 400),
         (40, 440), (-150, 490), (-330, 400), (-440, 250), (-520, -40), (-520, -250), (-430, -440)],
        [(340, -230), (440, -330)], [(370, 40), (450, -90)], [(170, -80), (320, -90)], [(-330, 120), (-460, 90)],
        [(450, -90), PONTE[0], PONTE[1], (900, -95), (1100, -80), (1350, -60), (1480, -90)],
        [(900, -95), (940, 150), (1150, 250), (1380, 180), (1350, -60)],
        [(1100, -80), (1120, -270), (1300, -280)], [(1100, -80), (1250, 60)], [(1150, 250), (1120, -80)],
    ]
    PIAZZOLE = [(-150.0, -270.0, -0.14, -0.99, False), (60.0, -290.0, -0.14, -0.99, False),
                (-235.0, -90.0, -0.97, 0.25, False), (-205.0, 80.0, -0.97, 0.25, False), (130.0, 180.0, -0.86, -0.52, False)]
    POSTAZIONI = [(60, -500), (85, -505), (38, -495), (-480, 260), (-490, 235), (-470, 285), (1300, -280), (1325, -270),
                  (-530, -450), (480, -420), (-200, 505), (1490, 200), (880, 310), (1500, -220)]
    BARRIERA = {"centro": [0.0, 9000.0], "raggio": 9400.0}
    CANALE = {"punti": [(-1100, 800), (-900, 1100)], "larghezza": 200.0, "quota": -8.0}
    DA_VERIFICARE = ["contorni di Roi, Namur e degli isolotti nel 1942", "lunghezza, orientamento e posto delle tre piste",
                     "strade, piazzale, piazzole e postazioni", "larghezza della barriera e profondità della laguna"]

    def prepara(self):
        isole = json.loads((QUI / "roi_contorni.json").read_text())["isole"]
        pista_sotto = lambda x, z: self.su_pista(x, z, 40.0).astype(np.float32)
        self.coste = Coste(isole.values(), (-5900.0, -900.0, 5100.0, 8500.0), 2.5, Frastagli(self.SEME + 1, 1.5), pista_sotto)
        self.laguna = Coste([LAGUNA], (-6500.0, -2500.0, 5220.0, 9220.0), 12.0)
        self.n = {k: Campo(self.SEME + s, m) for k, s, m in (("dune", 3, 190), ("fine", 4, 90), ("sasso", 6, 110),
                                                              ("lago", 8, 2400), ("largo", 9, 1500), ("orlo", 10, 420))}
        self.n["teste"] = banda(self.SEME + 7, 60.0, 340.0)

    def spiazzi(self):
        return [(190, 400, 46), (40, 440, 30), (1250, 60, 34), (1120, 30, 40), (-330, 120, 26), (170, -80, 30),
                (60, -500, 18), (-480, 260, 16), (1300, -280, 18)]

    @staticmethod
    def spoglia(x, z):
        s = np.zeros(x.shape, bool)
        for x0, z0, x1, z1 in SPOGLIE:
            s |= (x > x0) & (x < x1) & (z > z0) & (z < z1)
        return s

    def terra(self, x, z, d):
        """Tutto piatto: due metri, un poco di più dove crescono gli alberi."""
        verde = ~self.spoglia(x, z)
        h = np.interp(d, [0, 3, 10, 24, 55, 200], [0.0, 0.4, 1.2, 1.9, 2.3, 2.4])
        h += verde * 0.7 * liscio(10, 40, d)
        h += np.where(verde, 0.55, 0.2) * self.n["dune"](x, z) * liscio(18, 60, d) + 0.12 * self.n["fine"](x, z) * liscio(8, 25, d)
        return np.minimum(h, 4.6)

    def mare(self, x, z, d):
        n = self.n
        fuori = np.maximum(-d, 0.0)
        in_laguna = self.laguna(x, z)
        al_filo = np.maximum(spezzata(x, z, RIFF) + 45.0 * n["orlo"](x, z), 0.0)
        u = np.minimum(fuori, al_filo)
        largo = np.clip(190.0 * (1.0 + 0.45 * n["largo"](x, z) + 0.25 * n["orlo"](x, z)), 60.0, 420.0)
        ripiano = -np.interp(fuori, [0, 6, 30, 90], [0.1, 0.7, 1.2, 1.35]) + 0.3 * n["sasso"](x * 2, z * 2)
        # ---- oceano: dal ripiano si cade subito ----
        oceano = np.where(u < largo, ripiano, -np.interp(u - largo, [0, 30, 90, 220, 420], [1.3, 10.0, 30.0, 52.0, 60.0]))
        cor_oceano = np.where(u < largo, 0.55 + 0.35 * liscio(largo * 0.55, largo * 0.95, u),
                              np.interp(u - largo, [0, 40, 140], [0.85, 0.35, 0.0]))
        # ---- laguna: scende in qualche centinaio di metri a 30-50, con poche secche di corallo ----
        orlo = largo * 0.6
        fondo = -40.0 - 7.0 * n["lago"](x, z)
        discesa = -np.interp(u - orlo, [0, 60, 200, 450, 800], [1.3, 6.0, 17.0, 29.0, 38.0])
        lago = np.where(u < orlo, ripiano, discesa)
        lontano = liscio(500.0, 900.0, u - orlo)
        lago = lago * (1 - lontano) + fondo * lontano
        secche = liscio(1.7, 2.6, n["teste"](x, z)) * liscio(orlo, orlo + 250.0, u)
        lago = lago + secche * np.maximum(-4.0 - lago, 0.0)
        cor_lago = np.maximum(np.where(u < orlo, 0.5 + 0.2 * n["sasso"](x, z), np.interp(u - orlo, [0, 60, 250], [0.6, 0.2, 0.0])),
                              secche * 0.7)
        w = liscio(-60.0, 60.0, in_laguna)
        h = oceano * (1 - w) + lago * w
        return h, (cor_oceano * (1 - w) + cor_lago * w) * liscio(6.0, 40.0, fuori)

    def ritocchi(self, x, z, h):
        """La striscia della strada rialzata fra Roi e Namur."""
        p = segmento(x, z, PONTE[0], PONTE[1])
        return np.where(p < 16.0, np.maximum(h, -1.0 + 2.6 * liscio(16.0, 6.0, p)), h)

    def vegetazione(self, s):
        x, z, d = s.x, s.z, s.d
        a, b = banda(self.SEME + 21, 240.0, 700.0), banda(self.SEME + 22, 80.0, 240.0)
        c, e = banda(self.SEME + 23, 30.0, 90.0), banda(self.SEME + 24, 10.0, 30.0)
        wx = x + 20.0 * b(x + 700, z) + 6.0 * e(x + 500, z)
        wz = z + 20.0 * b(x, z + 700) + 6.0 * e(x, z + 500)
        v = a(wx, wz) + 0.9 * b(wx, wz) + 0.45 * c(wx, wz) + 0.2 * e(wx, wz)
        spoglia = self.spoglia(x, z)
        lav = (liscio(-1.0, -4.0, s.s) * liscio(8.0, 22.0, s.d_pista + 5.0 * e(x * 1.4, z)) * (1.0 - s.impronta))
        for px, pz, r in self.spiazzi():
            lav = lav * liscio(r + 4.0, r + 24.0, np.hypot(x - px, z - pz) + 9.0 * c(x * 2, z * 2))
        riva = liscio(12.0, 24.0, d + 8.0 * c(x * 1.6, z * 1.6) + 3.0 * e(x, z))
        # verde: folto quasi ovunque, qualche radura. Spoglia: solo ciuffi di macchia qua e là, di più lungo la riva
        folta = liscio(-0.95, -0.1, v)
        rada = np.maximum(liscio(0.95, 1.55, v), 0.8 * liscio(0.1, 0.8, v) * np.exp(-((d - 30.0) / 14.0) ** 2))
        fitta = np.where(spoglia, rada, folta) * riva * lav
        s.coperto = fitta.astype(np.float32)
        s.prob = (np.where(spoglia, 0.05 + 0.3 * liscio(0.3, 1.2, v), 0.35) * riva * lav).astype(np.float32)
        erba = np.where(spoglia, liscio(-1.9, 0.4, a(x + 3000, z) * 0.6 + b(x, z + 900) * 0.8 + c(x, z + 300) * 0.5),
                        liscio(-0.4, 1.4, a(x + 3000, z) + b(x, z + 900)) * 0.6) * liscio(14.0, 34.0, d)
        usata = 0.75 * liscio(16.0, 4.0, s.d_pista + 7.0 * c(x * 2, z * 2) + 4.0 * e(x * 2, z * 2))
        usata = np.maximum(usata, 0.5 * liscio(9.0, 1.5, distanza_cammini(x, z, self.STRADE, 14.0)))
        for px, pz, r in self.spiazzi():
            usata = np.maximum(usata, 0.6 * liscio(r + 26.0, r - 8.0, np.hypot(x - px, z - pz) + 12.0 * c(x * 2, z * 2)))
        usata = np.maximum(usata, s.impronta) * liscio(9.0, 16.0, d)
        s.erba = (erba * (1.0 - usata)).astype(np.float32)
        s.usata = usata.astype(np.float32)

    def piante(self, caso, suoli, metti):
        for s in suoli.values():
            x0, z0, nx, nz = s.area
            largo, lungo = nx * s.passo, nz * s.passo
            roi = s.nome == "roi"
            c = s.cespugli
            x, z, r = c[:, 0], c[:, 1], c[:, 2]
            sel = s.libero(x, z, 2.0) & (caso.random(len(x)) < (0.55 if roi else 0.3))
            metti(CESPUGLIO, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.2, np.clip(r[sel] / 2.1, 0.65, 1.5))
            x, z = sparsi(caso, x0, z0, largo, lungo, 10.0 if roi else 15.0)
            v = s.leggi(s.coperto, x, z)
            sel = (caso.random(len(x)) < liscio(0.55, 0.95, v) * 0.8) & s.libero(x, z, 2.5)
            metti(CESPUGLIO, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.2, 0.8 + 0.8 * caso.random(int(sel.sum())) ** 1.6)
            # palme: fitte a Namur, più rade sugli isolotti; nessuna a Roi
            x, z = sparsi(caso, x0, z0, largo, lungo, 16.0 if roi else 29.0)
            sel = (~self.spoglia(x, z) & (caso.random(len(x)) < 0.9 * liscio(0.15, 0.7, s.leggi(s.coperto, x, z)))
                   & s.libero(x, z, 4.0) & (s.leggi(s.d, x, z) > 16))
            metti(PALMA, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.25, 0.72 + 0.45 * caso.random(int(sel.sum())))
            x, z = sparsi(caso, x0, z0, largo, lungo, 6.5)
            sel = ((caso.random(len(x)) < s.leggi(s.erba, x, z) * (0.3 if roi else 0.12)) & (s.leggi(s.macchia, x, z) < 0.4)
                   & s.libero(x, z, 2.0))
            metti(ERBA, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.04, 0.3 + 0.45 * caso.random(int(sel.sum())))
            x, z = sparsi(caso, x0, z0, largo, lungo, 10.0)
            dd = s.leggi(s.d, x, z)
            sel = ((dd > -3.0) & (dd < 8.0) & (self.laguna(x, z) < 0.0) & (caso.random(len(x)) < 0.14)
                   & (s.leggi(s.s, x, z) < -3.0))
            metti(ROCCIA, x[sel], z[sel], s.leggi(s.h, x[sel], z[sel]) - 0.12, 0.15 + 0.4 * caso.random(int(sel.sum())) ** 2)
        # «c'è sabbia, e tre palme»
        x, z = np.array([-2512.0, -2496.0, -2478.0]), np.array([2668.0, 2685.0, 2662.0])
        metti(PALMA, x, z, suoli["ovest"].leggi(suoli["ovest"].h, x, z) - 0.25, np.array([0.95, 0.8, 1.05]))


if __name__ == "__main__":
    Roi().cuoci()
