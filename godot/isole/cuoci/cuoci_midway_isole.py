"""Cuoce le isole inventate attorno a Midway, solo per la Battaglia aperta (Davide, 25/12: «metti delle isolette, dei vulcani»,
e basi avversarie su alcune). Si posano sopra l'atollo vero senza toccarlo (`ambiente.contorno` nello scenario): vulcano che fuma
a ovest, cono spento a est, isola di monti a sud, faraglioni e tre isolette con la spianata per una base. Non esistono: sono una
scelta di gioco. Non si scaricano quote: le forme sono tutte qui, con un seme fisso. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_midway_isole.py"""
import io
import json

import numpy as np
from PIL import Image
from scipy import ndimage

from alta import MAPPE, Alta, Griglia, Zona, ovale, pista, scrivi
from rumore import Campo, fondale_byte, liscio

# centro, raggio x, raggio z, quanto è frastagliata la costa (parte del raggio)
VULCANO = ((-15000.0, -2000.0), 2500.0, 2300.0, 0.21)
CONO = ((11800.0, -2600.0), 2000.0, 1800.0, 0.23)
MONTI = ((4500.0, 9800.0), 2300.0, 1600.0, 0.18)
BASE_OVEST = ((-8600.0, -3480.0), 1200.0, 780.0, 0.11)    # l'avamposto giapponese, davanti all'atollo
# la grande isola nemica, a 13 km da Midway, dove stavano le navi (Davide, 29/12). Verso sud-est non passa 1500 m da
# (-9800, -10500): lì davanti sta la flotta. Piana in mezzo per le due piste
BASE_NORD = ((-10100.0, -10800.0), 1750.0, 1650.0, 0.08)
AVAMPOSTO_EST = ((1500.0, -11500.0), 560.0, 420.0, 0.11)    # l'avamposto americano
SFONDO_SUD = ((2200.0, 7000.0), 860.0, 590.0, 0.11)         # oltre il confine: si vedono e basta
SFONDO_EST = ((9500.0, 500.0), 560.0, 420.0, 0.13)
ISOLE = [VULCANO, CONO, MONTI, BASE_OVEST, BASE_NORD, AVAMPOSTO_EST, SFONDO_SUD, SFONDO_EST]
# isolette sullo sfondo (x, z, mezzo largo, mezzo lungo, altezza): in cerchio fuori dal confine della battaglia (centro
# (-5000, -5500), raggio 10500), per far vedere dove finisce
ISOLETTE = [(-5000.0, -18300.0, 700.0, 520.0, 230.0), (1500.0, -16900.0, 520.0, 420.0, 170.0), (6600.0, -12200.0, 820.0, 560.0, 300.0),
            (8000.0, -5500.0, 560.0, 640.0, 200.0), (6900.0, 1600.0, 620.0, 900.0, 280.0), (1500.0, 5600.0, 480.0, 420.0, 150.0),
            (-5000.0, 7600.0, 900.0, 620.0, 330.0), (-11500.0, 5700.0, 760.0, 480.0, 210.0), (-16400.0, 1200.0, 620.0, 720.0, 260.0),
            (-18200.0, -7200.0, 850.0, 600.0, 310.0), (-16200.0, -12600.0, 540.0, 760.0, 240.0), (-11600.0, -17200.0, 700.0, 520.0, 270.0),
            (12000.0, 9800.0, 900.0, 620.0, 330.0), (13500.0, -7500.0, 420.0, 340.0, 140.0)]
# faraglioni (x, z, raggio, altezza) e scogli al largo delle isole grandi
FARAGLIONI = [(7600.0, -1400.0, 150.0, 210.0), (7880.0, -1150.0, 95.0, 130.0), (7360.0, -1080.0, 75.0, 85.0), (7960.0, -1600.0, 110.0, 110.0),
              (7180.0, -1660.0, 60.0, 55.0), (-12350.0, -500.0, 160.0, 160.0), (-12060.0, -180.0, 80.0, 70.0), (-12450.0, -11350.0, 110.0, 90.0),
              (-12250.0, -9500.0, 70.0, 60.0), (2000.0, 10950.0, 170.0, 150.0),
              (6900.0, 8500.0, 110.0, 95.0), (10150.0, -900.0, 120.0, 70.0),
              (-3900.0, -18000.0, 150.0, 130.0), (7300.0, -11500.0, 130.0, 110.0), (6500.0, 2600.0, 170.0, 160.0), (-4200.0, 8100.0, 140.0, 120.0),
              (-12200.0, 5900.0, 160.0, 150.0), (-17600.0, -6300.0, 140.0, 130.0), (-15700.0, 1800.0, 120.0, 90.0)]
# gli edifici delle basi: (nome, parte, tipo, x, z, rotta, raggio). Li legge `dati/modi/midway.json`; qui si controlla che
# poggino tutti in piano e lontani dalla riva
EDIFICI = {
    "base_nord": [("hangar_nord_1", "hangar_caccia", -9950, -10950, 180, 40), ("hangar_nord_2", "hangar_caccia", -9830, -10950, 180, 40),
                  ("hangar_nord_grande", "hangar_bombardieri", -9680, -10965, 180, 55), ("torre_nord", "torre_controllo", -9550, -10885, 0, 25),
                  ("fila_nord_1", "caccia_parcheggiati", -10000, -10870, 0, 45), ("fila_nord_2", "caccia_parcheggiati", -9880, -10870, 0, 45),
                  ("fila_nord_3", "bimotore_parcheggiato", -9760, -10872, 0, 30), ("fila_nord_4", "aerei_parcheggiati", -9645, -10870, 0, 45),
                  ("comando_nord", "posto_comando", -9750, -10640, 180, 35), ("baracca_nord_1", "baracca_grande", -9560, -10650, 90, 35),
                  ("baracca_nord_2", "baracca_grande", -9560, -10590, 90, 35), ("baracca_nord_3", "baracca_grande", -9640, -10590, 90, 35),
                  ("magazzini_nord", "magazzini", -9900, -10590, 90, 45), ("serbatoi_nord", "serbatoi_carburante", -10720, -10560, 0, 45),
                  ("deposito_nord", "deposito_carburante", -10590, -10540, 90, 40), ("munizioni_nord", "deposito_munizioni", -10950, -10640, 0, 35),
                  ("radio_nord", "stazione_radio", -10800, -11060, 0, 35), ("centrale_nord", "centrale_elettrica", -10880, -10890, 60, 35)],
    "base_est": [("comando_est", "posto_comando", 1400, -11500, 270, 35), ("serbatoi_est", "serbatoi_carburante", 1570, -11520, 0, 45),
                 ("baracca_est", "baracca_grande", 1480, -11615, 0, 35)],
}
CANNONI = [("nord_flak_nord", "flak_76", -10100, -11360), ("nord_flak_est", "flak_76", -9200, -10750), ("nord_flak_ovest", "flak_76", -11000, -10750),
           ("nord_flak_sud", "flak_76", -10050, -10120), ("nord_mg_torre", "mitragliere_25", -9450, -10830), ("nord_mg_ovest", "mitragliere_25", -10760, -10750),
           ("nord_mg_sud", "mitragliere_25", -9800, -10430), ("nord_mg_pista", "mitragliere_25", -10400, -11220)]
CRATERE_VULCANO, CRATERE_CONO = (-15000.0, -2000.0), (11800.0, -2600.0)


class Contorno(Alta):
    ID, NOME = "midway_isole", "Isole attorno a Midway (inventate)"
    LAT, LON = 28.2075, -177.35                  # lo stesso zero di Midway
    N, PASSO, LIVELLI = 1024, 40.0, 7
    X0, Z0 = -20480.0, -24576.0
    QUOTA_MAX = 1000.0
    SEME = 6472
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 284.0                          # le 17:05 del 4 giugno: il sole è a ovest
    FONDALE_N, NORMALI_N, MASCHERA_N = 1024, 1536, 1024
    RIPIDO = 2.4                                 # faraglioni e fianchi cadono in mare
    SPIAGGIA = 30.0
    MONTE = 0.92
    TONO_FORESTA = (1.4, 1.65, 1.0)
    ALBERI_ALMENO = 2600.0                       # isole che si guardano tutte da fuori
    COSTA_LISCIA = 1.6                           # la riva si leviga un po' di più: niente scalini di dieci metri
    AREE = {                                     # colori e piante fitti; devono stare sui multipli di LATO / 64 (640 m)
        "nord": (-12800.0, -13056.0, 640, 8.0),
        "ovest": (-10240.0, -4736.0, 400, 8.0),
        "est": (640.0, -12416.0, 320, 8.0),
        "vulcano": (-17920.0, -4736.0, 360, 16.0),
    }
    QUOTE_FINI = ("nord", "ovest", "est")        # dove anche le quote sono a 8 m: la linea dell'acqua non fa spigoli
    MARE_VICINO = ("nord", "ovest", "est", "vulcano")   # il fondale fitto del mare: quattro riquadri in un'immagine sola
    MARE_LATO = 384                              # punti per lato di ogni riquadro
    PISTE = [pista("ovest", "corallo", (-8200.0, -3500.0), 90.0, 1200.0, 60.0, 3.0),
             pista("nord", "corallo", (-10100.0, -10750.0), 90.0, 1200.0, 60.0, 4.0),
             pista("nord_traversa", "corallo", (-10250.0, -10800.0), 150.0, 1000.0, 50.0, 4.0)]
    SPIANATE = [((-8200.0, -3500.0), 90.0, 660.0, 60.0, 3.0, 110.0), ((-8200.0, -3730.0), 90.0, 170.0, 120.0, 3.0, 80.0),
                ((-10150.0, -10760.0), 90.0, 850.0, 530.0, 4.0, 220.0), ((1500.0, -11520.0), 90.0, 140.0, 130.0, 4.0, 90.0)]
    STRADE = {                                   # nome: (mezza larghezza, punti): raccordi e piazzali del campo nemico
        "raccordo_nord": (8.0, [(-10650.0, -10815.0), (-9540.0, -10815.0)]),
        "raccordo_nord_ovest": (8.0, [(-10600.0, -10815.0), (-10600.0, -10750.0)]),
        "raccordo_nord_est": (8.0, [(-9540.0, -10815.0), (-9540.0, -10750.0)]),
        "piazzale_nord": (32.0, [(-10010.0, -10895.0), (-9660.0, -10895.0)]),
        "via_baracche": (6.0, [(-9540.0, -10750.0), (-9540.0, -10620.0), (-9900.0, -10620.0), (-10000.0, -10760.0)]),
        "via_depositi": (6.0, [(-10600.0, -10750.0), (-10650.0, -10590.0), (-10940.0, -10640.0)]),
        "via_radio": (5.0, [(-10600.0, -10815.0), (-10860.0, -10890.0), (-10800.0, -11040.0)]),
    }
    PUNTI = {
        "vulcano": CRATERE_VULCANO, "cono": CRATERE_CONO, "monti": MONTI[0], "faraglioni": (7600.0, -1400.0),
        "base_nord": (-10100.0, -10750.0), "base_ovest": (-8200.0, -3500.0), "base_est": (1500.0, -11500.0),
    }
    # le spiagge degli sbarchi: (isola, verso dove), la riva si trova camminando dal centro; il largo sta a 650 m
    SPIAGGE = {"base_nord": ((-10100.0, -10800.0), (0.75, 0.66)), "base_ovest": ((-8600.0, -3480.0), (0.92, -0.39)),
               "base_est": ((1500.0, -11500.0), (-0.71, 0.71))}
    ZONE = {
        "radura": [ovale(-8200, -3500, 700, 130), ovale(-8200, -3730, 230, 170), ovale(-10150, -10760, 820, 500), ovale(1500, -11520, 190, 180)],
        "palmeto": [ovale(-8900, -3380, 200, 260), ovale(-7560, -3330, 170, 250), ovale(-9100, -10150, 220, 180), ovale(-11250, -10950, 200, 320),
                    ovale(-10350, -10050, 300, 160), ovale(1760, -11350, 160, 140),
                    # palme dietro la spiaggia dei lati da cui si arriva: senza, da vicino era una distesa di sabbia
                    ovale(-9150, -9950, 260, 210), ovale(-10050, -9480, 420, 170), ovale(-8920, -10750, 190, 400),
                    ovale(-10900, -9650, 260, 190)],
        # il cono di cenere del vulcano e due colate che scendono al mare
        "nuda": [ovale(-15000, -2000, 1080, 990), [(-14300, -1900), (-13600, -1500), (-12900, -1250), (-12750, -1000), (-13700, -1150), (-14400, -1600)], [(-14800, -2250), (-14200, -2500), (-13500, -3000), (-12800, -3150), (-12600, -2900), (-13400, -2650), (-14200, -2150), (-14800, -1850)],
                 [(-15200, -1700), (-15500, -900), (-15350, -100), (-15700, 300), (-15950, 200), (-15750, -500), (-15800, -1200), (-15350, -1950)]],
        "kunai": [ovale(4200, 10200, 900, 500), ovale(12400, -1900, 700, 500)],
    }
    PAESI = []
    TINTE = {"nuda": (128, 102, 82), "nuda2": (78, 62, 54), "roccia": (112, 100, 86), "roccia2": (66, 59, 52),
             "sabbia": (196, 182, 142), "sabbia2": (170, 154, 116)}
    FONTI = "Isole inventate per la Battaglia aperta: forme generate da isole/cuoci/cuoci_midway_isole.py"
    DA_VERIFICARE = []

    # ---------------------------------------------------------------- la riva fine
    def cuoci(self):
        super().cuoci()
        info = json.loads((self.dati / "isole.json").read_text())
        for nome in self.QUOTE_FINI:
            x0, z0, n, passo = self.AREE[nome]
            x, z = self.centri(x0, z0, passo, n)
            # le stesse quote che si urtano (bilineari a 40 m), tranne presso la riva: lì la quota segue la distanza dalla
            # costa punto per punto, così la linea dell'acqua è una curva e non una spezzata
            h = self.q(x, z)
            d = self.costa(x, z)
            w = liscio(90.0, 40.0, np.abs(d))
            h = h * (1.0 - w) + d * 0.07 * w
            g = 0.05
            interi = np.round((np.clip(np.round(h / g) * g, self.QUOTA_MIN, self.QUOTA_MAX) - self.QUOTA_MIN)
                              / (self.QUOTA_MAX - self.QUOTA_MIN) * 65535.0).astype("<u2")
            scrivi(self.dati / ("quote_" + nome + ".bin"), interi)
            info["aree"][nome]["quote"] = True
        # il fondale fitto per il mare (colore del bassofondo, risacca e onde seguono la riva vera)
        m = self.MARE_LATO
        tela = np.zeros((m * 2, m * 2, 4), np.uint8)
        rettangoli = []
        for k, nome in enumerate(self.MARE_VICINO):
            x0, z0, n, passo = self.AREE[nome]
            lato = n * passo
            x, z = self.centri(x0, z0, lato / m, m)
            d = self.costa(x, z)
            h = self.q(x, z)
            w = liscio(90.0, 40.0, np.abs(d))
            h = h * (1.0 - w) + d * 0.07 * w
            corallo = np.clip(self.corallo(x, z, np.maximum(-d, 0.0)), 0, 1)
            i, j = k % 2, k // 2
            riquadro = fondale_byte(h, -d, corallo, lato / m)
            # al largo bastano gradini larghi (pesano la metà): la quota resta fine solo dove l'acqua è bassa
            riquadro[..., 0] = np.where(h < -4.0, riquadro[..., 0] & 0xFC, riquadro[..., 0])
            riquadro[..., 2:] &= 0xF8
            tela[j * m:(j + 1) * m, i * m:(i + 1) * m] = riquadro
            rettangoli.append([x0, z0, lato, lato])
        # un WebP senza perdita, col nome .bin perché il motore non lo importi come immagine (come le quote strette)
        with io.BytesIO() as b:
            Image.fromarray(tela, "RGBA").save(b, "WEBP", lossless=True, quality=100, method=6, exact=True)
            (self.dati / "fondale_vicino.bin").write_bytes(b.getvalue())
        info["fondale_vicino"] = {"lati": [m * 2, m * 2], "rettangoli": rettangoli}
        (self.dati / "isole.json").write_text(json.dumps(info, indent=1) + "\n")
        self._controlla_basi()

    def _controlla_basi(self):
        """Ogni edificio e cannone in piano e lontano dalla riva."""
        voci = [(v[0], v[2], v[3]) for base in EDIFICI.values() for v in base] + [(c[0], c[2], c[3]) for c in CANNONI]
        for nome, x, z in voci:
            xa, za = np.array([x], float), np.array([z], float)
            q, d = float(self.q(xa, za)[0]), float(self.costa(xa, za)[0])
            if d < 40.0 or (nome in {v[0] for base in EDIFICI.values() for v in base} and not 3.0 <= q <= 5.0):
                raise SystemExit(f"{nome}: quota {q:.1f}, dalla costa {d:.0f} m")
        # la flotta giapponese passa davanti: la terra non deve avanzare verso sud-est ed est
        a = np.radians(np.arange(0.0, 91.0, 2.0))                  # 0 = est, 90 = sud
        t = np.arange(500.0, 4000.0, 10.0)
        px = -9800.0 + np.outer(np.cos(a), t)
        pz = -10500.0 + np.outer(np.sin(a), t)
        terra = self.costa(px, pz) > 0.0
        for k, angolo in enumerate(np.degrees(a)):
            oltre = t[terra[k] & (t < 2600.0)]
            massimo = float(oltre.max()) if oltre.size else 0.0
            if massimo > (1500.0 if 30.0 <= angolo <= 60.0 else 2000.0):
                raise SystemExit(f"la riva verso {angolo:.0f} gradi arriva a {massimo:.0f} m")

    def _json(self):
        super()._json()
        # la bocca del vulcano, da cui sale il fumo (isole/fumo_vulcano.gd)
        via = MAPPE / (self.ID + ".json")
        mappa = json.loads(via.read_text())
        x, z = CRATERE_VULCANO
        mappa["fumi"] = [[x, round(float(self.q(np.array([x]), np.array([z]))[0]), 1), z]]
        via.write_text(json.dumps(mappa, indent=1, ensure_ascii=False) + "\n")

    # ---------------------------------------------------------------- le forme
    def _raggio(self, x, z, isola, caso):
        """Distanza dal centro in raggi (1 = costa), con la costa mossa a baie e promontori."""
        (cx, cz), rx, rz, mossa = isola
        r = np.hypot((x - cx) / rx, (z - cz) / rz)
        return r + mossa * np.clip(caso["baie"](x + cx, z - cz), -1.6, 1.6) + 0.35 * mossa * caso["denti"](x, z)

    def prepara(self):
        """Come alta.prepara, ma la terra e le quote non vengono dalle tessere: le disegniamo qui."""
        self.nr = {k: Campo(self.SEME + s, m * v, n=2048, minimo=2.0 * v, massimo=min(m / 10.0 * v, 900.0)) for k, s, m, v in
                   (("largo", 1, 4300, 6), ("riva", 2, 420, 16), ("sasso", 3, 160, 24))}
        self.zone = {k: [Zona(p) for p in v] for k, v in self.ZONE.items()}
        self.lagune = []
        caso = {"baie": Campo(self.SEME + 41, 9000.0, n=1024, beta=1.6, minimo=260.0, massimo=1500.0),
                "denti": Campo(self.SEME + 42, 3000.0, n=1024, beta=1.2, minimo=40.0, massimo=240.0),
                "creste": Campo(self.SEME + 43, 6000.0, n=1024, beta=1.5, minimo=150.0, massimo=900.0),
                "sassi": Campo(self.SEME + 44, 2000.0, n=1024, beta=1.1, minimo=60.0, massimo=250.0)}
        n16, p16 = 4096, self.LATO / 4096
        x, z = self.centri(self.X0, self.Z0, p16, n16)
        terra = np.zeros(x.shape, bool)
        for isola in ISOLE + [((x_, z_), a_, b_, 0.2) for x_, z_, a_, b_, _ in ISOLETTE]:
            (cx, cz), rx, rz, _ = isola
            vicino = (np.abs(x - cx) < 1.7 * rx) & (np.abs(z - cz) < 1.7 * rz)
            terra[vicino] |= self._raggio(x[vicino], z[vicino], isola, caso) < 1.0
        for fx, fz, fr, _ in FARAGLIONI:
            vicino = (np.abs(x - fx) < 2.0 * fr) & (np.abs(z - fz) < 2.0 * fr)
            terra[vicino] |= np.hypot(x[vicino] - fx, z[vicino] - fz) < fr * (1.0 + 0.22 * np.clip(caso["denti"](x[vicino] * 3.0, z[vicino] * 3.0), -1.5, 1.5))
        pezzi, _ = ndimage.label(terra)
        terra &= (np.bincount(pezzi.ravel()) >= 12)[pezzi]
        d = (ndimage.distance_transform_edt(terra) - ndimage.distance_transform_edt(~terra)).astype(np.float32) * p16
        d -= np.sign(d) * p16 / 2
        self.costa = Griglia(ndimage.gaussian_filter(d, self.COSTA_LISCIA), self.X0, self.Z0, p16)
        del x, z, d, terra, pezzi
        x, z = self.centri(self.X0, self.Z0, self.PASSO, self.N)
        self.h = self._quote(x, z, self._rilievo(x, z, caso))
        self._legge_quote()
        self.PUNTI = dict(self.PUNTI)
        for nome, ((cx, cz), (vx, vz)) in self.SPIAGGE.items():
            t = np.arange(0.0, 3000.0, 2.0)
            fuori = float(t[np.argmax(self.costa(cx + vx * t, cz + vz * t) <= 0.0)])
            for coda, r in (("_spiaggia", fuori - 30.0), ("_largo", fuori + 650.0)):
                self.PUNTI[nome + coda] = (round(cx + vx * r), round(cz + vz * r))
        self.PUNTI["base_ovest_largo"] = (-7100, -4600)         # da qui partono i mezzi da sbarco: mare libero fino a riva

    def _rilievo(self, x, z, caso):
        h = 2.0 + 1.6 * caso["sassi"](x, z)
        h = np.maximum(h, self._vulcano(x, z, caso, VULCANO, 920.0, 300.0, 200.0, 13))
        h = np.maximum(h, self._vulcano(x, z, caso, CONO, 540.0, 240.0, 110.0, 9))
        # l'isola dei monti: tre cime unite da una cresta, con valli
        r = self._raggio(x, z, MONTI, caso)
        dentro = np.clip(1.0 - r, 0.0, 1.0)
        m = np.zeros(x.shape, np.float32)
        for cx, cz, larga, alta in ((3900.0, 9700.0, 900.0, 610.0), (5200.0, 10100.0, 750.0, 450.0), (5900.0, 9300.0, 520.0, 300.0)):
            m = np.maximum(m, alta * np.exp(-(np.hypot(x - cx, z - cz) / larga) ** 1.6))
        gole = np.abs(caso["creste"](x, z))
        m = m * (1.0 - 0.24 * liscio(0.9, 0.0, gole)) * liscio(0.0, 0.45, dentro) + 26.0 * liscio(0.0, 0.2, dentro)
        h = np.maximum(h, m * (r < 1.25))
        # le isolette dello sfondo: una schiena sola, con le sue gole
        for cx, cz, rx, rz, alta in ISOLETTE:
            vicino = (np.abs(x - cx) < 1.7 * rx) & (np.abs(z - cz) < 1.7 * rz)
            r = self._raggio(x[vicino], z[vicino], ((cx, cz), rx, rz, 0.2), caso)
            gole = np.abs(caso["creste"](x[vicino] * 2.0, z[vicino] * 2.0))
            m = alta * np.clip(1.0 - r, 0.0, 1.0) ** 0.8 * (1.0 - 0.28 * liscio(0.9, 0.0, gole)) + 9.0 * liscio(1.0, 0.75, r)
            h[vicino] = np.maximum(h[vicino], m)
        # le colline delle tre isolette delle basi: il resto resta basso, per piste, edifici e sbarchi
        for cx, cz, rx, rz, alta in ((-8350.0, -3150.0, 260.0, 120.0, 62.0), (-9150.0, -3980.0, 330.0, 170.0, 105.0), (-7950.0, -3120.0, 170.0, 110.0, 44.0),
                                     (-11350.0, -11350.0, 330.0, 330.0, 170.0), (-10100.0, -12050.0, 320.0, 220.0, 90.0), (-11200.0, -10150.0, 260.0, 300.0, 95.0),
                                     (1650.0, 7020.0, 230.0, 300.0, 112.0), (2130.0, 6880.0, 150.0, 190.0, 74.0), (9130.0, 380.0, 150.0, 200.0, 68.0)):
            u = np.hypot((x - cx) / rx, (z - cz) / rz)
            h = np.maximum(h, alta * np.exp(-u ** 2.2) * (1.0 + 0.14 * np.clip(caso["sassi"](x, z), -1.5, 1.5)))
        # faraglioni: torri con la cima rotta
        for fx, fz, fr, fa in FARAGLIONI:
            u = np.hypot(x - fx, z - fz) / fr
            h = np.maximum(h, fa * liscio(1.25, 0.25, u) * (1.0 + 0.2 * np.clip(caso["sassi"](x * 2.0, z * 2.0), -1.5, 1.5)))
        return h.astype(np.float32)

    def _vulcano(self, x, z, caso, isola, cima, bocca, fonda, costole):
        """Un cono con il cratere aperto, costole e canaloni che scendono a raggiera."""
        (cx, cz), rx, rz, _ = isola
        r = self._raggio(x, z, isola, caso)
        d = np.hypot(x - cx, z - cz)
        lato = 0.5 * (rx + rz)
        sale = np.clip(1.0 - (d - bocca) / (lato - bocca), 0.0, 1.0)
        h = 14.0 + cima * (0.16 * sale + 0.84 * sale ** 2.1)
        angolo = np.arctan2(z - cz, x - cx) + 0.35 * caso["creste"](x, z) * liscio(bocca, lato, d)
        canali = np.abs(np.sin(angolo * costole * 0.5))
        h = h * (1.0 - 0.17 * liscio(0.55, 0.0, canali) * liscio(0.04, 0.35, sale) * liscio(1.0, 0.75, sale))
        h += 11.0 * np.clip(caso["sassi"](x, z), -1.6, 1.6) * liscio(0.05, 0.4, sale)
        # il cratere, con l'orlo sbrecciato verso il mare a sud-est
        orlo = cima * (1.0 - 0.14 * np.clip(np.cos(np.arctan2(z - cz, x - cx) - 0.75), 0.0, 1.0) ** 6)
        dentro = orlo - fonda * np.clip(1.0 - (d / bocca) ** 2, 0.0, 1.0)
        h = np.where(d < bocca, dentro, np.minimum(h, orlo + 6.0))
        return (h * liscio(1.06, 0.88, r)).astype(np.float32)

    def dal_bordo(self, x, z):
        return np.full(x.shape, 1.0e5, np.float32)          # nessuna isola tocca il bordo

    def piattaforma(self, x, z):
        """Attorno alle basi un bassofondo largo e chiaro, come negli atolli; i vulcani cadono nel blu."""
        largo = 90.0 + 0.0 * x
        for (cx, cz), rx, _, _ in (BASE_OVEST, BASE_NORD, AVAMPOSTO_EST):
            largo = largo + 170.0 * liscio(rx + 900.0, rx + 100.0, np.hypot(x - cx, z - cz))
        return np.maximum(largo * (1.0 + 0.30 * self.nr["largo"](x, z)), 45.0)


if __name__ == "__main__":
    Contorno().cuoci()
