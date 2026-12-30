"""Incrociatore classe New Orleans (1942): scafo ripulito e tutto ciò che sta sopra la coperta rimodellato netto.

  blender -b --factory-startup -P rifatti/minneapolis.py -- --originale minneapolis.glb [--esci nave.blend]

Da un altro script: scafo, torri = costruisci(originale) → «Scafo» e «Torre_1»..«Torre_3» (origine sul perno della ricetta).
Servono solo bpy e numpy (e pezzi.py). Metri: x destra, y prua, z alto, z=0 linea d'acqua.
Dell'originale restano le linee dello scafo, misurate sezione per sezione; il resto è disegnato qui.
Ci sono pezzi sotto il metro (candelieri, mitragliere): per non perderli con «pulito» serve «briciole»: 0.2.
"""


import json
import os
import sys

from mathutils import Vector

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from pezzi import *                                                    # noqa: E402,F403
RICETTA = os.path.join(QUI, '..', 'ricette', 'minneapolis.json')


# ------------------------------------------------------------------ lo scafo

LINEE = [-5.86, -5.2, -4.2, -2.8, -1.2, 0.0, 1.2, 2.4, 3.6]
STAZIONI = [-88.8, -88.4, -87.6, -86.4, -84.8, -82.8, -80.4, -77.5, -74, -70, -65, -59, -53, -48, -44, -44, -40, -35, -30,
            -25, -20, -13.5, -13.5, -8, -1, 7, 15, 23, 30, 37, 44, 51, 58, 64, 69.5, 74.5, 79, 82.5, 85.5, 87.5, 88.8, 89.6]


def coperta(y, dopo=True):
    """quota del ponte scoperto: poppa bassa, un gradino, castello che sale verso prua"""
    if y < -44 or (y == -44 and not dopo):
        return 4.85
    if y < -13.5 or (y == -13.5 and not dopo):
        return float(np.interp(y, [-44, -13.5], [5.4, 5.9]))
    return float(np.interp(y, [-13.5, 44, 60, 68, 72, 80, 88, 89.6], [7.8, 7.85, 8.25, 8.55, 8.7, 9.05, 9.35, 9.45]))


# ------------------------------------------------------------------ sopra la coperta

def torre_di_plancia(P):
    P.prisma(smussata(4.5, 16.6, 30.6, 2.0, .8), 9.45, 13.4, .12)
    P.prisma(smussata(3.9, 17.6, 30.0, 1.8, .6), 13.4, 16.8, .12)
    piattaforma(P, smussata(5.4, 19.0, 30.6, 2.2, .8), 17.0)
    P.prisma(smussata(3.3, 18.4, 28.8, 1.5, .5), 17.0, 20.2, .12)
    piattaforma(P, smussata(5.6, 21.0, 30.2, 2.6, .8), 20.4)
    P.prisma(smussata(3.5, 20.0, 29.0, 1.7, .4), 20.4, 24.2, .1)
    for z, h in ((22.56, .1), (23.34, .2)):                      # davanzale e visiera dei finestrini
        P.prisma(smussata(3.66, 22.0, 29.18, 1.75, .1), z, z + h, .03)
    for x in (-2.6, -1.75, -.9, 0, .9, 1.75, 2.6):              # montanti dei finestrini
        yf = 29.0 - max(0, abs(x) - 1.8)
        P.box(x, yf + .04, 22.66, 23.36, .09, .1, 0)
    piattaforma(P, smussata(4.8, 18.6, 29.6, 2.2, .8), 24.4)
    direttore(P, 0, 25.6, 24.4, 3.4, 2.7)
    for s in (-1, 1):
        direttore(P, s * 3.1, 20.6, 24.4, 1.4, 1.5)
        P.box(s * 4.7, 24.6, 19.0, 20.3, 1.0, 1.6, .2)          # ali: stazioni di vedetta
        P.asta((s * 4.6, 29.2, 17.0), (s * 3.3, 28.4, 13.6), .12, 6)
        P.asta((s * 4.9, 29.4, 20.3), (s * 3.3, 28.2, 17.2), .12, 6)
        quadrinato(P, s * 5.9, 21.0, 13.4, s)
        piattaforma(P, rett(s * 5.6, 21.0, 4.0, 4.4), 13.4, 0)
        P.asta((s * 6.8, 21.0, 13.3), (s * 4.3, 21.0, 9.9), .2, 8)
    for s in (-1, 1):
        scala(P, s * 4.75, 15.6, 9.45, 18.8, 13.4, .7)
        scala(P, s * 4.3, 26.0, 17.0, 23.0, 20.3, .7)
        ringhiera(P, [(s * 4.35, 19.4, 13.38), (s * 4.35, 28.2, 13.38)], 2.2)
        for y in (22.0, 27.4):                                  # fanali da segnalazione
            P.cil((s * 4.9, y, 20.3), (s * 4.9, y, 21.5), .1, n=6)
            P.cil((s * 4.75, y, 21.75), (s * 5.25, y, 21.75), .32, n=10)
        cassette(P, s * 2.9, 17.4, 20.3, 2)
    for x, y in ((-3.94, 22.0), (3.94, 22.0), (-3.94, 27.0), (3.94, 27.0), (-4.54, 24.5), (4.54, 24.5)):
        z = 9.5 if abs(x) > 4.2 else 13.45
        P.box(x, y, z, z + 2.0, .1, .9, .03)                    # porte


def centro_nave(P):
    """tuga dei 127, fumaioli, castelletto dei proiettori"""
    P.prisma(smussata(7.0, -13.3, 31.0, 1.6, .8), 7.7, 9.45, .1)
    P.prisma(smussata(5.4, 29.0, 43.4, 3.6, .3), 7.7, 9.45, .1)         # attorno alla barbetta 2
    P.muro([(5.3, 31.0), (5.3, 39.6), (2.0, 43.2), (-2.0, 43.2), (-5.3, 39.6), (-5.3, 31.0)], 9.4, 1.05)
    for s in (-1, 1):
        for y in (14.0, 6.0, -2.0, -10.0):
            cannone_127(P, s * 5.45, y, 9.45, s)
            cassette(P, s * 3.75, y - 3.0, 9.45, 3)
            P.box(s * 7.0, y + 4.0, 7.75, 9.2, .12, .9, .03)    # porte della tuga
        ringhiera(P, [(s * 6.85, -12.6, 9.42), (s * 6.85, 29.4, 9.42)])
        scala(P, s * 6.2, -16.6, coperta(-16.6), -13.3, 9.45)
        scala(P, s * 2.6, 46.6, coperta(46.6), 43.3, 9.45)
        scala(P, s * 4.0, -13.6, 9.45, -11.0, 12.4, .7)
    P.prisma(smussata(3.3, -11.0, 15.4, 1.0, .6), 9.45, 12.4, .1)
    fumaiolo(P, 10.5, 12.4, 25.3, 2.15, 2.9)
    fumaiolo(P, -6.0, 12.4, 24.5, 2.15, 2.9)
    for x in (-2.5, 2.5):
        for y in (-.8, 4.8):
            P.cil((x, y, 12.4), (x * .8, 2.0 + (y - 2.0) * .8, 19.2), .22, .18, 8)
        P.asta((x, -.8, 12.4), (x * .86, 4.2, 17.0), .09, 4)
        P.asta((x, 4.8, 12.4), (x * .86, -.2, 17.0), .09, 4)
    piattaforma(P, rett(0, 2.0, 5.2, 5.6), 16.2, 0)
    piattaforma(P, smussata(4.6, -1.6, 5.6, 1.2, 1.2), 19.4)
    for s in (-1, 1):
        for y in (.3, 3.7):
            proiettore(P, s * 3.2, y, 19.4, s)
    direttore(P, 0, 2.0, 19.4, 1.8, 1.6)
    for x, y in ((-2.5, 14.6), (2.5, 14.6), (-2.5, -10.0), (2.5, -10.0)):
        P.cil((x, y, 12.4), (x, y, 14.2), .5, .45, 10)           # maniche a vento
        P.cil((x, y, 14.2), (x, y + (.5 if y > 0 else -.5), 14.75), .5, .68, 10)


def gru_e_catapulte(P):
    P.cil((0, -27, 5.6), (0, -27, 8.0), 1.5, 1.2, 14)
    P.cil((0, -27, 8.0), (0, -27, 19.5), .75, .6, 12)
    P.cil((0, -27, 19.5), (0, -27, 27.0), .28, .14, 8)
    P.cil((0, -27, 19.2), (0, -27, 20.2), 1.0, n=12)
    piede, punta = Vector((0, -26.2, 14.5)), Vector((0, -6.5, 29.8))
    d = (punta - piede).normalized()
    n = d.cross(Vector((1, 0, 0)))
    n = n if n.z > 0 else -n
    prec = None
    for i in range(10):                                          # braccio a traliccio
        k = i / 9
        c = piede.lerp(punta, k)
        lx, lz = .55 - .4 * k, .9 - .65 * k
        q = [c + Vector((s * lx, 0, 0)) for s in (-1, 1)] + [c + n * lz]
        for a, b in ((0, 1), (1, 2), (2, 0)):
            P.asta(q[a], q[b], .06)
        if prec:
            for a, b in zip(prec, q):
                P.asta(a, b, .12, 5)
            P.asta(prec[0], q[2], .05)
            P.asta(prec[1], q[2], .05)
        prec = q
    P.asta((0, -27, 26.6), punta, .035)
    P.asta(punta, punta - Vector((0, 0, 5.0)), .03)
    for s in (-1, 1):
        x = s * 7.3
        P.cil((x, -27.5, 5.6), (x, -27.5, 6.4), 1.7, n=16)
        P.cil((x, -27.5, 6.4), (x, -27.5, 11.6), 1.15, 1.0, 14)
        P.cil((x, -27.5, 11.6), (x, -27.5, 12.2), 1.6, n=16)
        for dx in (-.6, .6):
            P.box(x + dx, -27.5, 12.2, 12.45, .22, 15.0, .04)
            P.box(x + dx, -27.5, 13.15, 13.4, .22, 15.0, .04)
        for i in range(11):
            y = -34.9 + i * 1.48
            for dx in (-.6, .6):
                P.asta((x + dx, y, 12.4), (x + dx, y, 13.2), .07, 4)
                if i < 10:
                    P.asta((x + dx, y, 12.4), (x + dx, y + 1.48, 13.2), .055)
            P.box(x, y, 13.18, 13.32, 1.3, .16, 0)
        P.box(x, -27.4, 13.4, 13.75, 1.6, 2.6, .06)              # carrello
        seagull(P, x, -27.6, 13.75, piegate=True)


def aviorimessa_e_poppa(P):
    P.prisma(smussata(7.4, -44.8, -34.4, .4, .4), 4.7, 13.0, .14)
    for s in (-1, 1):
        x = s * 3.4
        P.box(x, -34.36, 5.6, 11.4, 5.2, .1, .02)               # portoni
        for i in range(1, 6):
            P.box(x, -34.3, 5.6 + i * .96, 5.68 + i * .96, 5.2, .08, 0)
        for dx in (-2.75, 2.75):
            P.box(x + dx, -34.3, 5.5, 11.7, .25, .16, .03)
        P.box(x, -34.3, 11.4, 11.75, 5.75, .18, .03)
        P.muro([(s * 7.25, -44.6), (s * 7.25, -34.6)], 12.95, 1.0)
        for y in (-42.0, -37.0):
            P.box(s * 7.42, y, 5.5, 7.5, .1, .9, .03)
        lancia(P, s * 3.3, -39.6, 13.0)
        lancia(P, s * 5.6, -17.9, coperta(-17.9) + .05, 7.4, 2.0)
    P.prisma(smussata(3.6, -52.4, -45.0, 1.0, 1.6), 4.7, 13.0, .12)
    P.prisma(smussata(3.0, -52.0, -46.2, .8, 1.4), 13.0, 16.6, .12)
    piattaforma(P, smussata(4.4, -54.0, -45.4, 1.2, 2.4), 16.8)
    for s in (-1, 1):
        P.asta((s * 3.8, -52.0, 16.6), (s * 2.6, -51.0, 13.2), .14, 6)
        piattaforma(P, rett(s * 4.8, -48.0, 3.8, 4.2), 13.0, 0)
        quadrinato(P, s * 5.0, -48.0, 13.0, s)
        P.asta((s * 5.8, -48.0, 12.9), (s * 3.5, -48.0, 9.6), .18, 8)
    direttore(P, 0, -50.2, 16.8, 2.8, 2.3)
    albero(P, 0, -45.6, 13.0, 40.5, 33.0, 5.5, -.8, (2.6, -50.0, 27.0))
    piattaforma(P, ovale(0, -46.0, 1.5, 1.5, 10), 24.0, .8)
    P.asta((0, -45.7, 17.0), (0, -38.5, 27.0), .16, 6)          # picco di poppa
    P.asta((0, -45.9, 30.0), (0, -38.5, 27.0), .03)


def albero_di_prua(P):
    albero(P, 0, 17.4, 12.4, 40.2, 34.0, 7.0, -1.0, (2.6, 14.6, 31.5))     # il treppiede parte dalla tuga, non dall'aria
    piattaforma(P, ovale(0, 16.9, 1.7, 1.7, 10), 30.2, .9)
    for z in (35.6, 36.3, 37.0, 37.7):                          # antenna radar a rete, verso prua
        P.asta((-2.1, 16.9, z), (2.1, 16.9, z), .05, 4)
    for x in (-2.1, -1.05, 0, 1.05, 2.1):
        P.asta((x, 16.9, 35.6), (x, 16.9, 37.7), .05, 4)
    for s in (-1, 1):
        P.asta((s * .9, 16.9, 36.6), (0, 16.3, 36.6), .06, 4)


def ponti(P, torri, prua):
    for t in torri:                                             # barbette
        x, y = t['perno']
        base = coperta(y) - .1 if y > -44 else 4.7
        P.cil((x, y, base), (x, y, t['z'][0]), 3.5, n=28)
        P.cil((x, y, base), (x, y, base + .25), 3.8, n=28)
    P.cil((0, 87.6, 9.2), (0, 88.6, 13.4), .09, .05, 6)         # asta di bompresso e di poppa
    P.cil((0, -87.4, 4.7), (0, -88.6, 9.4), .09, .05, 6)
    for s in (-1, 1):
        ancora(P, s * (prua + .05), 80.0, 6.6, s)
        argano(P, s * 1.3, 72.0, coperta(72) - .05)
        for y in (73.0, 74.6, 76.2, 77.8, 79.4):                # catene
            P.box(s * (1.3 + (y - 73) * .02), y + .1, coperta(y) - .02, coperta(y) + .1, .28, 1.75, 0)
        P.cil((s * 1.45, 81.0, coperta(81) - .1), (s * 1.45, 81.0, coperta(81) + .25), .45, n=10)
        for y, x in ((83.0, .55), (68.0, 3.0), (27.0, 8.3), (-20.0, 8.4), (-70.0, 6.4), (-84.5, 3.6)):
            bitta(P, s * x, y, coperta(y) - .03)
        for x, y in ((6.0, 44.5), (6.6, 36.0), (7.9, 24.0), (7.8, -18.0), (8.0, -41.5), (6.6, -66.0), (5.4, -73.0), (2.6, -81.0)):
            oerlikon(P, s * x, y, coperta(y) - .05, s, .25 if y > 0 else -.25)
    argano(P, 0, -76.0, 4.8)
    P.muro([(-4.6, 62.0), (0, 65.2), (4.6, 62.0)], coperta(63) - .05, .75, .14)   # frangiflutti


# ------------------------------------------------------------------ torri da 203 mm

def torre(P, lunga):
    """torre trinata: perno nell'origine, canne verso +y fino a «lunga»"""
    sotto = [(2.6, 4.7), (-2.6, 4.7), (-3.9, 2.2), (-3.9, -4.2), (-2.9, -5.4), (2.9, -5.4), (3.9, -4.2), (3.9, 2.2)]
    sopra = [(2.4, 3.6), (-2.4, 3.6), (-3.65, 1.7), (-3.65, -4.1), (-2.75, -5.2), (2.75, -5.2), (3.65, -4.1), (3.65, 1.7)]
    P.cil((0, 0, 0), (0, 0, .36), 3.75, n=28)
    P.prisma(sotto, .34, 2.95, .12, sopra)
    for y in (.1, -3.0):
        P.prisma(ovale(0, y, 1.25, 1.25, 8), 2.9, 3.2, .06)
        P.prisma(ovale(0, y, .45, .45, 8), 3.18, 3.34, .03)
    for s in (-1, 1):
        P.box(s * 2.7, .9, 2.9, 3.3, .7, 1.2, .1)               # cuffie dei puntatori
        P.box(s * 4.35, -3.5, 1.55, 2.45, 1.0, 1.1, .16)        # telemetro
        P.cil((s * 3.75, -3.5, 2.0), (s * 3.95, -3.5, 2.0), .55, n=12)
        P.box(s * 3.92, -.9, .7, 2.3, .12, .9, .03)             # portelli
    for x in (-1.5, 0, 1.5):
        P.box(x, 4.15, 1.05, 2.25, 1.05, .5, .12)
        P.cil((x, 4.1, 1.65), (x, 5.5, 1.68), .6, .36, 12)
        P.cil((x, 5.4, 1.68), (x, lunga - .35, 1.85), .32, .19, 12)
        P.cil((x, lunga - .35, 1.85), (x, lunga, 1.86), .24, n=12)


# ------------------------------------------------------------------ tutto insieme

def costruisci(originale, ricetta=RICETTA):
    r = json.load(open(ricetta, encoding='utf-8'))
    bvh = leggi_originale(originale, r)
    P = Pezzi()
    v, f = scafo(bvh, LINEE, STAZIONI, coperta, -5.6)
    P.agg(v, f, True)
    orlo = [p for p in v if p[0] > 0]
    ponti(P, r['torri'], mezza(bvh, 80.0, 6.6))
    centro_nave(P)
    torre_di_plancia(P)
    albero_di_prua(P)
    gru_e_catapulte(P)
    aviorimessa_e_poppa(P)
    ringhiere(P, orlo, coperta, ((-88.4, -44.0), (-44.0, -13.5), (-13.5, 88.8)))
    nave = P.oggetto('Scafo')
    return nave, monta_torri(r['torri'], torre)


if __name__ == '__main__':
    esegui(costruisci, RICETTA)
