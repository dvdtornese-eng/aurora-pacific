"""L'incrociatore classe Mogami ridisegnato netto (1942, cinque torri binate da 203 mm).

Dell'originale restano le linee dello scafo, lette sezione per sezione; il resto è modellato sulle misure e sul profilo
della classe: plancia compatta a fronte tonda, fumaiolo unico largo e inclinato, due alberi a treppiede, ponte degli
idrovolanti con le catapulte, lanciasiluri, quattro impianti binati da 127 e mitragliere da 25.
"""
import json
import os
import sys

import numpy as np
import bpy                                                             # prima di mathutils: è lui che lo porta
from mathutils import Vector

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from pezzi import *                                                    # noqa: E402,F403
from haruna import BATTERIA, ballatoio, binata_25, binato_127, girato, livello   # noqa: E402

RICETTA = os.path.join(QUI, '..', 'ricette', 'mogami.json')
LINEE = [-5.9, -5.4, -4.2, -2.8, -1.4, 0.0, 1.4, 2.8]
STAZIONI = [-100.2, -99, -97.5, -95, -91, -86, -80, -72, -64, -56, -48, -40, -32, -24, -16, -8, 0, 8, 16, 24, 32, 40, 48,
            56, 62, 68, 74, 80, 85, 90, 94, 97, 99, 100.2]


def coperta(y, dopo=True):
    """quota del ponte scoperto: poppa bassa, centro piano, prora che sale (sotto gli 8,6 m resta del colore di coperta)"""
    return float(np.interp(y, [-100.2, -90, -70, -52, -36, -20, 40, 55, 62, 70, 85, 100.2],
                           [4.4, 4.5, 4.8, 5.3, 5.9, 6.3, 6.3, 6.45, 6.65, 7.2, 8.05, 8.6]))


def liscia(v):
    """dove il ponte dell'originale è più basso di quello nuovo il raggio va a vuoto: l'orlo non si stringe mai salendo,
    e lungo la nave i fianchi non ondeggiano"""
    g = np.array(v).reshape(2, len(STAZIONI), -1, 3)
    w = np.maximum.accumulate(g[0, :, :, 0], axis=1)
    for _ in range(2):
        w[1:-1] = (w[:-2] + 2 * w[1:-1] + w[2:]) / 4
    g[0, :, :, 0], g[1, :, :, 0] = w, -w
    return [tuple(float(c) for c in p) for p in g.reshape(-1, 3)]


def fronte_tonda(x, y0, y1, muso=2.8):
    """pianta della plancia: fianchi dritti, prua tonda"""
    return [(x, y0), (x, y1 - muso), (x * .78, y1 - muso * .4), (x * .34, y1), (-x * .34, y1), (-x * .78, y1 - muso * .4),
            (-x, y1 - muso), (-x, y0)]


def plancia(P):
    P.prisma(fronte_tonda(4.4, 7.0, 22.6), 8.0, 11.6, .12)
    piattaforma(P, fronte_tonda(5.4, 6.6, 23.2, 3.2), 11.8)
    P.prisma(fronte_tonda(3.9, 8.0, 21.6), 11.7, 14.9, .12)
    piattaforma(P, fronte_tonda(5.0, 7.6, 22.2, 3.2), 15.0)
    P.prisma(fronte_tonda(3.4, 9.0, 20.8), 14.9, 18.2, .1)
    for z, h in ((16.55, .1), (17.4, .2)):                       # davanzale e visiera dei finestrini
        P.prisma(fronte_tonda(3.56, 14.0, 20.98), z, z + h, .03)
    for x in (-2.2, -1.2, -.4, .4, 1.2, 2.2):                    # montanti
        yf = 20.8 - max(0, abs(x) - 1.16) * .75
        P.box(x, yf + .03, 16.65, 17.42, .09, .09, 0)
    piattaforma(P, fronte_tonda(4.3, 9.0, 21.4), 18.4)
    direttore(P, 0, 15.6, 18.4, 3.4, 2.5)
    P.prisma(ovale(0, 10.8, 1.5, 1.7, 14), 18.4, 21.4, .08)      # torretta col telemetro alto
    piattaforma(P, ovale(0, 10.8, 2.3, 2.4, 14), 21.5, .8)
    direttore(P, 0, 10.8, 21.5, 2.2, 1.6)
    for s in (-1, 1):
        direttore(P, s * 3.4, 11.0, 15.0, 1.2, 1.3)
        P.box(s * 4.5, 18.0, 12.0, 13.3, 1.0, 1.7, .2)           # ali: vedette
        P.asta((s * 4.6, 21.0, 11.7), (s * 3.4, 20.4, 9.0), .13, 6)
        P.asta((s * 4.4, 20.0, 14.9), (s * 3.2, 19.4, 12.6), .12, 6)
        scala(P, s * 4.75, 3.0, 8.0, 7.0, 11.8, .7)
        ringhiera(P, [(s * 4.35, 8.0, 11.78), (s * 4.35, 19.5, 11.78)], 2.2)
        for y in (9.0, 13.6):
            P.box(s * 4.44, y, 8.05, 10.05, .1, .9, .03)         # porte
        proiettore(P, s * 4.3, 8.6, 15.0, s)
        binata_25(P, s * 5.6, 24.2, coperta(24) - .05, s, .4)
    albero(P, 0, 7.4, 11.6, 34.0, 28.0, 5.2, -1.2, (2.4, 4.0, 24.0))
    piattaforma(P, ovale(0, 6.9, 1.6, 1.6, 10), 25.0, .9)


def fumaiolo_e_centro(P):
    livello(P, 5.8, -21.0, 24.0, 6.15, 8.1, 1.2, .8, .1)         # tuga sul ponte
    ringhiera(P, [(5.65, -20.6, 8.08), (5.65, 6.0, 8.08)])
    ringhiera(P, [(-5.65, -20.6, 8.08), (-5.65, 6.0, 8.08)])
    livello(P, 3.9, -14.0, 5.0, 8.1, 11.4, 1.2, .8, .1)          # cofano delle caldaie
    # due condotte che salgono inclinate e si uniscono nel fumaiolo unico
    P.prisma(ovale(0, -.4, 2.3, 2.9), 11.4, 14.6, .04, ovale(0, -3.4, 2.4, 3.0))
    P.prisma(ovale(0, -7.6, 2.6, 4.0), 11.4, 14.6, .04, ovale(0, -6.6, 2.6, 4.6))
    P.prisma(ovale(0, -5.4, 2.7, 5.3), 14.5, 19.4, .04, ovale(0, -9.0, 2.35, 3.7))
    P.prisma(ovale(0, -9.1, 2.55, 3.95), 19.3, 19.75, .05)
    P.muro(ovale(0, -9.1, 2.25, 3.55), 19.72, .5, .14, True)
    for z, y, ry in ((15.9, -6.4, 4.95), (17.7, -7.8, 4.3)):
        P.prisma(ovale(0, y, 2.66, ry), z, z + .18, .03)
    for x in (-.7, 0, .7):                                       # griglia in cima
        P.asta((x, -12.2, 20.15), (x, -6.0, 20.15), .07, 4)
    for x in (-.55, .55):                                        # tubi di scarico sul lato poppiero
        P.asta((x, -11.9, 11.6), (x, -12.95, 20.0), .15, 8)
    for s in (-1, 1):
        for y in (-2.0, -16.0):                                  # i 127 sono dove il gioco fa partire i colpi
            x = s * 7.6
            P.cil((x, y, coperta(y) - .1), (x, y, 7.4), 1.9, 1.7, 16)
            girato(P, x, y, 7.4 - (BATTERIA + .3), 1 if y > -9 else 3,   # a riposo lungo la nave
                   lambda q: binato_127(q, 0, 0, BATTERIA + .3, 1))
            cassette(P, s * 5.1, y - 3.6, 8.1, 3)
        piattaforma(P, rett(s * 3.6, -3.2, 2.8, 3.2), 14.0, 0)    # proiettori ai fianchi del fumaiolo
        proiettore(P, s * 3.9, -3.2, 14.0, s)
        P.asta((s * 4.6, -3.2, 13.9), (s * 3.6, -3.2, 8.1), .14, 6)
        lancia(P, s * 4.4, -9.2, 8.15, 8.4, 2.2)
        binata_25(P, s * 4.6, 3.6, 11.4, s, .1)
        P.muro(ovale(s * 4.6, 3.6, 1.5, 1.5, 10), 11.2, .25, .1, True)
        P.asta((s * 4.6, 3.6, 11.2), (s * 4.6, 3.6, 8.1), .18, 8)
        scala(P, s * 2.8, -18.6, 8.1, -14.0, 11.4, .7)
        for y in (-12.0, -4.0, 2.0):
            P.box(s * 5.83, y, 6.3, 8.0, .1, .9, .03)


def ponte_aerei(P):
    """ponte degli idrovolanti a poppavia dell'albero maestro, catapulte ai lati, lanciasiluri sotto"""
    z = 8.3
    P.prisma(smussata(8.4, -37.6, -21.4, .6, .6), z - .3, z, .05)
    for s in (-1, 1):
        for y in (-36.4, -30.2, -23.0):
            P.cil((s * 7.9, y, coperta(y) - .1), (s * 7.9, y, z - .25), .22, n=8)
        for dx in (-.55, .55):                                   # rotaie della catapulta e carrello
            P.box(s * 6.6 + dx, -29.5, z, z + .2, .2, 15.4, .03)
            P.box(s * 6.6 + dx, -29.5, z + .75, z + .95, .2, 15.4, .03)
        for i in range(10):
            y = -37.0 + i * 1.66
            for dx in (-.55, .55):
                P.asta((s * 6.6 + dx, y, z + .15), (s * 6.6 + dx, y, z + .8), .06, 4)
                P.asta((s * 6.6 + dx, y, z + .15), (s * 6.6 + dx, y + 1.66, z + .8), .05)
        P.box(s * 6.6, -29.0, z + .95, z + 1.25, 1.5, 2.4, .05)
        seagull(P, s * 6.6, -29.2, z + 1.25, piegate=True)
        for x in (2.2, 4.0):                                     # binari di manovra sul ponte
            P.box(s * x, -29.5, z - .02, z + .09, .14, 14.0, 0)
        ringhiera(P, [(s * 8.25, -37.0, z - .03), (s * 8.25, -22.0, z - .03)])
        # lanciasiluri tripli sotto il ponte
        base = coperta(-30)
        P.cil((s * 7.0, -30.0, base - .1), (s * 7.0, -30.0, base + .7), 1.3, 1.2, 14)
        for dx in (-.75, 0, .75):
            P.cil((s * 7.0 + dx, -34.2, base + 1.05), (s * 7.0 + dx, -26.0, base + 1.05), .36, n=12)
        P.box(s * 7.0, -28.6, base + 1.3, base + 1.75, 2.3, 1.6, .15)
    livello(P, 3.2, -36.0, -23.0, coperta(-30) - .1, z - .25, .8, .6, .08)


def poppiera(P):
    albero(P, 0, -25.6, 8.3, 31.0, 26.5, 4.8, -.8, (2.6, -21.6, 20.0))
    piattaforma(P, ovale(0, -25.8, 1.7, 1.9, 10), 17.0, .9)
    direttore(P, 0, -25.8, 17.0, 1.6, 1.3)
    P.asta((0, -25.8, 12.0), (0, -36.5, 20.0), .15, 6)           # picco di carico
    P.asta((0, -26.0, 24.0), (0, -36.5, 20.0), .03)
    P.asta((0, -36.5, 20.0), (0, -36.5, 12.5), .03)
    for s in (-1, 1):
        binata_25(P, s * 3.4, -22.6, 8.3, s, -.2)


def ponti(P, torri, prua):
    for t in torri:                                             # barbette
        x, y = t['perno']
        base = coperta(y) - .15
        if t['z'][0] - coperta(y) < .6:                         # torre a filo di coperta: ha già il suo collare
            continue
        P.cil((x, y, base), (x, y, t['z'][0]), 3.05, n=28)
        P.cil((x, y, base), (x, y, base + .3), 3.35, n=28)
    P.cil((0, 99.4, coperta(99) - .1), (0, 100.3, 12.6), .1, .05, 6)           # aste di prua e di poppa
    P.cil((0, -99.0, 4.3), (0, -100.4, 9.6), .1, .05, 6)
    P.muro([(-4.6, 74.0), (0, 78.0), (4.6, 74.0)], coperta(76) - .1, .9, .15)          # frangiflutti
    for s in (-1, 1):
        ancora(P, s * (prua + .05), 89.0, 6.2, s)
        argano(P, s * 1.3, 80.0, coperta(80) - .05)
        for y in (81.2, 82.9, 84.6, 86.3, 88.0, 89.7):          # catene
            P.box(s * (1.3 - (y - 81) * .06), y + .1, coperta(y) - .02, coperta(y) + .12, .28, 1.75, 0)
        for y, x in ((92.0, .9), (83.0, 2.6), (68.0, 5.4), (38.0, 8.4), (-50.0, 8.2), (-70.0, 6.8), (-90.0, 4.0)):
            bitta(P, s * x, y, coperta(y) - .03)
        for x, y in ((5.8, 36.0), (6.4, -48.0), (5.2, -68.0), (3.6, -78.0)):
            binata_25(P, s * x, y, coperta(y) - .05, s, .25 if y > 0 else -.25)
        for x, y in ((2.4, 68.0), (2.6, -68.0), (3.0, -82.0), (6.6, 52.0)):     # boccaporti
            P.box(s * x, y, coperta(y) - .1, coperta(y) + .45, 1.3, 1.7, .12)
        for x, y in ((4.6, 56.0), (7.6, 27.0), (8.2, -40.0), (6.4, -56.0)):     # funghi di ventilazione
            P.cil((s * x, y, coperta(y) - .1), (s * x, y, coperta(y) + .8), .28, n=8)
            P.cil((s * x, y, coperta(y) + .75), (s * x, y, coperta(y) + 1.05), .55, .3, 10)
    argano(P, 0, -80.0, coperta(-80) - .05)


def torre(P, lunga):
    """torre binata giapponese da 203: perno nell'origine, canne verso +y"""
    lunga = min(lunga, 12.6)
    sotto = [(2.0, 3.3), (-2.0, 3.3), (-3.1, 1.5), (-3.1, -3.0), (-2.3, -3.9), (2.3, -3.9), (3.1, -3.0), (3.1, 1.5)]
    sopra = [(1.7, 2.5), (-1.7, 2.5), (-2.75, 1.1), (-2.75, -2.9), (-2.05, -3.7), (2.05, -3.7), (2.75, -2.9), (2.75, 1.1)]
    P.cil((0, 0, 0), (0, 0, .36), 3.0, n=28)
    P.prisma(sotto, .34, 2.5, .1, sopra)
    P.prisma(ovale(0, -1.8, 1.0, 1.0, 8), 2.45, 2.75, .06)
    for s in (-1, 1):
        P.box(s * 1.7, .9, 2.45, 2.85, .6, 1.0, .1)             # cuffie dei puntatori
        P.box(s * 3.35, -2.4, 1.2, 2.0, .8, 1.0, .14)           # telemetro
        P.box(s * 3.12, -.2, .65, 2.0, .1, .9, .03)             # portelli
    for x in (-1.0, 1.0):
        P.box(x, 3.15, .8, 1.95, .9, .6, .12)
        P.cil((x, 3.1, 1.35), (x, 4.5, 1.39), .5, .3, 12)
        P.cil((x, 4.4, 1.39), (x, lunga - .3, 1.55), .26, .15, 12)
        P.cil((x, lunga - .3, 1.55), (x, lunga, 1.56), .2, n=12)


# ------------------------------------------------------------------ tutto insieme

def costruisci(originale, ricetta=RICETTA):
    r = json.load(open(ricetta, encoding='utf-8'))
    bvh = leggi_originale(originale, r)
    P = Pezzi()
    v, f = scafo(bvh, LINEE, STAZIONI, coperta, -5.6)
    v = liscia(v)
    P.agg(v, f, True)
    orlo = [p for p in v if p[0] > 0]
    ponti(P, r['torri'], mezza(bvh, 89.0, 6.2))
    plancia(P)
    fumaiolo_e_centro(P)
    ponte_aerei(P)
    poppiera(P)
    ringhiere(P, orlo, coperta, ((-100.2, 100.2),))
    nave = P.oggetto('Scafo')
    return nave, monta_torri(r['torri'], torre)


if __name__ == '__main__':
    esegui(costruisci, RICETTA)
