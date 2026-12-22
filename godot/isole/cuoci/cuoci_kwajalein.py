"""Cuoce l'angolo sud-est dell'atollo di Kwajalein com'era il 4 dicembre 1943: l'isola a mezzaluna coperta di palme, la pista per
bombardieri finita a metà, i due moli sulla laguna, la barriera con Ebeye a nord e Enubuj a ovest. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_kwajalein.py   e poi   isole/cuoci/paesi.py kwajalein
Le isole di oggi sono più grandi (riporti del dopoguerra), quindi qui le quote pubbliche danno solo il posto: ogni riva è disegnata a
mano sulle misure della storia ufficiale dell'esercito americano (Crowl e Love, «Seizure of the Gilberts and Marshalls», cap. 13-16).
Zero = centro della pista di oggi, 8,7201 N 167,7317 E, che stava anche in mezzo all'isola di allora."""
import numpy as np

from alta import KUNAI, NIENTE, Alta, colore, ovale, pista, rettangolo, sopra, spezzata, verso
from cuoci_tarawa import riva_viva
from rumore import Campo, liscio

ROTTA = 73.0                                     # quella vera della pista di oggi, costruita sopra la giapponese
LUNGA, PRONTA = 1524.0, 850.0                    # 5.000 piedi in progetto; il corallo steso il 4 dicembre
LARGA, CORSIA = 84.0, 122.0                      # il corallo e la striscia disboscata (400 piedi)
AVANTI, FIANCO = verso(ROTTA), verso(ROTTA + 90.0)


def lungo(u, v=0.0):
    """Un punto a `u` metri dal centro lungo la pista (positivo verso est) e `v` di lato (positivo verso l'oceano)."""
    return tuple(round(float(q), 1) for q in AVANTI * u + FIANCO * v)


# due miglia e mezzo lungo la mezzaluna, 800 iarde di larghezza fino alla curva, poi si stringe a meno di 300
RIVA = [(-1620, 60), (-1625, -140), (-1570, -320), (-1400, -425), (-1180, -430), (-900, -375), (-600, -335), (-300, -340), (0, -385), (220, -480), (400, -640), (530, -850), (620, -1080), (665, -1310),
        (668, -1560), (645, -1800), (640, -2000), (675, -2130), (750, -2175), (830, -2110), (890, -1950), (940, -1700), (985, -1450), (1030, -1200), (1085, -950), (1105, -700), (1060, -450), (930, -200),
        (740, 0), (520, 170), (260, 290), (-50, 360), (-400, 400), (-800, 420), (-1150, 415), (-1400, 360), (-1550, 230)]


def fuso(asse, larga, punta=0.55):
    """Un'isoletta lunga e stretta attorno a una spezzata, più sottile alle due punte."""
    p = np.asarray(asse, float)
    via = np.gradient(p, axis=0)
    n = np.stack([-via[:, 1], via[:, 0]], 1) / np.hypot(*via.T)[:, None]
    m = np.interp(np.linspace(0, 1, len(p)), [0, 0.2, 0.8, 1], [punta, 1, 1, punta])[:, None] * larga / 2
    return riva_viva([tuple(q) for q in np.concatenate([p + n * m, (p - n * m)[::-1]])], storta=7.0)


EBEYE = fuso([(300, -7790), (400, -7400), (520, -6950), (640, -6450), (745, -5990)], 215)
ENUBUJ = fuso([(-5690, -3540), (-5380, -3330), (-5030, -3060), (-4720, -2810)], 250)
CARLOS = fuso([(-13300, -9600), (-12850, -9050), (-12250, -8700), (-11600, -8420)], 270)
ALTRE = [fuso([(225, -8520), (165, -8900), (110, -9450)], 150), fuso([(150, -10050), (240, -10450), (335, -10900)], 200),
         fuso([(420, -11300), (450, -11600), (485, -12000)], 200), fuso([(650, -12700), (800, -13050), (1000, -13450)], 220),
         riva_viva(ovale(735, -4650, 150, 125, 20), storta=5.0)]                     # Buster, l'isolotto fra Ebeye e Kwajalein
# il molo lungo (Nob Pier): 460 metri di argine di corallo verso ovest e, in fondo, la testa larga girata come una mazza da hockey
MOLO = [(700, -1312), (232, -1392)]
TESTA = [(250, -1400), (150, -1490)]
# i due pontili di legno a nord della pista (Center Pier), uniti a metà: una grande H
PONTILI = [[(-38, -360), (-52, -485)], [(22, -375), (8, -498)], [(-46, -432), (14, -440)]]
MOLO_EBEYE = [[(452, -7120), (330, -7090)], [(338, -7125), (322, -7060)]]


def argine(a, b, larga):
    a, b = np.array(a, float), np.array(b, float)
    n = np.array([a[1] - b[1], b[0] - a[0]]) / np.hypot(*(b - a)) * larga / 2
    return [tuple(q) for q in (a + n, b + n, b - n, a - n)]


ARGINI = [(MOLO, 17.0), (TESTA, 46.0)] + [(p, 13.0) for p in PONTILI + MOLO_EBEYE]


def dentro_terra(punti, quanto):
    """La riva spostata verso l'interno: la strada che gira attorno all'isola a un centinaio di iarde dal mare."""
    p = np.asarray(riva_viva(punti, 2, 0.0))[::4]
    via = np.roll(p, -1, axis=0) - np.roll(p, 1, axis=0)
    q = p + np.stack([-via[:, 1], via[:, 0]], 1) / np.hypot(*via.T)[:, None] * quanto
    return [tuple(round(float(v), 1) for v in r) for r in [*q, q[0]]]


class Kwajalein(Alta):
    ID, NOME = "kwajalein", "Kwajalein, 4 dicembre 1943"
    LAT, LON = 8.7201, 167.7317
    PASSO = 10.0
    X0, Z0 = -14080.0, -14080.0
    QUOTA_MAX = 40.0
    ZOOM = 14
    SOGLIA = 900.0                               # dalle quote di oggi non si prende nessuna riva
    SEME = 4443
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 110.0
    FONDALE_N = 1536
    AREE = {"isola": (-2560.0, -2560.0, 1536, 2.5), "ebeye": (-1280.0, -8960.0, 640, 6.0), "enubuj": (-6400.0, -3840.0, 320, 8.0)}      # multipli di 1.280 m
    PISTE = [pista("bombardieri", "corallo", lungo((PRONTA - LUNGA) / 2), ROTTA, PRONTA, LARGA, 3.0)]
    SPIANATE = [((0.0, 0.0), ROTTA, LUNGA / 2, CORSIA / 2, 3.0, 60.0)]
    PUNTI = {
        "pista_ovest": lungo(-LUNGA / 2), "pista_pronta": lungo(PRONTA - LUNGA / 2), "pista_est": lungo(LUNGA / 2),
        "molo": tuple(float(v) for v in TESTA[1]), "molo_base": tuple(float(v) for v in MOLO[0]), "pontili": (-16.0, -436.0),
        "comando": (820.0, -900.0), "palme_ovest": (-1300.0, 0.0), "ebeye": (520.0, -6950.0), "enubuj": (-5200.0, -3190.0),
        "laguna": (-1800.0, -3200.0), "oceano": (900.0, 2200.0),
    }
    TERRE = [riva_viva(RIVA, storta=9.0), EBEYE, ENUBUJ, CARLOS, *ALTRE] + [argine(*p, larga) for p, larga in ARGINI]
    LAGO = [(-1560, -200), (-900, -250), (-200, -220), (330, -420), (700, -900), (800, -1500), (740, -2100), (745, -3400), (735, -4650), (745, -6000), (400, -7400), (290, -7900), (110, -9500), (240, -10500),
            (450, -11700), (820, -13000), (1100, -14600), (-14600, -14600), (-14600, -10500), (-12800, -9000), (-11500, -8300), (-9000, -6100), (-5700, -3500), (-4700, -2750), (-3100, -1450), (-2100, -450)]
    LAGUNE = [(LAGO, 34.0)]
    BARRIERE = [(165.0, [(-14600, -10600), (-13000, -9200), (-11600, -8400), (-9000, -6150), (-5690, -3540), (-4720, -2790), (-3150, -1500), (-2150, -480), (-1560, 60)], []),
                (175.0, [(800, -1950), (775, -3000), (780, -3800), (760, -4650), (790, -5400), (760, -6000), (430, -7400), (310, -7900), (180, -8700), (130, -9500), (220, -10200), (400, -11100), (520, -12000), (820, -13000),
                         (1130, -14600)], [])]
    STRADE = {"giro": (2.8, dentro_terra(RIVA, 92.0)), "wilma": (3.0, [(-880, -280), (-850, 0), (-860, 325)]), "carl": (3.0, [(560, -640), (720, -470), (900, -300)]),
              "nora": (2.6, [(650, -870), (840, -850), (1000, -840)]), "nathan": (2.6, [(690, -1312), (820, -1300), (935, -1270)]),
              "campo": (3.0, [lungo(-700, -61), lungo(-690, -150), lungo(-640, -165), lungo(420, -165), lungo(480, -61)]),
              "ebeye": (2.6, [(330, -7680), (420, -7330), (535, -6930), (640, -6500), (735, -6060)]), "enubuj": (2.4, [(-5600, -3470), (-5210, -3190), (-4800, -2870)])}
    ALBERI_ALMENO = 4200.0                       # la missione le gira attorno a 1,2-1,8 km: la riva opposta non deve restare nuda
    MONTE = 0.0
    SPIAGGIA = 17.0
    BORDO, BORDO_SFUMA = -4000.0, 400.0
    TINTE = {"terra": (152, 126, 90), "terra2": (110, 88, 62), "sabbia": (226, 216, 190), "sabbia2": (196, 182, 150), "erba": (112, 122, 64), "erba2": (142, 140, 86),
             "palmeto": (30, 46, 19), "palmeto2": (49, 66, 29), "corallo": (232, 225, 205), "cemento": (170, 166, 154), "tetto": (150, 142, 126), "tetto2": (104, 96, 82)}
    TERRA_STRADE = (0.470, 0.410, 0.300)
    TONO_FORESTA = (1.25, 1.55, 1.0)
    PALME_IN_RIVA = -0.6
    FONTI = "Rive disegnate a mano sulla storia ufficiale dell'esercito americano; posto delle isole dal mosaico Terrain Tiles (SRTM dell'USGS, pubblico dominio)"
    DA_VERIFICARE = ["rive del 1943 di tutte le isole, disegnate a mano sulle misure delle fonti", "asse e centro della pista (qui quelli di oggi) e da quale capo era finita", "striscia di servizio a nord della pista",
                     "scogliera, passaggi e fondali della laguna disegnati a mano", "posto dei pontili, strade ed edifici", "base idrovolanti di Ebeye", "isolotti minori a nord di Ebeye"]
    STRATI = ("bosco", "palme", "strade", "paesi", "cantiere", "rive")

    # ---- acqua ----
    def in_laguna(self, x, z):
        return liscio(-60.0, 60.0, self.lagune[0][0](x, z))

    def piattaforma(self, x, z):
        """Verso l'oceano il ripiano è largo 90-120 metri, dalla parte della laguna quattro o cinque volte tanto."""
        return super().piattaforma(x, z) * (1.0 + 3.0 * self.in_laguna(x, z))

    def barriera(self, x, z):
        """Come in alta.py ma quasi senza scarto: qui la scogliera passa per isolette strette e deve prenderle."""
        p = np.full(x.shape, 9.0, np.float32)
        for mezza, punti, _ in self.BARRIERE:
            d = spezzata(x + 45.0 * self.nr["largo"](x, z), z + 45.0 * self.nr["largo"](z, x), punti, 5.0 * mezza)
            p = np.minimum(p, d / (mezza * np.maximum(1.0 + 0.28 * self.nr["largo"](x * 0.7, z * 0.7) + 0.16 * self.nr["riva"](x, z), 0.4)))
        return p

    def ritocca_quote(self, x, z, h):
        """Un atollo sta a due o tre metri, con un orlo appena più alto dietro la spiaggia dell'oceano."""
        d = self.costa(x, z)
        return 2.7 + 0.7 * np.exp(-((d - 55.0) / 35.0) ** 2) + 0.25 * self.nr["riva"](x, z)

    def _quote(self, x, z, h):
        h = super()._quote(x, z, h)
        for (a, b), larga in ARGINI:                 # gli argini sono stretti quanto due punti della mappa: si alzano a mano
            d = spezzata(x, z, [a, b], 60.0)
            h = np.where((d < larga / 2 + 4.0) & (h < 1.9), 1.9, h)
        orlo = np.minimum(np.minimum(x - self.X0, z - self.Z0), np.minimum(-self.X0 - 7680.0 - x, -self.Z0 - 7680.0 - z))
        h = np.where(orlo < 400.0, np.minimum(h, -1.0), h)      # la scogliera non arriva mai fuori dall'acqua sul bordo della mappa
        return h.astype(np.float32)

    # ---- terra ----
    def prepara_suolo(self):
        super().prepara_suolo()
        self.chiome = Campo(self.SEME + 40, 1310.0, n=1024, beta=0.5, minimo=30.0, massimo=170.0)
        self.radure = Campo(self.SEME + 41, 4100.0, n=1024, beta=1.2, minimo=14.0, massimo=90.0)      # forme fra 45 e 290 metri

    def strato_palme(self, s):
        """Palme e macchia dappertutto, fitte, con radure d'erba di qualche decina di metri. A ovest della pista la conca quasi spoglia
        che gli americani chiamavano Wart Area: sterpi, e una frangia di palme verso l'oceano. Il campo lo spoglia il cantiere."""
        r = self.radure(s.x, s.z)
        conca = liscio(35.0, -30.0, np.hypot((s.x + 1120.0) / 0.62, s.z + 15.0) - 205.0 + 34.0 * r)
        folto = liscio(-1.55, -1.15, r) * liscio(9.0, 24.0, s.d) * (1.0 - conca * liscio(-0.2, -0.6, self.radure(s.x + 900.0, s.z) - 1.1))
        s.c = sopra(s.c, self.tinta(s, "erba", "erba2", liscio(-1.0, 1.2, r)), np.ones(s.x.shape))
        c = self.tinta(s, "palmeto", "palmeto2", liscio(-0.7, 1.2, 0.8 * s.minuto + 0.5 * s.fine))
        # le chiome viste da lontano: gobbe di luce e buchi d'ombra larghi una decina di metri
        c = c * (1.0 + 0.20 * np.clip(self.chiome(s.x, s.z), -2.0, 2.2) * (s.x[0, 1] - s.x[0, 0] < 6.0))[..., None]
        s.c = sopra(s.c, c, folto)
        macchia = np.maximum(liscio(1.25, 1.55, r) * folto, conca * liscio(0.2, 0.6, self.radure(s.x, s.z + 700.0))) * liscio(30.0, 60.0, s.d)
        s.c = sopra(s.c, self.tinta(s, "foresta", "foresta2", liscio(-0.6, 0.9, s.minuto)), macchia * 0.7)
        s.boscaglia = macchia
        s.palmeto = folto * (1.0 - liscio(0.45, 0.6, macchia))
        s.chiome = np.maximum(0.66 * folto, 0.85 * macchia)
        s.bosco = s.bosco * 0.0
        s.mangrovia = s.bosco

    def nel_campo(self, x, z):
        """Lungo la pista e di lato, in metri: u da ovest a est, v positivo verso l'oceano."""
        return x * AVANTI[0] + z * AVANTI[1], x * FIANCO[0] + z * FIANCO[1]

    def spoglio(self, x, z, mosso=0.0):
        """Metri dentro il terreno disboscato (negativo fuori): la corsia della pista e, a nord, la striscia di servizio."""
        servizio = rettangolo(x, z, lungo(-110.0, -165.0), verso(ROTTA), 540.0, 19.0)
        corsia = rettangolo(x, z, (0.0, 0.0), verso(ROTTA), LUNGA / 2 + 25.0, CORSIA / 2)
        apron = np.maximum(rettangolo(x, z, (437.0, -7090.0), verso(164.0), 95.0, 48.0), rettangolo(x, z, (-5185.0, -3165.0), verso(126.0), 60.0, 30.0))
        return np.maximum(np.maximum(servizio, corsia), apron) + mosso

    def strato_cantiere(self, s):
        """La pista a metà: a ovest il corallo steso e rullato, poi il fronte dei lavori a denti, poi terra smossa con i solchi dei
        camion e i mucchi di corallo ancora da spianare. Dev'essere chiaro anche da due chilometri."""
        pulito = liscio(-6.0, 5.0, self.spoglio(s.x, s.z, 7.0 * s.minuto + 5.0 * s.fine))
        terra = self.tinta(s, "terra", "terra2", liscio(-0.9, 0.9, 0.7 * s.minuto + 0.5 * s.fine))
        terra = sopra(terra, colore(*self.t["erba2"]), liscio(0.7, 1.5, s.fine - 0.4 * s.minuto) * 0.4)
        u, v = self.nel_campo(s.x, s.z)
        # la striscia di servizio è appena cominciata: sterpi e terra a chiazze, se no da lontano pare una seconda pista
        sterpi = self.tinta(s, "erba", "erba2", liscio(-0.6, 0.9, s.minuto + 0.5 * s.fine))
        terra = sopra(terra, sterpi, liscio(-100.0, -112.0, v) * liscio(-0.5, 0.3, 0.8 * s.fine + 0.7 * s.minuto + 0.25) * 0.9)
        s.c = sopra(s.c, terra, pulito)
        corsia = liscio(4.0, -4.0, np.abs(v) - LARGA / 2 - 3.0 * s.minuto) * (np.abs(u) < LUNGA / 2 + 10.0)
        fronte = PRONTA - LUNGA / 2
        # i lavori: la corsia già livellata è più scura e a strisce, e si vede dove passano i camion
        solchi = np.maximum(np.exp(-((np.mod(v + 2.0 * s.minuto, 21.0) - 10.5) / 2.2) ** 2), 0.0)
        smossa = self.tinta(s, "terra2", "terra", liscio(-0.8, 1.0, s.minuto + 0.4 * np.sin(v / 5.5)))
        smossa = sopra(smossa, colore(*self.t["terra2"]) * 0.72, liscio(0.35, 1.2, s.fine + 0.7 * s.minuto) * 0.6)
        smossa = sopra(smossa, colore(*self.t["sabbia2"]), solchi * 0.35)
        s.c = sopra(s.c, smossa, corsia * (u > fronte - 30.0))
        corallo = piano_corallo(self, s, v)
        denti = fronte + 46.0 * np.sign(np.sin(v / 13.4 + 0.6)) + 70.0 * liscio(4.0, 14.0, v) * liscio(34.0, 26.0, v) + 5.0 * s.minuto
        s.c = sopra(s.c, corallo, corsia * liscio(2.0, -2.0, u - denti))
        # mucchi di corallo in due file ai lati di ciò che manca, con la loro ombra
        for fila, passo, sfasa in ((-LARGA / 2 + 9.0, 27.0, 0.0), (LARGA / 2 - 9.0, 31.0, 11.0), (2.0, 58.0, 23.0)):
            k = np.floor((u + sfasa) / passo)
            r = self.sorte[np.mod(k.astype(np.int64) * 7919 + int(abs(fila)) * 31, 4096)]
            cu, cv, raggio = (k + 0.5) * passo - sfasa + 7.0 * (r[..., 0] - 0.5), fila + 7.0 * (r[..., 1] - 0.5), 4.0 + 2.8 * r[..., 2]
            c_e = (u > fronte + 75.0) & (u < LUNGA / 2 - 25.0) & (r[..., 3] < 0.85)
            s.c = sopra(s.c, colore(*self.t["terra2"]) * 0.45, liscio(raggio * 1.1, raggio * 0.6, np.hypot(u - cu + 4.0, v - cv - 1.5)) * c_e * 0.8)
            s.c = sopra(s.c, colore(*self.t["corallo"]), liscio(raggio, raggio * 0.65, np.hypot(u - cu, v - cv)) * c_e)
        # cemento: lo scalo degli idrovolanti di Ebeye
        scalo = rettangolo(s.x, s.z, (425.0, -7093.0), verso(164.0), 80.0, 36.0)
        s.c = sopra(s.c, colore(*self.t["cemento"]) * (1.0 + 0.04 * s.minuto)[..., None], liscio(-1.5, 1.5, scalo))
        for nome in ("chiome", "palmeto", "boscaglia", "paese"):
            setattr(s, nome, getattr(s, nome) * (1.0 - pulito))
        s.strada = np.where((np.abs(v) < CORSIA / 2 - 4.0) & (np.abs(u) < LUNGA / 2), -50.0, s.strada).astype(np.float32)

    def strato_rive(self, s):
        super().strato_rive(s)
        for (a, b), larga in ARGINI:                 # sui moli corallo battuto, non sabbia né alberi
            w = liscio(larga / 2 + 1.5, larga / 2 - 1.5, spezzata(s.x, s.z, [a, b], 60.0)) * (s.d < 30.0)
            s.c = sopra(s.c, colore(*self.t["corallo"]) * (0.94 + 0.04 * s.minuto)[..., None], w)
            for nome in ("chiome", "palmeto", "boscaglia"):
                setattr(s, nome, getattr(s, nome) * (1.0 - w))

    def piante(self, x, z, *resto):
        q = super().piante(x, z, *resto)
        q[self.spoglio(x, z) > -5.0] = NIENTE
        for (a, b), larga in ARGINI:
            q[spezzata(x, z, [a, b], 60.0) < larga / 2 + 5.0] = NIENTE
        passo = float(x[0, 1] - x[0, 0])
        if passo < 4.0:                              # il gioco mette una palma ogni due punti: qui i punti sono più fitti, se ne tengono meno e a caso
            i, j = (np.floor((v - v0) / (2.0 * passo)).astype(np.int64) for v, v0 in ((x, self.X0), (z, self.Z0)))
            tiene = self.sorte[np.mod(i * 7919 + j * 104729 + 911, 4096)][..., 0] < 1.15 * (passo / 4.0) ** 2
            q[~tiene & (q != KUNAI)] = NIENTE
        return q


def piano_corallo(m, s, v):
    """Il corallo rullato: quasi bianco, a strisce lunghe appena diverse e consumato dove passano le ruote."""
    c = m.tinta(s, "corallo", "sabbia2", liscio(0.4, 1.8, s.minuto + 0.5 * s.fine) * 0.5)
    return c * (1.0 + 0.03 * np.sin(v / 4.6))[..., None]


if __name__ == "__main__":
    Kwajalein().cuoci()
