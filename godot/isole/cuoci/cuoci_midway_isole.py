"""Cuoce le isole inventate attorno a Midway, solo per la Battaglia aperta (Davide, 25/12: «metti delle isolette, dei vulcani»,
e basi avversarie su alcune). Si posano sopra l'atollo vero senza toccarlo (`ambiente.contorno` nello scenario): vulcano che fuma
a ovest, cono spento a est, isola di monti a sud, faraglioni e tre isolette con la spianata per una base. Non esistono: sono una
scelta di gioco. Non si scaricano quote: le forme sono tutte qui, con un seme fisso. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_midway_isole.py"""
import copy
import io
import json
import struct

import numpy as np
from PIL import Image
from scipy import ndimage

from alta import GIOCO, MAPPE, NIENTE, Alta, Griglia, Zona, colore, ovale, pista, rettangolo, scrivi, sopra, verso
from rumore import Campo, fondale_byte, liscio

# centro, raggio x, raggio z, quanto è frastagliata la costa (parte del raggio)
VULCANO = ((-15000.0, -2000.0), 2500.0, 2300.0, 0.21)
CONO = ((11800.0, -2600.0), 2000.0, 1800.0, 0.23)
MONTI = ((4500.0, 9800.0), 2300.0, 1600.0, 0.18)
BASE_OVEST = ((-8640.0, -3480.0), 1130.0, 780.0, 0.11)    # l'avamposto giapponese, davanti all'atollo
# la grande isola nemica, a 13 km da Midway, dove stavano le navi (Davide, 29/12). Verso sud-est non passa 1500 m da
# (-9800, -10500): lì davanti sta la flotta. Piana in mezzo per le due piste
BASE_NORD = ((-10100.0, -10800.0), 1750.0, 1650.0, 0.10)
# la sua forma: corpo, capi e baie (centro x, z, mezzo largo, mezzo lungo). Un ovale solo si vedeva finto (Davide, 29/12:
# «le isole avversarie e gli arcipelaghi vanno sistemati»)
LOBI_NORD = [(-10100.0, -10780.0, 1500.0, 1000.0), (-9500.0, -10250.0, 1000.0, 840.0), (-11180.0, -11480.0, 760.0, 800.0),
             (-9950.0, -11950.0, 520.0, 780.0), (-8980.0, -11050.0, 660.0, 520.0), (-11150.0, -10000.0, 560.0, 680.0)]
# isolotti bassi con le palme davanti ai capi (x, z, raggio)
ISOLOTTI = [(-11800.0, -12420.0, 170.0), (-11480.0, -12620.0, 95.0), (-8560.0, -11930.0, 190.0), (-8330.0, -12180.0, 90.0),
            (-12130.0, -10650.0, 150.0), (-10560.0, -9260.0, 120.0), (-10050.0, -4380.0, 130.0), (-9650.0, -4600.0, 80.0),
            (900.0, -12050.0, 120.0), (2280.0, -11180.0, 140.0), (2420.0, -11420.0, 75.0)]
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
# metri di quota al massimo a `d` metri dalla riva: spiaggia che entra in acqua per 50 m, poi il pendio. Senza, i bitorzoli
# del terreno arrivavano sulla battigia e da vicino erano un muretto tagliato dritto (Davide, 29/12)
def tetto_riva(d):
    d = np.maximum(d, 0.0)
    return 0.4 + 0.055 * np.minimum(d, 50.0) + 0.22 * np.maximum(d - 50.0, 0.0) + 2.0 * np.maximum(d - 150.0, 0.0)


def _maglia_roccia(nome):
    """I triangoli (in metri del modello) di un blocco di pietra di isole/modelli/piante.glb."""
    grezzo = (GIOCO / "isole" / "modelli" / "piante.glb").read_bytes()
    lungo = struct.unpack("<I", grezzo[12:16])[0]
    j, dati = json.loads(grezzo[20:20 + lungo]), grezzo[28 + lungo:]

    def leggi(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        tipo = np.dtype({5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]])
        k = {"SCALAR": 1, "VEC3": 3}[a["type"]]
        da, passo = v.get("byteOffset", 0) + a.get("byteOffset", 0), v.get("byteStride", 0) or tipo.itemsize * k
        return np.stack([np.frombuffer(dati, tipo, k, da + passo * r) for r in range(a["count"])])

    p = next(m for m in j["meshes"] if m["name"] == nome)["primitives"][0]
    return leggi(p["attributes"]["POSITION"])[leggi(p["indices"]).reshape(-1, 3)].astype(np.float64)


def faraglioni_di_roccia(seme):
    """Ogni faraglione è un gruppo di blocchi di pietra veri, ognuno col suo giro: una torre, una seconda cima, speroni più
    bassi e scogli in acqua. Righe [x, y, z, giro, largo, alto, fondo, tipo] (misure in volte il modello; tipo 1 = scoglio)."""
    caso = np.random.default_rng(seme + 71)
    righe = []
    for fx, fz, fr, fa in FARAGLIONI:
        def blocco(dove, verso_, largo, alto, fondo, sotto, tipo=0):
            modello = (6.71, 3.28, 4.23) if tipo == 0 else (5.82, 2.38, 3.64)
            righe.append([round(fx + dove * np.cos(verso_), 1), -sotto, round(fz + dove * np.sin(verso_), 1), round(float(caso.uniform(0, 6.283)), 3),
                          round(largo / modello[0], 2), round((alto + sotto) / modello[1], 2), round(fondo / modello[2], 2), tipo])
        primo = caso.uniform(0, 6.283)
        # la torre del modello sta da una parte e da sola è una lama: due blocchi incrociati, spostati perché la loro cima
        # stia sul centro, fanno una torre piena
        giro = caso.uniform(0, 6.283)
        for dopo, alto in ((0.0, 1.0), (1.75, 0.86)):
            blocco(0.0, 0.0, 1.35 * fr, fa * alto, 0.95 * fr, 4.0)
            k = righe[-1]
            k[3] = round((giro + dopo) % 6.283, 3)
            k[0] = round(k[0] - 1.1 * k[4] * np.cos(k[3]), 1)
            k[2] = round(k[2] + 1.1 * k[4] * np.sin(k[3]), 1)
        for n in range(4):                                          # guglie sopra: la cima delle pietre da sole è piatta
            blocco(fr * caso.uniform(0.08, 0.34), primo + n * 1.6, fr * caso.uniform(0.22, 0.42), fa * caso.uniform(0.82, 1.1),
                   fr * caso.uniform(0.2, 0.38), 4.0)
        blocco(0.45 * fr, primo, 0.85 * fr, fa * caso.uniform(0.55, 0.75), 0.6 * fr, 4.0)
        for n in range(3):
            blocco(fr * caso.uniform(0.55, 0.85), primo + 1.6 + n * 1.45 + caso.uniform(-0.4, 0.4), fr * caso.uniform(0.6, 1.0),
                   fa * caso.uniform(0.14, 0.34), fr * caso.uniform(0.4, 0.75), 4.0)
        for n in range(11):
            largo = float(np.clip(fr * caso.uniform(0.07, 0.2), 6.0, 30.0))
            alto = largo * caso.uniform(0.25, 0.6)
            blocco(fr * caso.uniform(1.05, 1.7), n * 0.571 + caso.uniform(-0.25, 0.25), largo, alto, largo * caso.uniform(0.6, 1.0), alto * 0.5, 1)
    return righe


# ---------------------------------------------------------------- creste ed erosione (tutto in cottura, semi fissi)
def creste_taglienti(u, v, seme):
    """Rumore «ridged» multifrattale a quattro ottave, forme da 800 a 100 m: ogni ottava incide di più dove la precedente fa
    cresta. Fra 0 (fondo) e 1 (filo di cresta)."""
    ottave = [Campo(seme + k, 6400.0, n=1024, beta=0.5, minimo=0.7 * f, massimo=1.2 * f) for k, f in enumerate((8, 16, 32, 64))]
    storto = [Campo(seme + 11 + k, 6400.0, n=512, beta=1.6, minimo=4, massimo=24) for k in range(2)]
    u, v = u + 90.0 * storto[0](u, v), v + 90.0 * storto[1](u, v)         # creste che serpeggiano
    somma, peso, ampio, tutto = 0.0, 1.0, 1.0, 0.0
    for campo in ottave:
        r = (1.0 - np.clip(np.abs(campo(u, v)) / 1.6, 0.0, 1.0)) ** 2 * peso
        somma, tutto = somma + ampio * r, tutto + ampio
        peso, ampio = np.clip(2.2 * r, 0.0, 1.0), ampio * 0.55
    return (somma / tutto).astype(np.float32)


def erodi(z, passo, seme, giri=20):
    """Erosione dell'acqua che scorre (legge della potenza del filo d'acqua): ogni giro l'acqua va nel vicino più basso, scava
    secondo quanta ne passa e quanto è ripido, e dove il pendio si spiana lascia il materiale (i conoidi al piede).
    Restituisce le quote nuove e quante celle scolano in ognuna."""
    righe, colonne = z.shape
    z = z.astype(np.float64).copy()
    terra = z > 1.5
    caso = np.random.default_rng(seme)
    vicini = [(dj, di) for dj in (-1, 0, 1) for di in (-1, 0, 1) if dj or di]
    qui = np.arange(z.size)
    acqua = np.ones(z.size)
    for _ in range(giri):
        bordo = np.pad(z, 1, constant_values=1.0e9)                # fuori dal riquadro non scorre niente
        giu = np.stack([(z - bordo[1 + dj:righe + 1 + dj, 1 + di:colonne + 1 + di]) / np.hypot(dj, di) for dj, di in vicini])
        scelto = np.argmax(giu * (0.7 + 0.6 * caso.random(giu.shape)), 0)      # un poco di caso: solchi che serpeggiano
        sotto = qui + np.array([dj * colonne + di for dj, di in vicini])[scelto.ravel()]
        sotto[np.take_along_axis(giu, scelto[None], 0)[0].ravel() <= 0.0] = -1
        ordine = qui[terra.ravel()]
        ordine = ordine[np.argsort(-z.ravel()[ordine], kind="stable")].tolist()
        q, verso_, area, porta = z.ravel().tolist(), sotto.tolist(), [1.0] * z.size, [0.0] * z.size
        for i in ordine:
            r = verso_[i]
            if r < 0:                                # una conca: si riempie un poco
                q[i] += min(porta[i], 1.0)
                continue
            area[r] += area[i]
            salto = q[i] - q[r]
            if salto < 0.14 * passo:                 # in piano l'acqua rallenta e posa
                posa = min(0.3 * porta[i], 1.2)
                q[i] += posa
                porta[r] += porta[i] - posa
            else:
                scava = min(0.012 * area[i] ** 0.5 * salto, 0.3 * salto, 4.0)
                q[i] -= scava
                porta[r] += porta[i] + scava
        z = np.array(q).reshape(z.shape)
        acqua = np.array(area)
        # le pareti più ripide di quanto regga la roccia franano
        gz, gx = np.gradient(z, passo)
        z -= 0.04 * (z - ndimage.uniform_filter(z, 3)) * liscio(1.4, 2.4, np.hypot(gx, gz)) * terra
    return z.astype(np.float32), acqua.reshape(z.shape).astype(np.float32)


# edifici e cannoni delle basi stanno in dati/modi/midway.json: qui si controlla che poggino in piano e lontani dalla riva
BASI = ("base_nord", "base_ovest", "base_est")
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
        "vulcano": (-17920.0, -4736.0, 400, 16.0),          # fino a x -11520: dentro anche l'isolotto davanti alla riva est
    }
    QUOTE_FINI = ("nord", "ovest", "est", "vulcano")   # quote fitte (8-16 m) e maglia fitta: la linea dell'acqua non fa spigoli
    MARE_VICINO = ("nord", "ovest", "est", "vulcano")   # il fondale fitto del mare: quattro riquadri in un'immagine sola
    MARE_LATO = 384                              # punti per lato di ogni riquadro
    PISTE = [pista("ovest", "corallo", (-8200.0, -3500.0), 90.0, 1200.0, 60.0, 3.0),
             pista("nord", "corallo", (-10100.0, -10750.0), 90.0, 1200.0, 60.0, 4.0),
             pista("nord_traversa", "corallo", (-10250.0, -10800.0), 150.0, 1000.0, 50.0, 4.0)]
    SPIANATE = [((-8200.0, -3500.0), 90.0, 660.0, 60.0, 3.0, 110.0), ((-8230.0, -3700.0), 90.0, 420.0, 150.0, 3.0, 80.0),
                ((-10150.0, -10760.0), 90.0, 850.0, 530.0, 4.0, 220.0), ((-10480.0, -10130.0), 90.0, 100.0, 70.0, 4.0, 60.0),
                ((1530.0, -11510.0), 90.0, 270.0, 170.0, 4.0, 80.0)]
    STRADE = {                                   # nome: (mezza larghezza, punti): raccordi, piazzali e vie dei campi
        "raccordo_nord": (8.0, [(-10650.0, -10815.0), (-9400.0, -10815.0)]),
        "raccordo_nord_ovest": (8.0, [(-10600.0, -10815.0), (-10600.0, -10750.0)]),
        "raccordo_nord_est": (8.0, [(-9540.0, -10815.0), (-9540.0, -10750.0)]),
        "piazzale_nord": (34.0, [(-10090.0, -10890.0), (-9400.0, -10890.0)]),
        "piazzale_sud": (32.0, [(-9760.0, -10480.0), (-9410.0, -10480.0)]),
        "piazzale_ovest": (26.0, [(-10740.0, -11000.0), (-10590.0, -11000.0)]),
        "piazzale_mare": (26.0, [(-10540.0, -10080.0), (-10420.0, -10080.0)]),
        "raccordo_sud": (8.0, [(-9470.0, -10750.0), (-9470.0, -10500.0)]),
        "raccordo_ovest": (8.0, [(-10600.0, -10815.0), (-10660.0, -11000.0), (-10500.0, -11150.0)]),
        "via_baracche": (6.0, [(-9540.0, -10750.0), (-9540.0, -10550.0), (-9760.0, -10550.0), (-10000.0, -10640.0), (-10000.0, -10760.0)]),
        "via_villaggio": (6.0, [(-10010.0, -10890.0), (-10025.0, -11125.0), (-9560.0, -11150.0), (-9480.0, -11030.0), (-9500.0, -10890.0)]),
        "via_villaggio_2": (5.0, [(-9760.0, -11140.0), (-9755.0, -10890.0)]),
        "via_depositi": (6.0, [(-10600.0, -10750.0), (-10650.0, -10590.0), (-10940.0, -10590.0)]),
        "via_depositi_2": (6.0, [(-10650.0, -10590.0), (-10660.0, -10490.0), (-10460.0, -10525.0), (-10350.0, -10540.0)]),
        "via_mare": (6.0, [(-10660.0, -10490.0), (-10580.0, -10300.0), (-10480.0, -10080.0)]),
        "via_radio": (5.0, [(-10600.0, -10815.0), (-10860.0, -10930.0), (-10800.0, -11020.0)]),
        "via_capo": (5.0, [(-10025.0, -11125.0), (-10080.0, -11400.0), (-9960.0, -11700.0)]),
        "via_est": (5.0, [(-9400.0, -10815.0), (-9150.0, -10900.0), (-8950.0, -11100.0)]),
        # l'avamposto giapponese
        "piazzale_ovest_2": (28.0, [(-8590.0, -3605.0), (-7960.0, -3605.0)]),
        "raccordo_ovest_2": (8.0, [(-8480.0, -3605.0), (-8480.0, -3500.0)]),
        "raccordo_ovest_3": (8.0, [(-8010.0, -3605.0), (-8010.0, -3500.0)]),
        "via_ovest": (5.0, [(-8300.0, -3605.0), (-8295.0, -3725.0), (-8560.0, -3735.0)]),
        "via_ovest_2": (5.0, [(-8295.0, -3725.0), (-8060.0, -3715.0), (-7930.0, -3735.0), (-7960.0, -3605.0)]),
        # l'avamposto americano, base di idrovolanti: niente pista
        "piazzale_est": (30.0, [(1300.0, -11440.0), (1430.0, -11440.0)]),
        "via_est_1": (6.0, [(1360.0, -11440.0), (1440.0, -11545.0), (1720.0, -11545.0), (1730.0, -11440.0), (1430.0, -11440.0)]),
        "via_est_2": (5.0, [(1440.0, -11545.0), (1330.0, -11570.0), (1200.0, -11640.0)]),
    }
    PUNTI = {
        "vulcano": CRATERE_VULCANO, "cono": CRATERE_CONO, "monti": MONTI[0], "faraglioni": (7600.0, -1400.0),
        "base_nord": (-10100.0, -10750.0), "base_ovest": (-8200.0, -3500.0), "base_est": (1500.0, -11500.0),
    }
    # le spiagge degli sbarchi: (isola, verso dove), la riva si trova camminando dal centro; il largo sta a 650 m
    SPIAGGE = {"base_nord": ((-10100.0, -10800.0), (0.75, 0.66)), "base_ovest": ((-8640.0, -3480.0), (0.92, -0.39)),
               "base_est": ((1500.0, -11500.0), (-0.71, 0.71))}
    ZONE = {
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
    STRATI = Alta.STRATI[:4] + ("erosione",) + Alta.STRATI[4:]           # i solchi dopo le pareti, prima di prati e rive
    TINTE = {"nuda": (128, 102, 82), "nuda2": (78, 62, 54), "roccia": (112, 100, 86), "roccia2": (66, 59, 52),
             "sabbia": (196, 182, 142), "sabbia2": (170, 154, 116)}
    FONTI = "Isole inventate per la Battaglia aperta: forme generate da isole/cuoci/cuoci_midway_isole.py"
    DA_VERIFICARE = []

    def spiazzi(self):
        """Erba rasa solo attorno a piste, edifici e cannoni: fra l'uno e l'altro resta il bosco. Tutto il piano spoglio era un
        rettangolo di prato in mezzo all'isola."""
        fuori = [(p["centro"], float(np.degrees(np.arctan2(p["direzione"][0], -p["direzione"][1]))), p["lunghezza"] / 2 + 70.0, p["larghezza"] / 2 + 60.0) for p in self.PISTE]
        return fuori + [((x, z), 0.0, r + 6.0, r + 6.0) for _, x, z, r in self._opere()]

    def _opere(self):
        """(nome, x, z, raggio) di edifici e cannoni delle basi (raggio 18 = cannone)."""
        scenario = json.loads((MAPPE.parent / "modi" / "midway.json").read_text())
        return [(e["id"], *e["pos"], e["raggio_m"]) for e in scenario["edifici"] if e["gruppo"] in BASI] \
            + [(c["id"], *c["pos"], 18) for c in scenario["cannoni"] if c["id"].startswith(("nord_", "ovest_", "est_"))]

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
            # il disegno scarta tutto sotto -0,75: il fondo si ferma a -4 (file molto più piccoli), lontano dalla riva bastano
            # gradini di 20 cm
            h = np.maximum(h, -4.0)
            h = np.where(np.abs(h) < 2.0, np.round(h / 0.05) * 0.05, np.round(h / 0.2) * 0.2)
            interi = np.round((np.clip(h, self.QUOTA_MIN, self.QUOTA_MAX) - self.QUOTA_MIN)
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
        storti = []
        for nome, x, z, raggio in self._opere():
            xa, za = np.array([x], float), np.array([z], float)
            q, d = float(self.q(xa, za)[0]), float(self.costa(xa, za)[0])
            if d < 40.0 or (raggio > 18 and not 2.7 <= q <= 5.0):
                storti.append(f"{nome}: quota {q:.1f}, dalla costa {d:.0f} m")
        if storti:
            raise SystemExit("\n".join(storti))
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
        # i blocchi di pietra dei faraglioni (isole/scogli.gd)
        mappa["scogli"] = self.scogli
        via.write_text(json.dumps(mappa, indent=1, ensure_ascii=False) + "\n")

    # ---------------------------------------------------------------- le forme
    def _raggio(self, x, z, isola, caso):
        """Distanza dal centro in raggi (1 = costa), con la costa mossa a baie e promontori."""
        (cx, cz), rx, rz, mossa = isola
        r = np.hypot((x - cx) / rx, (z - cz) / rz)
        if isola is BASE_NORD:                              # i lobi si fondono piano, così fra un capo e l'altro resta una baia
            r = -np.log(sum(np.exp(-9.0 * np.hypot((x - lx) / a, (z - lz) / b)) for lx, lz, a, b in LOBI_NORD)) / 9.0
        return r + mossa * np.clip(caso["baie"](x + cx, z - cz), -1.6, 1.6) + 0.35 * mossa * caso["denti"](x, z)

    def prepara(self):
        """Come alta.prepara, ma la terra e le quote non vengono dalle tessere: le disegniamo qui."""
        self.nr = {k: Campo(self.SEME + s, m * v, n=2048, minimo=2.0 * v, massimo=min(m / 10.0 * v, 900.0)) for k, s, m, v in
                   (("largo", 1, 4300, 6), ("riva", 2, 420, 16), ("sasso", 3, 160, 24))}
        self.zone = {k: [Zona(p) for p in v] for k, v in self.ZONE.items()}
        self.lagune = []
        self.scogli = faraglioni_di_roccia(self.SEME)
        # le forme si danno in metri; Campo invece vuole quante onde stanno nella sua mattonella. Scambiarli (fino al 29/12)
        # faceva onde da 35 m al posto di baie da 300: coste ovali e bucherellate, sabbia larga 250 m, gole che erano grana
        campo = lambda seme, lato, beta, corte, lunghe: Campo(self.SEME + seme, lato, n=1024, beta=beta, minimo=lato / lunghe, massimo=lato / corte)
        caso = {"baie": campo(41, 9000.0, 1.9, 260.0, 2600.0), "denti": campo(42, 3000.0, 1.4, 60.0, 300.0),
                "creste": campo(43, 6000.0, 1.7, 150.0, 1300.0), "sassi": campo(44, 2000.0, 1.3, 90.0, 330.0)}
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
        for fx, fz, fr in ISOLOTTI:
            vicino = (np.abs(x - fx) < 2.0 * fr) & (np.abs(z - fz) < 2.0 * fr)
            terra[vicino] |= np.hypot(x[vicino] - fx, 1.25 * (z[vicino] - fz)) < fr * (1.0 + 0.3 * np.clip(caso["denti"](x[vicino] * 2.0, z[vicino] * 2.0), -1.5, 1.5))
        # la costa mossa dal rumore era un setaccio di pozzette: tutta una fascia di 250 m risultava «riva», quindi sabbia nuda
        # e acqua a macchie. Si leviga la linea e si riempiono i buchi: resta una riva sola, con baie vere
        terra = ndimage.binary_fill_holes(ndimage.gaussian_filter(terra.astype(np.float32), 26.0 / p16) > 0.5)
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
        # sotto i blocchi dei faraglioni resta uno zoccolo basso di roccia: la forma la fanno le pietre (_nocciolo)
        for fx, fz, fr, _ in FARAGLIONI:
            u = np.hypot(x - fx, z - fz) / fr
            h = np.maximum(h, 5.0 * liscio(1.1, 0.7, u) * (1.0 + 0.4 * np.clip(caso["sassi"](x * 2.0, z * 2.0), -1.5, 1.5)))
        return self._incidi(x, z, h.astype(np.float32))

    # ---------------------------------------------------------------- creste ed erosione
    def _dove_incidere(self, x, z, h):
        """Quanto si può incidere (0..1): solo i rilievi, lontano dalla riva (la costa non cambia) e da tutto ciò che deve
        restare in piano."""
        d = self.costa(x, z)
        w = liscio(12.0, 45.0, h) * liscio(60.0, 220.0, d) * ~self._presso_faraglioni(x, z, 1.7)
        piani = [(c, r, lungo, largo, sfuma) for c, r, lungo, largo, _, sfuma in self.SPIANATE]
        piani += [(p["centro"], None, p["lunghezza"] / 2, p["larghezza"] / 2, 80.0) for p in self.PISTE]
        for centro, rotta, lungo, largo, sfuma in piani:
            asse = verso(rotta) if rotta is not None else next(p["direzione"] for p in self.PISTE if p["centro"] == centro)
            w = w * liscio(0.0, -sfuma, rettangolo(x, z, centro, asse, lungo, largo))     # poi la spianata spiana lei
        for _, ox, oz, raggio in self._opere():
            w = w * liscio(raggio + 40.0, raggio + 130.0, np.hypot(x - ox, z - oz))
        for cx, cz in (CRATERE_VULCANO, CRATERE_CONO):                        # il fondo dei crateri resta com'è
            w = w * liscio(200.0, 340.0, np.hypot(x - cx, z - cz))
        return w.astype(np.float32)

    def _incidi(self, x, z, h):
        d = self.costa(x, z)
        h = np.where(self._presso_faraglioni(x, z, 1.4), h, np.minimum(h, tetto_riva(d))).astype(np.float32)
        w = self._dove_incidere(x, z, h)
        # la grana fitta di prima (bitorzoli di 100-200 m) copriva creste e solchi: dove si incide resta per un terzo
        h = h + (ndimage.gaussian_filter(h, 1.6) - h) * 0.65 * w
        # creste: sui due coni scendono a raggiera (rumore letto in coordinate schiacciate lungo il raggio)
        u, v = x.copy(), z.copy()
        for (cx, cz), rx, rz, _ in (VULCANO, CONO):
            r = np.hypot(x - cx, z - cz)
            dentro = r < 1.25 * max(rx, rz)
            stretto = (700.0 + 0.22 * r[dentro]) / np.maximum(r[dentro], 1.0)
            u[dentro], v[dentro] = cx + (x[dentro] - cx) * stretto, cz + (z[dentro] - cz) * stretto
        creste = creste_taglienti(u, v, self.SEME + 80)
        h = h + (creste - float(creste[w > 0.5].mean())) * np.minimum(0.45 * h, 170.0) * w
        # poi l'acqua, isola per isola, sugli stessi punti delle quote (40 m)
        solco, deposito = np.zeros(h.shape, np.float32), np.zeros(h.shape, np.float32)
        isole = [(i[0][0], i[0][1], i[1] + 300.0, i[2] + 300.0) for i in (VULCANO, CONO, MONTI, BASE_OVEST, SFONDO_SUD, SFONDO_EST)]
        isole += [(BASE_NORD[0][0], BASE_NORD[0][1], 2200.0, 2200.0)] + [(cx, cz, 1.25 * rx, 1.25 * rz) for cx, cz, rx, rz, _ in ISOLETTE]
        for k, (cx, cz, rx, rz) in enumerate(isole):
            i0, i1 = max(int((cx - rx - self.X0) / self.PASSO), 0), min(int((cx + rx - self.X0) / self.PASSO) + 1, self.N)
            j0, j1 = max(int((cz - rz - self.Z0) / self.PASSO), 0), min(int((cz + rz - self.Z0) / self.PASSO) + 1, self.N)
            dove = (slice(j0, j1), slice(i0, i1))
            dopo, acqua = erodi(h[dove], self.PASSO, self.SEME + 100 + k)
            # un filo di media: i solchi dritti a 45 gradi della griglia spariscono
            cambio = ndimage.gaussian_filter((dopo - h[dove]) * w[dove], 0.55)
            h[dove] += cambio
            solco[dove] = np.maximum(solco[dove], liscio(np.log(4.0), np.log(40.0), np.log(acqua)) * liscio(1.0, 9.0, -cambio))
            deposito[dove] = np.maximum(deposito[dove], liscio(1.0, 6.0, cambio) * w[dove])
        self.solco = Griglia(solco, self.X0, self.Z0, self.PASSO)
        self.deposito = Griglia(deposito, self.X0, self.Z0, self.PASSO)
        return h.astype(np.float32)

    def _presso_faraglioni(self, x, z, quanto):
        """Vero dove si è entro `quanto` raggi dal centro di un faraglione."""
        presso = np.zeros(np.shape(x), bool)
        for fx, fz, fr, _ in FARAGLIONI:
            presso |= np.hypot(x - fx, z - fz) < quanto * fr
        return presso

    def _quote(self, x, z, h):
        d = self.costa(x, z)
        h = np.where(self._presso_faraglioni(x, z, 1.4), h, np.minimum(h, tetto_riva(d)))
        uscita = super()._quote(x, z, h)
        nocciolo = self._nocciolo(x, z)
        return np.where(nocciolo > 0.5, np.maximum(uscita, nocciolo), uscita).astype(np.float32)    # il fondo del mare non si tocca

    def _nocciolo(self, x, z):
        """La quota che si urta sotto i blocchi di pietra: la loro cima, ristretta di 12 m per non spuntare fuori. Così ciò
        che ferma un aereo è ciò che si vede (a meno di una decina di metri nella griglia a 40 m)."""
        uscita = np.zeros(x.shape, np.float32)
        maglia = _maglia_roccia("roccia")
        passo = 4.0
        for fx, fz, fr, _ in FARAGLIONI:
            vicino = (np.abs(x - fx) < 2.0 * fr) & (np.abs(z - fz) < 2.0 * fr)
            if not vicino.any():
                continue
            lato = int(4.4 * fr / passo) + 1
            x0, z0 = fx - 2.2 * fr, fz - 2.2 * fr
            alto = np.zeros((lato, lato))
            for bx, by, bz, giro, sx, sy, sz, tipo in self.scogli:
                if tipo != 0 or np.hypot(bx - fx, bz - fz) > 1.3 * fr:
                    continue
                v = maglia * (sx, sy, sz)
                c, s = np.cos(giro), np.sin(giro)
                v = np.stack([c * v[..., 0] + s * v[..., 2] + bx, v[..., 1] + by, -s * v[..., 0] + c * v[..., 2] + bz], -1)
                for t in v:
                    (ax, ay, az), (cx, cy, cz), (ex, ey, ez) = t
                    area = (cz - ez) * (ax - ex) + (ex - cx) * (az - ez)
                    if abs(area) < 1e-6:
                        continue
                    i0, i1 = int((min(ax, cx, ex) - x0) / passo), int((max(ax, cx, ex) - x0) / passo) + 2
                    j0, j1 = int((min(az, cz, ez) - z0) / passo), int((max(az, cz, ez) - z0) / passo) + 2
                    px, pz = np.meshgrid(x0 + passo * np.arange(max(i0, 0), min(i1, lato)), z0 + passo * np.arange(max(j0, 0), min(j1, lato)))
                    a = ((cz - ez) * (px - ex) + (ex - cx) * (pz - ez)) / area
                    b = ((ez - az) * (px - ex) + (ax - ex) * (pz - ez)) / area
                    y = np.where((a >= 0) & (b >= 0) & (a + b <= 1), a * ay + b * cy + (1 - a - b) * ey, 0.0)
                    pezzo = alto[max(j0, 0):min(j1, lato), max(i0, 0):min(i1, lato)]
                    np.maximum(pezzo, y, out=pezzo)
            r = np.arange(-3, 4)
            alto = ndimage.minimum_filter(alto, footprint=(r[:, None] ** 2 + r[None, :] ** 2) <= 9)
            uscita[vicino] = np.maximum(uscita[vicino], 0.92 * ndimage.map_coordinates(
                alto, [(z[vicino] - z0) / passo, (x[vicino] - x0) / passo], order=1, mode="constant"))
        return uscita

    # ---------------------------------------------------------------- per terra
    def prepara_suolo(self):
        super().prepara_suolo()
        # anse e lingue fra 30 e 370 m per il confine fra il bosco e l'erba: con l'orlo dell'ovale era una riga dritta
        self.frange = [Campo(self.SEME + s, 1100.0, n=512, beta=1.2, minimo=3.0, massimo=40) for s in (51, 52)]

    def dentro(self, s, nome, sfuma=80.0, mosso=70.0):
        if nome == "palmeto":
            storto = copy.copy(s)
            storto.x = s.x + 65.0 * np.clip(self.frange[0](s.x, s.z), -1.8, 1.8)
            storto.z = s.z + 65.0 * np.clip(self.frange[1](s.x, s.z), -1.8, 1.8)
            return super().dentro(storto, nome, sfuma, mosso)
        return super().dentro(s, nome, sfuma, mosso)

    def strato_rive(self, s):
        # sulla mappa larga un punto vale 40 m: una sabbia di 30 spariva, e le isole fuori dalle aree fitte entravano in mare
        # senza spiaggia
        self.SPIAGGIA = max(Contorno.SPIAGGIA, 2.4 * float(s.x[0, 1] - s.x[0, 0]))
        super().strato_rive(s)
        # attorno ai faraglioni niente sabbia né verde: roccia fino all'acqua, sotto i blocchi
        roccia = np.zeros(s.x.shape, np.float32)
        for fx, fz, fr, _ in FARAGLIONI:
            roccia = np.maximum(roccia, liscio(1.6 * fr, 1.2 * fr, np.hypot(s.x - fx, s.z - fz)))
        if not roccia.any():
            return
        s.c = sopra(s.c, sopra(self.tinta(s, "roccia", "roccia2", liscio(-0.6, 0.8, s.fine)), colore(*self.t["sabbia2"]), 0.12), roccia)
        for nome in ("chiome", "palmeto", "erbalta", "bosco"):
            setattr(s, nome, getattr(s, nome) * (1.0 - roccia))

    def strato_parete(self, s):
        """Qui le pareti non hanno le righe lungo la pendenza di Oahu (da vicino erano pennellate): la forma la danno creste e
        solchi veri, il colore è roccia a macchie con un poco di muschio."""
        parete = liscio(0.80, 1.35, s.pend + 0.14 * s.minuto + 0.08 * s.fine)
        roccia = self.tinta(s, "roccia", "roccia2", liscio(-0.9, 1.1, s.fine + 0.8 * s.minuto))
        roccia = sopra(roccia, colore(*self.t["muschio"]), liscio(0.2, 1.3, s.medio + 0.7 * s.minuto - 0.3 * s.fine))
        s.c = sopra(s.c, roccia, parete * 0.7)
        s.chiome *= 1.0 - 0.5 * parete

    def strato_erosione(self, s):
        """I solchi: roccia e terra scura dove è ripido, macchia più fonda dove è dolce. Al piede i conoidi: ghiaia e terra
        chiara, con poco verde."""
        filo = self.solco(s.x, s.z) * (s.d > 40.0)
        ghiaia = self.deposito(s.x, s.z) * (s.d > 40.0) * liscio(-1.4, 0.2, s.fine + 0.5 * s.minuto)
        ripido = liscio(0.35, 0.75, s.pend)
        fondo = sopra(colore(*self.t["vallone"]) * np.ones_like(s.c), self.tinta(s, "roccia2", "terra2", liscio(-0.6, 0.8, s.minuto)), ripido)
        s.c = sopra(s.c, fondo, filo * 0.75)
        s.c = sopra(s.c, self.tinta(s, "terra", "sabbia2", liscio(-0.7, 0.9, s.minuto + 0.4 * s.fine)), ghiaia * 0.6)
        magro = np.maximum(filo * ripido, ghiaia)
        for nome in ("chiome", "bosco"):
            setattr(s, nome, getattr(s, nome) * (1.0 - 0.7 * magro))

    def grana_quote(self):
        """A 10 cm la riva e i campi, a mezzo metro i monti: coi solchi il file sarebbe cresciuto di un quarto."""
        return np.where(np.abs(self.h) < 8.0, 0.1, np.where(self.h < 0.0, 0.25, 0.5))

    def _normali(self):
        a = super()._normali()
        a[..., :2] &= 0xFE                           # un gradino su 256 non si vede, e l'immagine pesa un quinto in meno
        a[..., 2] &= 0xF8
        return a

    def piante(self, x, z, chiome, *resto):
        # dove il bosco dirada, il punto in cui finiscono gli alberi è un rumore liscio: su cento metri pareva tirato col
        # righello. Macchie e rientranze di 20-120 m
        orlo = np.clip(Campo(self.SEME + 53, 500.0, n=512, beta=1.0, minimo=4.0, massimo=30)(x, z), -2.0, 2.0)
        q = super().piante(x, z, np.where(chiome > 0.3, chiome + 0.14 * orlo, chiome).astype(np.float32), *resto)
        q[self._presso_faraglioni(x, z, 1.7)] = NIENTE           # niente alberi a mezz'aria sopra le pietre
        return q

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
