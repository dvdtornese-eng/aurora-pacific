"""La campagna e le città del Giappone nel 1942-45, per le mappe che ne hanno bisogno: risaie in basso, campi asciutti e boschi
cedui sulle terrazze, colline boscose, città basse di legno e tegole grigie, officine sul mare. Le mappe derivano da `Giappone`."""
import numpy as np

import case
from alta import Alta, colore, sopra
from rumore import liscio


class Giappone(Alta):
    SENZA_RIPETERE = True
    PALME_IN_RIVA = 99.0                         # niente palme: sulle dune ci sono i pini
    TERRAZZE = (13.0, 21.0)                      # quote fra cui la pianura a risaia diventa altopiano asciutto
    COLLINE = (60.0, 130.0)                      # quote fra cui i campi cedono al bosco anche in piano
    BOSCO_DA = (0.045, 0.085)                    # pendenze fra cui comincia il bosco
    STRATI = ("bosco", "kunai", "parete", "campi", "mangrovia", "citta", "fiumi", "strade", "paesi", "prati", "crateri", "rive")
    ALTOPIANO = np.array([(112, 90, 68), (96, 76, 58), (108, 118, 66), (98, 114, 58), (130, 112, 80), (90, 106, 54), (118, 100, 74)], np.float32)
    TETTI = np.array([(104, 105, 108), (92, 93, 97), (118, 118, 119), (82, 83, 87), (110, 104, 96), (96, 88, 78), (128, 124, 116), (88, 94, 74)], np.float32)
    CAPANNONI = np.array([(126, 122, 114), (98, 95, 92), (112, 92, 78), (142, 138, 130), (84, 82, 82)], np.float32)

    def corallo(self, x, z, fuori):
        """Acqua torbida e fondo di fango: niente corallo, solo un'ombra di sabbia davanti alle spiagge sull'oceano."""
        return super().corallo(x, z, fuori) * 0.22

    # ---- campi, boschi, città ----
    def altopiano(self, s):
        """1 sulle terrazze asciutte (grano, gelsi, terra scura), 0 nelle pianure a risaia."""
        return liscio(*self.TERRAZZE, s.h + 3.0 * s.medio)

    def tono_dei_campi(self, s, scelta, toni):
        return sopra(toni[scelta], self.ALTOPIANO[scelta], self.altopiano(s))

    def copertura(self, s):
        # colline boscose; sulle terrazze boschi cedui grandi come i campi; in pianura solo macchie attorno ai villaggi
        cella, _bordo, _giro = self.riquadri(s.x * 0.62 + 5000.0, s.z * 0.62)
        cedui = self.sorte[cella, 1] + 0.16 * s.medio + 0.10 * s.fine > 0.93 - 0.27 * self.altopiano(s)
        return np.maximum(liscio(*self.BOSCO_DA, s.pend + 0.018 * s.fine + 0.05 * liscio(*self.COLLINE, s.h)), cedui) * np.ones(s.x.shape, np.float32)

    def strato_campi(self, s):
        bosco = s.bosco.copy()
        verde = s.c.copy()
        super().strato_campi(s)                                     # i campi, poi i boschi tornano dove non si coltiva
        torna = bosco * liscio(0.35, 0.65, bosco)
        s.c = sopra(s.c, verde, torna)
        s.chiome = np.maximum(s.chiome, torna)
        s.bosco = np.maximum(s.bosco, torna)

    CASE = "res://mezzi/citta/tokyo/tokyo.glb"

    def case(self):
        return case.cuoci(self)

    def giro_citta(self, x, z):
        """Di quanti gradi è girata la scacchiera delle vie: cambia da un quartiere all'altro."""
        zona = self.n["gruppi"](x * 1.7, z * 1.7)
        return np.where(zona > 0.5, 27.0, np.where(zona < -0.4, -18.0, 6.0))

    def strato_citta(self, s):
        """Isolati di case basse con le tegole grigie, vie strette, viali; capannoni sul mare; il centro di pietra chiara; i parchi."""
        w = self.dentro(s, "citta", 300.0, 260.0)
        officine = self.dentro(s, "officine", 60.0, 40.0)
        w = np.maximum(w, officine) * liscio(4.0, 22.0, s.d)
        s.citta, s.officine = w, officine
        if not w.any():
            return
        giro = np.radians(self.giro_citta(s.x, s.z)).astype(np.float32)
        u, v = s.x * np.cos(giro) + s.z * np.sin(giro) + 5.0 * s.fine, -s.x * np.sin(giro) + s.z * np.cos(giro) + 5.0 * s.minuto
        orlo = max((s.x[0, 1] - s.x[0, 0]) * 0.5, 3.0)

        def a_scacchi(lungo, largo, seme):
            i, j = np.floor(u / lungo).astype(np.int64), np.floor(v / largo).astype(np.int64)
            du, dv = np.minimum(u / lungo - i, i + 1 - u / lungo) * lungo, np.minimum(v / largo - j, j + 1 - v / largo) * largo
            return self.sorte[np.mod(i * 7919 + j * 104729 + seme, 4096)], np.minimum(du, dv), i, j

        lotto, _d, _i, _j = a_scacchi(26.0, 19.0, 0)
        isolato, via, i, j = a_scacchi(*case.ISOLATO, 977)
        casa = self.TETTI[(lotto[..., 0] * 7.99).astype(int)] * (0.88 + 0.20 * lotto[..., 1] + 0.12 * isolato[..., 1])[..., None]
        viale = np.minimum(np.abs(np.mod(u, case.ISOLATO[0] * 7) - case.ISOLATO[0] * 3.5), np.abs(np.mod(v, case.ISOLATO[1] * 11) - case.ISOLATO[1] * 5.5))
        strada = np.maximum(liscio(3.5 + orlo, 3.5, via) * min(7.0 / orlo, 1.0) * 0.6, liscio(12.0 + orlo, 12.0 - 0.3 * orlo, viale) * 0.85)
        # più rada verso l'orlo e qua e là orti, giardini di templi, prati
        verde = liscio(0.62, 0.5, w + 0.16 * s.minuto) + liscio(1.15, 1.6, s.minuto + 0.6 * s.fine)
        giardino = np.clip(verde, 0.0, 1.0) * (lotto[..., 2] < 0.72)
        casa = sopra(casa, self.tinta(s, "foresta", "erba", liscio(0.2, 0.9, lotto[..., 3])), giardino)
        citta = sopra(casa, colore(126, 119, 106), strada)
        centro = self.dentro(s, "uffici", 160.0, 90.0)
        s.giardino, s.centro = giardino, centro
        if centro.any():
            grande, via2, _i, _j = a_scacchi(88.0, 62.0, 311)
            palazzo = np.array([(158, 152, 140), (142, 134, 122), (170, 164, 150), (124, 120, 114)], np.float32)[(grande[..., 0] * 3.99).astype(int)]
            citta = sopra(citta, sopra(palazzo, colore(112, 108, 102), liscio(7.0 + orlo, 7.0, via2)), centro)
        if officine.any():
            lungo, via3, _i, _j = a_scacchi(*case.OFFICINA, 733)
            tetto = self.CAPANNONI[(lungo[..., 0] * 4.99).astype(int)] * (0.9 + 0.14 * np.mod(np.floor(v / 12.0), 2.0))[..., None]
            piazzale = self.tinta(s, "terra2", "tetto2", liscio(-0.5, 0.9, s.minuto))
            citta = sopra(citta, sopra(piazzale, tetto, liscio(9.0, 9.0 + orlo, via3) * (lungo[..., 1] < 0.7)), officine)
        s.c = sopra(s.c, citta, w)
        resto = 1.0 - w
        for nome in ("chiome", "bosco", "erbalta"):
            setattr(s, nome, getattr(s, nome) * resto)
        s.coltura = s.coltura * (w < 0.1)
        s.paese = np.maximum(s.paese, w * (0.2 + 0.5 * giardino) * (1.0 - officine)).astype(np.float32)
        parco = self.dentro(s, "parchi", 40.0, 85.0)
        s.parco = parco
        if parco.any():
            s.c = sopra(s.c, self.tinta(s, "foresta", "erba", liscio(0.3, 1.2, s.minuto + 0.4 * s.fine)), parco)
            s.chiome = np.maximum(s.chiome, parco * liscio(0.9, 0.3, s.minuto + 0.4 * s.fine))
            s.paese = s.paese * (1.0 - parco)

    def strato_paesi(self, s):
        prima = s.paese
        s.paese = np.zeros_like(prima)
        super().strato_paesi(s)
        s.paese = np.maximum(s.paese, prima)
