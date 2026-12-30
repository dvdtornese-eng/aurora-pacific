"""Corazzata classe Kongo, la Haruna del 1942: scafo ripulito e tutto ciò che sta sopra la coperta rimodellato netto.

  blender -b --factory-startup -P rifatti/haruna.py -- --originale grey_dreadnought.glb [--esci nave.blend]

Da un altro script: scafo, torri = costruisci(originale) → «Scafo» e «Torre_1»..«Torre_4» (origine sul perno della ricetta).
Servono solo bpy e numpy (e pezzi.py). Metri: x destra, y prua, z alto, z=0 linea d'acqua.
Dell'originale restano le linee dello scafo, misurate sezione per sezione; il resto è disegnato qui.
Ci sono pezzi sotto il metro (candelieri, mitragliere): per non perderli con «pulito» serve «briciole»: 0.2.
"""
import json
import math
import os
import sys

import numpy as np
from mathutils import Vector

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from pezzi import *                                                    # noqa: E402,F403
RICETTA = os.path.join(QUI, '..', 'ricette', 'haruna.json')


# ------------------------------------------------------------------ lo scafo

LINEE = [-9.72, -9.0, -7.0, -5.0, -3.0, -1.2, 0.0, 1.5, 3.0]
STAZIONI = [-110.6, -108.8, -107.3, -105.5, -103, -99, -95, -88, -80, -72, -65, -57, -50, -42, -35, -28, -20, -12,
            -5, 2, 10, 18, 25, 32, 40, 48, 55, 65, 75, 85, 92, 98, 103, 106, 108.2, 110, 111.3]
BATTERIA = 9.0                                                         # il tetto della tuga dei 152
# mezza larghezza della tuga dei 152, da poppa a prua
FIANCO = [(-41.0, 6.0), (-38.0, 10.5), (-28.0, 13.2), (-14.0, 13.4), (4.0, 12.6), (16.0, 10.6), (24.0, 6.0)]


def coperta(y, dopo=True):
    """quota del ponte scoperto: continuo, sale da poppa a prua"""
    return float(np.interp(y, [-111, -103, -95, -80, -65, -50, -20, 10, 25, 40, 55, 65, 75, 85, 95, 103, 111.3],
                           [4.1, 4.15, 4.3, 4.7, 5.15, 5.45, 5.75, 6.05, 6.15, 6.6, 7.15, 7.55, 8.07, 8.62, 9.32, 10.0, 10.5]))


def carena(v):
    """toglie le ondulazioni delle sezioni misurate e chiude la poppa su un dritto solo"""
    g = np.array(v).reshape(2, len(STAZIONI), -1, 3)
    w = g[0, :, :, 0].copy()
    for _ in range(3):
        w[1:-1] = np.where(w[1:-1] > 0, (w[:-2] + 2 * w[1:-1] + w[2:]) / 4, 0)
    w[0] = 0
    g[0, :, :, 0], g[1, :, :, 0] = w, -w
    g[:, 0, :, 1] = -110.2
    return [tuple(p) for p in g.reshape(-1, 3).tolist()]


def specchia(xy, s):
    """la pianta di dritta portata sul lato «s», col giro che resta antiorario"""
    return [(s * x, y) for x, y in xy][::s]


def girato(P, x, y, z, quarti, disegno):
    """disegna nell'origine, gira di «quarti» di giro e posa in (x, y, z)"""
    q = Pezzi()
    disegno(q)
    c, s = ((1, 0), (0, 1), (-1, 0), (0, -1))[quarti % 4]
    P.agg([(x + vx * c - vy * s, y + vx * s + vy * c, z + vz) for vx, vy, vz in q.v], q.f, q.liscia)


# ------------------------------------------------------------------ armi

def binato_127(P, x, y, z, lato):
    """127/40 binato scoperto, puntato al traverso, su tamburo con la sua vasca"""
    P.cil((x, y, BATTERIA), (x, y, z), 1.9, 1.7, 16)
    P.prisma(ovale(x, y, 2.75, 2.75, 16), z - .2, z, .04)
    P.muro(ovale(x, y, 2.7, 2.7, 16), z - .02, 1.05, .1, True)
    P.cil((x, y, z), (x, y, z + .4), 1.55, n=16)
    P.cil((x, y, z + .4), (x, y, z + 1.15), .9, .75, 12)
    P.box(x, y, z + 1.1, z + 1.4, 1.9, 2.2, .06)
    for s in (-1, 1):                                            # fiancate e seggiolini
        P.box(x, y + s * 1.0, z + 1.35, z + 2.4, 1.1, .2, .06)
        P.box(x - lato * .3, y + s * 1.55, z + 1.2, z + 1.55, .5, .5, .05)
        P.cil((x - lato * .3, y + s * 1.2, z + 1.9), (x - lato * .3, y + s * 1.45, z + 1.9), .34, n=10)
    d = Vector((lato * math.cos(.24), 0, math.sin(.24)))
    for oy in (-.45, .45):
        a = Vector((x + lato * .1, y + oy, z + 1.95))
        P.cil(a - d * 1.0, a + d * .35, .3, .27, 10)             # culatta
        P.cil(a + d * .35, a + d * 1.9, .2, .17, 10)
        P.cil(a + d * 1.9, a + d * 4.3, .14, .1, 10)
        P.cil(a + d * 4.2, a + d * 4.4, .14, n=8)


def binata_25(P, x, y, z, dx, dy):
    """mitragliera da 25 mm binata nella sua vasca"""
    d = Vector((dx, dy, 0)).normalized()
    n = Vector((-d.y, d.x, 0))
    P.muro(ovale(x, y, 1.45, 1.45, 10), z, .85, .1, True)
    P.cil((x, y, z), (x, y, z + .8), .45, .35, 8)
    P.box(x, y, z + .75, z + 1.15, .8, .8, .05)
    for s in (-1, 1):
        a = Vector((x, y, z + 1.3)) + n * s * .22 - d * .45
        b = a + d * math.cos(.55) * 2.3 + Vector((0, 0, math.sin(.55) * 2.3))
        P.asta(a, b, .055, 5)
        P.cil(a.lerp(b, .25), a.lerp(b, .25) + Vector((0, 0, .4)), .09, n=6)     # caricatore
        q = Vector((x, y, 0)) + n * s * .65 - d * .2
        P.box(q.x, q.y, z + .9, z + 1.1, .32, .32, 0)


def casamatta(P, s, y, verso):
    """152 mm in casamatta nel fianco della tuga; «verso» +1 brandeggia a prua, -1 a poppa"""
    w = float(np.interp(y, *zip(*FIANCO)))
    z0 = coperta(y) + .35
    P.prisma(specchia([(w - .5, y - 1.8), (w + .55, y - 1.15), (w + .55, y + 1.15), (w - .5, y + 1.8)], s), z0, 8.75, .08)
    P.prisma(specchia([(w - .5, y - 2.0), (w + .75, y - 1.25), (w + .75, y + 1.25), (w - .5, y + 2.0)], s), 8.65, 8.95, .05)
    z = 7.55
    P.cil((s * (w + .3), y, z), (s * (w + 1.0), y, z), .78, .52, 12)        # scudo tondo
    d = Vector((s * math.cos(.55), verso * math.sin(.55), .03)).normalized()
    a = Vector((s * (w + .75), y, z))
    P.cil(a, a + d * 1.3, .23, .19, 8)
    P.cil(a + d * 1.3, a + d * 3.1, .16, .12, 8)
    P.cil(a + d * 3.0, a + d * 3.2, .16, n=8)


def torre(P, lunga):
    """torre binata da 356: perno nell'origine, canne verso +y fino a «lunga»"""
    sotto = [(3.6, 5.5), (-3.6, 5.5), (-5.9, 2.8), (-5.9, -5.3), (-4.6, -7.1), (4.6, -7.1), (5.9, -5.3), (5.9, 2.8)]
    sopra = [(2.9, 2.5), (-2.9, 2.5), (-4.8, .7), (-4.8, -5.2), (-3.8, -6.7), (3.8, -6.7), (4.8, -5.2), (4.8, .7)]
    P.cil((0, 0, 0), (0, 0, .42), 5.55, n=32)
    P.prisma(sotto, .4, 2.35, .12)
    P.prisma(sotto, 2.35, 4.05, .1, sopra)
    for s in (-1, 1):
        P.box(s * 2.9, -.2, 4.0, 4.5, 1.0, 1.4, .14)               # cuffie dei puntatori
        P.box(s * 6.0, -4.4, 2.3, 3.35, 1.45, 1.7, .2)             # orecchie del telemetro
        P.cil((s * 6.7, -4.4, 2.82), (s * 6.85, -4.4, 2.82), .34, n=12)
        P.box(s * 5.93, .3, .7, 2.0, .12, .9, .03)                 # portelli
        for i in range(6):                                         # scaletta sul fianco di poppa
            P.box(s * 5.93, -2.8 + i * .02, .7 + i * .4, .76 + i * .4, .1, .6, 0)
    for x, y in ((0, -.6), (-1.6, -4.6), (1.6, -4.6)):
        P.prisma(ovale(x, y, .8, .8, 8), 4.02, 4.28, .05)
    P.prisma(ovale(0, -2.8, .35, .35, 8), 4.0, 4.55, .03)
    P.asta((-3.6, -6.3, 4.1), (3.6, -6.3, 4.1), .05, 4)
    for x in (-1.75, 1.75):
        P.box(x, 5.45, 1.25, 3.05, 1.75, .55, .16)                 # portelloni delle canne
        P.cil((x, 5.5, 2.15), (x, 7.2, 2.22), .82, .52, 12)        # cuffie di tela
        P.cil((x, 7.0, 2.22), (x, 12.0, 2.35), .46, .39, 14)
        P.cil((x, 12.0, 2.35), (x, lunga - .45, 2.7), .39, .26, 14)
        P.cil((x, lunga - .45, 2.7), (x, lunga, 2.71), .32, n=14)


# ------------------------------------------------------------------ sopra la coperta

def livello(P, x, y0, y1, z0, z1, avanti=1.6, dietro=.8, smusso=.12):
    P.prisma(smussata(x, y0, y1, avanti, dietro), z0, z1, smusso)


def ballatoio(P, x, y0, y1, z, avanti=2.2, dietro=1.0, parapetto=1.05):
    piattaforma(P, smussata(x, y0, y1, avanti, dietro), z, parapetto)


def pagoda(P):
    """l'albero di prua a castello: piani sovrapposti, ballatoi, telemetro in cima"""
    livello(P, 6.2, -1.0, 21.0, BATTERIA, 13.0, 2.6, .8)
    ballatoio(P, 8.2, 2.0, 22.6, 13.2, 3.4)
    livello(P, 4.8, -1.8, 18.0, 13.0, 17.5, 2.2, .8)
    ballatoio(P, 5.8, 5.0, 23.0, 17.7, 3.2)
    livello(P, 3.9, -2.2, 13.0, 17.5, 23.5, 1.8, .7)
    ballatoio(P, 6.8, -4.0, 13.0, 23.7, 2.6, 1.6)
    livello(P, 3.2, -1.8, 10.2, 23.5, 28.8)
    ballatoio(P, 7.0, -4.8, 11.6, 29.0, 2.8, 1.8)
    livello(P, 3.5, -2.6, 9.4, 29.0, 33.4)
    ballatoio(P, 6.4, -4.6, 11.8, 33.6, 2.6, 1.6)
    livello(P, 4.5, -2.6, 10.8, 33.6, 37.0, 2.0, 1.0, .1)       # plancia di navigazione
    for z, h in ((35.55, .12), (36.45, .2)):                    # davanzale e visiera dei finestrini
        livello(P, 4.68, -.5, 11.0, z, z + h, 2.05, .1, .03)
    for x in (-2.4, -1.6, -.8, 0, .8, 1.6, 2.4):
        P.box(x, 10.82, 35.66, 36.46, .09, .1, 0)
    for s in (-1, 1):
        for y in (1.0, 2.6, 4.2, 5.8, 7.4):
            P.box(s * 4.52, y, 35.66, 36.46, .1, .09, 0)
    ballatoio(P, 5.4, -3.6, 10.6, 37.0, 2.2, 1.2, .85)          # sotto il punto di vista, a 38 m
    P.prisma(ovale(0, 3.2, 2.5, 2.9, 16), 37.0, 40.0, .1)
    piattaforma(P, ovale(0, 3.2, 3.4, 3.8, 16), 40.2, .7)
    P.cil((0, 3.2, 40.2), (0, 3.2, 41.2), 1.5, 1.35, 16)
    P.prisma(smussata(1.9, 1.3, 5.3, .7, .5), 41.2, 42.6, .12)
    P.cil((-5.0, 3.2, 41.85), (5.0, 3.2, 41.85), .42, n=12)     # telemetro da 10 m
    for s in (-1, 1):
        P.box(s * 5.0, 3.2, 41.4, 42.3, .55, 1.0, .1)
    P.prisma(ovale(0, 3.2, 1.15, 1.15, 12), 42.6, 43.2, .08)
    P.cil((0, 3.2, 43.2), (0, 3.2, 44.6), .18, .1, 8)
    for s in (-1, 1):
        for z, x, y in ((23.7, 5.2, 3.0), (29.0, 5.3, 4.5)):    # direttori antiaerei e binocoli sui ballatoi
            direttore(P, s * x, y, z, .9, 1.25)
        for y in (-2.4, 8.0):
            P.cil((s * 5.4, y, 33.6), (s * 5.4, y, 34.8), .12, n=6)
            P.cil((s * 5.15, y, 34.95), (s * 5.65, y, 34.95), .34, n=10)
        for a, b in (((6.0, 9.0, 29.0), (3.4, 8.4, 24.6)), ((6.0, -2.8, 29.0), (3.4, -1.4, 24.8)),
                     ((5.4, 9.6, 33.6), (3.4, 8.8, 30.2)), ((5.6, 9.0, 23.7), (3.9, 8.6, 19.8)),
                     ((5.4, -2.6, 33.6), (3.5, -2.2, 30.4)), ((6.2, -2.4, 23.7), (3.9, -1.8, 19.6))):
            P.asta((s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), .13, 6)
        P.cil((s * 4.4, -1.5, 13.0), (s * 2.6, -3.2, 33.4), .3, .24, 8)    # le gambe dietro
        for x, y, z0, z1 in ((3.35, 4.0, 23.7, 28.6), (3.65, 5.5, 29.2, 33.2), (4.05, 8.0, 17.7, 23.3)):
            P.asta((s * x, y, z0), (s * x, y, z1), .09, 6)                  # tubi portavoce
            P.box(s * (x - .05), y - 2.4, z0, z0 + 1.9, .1, .8, .03)       # porte
        cassette(P, s * 4.4, 0.0, 29.0, 3)
        scala(P, s * 7.0, 3.0, BATTERIA, 8.0, 13.2, .7)
        scala(P, s * 4.6, 2.5, 17.7, 6.5, 23.5, .7)
        ringhiera(P, [(s * 8.0, 4.0, 13.18), (s * 8.0, 16.0, 13.18)], 2.4)
    direttore(P, 0, 19.6, 17.7, 2.3, 2.1)                         # direttore dei 152 sul davanti
    for y in (13.4,):
        P.prisma(ovale(0, y, 1.6, 1.6, 12), 17.6, 19.4, .1)
    albero(P, 0, -3.9, 33.6, 49.5, 46.0, 4.0)


def fumaioli_e_centro(P):
    """i due fumaioli, il ballatoio dei proiettori, i 127, le lance e le gru delle lance"""
    livello(P, 5.0, -25.0, -1.5, BATTERIA, 12.6, 1.6, 1.6, .1)
    fumaiolo(P, -7.6, 12.6, 27.6, 2.7, 3.5)
    fumaiolo(P, -19.6, 12.6, 26.0, 2.25, 2.9)
    for z, x in ((17.2, 5.6),):                                  # ballatoio attorno ai fumaioli
        for s in (-1, 1):
            P.prisma(specchia([(2.5, -24.5), (x, -23.0), (x, -4.0), (2.5, -2.5)], s), z - .2, z, .04)
            P.muro(specchia([(2.5, -24.5), (x, -23.0), (x, -4.0), (2.5, -2.5)], s), z - .02, 1.0, .1)
            P.box(0, -13.6, z - .2, z, 5.2, 4.4, .04)
            for y in (-23.0, -13.6, -4.0):
                P.cil((s * 4.8, y, 12.6 if abs(y) < 25 else BATTERIA), (s * 4.8, y, z - .1), .2, n=8)
                P.asta((s * 4.8, y, 14.2), (s * 2.6, y, z - .1), .1, 4)
            for y in (-11.8, -15.4):
                proiettore(P, s * 4.2, y, z, s)
            direttore(P, s * 4.0, -22.4, z, 1.0, 1.2)
    for s in (-1, 1):
        for y in (-14.2, -27.0):
            binato_127(P, s * 9.6, y, 11.4, s)
            cassette(P, s * 6.1, y - 1.2, BATTERIA, 4)
        lancia(P, s * 7.7, -3.4, BATTERIA, 8.6, 2.2)
        lancia(P, s * 10.5, -3.0, BATTERIA, 7.4, 1.9)
        binata_25(P, s * 9.6, 9.0, BATTERIA, s, .3)
        binata_25(P, s * 4.3, -3.6, 17.2, s, -.2)
        P.cil((s * 11.6, -9.2, BATTERIA), (s * 11.6, -9.2, 14.0), .35, .28, 10)     # gru delle lance
        P.asta((s * 11.6, -9.2, 13.6), (s * 9.4, -1.6, 17.6), .17, 8)
        P.asta((s * 11.6, -9.2, 14.0), (s * 9.4, -1.6, 17.6), .035)
        P.asta((s * 9.4, -1.6, 17.6), (s * 9.4, -1.6, 12.0), .03)
        for y in (-2.6, 4.0, 11.0):                                # maniche a vento
            x = 8.0 if y > 0 else 5.8
            if y > 0:
                P.cil((s * x, y, BATTERIA), (s * x, y, 10.5), .42, .38, 10)
                P.cil((s * x, y, 10.5), (s * x, y + .45, 11.0), .42, .58, 10)


def tuga_e_casematte(P):
    """la tuga larga dei 152 e il suo tetto"""
    pianta = [(w, y) for y, w in FIANCO] + [(-w, y) for y, w in FIANCO[::-1]]
    P.prisma(pianta, 5.3, BATTERIA, .14)
    for s in (-1, 1):
        for i, y in enumerate((15.5, 8.6, 1.7, -5.2, -12.1, -19.0, -25.9)):
            casamatta(P, s, y, 1 if i < 3 else -1)
        ringhiera(P, [(s * (w - .25), y, BATTERIA - .03) for y, w in FIANCO], 2.6)
        scala(P, s * 3.4, 28.2, coperta(28.2), 23.8, BATTERIA)
        scala(P, s * 8.8, -44.0, coperta(-44.0), -39.4, BATTERIA)


def aviazione(P):
    """due idrovolanti sul ponte di batteria a poppavia, catapulta e gru all'estrema poppa"""
    for s in (-1, 1):
        y = -34.6
        for dy in (-.6, .6):                                       # rotaie e carrello
            P.box(s * 7.9, y + dy, BATTERIA - .02, BATTERIA + .14, 8.0, .18, .03)
        P.box(s * 7.9, y, BATTERIA + .12, BATTERIA + .45, 2.6, 1.6, .06)
        girato(P, s * 7.9, y, BATTERIA + .45, -s, lambda q: seagull(q, 0, 0, 0))
    y0, y1, yc = -109.0, -90.5, -99.8
    base = coperta(yc)
    P.cil((0, yc, base - .1), (0, yc, base + .9), 1.6, 1.4, 16)
    for dx in (-.6, .6):
        P.box(dx, (y0 + y1) / 2, base + .85, base + 1.05, .22, y1 - y0, .04)
        P.box(dx, (y0 + y1) / 2, base + 1.75, base + 1.95, .22, y1 - y0, .04)
    n = 12
    passo = (y1 - y0) / n
    for i in range(n + 1):
        y = y0 + i * passo
        for dx in (-.6, .6):
            P.asta((dx, y, base + 1.0), (dx, y, base + 1.8), .07, 4)
            if i < n:
                P.asta((dx, y, base + 1.0), (dx, y + passo, base + 1.8), .055)
        P.box(0, y, base + 1.78, base + 1.92, 1.3, .16, 0)
    P.box(0, yc, base + 1.95, base + 2.3, 1.6, 2.6, .06)
    girato(P, 0, yc, base + 2.3, 2, lambda q: seagull(q, 0, 0, 0))
    b = coperta(-93.0)
    P.cil((4.9, -93.0, b - .1), (4.9, -93.0, b + 6.0), .45, .3, 12)
    P.asta((4.9, -93.0, b + 2.0), (2.4, -100.0, b + 8.4), .2, 8)
    P.asta((4.9, -93.0, b + 6.0), (2.4, -100.0, b + 8.4), .04)
    P.asta((2.4, -100.0, b + 8.4), (2.4, -100.0, b + 4.6), .03)


def poppiera(P):
    """sovrastruttura di poppa: telemetro, albero maestro a treppiede col suo picco"""
    livello(P, 3.4, -39.4, -26.5, BATTERIA, 13.5, 1.4, 1.2, .12)
    ballatoio(P, 4.1, -39.4, -26.0, 13.7, 1.6, 1.4)
    livello(P, 2.6, -39.0, -32.5, 13.5, 18.0, 1.0, .9)
    ballatoio(P, 3.7, -40.8, -31.0, 18.2, 1.6, 1.6)
    direttore(P, 0, -37.0, 18.2, 2.6, 2.3)
    albero(P, 0, -30.4, 13.5, 49.8, 38.0, 7.0, 0.0, (3.2, -25.8, 34.0))
    piattaforma(P, ovale(0, -30.4, 2.3, 2.6, 12), 34.0, .9)
    P.asta((-4.2, -30.4, 44.0), (4.2, -30.4, 44.0), .07, 4)
    P.asta((0, -30.6, 23.0), (0, -40.5, 31.0), .17, 6)          # picco
    P.asta((0, -30.6, 36.0), (0, -40.5, 31.0), .03)
    for s in (-1, 1):
        binata_25(P, s * 2.9, -28.2, 13.7, s, -.2)
        P.asta((s * 3.5, -40.0, 18.0), (s * 2.4, -38.8, 14.0), .12, 6)
        scala(P, s * 3.0, -24.6, BATTERIA, -27.6, 13.7, .7)
        for y in (-37.0, -31.0):
            P.box(s * 3.42, y, BATTERIA, BATTERIA + 2.0, .1, .9, .03)


def ponti(P, torri, prua):
    for t in torri:                                             # barbette
        x, y = t['perno']
        base = coperta(y) - .15
        P.cil((x, y, base), (x, y, t['z'][0]), 5.35, n=36)
        P.cil((x, y, base), (x, y, base + .3), 5.7, n=36)
    P.cil((0, 110.0, coperta(110) - .1), (0, 111.0, 14.6), .12, .06, 6)        # asta di prua e di poppa
    P.cil((0, -109.8, 4.0), (0, -111.4, 11.0), .12, .06, 6)
    P.muro([(-5.0, 74.0), (0, 78.6), (5.0, 74.0)], coperta(75) - .1, .95, .16)         # frangiflutti
    for s in (-1, 1):
        ancora(P, s * (prua + .05), 99.0, 7.3, s)
        argano(P, s * 1.5, 86.0, coperta(86) - .05)
        for y in (87.2, 89.0, 90.8, 92.6, 94.4, 96.2, 98.0):    # catene
            P.box(s * (1.5 - (y - 87) * .07), y + .1, coperta(y) - .02, coperta(y) + .12, .3, 1.9, 0)
        P.cil((s * .7, 99.2, coperta(99) - .1), (s * .7, 99.2, coperta(99) + .3), .5, n=10)
        for y, x in ((104.0, .7), (93.0, 2.1), (68.0, 5.5), (36.0, 9.4), (-56.0, 9.6), (-76.0, 8.0), (-101.0, 4.4)):
            bitta(P, s * x, y, coperta(y) - .03)
        binata_25(P, s * 5.2, -76.0, coperta(-76) - .05, s, -.3)
        for x, y in ((2.6, 66.0), (3.0, 82.0), (6.4, -58.0), (3.4, -84.0)):     # boccaporti
            P.box(s * x, y, coperta(y) - .1, coperta(y) + .45, 1.3, 1.7, .12)
        for x, y in ((4.6, 60.0), (8.4, 24.0), (10.6, -48.0), (6.8, -70.0)):    # funghi di ventilazione
            P.cil((s * x, y, coperta(y) - .1), (s * x, y, coperta(y) + .8), .28, n=8)
            P.cil((s * x, y, coperta(y) + .75), (s * x, y, coperta(y) + 1.05), .55, .3, 10)
    argano(P, 0, -86.0, coperta(-86) - .05)


# ------------------------------------------------------------------ tutto insieme

def costruisci(originale, ricetta=RICETTA):
    r = json.load(open(ricetta, encoding='utf-8'))
    bvh = leggi_originale(originale, r)
    P = Pezzi()
    v, f = scafo(bvh, LINEE, STAZIONI, coperta, -9.4)
    v = carena(v)
    P.agg(v, f, True)
    orlo = [p for p in v if p[0] > 0]
    ponti(P, r['torri'], mezza(bvh, 99.0, 7.3))
    tuga_e_casematte(P)
    pagoda(P)
    fumaioli_e_centro(P)
    poppiera(P)
    aviazione(P)
    ringhiere(P, orlo, coperta, ((-110.6, 111.3),))
    nave = P.oggetto('Scafo')
    return nave, monta_torri(r['torri'], torre)


if __name__ == '__main__':
    esegui(costruisci, RICETTA)
