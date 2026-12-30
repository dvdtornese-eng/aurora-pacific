"""Pezzi comuni alle navi rifatte: lettura dell'originale, scafo dalle sezioni, mattoni, armi e attrezzi.

Servono solo bpy e numpy. Metri: x destra, y prua, z alto, z=0 linea d'acqua.
"""
import json
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


# ------------------------------------------------------------------ l'originale

def leggi_originale(file, r):
    """le maglie dell'originale nei metri della nave (stesso conto di «raddrizza»), pronte per i raggi"""
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    nuovi = [o for o in bpy.data.objects if o not in prima]
    vv, tt, n = [], [], 0
    for o in nuovi:
        if o.type != 'MESH':
            continue
        me = o.data
        me.calc_loop_triangles()
        v = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get('co', v)
        w = np.array(o.matrix_world)
        t = np.empty(len(me.loop_triangles) * 3, np.int32)
        me.loop_triangles.foreach_get('vertices', t)
        vv.append(v.reshape(-1, 3).astype(float) @ w[:3, :3].T + w[:3, 3])
        tt.append(t.reshape(-1, 3) + n)
        n += len(vv[-1])
    for o in nuovi:
        bpy.data.objects.remove(o)
    v, t = np.concatenate(vv), np.concatenate(tt)
    org, mis, q = r['origine'], r['misure'], r['origine']['quote']
    assi = {'x': 0, 'y': 1, 'z': 2}

    def asse(nome):
        return v[:, assi[nome[-1]]] * (-1 if nome[0] == '-' else 1)
    avanti, destra, alto = asse(org['avanti']), asse(org['destra']), asse(org['alto'])
    k = mis['lunghezza'] / np.ptp(avanti)
    g, c, p, su, pesc = q['galleggiamento'], q['chiglia'], q['ponte'], mis['quota_ponte'], mis['pescaggio']
    z = np.where(alto < g, (alto - g) * pesc / (g - c),
                 np.where(alto < p, (alto - g) * su / (p - g), su + (alto - p) * k * q.get('sopra', 1.0)))
    v = np.stack([(destra - (destra.max() + destra.min()) / 2) * k * org['stringi'],
                  (avanti - (avanti.max() + avanti.min()) / 2) * k, z], 1)
    return BVHTree.FromPolygons(v.tolist(), t.tolist())


# ------------------------------------------------------------------ lo scafo

def mezza(bvh, y, z):
    """mezza larghezza in quel punto: il primo colpo dai due fianchi, il minore (le aste stanno da una parte sola)"""
    r = []
    for lato in (1, -1):
        h = bvh.ray_cast(Vector((20 * lato, y, z)), Vector((-lato, 0, 0)))[0]
        r.append(abs(h.x) if h is not None and h.x * lato > 0 else 0.0)
    return min(r)


def estremi(bvh, z):
    """y di poppa e di prua a quella quota"""
    a = bvh.ray_cast(Vector((.05, -120, z)), Vector((0, 1, 0)))[0]
    b = bvh.ray_cast(Vector((.05, 120, z)), Vector((0, -1, 0)))[0]
    return (a.y if a is not None else 0.0), (b.y if b is not None else 0.0)


def scafo(bvh, linee, stazioni, coperta, minimo):
    """pelle nuova dalle sezioni dell'originale: orlo del ponte vivo, fianchi lisci

    linee: quote dal fondo in su (sopra l'ultima ne aggiunge due fino al ponte); stazioni: le y delle sezioni, doppie
    ai gradini; coperta(y, dopo): quota del ponte; minimo: sotto questa quota l'originale non si legge più
    """
    colonne = []
    for i, y in enumerate(stazioni):
        dopo = not (i + 1 < len(stazioni) and stazioni[i + 1] == y)      # la prima di due uguali è il lato poppiero del gradino
        d = coperta(y, dopo)
        col = []
        for z in linee + [linee[-1] + .45 * (d - linee[-1]), d]:
            zm = min(max(z, minimo), d - .3)
            a, b = estremi(bvh, zm)
            if y <= a or y >= b:
                col.append((0.0, min(max(y, a), b), z))
            else:
                w = np.median([mezza(bvh, y + s, zm) for s in (-.8, -.4, 0, .4, .8)])
                col.append((float(w), y, z))
        colonne.append(col)
    g = np.array(colonne)                                               # stazione, linea, (mezza, y, z)
    g[:, 0, 0], g[:, 0, 1] = g[:, 1, 0] * .85, g[:, 1, 1]               # sotto l'originale è solo accennato: fondo piatto
    liscia = g[..., 0].copy()
    for i in range(1, len(stazioni) - 1):
        liscia[i] = np.median(g[i - 1:i + 2, :, 0], axis=0) if stazioni[i - 1] != stazioni[i] != stazioni[i + 1] else g[i, :, 0]
    g[..., 0] = np.where(g[..., 0] > 0, liscia, 0)
    ni, nj = g.shape[:2]
    v = [(float(w), float(y), float(z)) for col in g for w, y, z in col] + [(-float(w), float(y), float(z)) for col in g for w, y, z in col]
    N = ni * nj
    f = []
    for i in range(ni - 1):
        a, b = i * nj, (i + 1) * nj
        for j in range(nj - 1):
            f.append([a + j, b + j, b + j + 1, a + j + 1])
            f.append([N + a + j + 1, N + b + j + 1, N + b + j, N + a + j])
        t = nj - 1
        f.append([N + a + t, a + t, b + t, N + b + t])                  # coperta (e, al gradino, la paratia)
        f.append([N + b, b, a, N + a])                                  # fondo
    return v, f


# ------------------------------------------------------------------ mattoni

class Pezzi:
    def __init__(self):
        self.v, self.f, self.liscia = [], [], []

    def agg(self, v, f, liscia=False):
        # «liscia»: una voce sola o una per faccia; le lamiere restano piatte, lisci solo tondi e scafo
        n = len(self.v)
        self.v.extend(tuple(p) for p in v)
        self.f.extend([i + n for i in q] for q in f)
        self.liscia.extend(liscia if isinstance(liscia, list) else [liscia] * len(f))

    def prisma(self, xy, z0, z1, smusso=.08, cima=None):
        """pianta (in senso antiorario) tirata su da z0 a z1; «cima»: pianta diversa in alto"""
        bm = bmesh.new()
        n = len(xy)
        b = [bm.verts.new((x, y, z0)) for x, y in xy]
        t = [bm.verts.new((x, y, z1)) for x, y in (cima or xy)]
        bm.faces.new(b[::-1])
        bm.faces.new(t)
        for i in range(n):
            bm.faces.new((b[i], b[(i + 1) % n], t[(i + 1) % n], t[i]))
        if smusso:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=smusso, segments=1, profile=.5, affect='EDGES', clamp_overlap=True)
        bm.verts.index_update()
        self.agg([v.co.copy() for v in bm.verts], [[v.index for v in q.verts] for q in bm.faces])
        bm.free()

    def box(self, x, y, z0, z1, lx, ly, smusso=.08):
        self.prisma(rett(x, y, lx, ly), z0, z1, smusso)

    def cil(self, a, b, r0, r1=None, n=12):
        """cilindro (o cono) fra due punti qualsiasi"""
        a, b = Vector(a), Vector(b)
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        r1 = r0 if r1 is None else r1
        giro = [(math.cos(2 * math.pi * i / n) * u + math.sin(2 * math.pi * i / n) * w) for i in range(n)]
        v = [a + q * r0 for q in giro] + [b + q * r1 for q in giro]
        f = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
        self.agg(v, f + [list(range(n))[::-1], list(range(n, 2 * n))], [n >= 8] * n + [False, False])

    def asta(self, a, b, r, n=3):
        self.cil(a, b, r, r, n)

    def muro(self, punti, z0, h, sp=.12, chiuso=False):
        """paraschegge sottile lungo una spezzata"""
        q = list(punti) + ([punti[0]] if chiuso else [])
        for (ax, ay), (bx, by) in zip(q, q[1:]):
            d = Vector((bx - ax, by - ay)).normalized()
            n = Vector((-d.y, d.x)) * (sp / 2)
            e = d * (sp / 2)
            self.prisma([(ax - e.x - n.x, ay - e.y - n.y), (bx + e.x - n.x, by + e.y - n.y),
                         (bx + e.x + n.x, by + e.y + n.y), (ax - e.x + n.x, ay - e.y + n.y)], z0, z0 + h, 0)

    def oggetto(self, nome):
        me = bpy.data.meshes.new(nome)
        me.from_pydata(self.v, [], self.f)
        me.polygons.foreach_set('use_smooth', np.array(self.liscia, bool))
        me.update()
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
        bmesh.ops.dissolve_degenerate(bm, dist=.004, edges=bm.edges)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.to_mesh(me)
        bm.free()
        me.set_sharp_from_angle(angle=math.radians(35))
        o = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(o)
        return o


def rett(x, y, lx, ly):
    return [(x + lx / 2, y + ly / 2), (x - lx / 2, y + ly / 2), (x - lx / 2, y - ly / 2), (x + lx / 2, y - ly / 2)]


def smussata(x, y0, y1, avanti=1.2, dietro=.6):
    """pianta di una tuga: fianchi dritti, angoli tagliati (di più verso prua)"""
    return [(x - avanti, y1), (-x + avanti, y1), (-x, y1 - avanti), (-x, y0 + dietro),
            (-x + dietro, y0), (x - dietro, y0), (x, y0 + dietro), (x, y1 - avanti)]


def ovale(x, y, rx, ry, n=20):
    return [(x + rx * math.cos(2 * math.pi * i / n), y + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def piattaforma(P, pianta, z, parapetto=1.1, sp=.18):
    P.prisma(pianta, z - sp, z, .04)
    if parapetto:
        P.muro(pianta, z - .02, parapetto, .1, True)


# ------------------------------------------------------------------ armi e attrezzi

def cannone_127(P, x, y, z, lato):
    """127/25 singolo, scoperto, puntato al traverso, nella sua vasca bassa"""
    P.muro(ovale(x, y, 1.75, 1.75, 12), z, .55, .1, True)
    P.cil((x, y, z), (x, y, z + .3), 1.25, n=14)
    P.cil((x, y, z + .3), (x, y, z + 1.15), .68, .5, 10)
    P.box(x, y, z + 1.05, z + 1.3, 1.5, 1.5, .05)
    for s in (-1, 1):                                            # orecchioni e seggiolini
        P.box(x, y + s * .55, z + 1.25, z + 2.05, .9, .2, .05)
        P.box(x - lato * .2, y + s * 1.05, z + 1.2, z + 1.55, .45, .45, .05)
    d = Vector((lato * math.cos(.18), 0, math.sin(.18)))
    a = Vector((x + lato * .1, y, z + 1.7))
    P.cil(a - d * .9, a + d * .4, .34, .3, 10)                   # culatta
    P.cil(a + d * .4, a + d * 1.6, .24, .2, 10)
    P.cil(a + d * 1.6, a + d * 3.5, .16, .12, 10)
    P.cil(a + d * 3.4, a + d * 3.6, .16, n=8)


def quadrinato(P, x, y, z, dx):
    """28 mm a quattro canne nella sua vasca"""
    P.muro(ovale(x, y, 1.9, 1.9, 10), z, 1.05, .1, True)
    P.cil((x, y, z), (x, y, z + .9), .6, .45, 10)
    P.box(x, y, z + .9, z + 1.45, 1.3, 1.5, .08)
    d = Vector((dx * math.cos(.5), 0, math.sin(.5)))
    for oy in (-.5, -.17, .17, .5):
        a = Vector((x + dx * .3, y + oy, z + 1.3))
        P.asta(a, a + d * 2.2, .065, 5)


def oerlikon(P, x, y, z, dx, dy):
    """20 mm singola con scudo"""
    d = Vector((dx, dy, 0)).normalized()
    n = Vector((-d.y, d.x, 0))
    P.cil((x, y, z), (x, y, z + 1.1), .24, .15, 6)
    c = Vector((x, y, 0)) + d * .3
    for s in (-1, 1):
        q = c + n * s * .34
        P.prisma([(q.x + n.x * a * .24 + d.x * b * .04, q.y + n.y * a * .24 + d.y * b * .04)
                  for a, b in ((1, 1), (-1, 1), (-1, -1), (1, -1))], z + .8, z + 1.75, 0)
    a = Vector((x, y, z + 1.3)) - d * .5
    P.asta(a, a + (d * math.cos(.4) + Vector((0, 0, math.sin(.4)))) * 2.0, .05, 5)


def proiettore(P, x, y, z, dx):
    P.cil((x, y, z), (x, y, z + .55), .35, .28, 8)
    P.cil((x - dx * .35, y, z + 1.15), (x + dx * .4, y, z + 1.15), .68, .68, 14)
    P.cil((x + dx * .4, y, z + 1.15), (x + dx * .5, y, z + 1.15), .74, .74, 14)


def direttore(P, x, y, z, braccio, lato=2.0):
    """direttore di tiro: basamento tondo, cabina e telemetro di traverso"""
    P.cil((x, y, z), (x, y, z + 1.3), lato * .42, n=14)
    P.prisma(smussata(lato / 2, y - lato * .55, y + lato * .55, .5, .3) if x == 0 else rett(x, y, lato, lato * 1.1),
             z + 1.3, z + 2.7, .1)
    P.cil((x - braccio, y, z + 2.15), (x + braccio, y, z + 2.15), .28, n=10)
    for s in (-1, 1):
        P.box(x + s * braccio, y, z + 1.82, z + 2.48, .45, .75, .08)


def argano(P, x, y, z):
    P.cil((x, y, z), (x, y, z + .75), .55, .42, 12)
    P.cil((x, y, z + .75), (x, y, z + .95), .68, n=12)


def bitta(P, x, y, z):
    P.box(x, y, z, z + .14, .5, 1.2, .03)
    for s in (-.3, .3):
        P.cil((x, y + s, z + .1), (x, y + s, z + .62), .17, n=8)


def ancora(P, x, y, z, lato):
    """ancora appesa alla cubia; «x» è la murata sotto"""
    x0 = x + lato * .3
    P.cil((x0, y, z + 1.4), (x0, y, z - 1.0), .2, n=8)
    P.cil((x0, y - 1.15, z - .6), (x0, y, z - 1.1), .11, .24, 6)
    P.cil((x0, y, z - 1.1), (x0, y + 1.15, z - .6), .24, .11, 6)
    P.cil((x0, y - .85, z + 1.0), (x0, y + .85, z + 1.0), .1, n=6)
    P.cil((x - lato * .6, y, z + 1.5), (x0 + lato * .1, y, z + 1.5), .6, n=12)   # occhio di cubia


def ringhiera(P, punti, passo=3.2):
    """candelieri e due correnti lungo una spezzata di punti (x, y, z)"""
    q = [Vector(punti[0])]
    for a, b in zip(punti, punti[1:]):
        a, b = Vector(a), Vector(b)
        n = max(1, round((b - a).length / passo))
        q += [a.lerp(b, (i + 1) / n) for i in range(n)]
    su = Vector((0, 0, 1))
    for p in q:
        P.asta(p, p + su * 1.1, .045)
    for a, b in zip(q, q[1:]):
        for h in (.58, 1.08):
            P.asta(a + su * h, b + su * h, .028)


def lancia(P, x, y, z, lung=8.4, larg=2.3):
    def pianta(k, m):
        h, l = larg / 2 * k, lung / 2 * m
        return [(x + h * .1, y + l), (x - h * .1, y + l), (x - h * .85, y + l * .55), (x - h, y - l * .1),
                (x - h * .85, y - l), (x + h * .85, y - l), (x + h, y - l * .1), (x + h * .85, y + l * .55)]
    P.prisma(pianta(.6, .88), z + .25, z + 1.15, 0, pianta(1, 1))
    P.prisma(pianta(1.06, 1.01), z + 1.15, z + 1.3, .03)
    P.box(x, y - lung * .08, z + 1.25, z + 1.65, larg * .55, lung * .3, .1)
    for s in (-.28, .28):
        P.box(x, y + s * lung, z, z + .4, larg * .8, .3, .04)


def seagull(P, x, y, z, piegate=False):
    """idrovolante SOC sul carrello della catapulta, muso a prua; z = sotto il galleggiante. «piegate»: ali chiuse lungo la
    fusoliera (i SOC le ripiegavano), così non sporgono dal fianco della nave"""
    zf = z + 2.35                                                # asse della fusoliera
    P.cil((x, y + 2.7, zf), (x, y + 3.45, zf), .66, .66, 14)
    P.cil((x, y + 3.45, zf), (x, y + 3.75, zf), .22, .08, 8)
    for a, b in (((-1.35, 0), (1.35, 0)), ((0, -1.35), (0, 1.35))):
        P.asta((x + a[0], y + 3.56, zf + a[1]), (x + b[0], y + 3.56, zf + b[1]), .07, 4)
    P.cil((x, y + .6, zf), (x, y + 2.7, zf), .56, .66, 10)
    P.cil((x, y - 4.1, zf + .25), (x, y + .6, zf), .13, .56, 10)
    P.box(x, y + .35, zf + .45, zf + .9, .7, 1.5, .18)          # abitacolo chiuso
    if piegate:
        for s in (-1, 1):
            for quota, avanti in ((zf + 1.25, 1.25), (zf - .5, .85)):
                P.prisma([(x + s * .75, y + avanti + .2), (x + s * 1.75, y + avanti - .4), (x + s * 1.75, y + avanti - 4.4),
                          (x + s * .75, y + avanti - 4.9)][::s], quota, quota + .14, .03)
            P.asta((x + s * 1.3, y - 2.0, zf - .4), (x + s * 1.35, y - 1.8, zf + 1.3), .06, 4)
            P.asta((x + s * .45, y + 1.2, zf + .4), (x + s * .9, y + .6, zf + 1.3), .06, 4)
            P.cil((x + s * 1.3, y - 3.2, zf - .9), (x + s * 1.3, y - 1.6, zf - .9), .14, .24, 8)
    else:
        for quota, apertura, avanti in ((zf + 1.25, 5.5, 1.25), (zf - .5, 4.9, .85)):
            P.prisma([(x + apertura - .5, y + avanti + .75), (x - apertura + .5, y + avanti + .75), (x - apertura, y + avanti + .2),
                      (x - apertura, y + avanti - .55), (x - apertura + .5, y + avanti - .85), (x + apertura - .5, y + avanti - .85),
                      (x + apertura, y + avanti - .55), (x + apertura, y + avanti + .2)], quota, quota + .14, .03)
        for s in (-1, 1):
            P.asta((x + s * 3.7, y + .9, zf - .4), (x + s * 3.9, y + 1.3, zf + 1.3), .06, 4)
            P.asta((x + s * .45, y + 1.2, zf + .4), (x + s * .75, y + 1.4, zf + 1.3), .06, 4)
            P.cil((x + s * 4.1, y - .1, z + .85), (x + s * 4.1, y + 1.0, z + .85), .12, .28, 8)
            P.cil((x + s * 4.1, y + 1.0, z + .85), (x + s * 4.1, y + 1.9, z + .85), .28, .05, 8)
            P.asta((x + s * 4.1, y + .8, z + 1.0), (x + s * 4.0, y + .9, zf - .42), .06, 4)
    P.cil((x, y - 2.6, z + .42), (x, y + .8, z + .42), .12, .45, 10)     # galleggiante centrale
    P.cil((x, y + .8, z + .42), (x, y + 3.0, z + .42), .45, .42, 10)
    P.cil((x, y + 3.0, z + .42), (x, y + 4.0, z + .42), .42, .06, 10)
    for yy in (-.4, 1.9):
        P.asta((x, y + yy, z + .8), (x, y + yy * .8 + .2, zf - .45), .14, 6)
    P.box(x, y - 3.65, zf + .2, zf + .31, 3.6, 1.0, .03)
    P.prisma([(x + .06, y - 3.3), (x - .06, y - 3.3), (x - .06, y - 4.35), (x + .06, y - 4.35)], zf + .3, zf + 1.6, .02,
             [(x + .06, y - 3.85), (x - .06, y - 3.85), (x - .06, y - 4.35), (x + .06, y - 4.35)])


# ------------------------------------------------------------------ sovrastrutture

def fumaiolo(P, y, z0, z1, rx, ry):
    cima = y - .5
    P.prisma(ovale(0, y, rx + .35, ry + .35), z0, z0 + 1.2, .08)
    P.prisma(ovale(0, y, rx, ry), z0 + 1.2, z1 - .5, 0, ovale(0, cima, rx * .95, ry * .95))
    P.prisma(ovale(0, cima, rx * 1.07, ry * 1.07), z1 - .5, z1 - .2, .05)
    P.muro(ovale(0, cima, rx * .9, ry * .9), z1 - .22, .42, .14, True)
    for f in (.34, .68):
        q = y - .5 * f
        P.prisma(ovale(0, q, rx * 1.035 - f * .05, ry * 1.035 - f * .06), z0 + (z1 - z0) * f, z0 + (z1 - z0) * f + .18, .03)
    for x in (-.55, .55):                                        # tubi di scarico sul lato poppiero
        P.asta((x, y - ry - .22, z0 + 1), (x, cima - ry - .22, z1 + .3), .16, 8)
    for x in (-.45, .45):
        P.asta((x, cima - ry * .88, z1 + .14), (x, cima + ry * .88, z1 + .14), .07, 4)


def albero(P, x, y, z0, z1, pennone_z, pennone, avanti=0.0, gambe=None):
    cima = (x, y + avanti, z1)
    P.cil((x, y, z0), cima, .38, .13, 10)

    def sul(z):
        k = (z - z0) / (z1 - z0)
        return Vector((x, y + avanti * k, z))
    if gambe:
        for s in (-1, 1):
            P.cil((s * gambe[0], gambe[1], z0), sul(gambe[2]), .24, .2, 8)
    a = sul(pennone_z)
    P.cil(a - Vector((pennone, 0, 0)), a, .06, .13, 6)
    P.cil(a, a + Vector((pennone, 0, 0)), .13, .06, 6)
    for s in (-1, 1):
        P.asta(a + Vector((s * pennone * .9, 0, 0)), sul(pennone_z + 3.2), .025)
    b = sul(z1 - 2.6)
    P.asta(b - Vector((2.2, 0, 0)), b + Vector((2.2, 0, 0)), .06, 4)


def scala(P, x, y0, z0, y1, z1, larga=.9):
    """scala inclinata: due montanti, corrimano e gradini"""
    n = max(3, int(abs(z1 - z0) / .35))
    for s in (-1, 1):
        a, b = Vector((x + s * larga / 2, y0, z0)), Vector((x + s * larga / 2, y1, z1))
        su = Vector((0, 0, .95))
        P.asta(a, b, .07, 4)
        P.asta(a + su, b + su, .03)
        P.asta(a, a + su, .035)
        P.asta(b, b + su, .035)
    for i in range(1, n):
        z = z0 + (z1 - z0) * i / n
        P.box(x, y0 + (y1 - y0) * i / n, z - .03, z + .03, larga, .24, 0)


def cassette(P, x, y0, z, quante):
    """cassette delle munizioni di pronto impiego"""
    for i in range(quante):
        P.box(x, y0 + i * .75, z - .02, z + .7, .55, .62, .05)


# ------------------------------------------------------------------ tutto insieme

def ringhiere(P, punti_scafo, coperta, tratti):
    """lungo l'orlo del ponte, tratto per tratto (ai gradini si interrompono)"""
    for y0, y1 in tratti:
        q = [(w, y, z) for w, y, z in punti_scafo if y0 <= y <= y1
             and abs(z - coperta(y, not (y == y1 and y1 < tratti[-1][1]))) < .05]
        q.sort(key=lambda p: p[1])
        for s in (-1, 1):
            ringhiera(P, [(s * max(w - .15, .1), y, z - .03) for w, y, z in q])


def monta_torri(voci, torre):
    """«Torre_1»… dalle voci della ricetta; torre(P, lunga) disegna col perno nell'origine e le canne verso +y"""
    torri = []
    for i, t in enumerate(voci):
        q = Pezzi()
        poppa = t['guarda'] == 'poppa'
        torre(q, (t['perno'][1] - t['y'][0]) if poppa else (t['y'][1] - t['perno'][1]))
        if poppa:                                               # a riposo guarda indietro: mezzo giro sul perno
            q.v = [(-x, -y, z) for x, y, z in q.v]
        o = q.oggetto(f'Torre_{i + 1}')
        o.location = (t['perno'][0], t['perno'][1], t['z'][0])
        torri.append(o)
    bpy.context.view_layer.update()
    return torri


def triangoli(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def esegui(costruisci, ricetta):
    """da riga di comando: --originale file [--ricetta file] [--esci file.blend]"""
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    opz = dict(zip(a[::2], a[1::2]))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ricetta = opz.get('--ricetta', ricetta)
    nave, torri = costruisci(opz['--originale'], ricetta)
    for o in [nave, *torri]:
        print(o.name, triangoli(o), 'triangoli', tuple(round(x, 2) for x in o.location))
    tetto = json.load(open(ricetta, encoding='utf-8'))['triangoli']
    assert triangoli(nave) <= tetto['scafo'] and all(triangoli(o) <= tetto['torre'] for o in torri), 'troppi triangoli'
    if '--esci' in opz:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opz['--esci']))
