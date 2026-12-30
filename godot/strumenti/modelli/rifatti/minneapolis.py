"""Incrociatore classe New Orleans (1942): scafo ripulito e tutto ciò che sta sopra la coperta rimodellato netto.

  blender -b --factory-startup -P rifatti/minneapolis.py -- --originale minneapolis.glb [--esci nave.blend]

Da un altro script: scafo, torri = costruisci(originale) → «Scafo» e «Torre_1»..«Torre_3» (origine sul perno della ricetta).
Servono solo bpy e numpy. Metri: x destra, y prua, z alto, z=0 linea d'acqua.
Dell'originale restano le linee dello scafo, misurate sezione per sezione; il resto è disegnato qui.
Ci sono pezzi sotto il metro (candelieri, mitragliere): per non perderli con «pulito» serve «briciole»: 0.2.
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

QUI = os.path.dirname(os.path.abspath(__file__))
RICETTA = os.path.join(QUI, '..', 'ricette', 'minneapolis.json')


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


def scafo(bvh):
    """pelle nuova dalle sezioni dell'originale: orlo del ponte vivo, fianchi lisci"""
    colonne = []
    for i, y in enumerate(STAZIONI):
        dopo = not (i + 1 < len(STAZIONI) and STAZIONI[i + 1] == y)      # la prima di due uguali è il lato poppiero del gradino
        d = coperta(y, dopo)
        col = []
        for z in LINEE + [3.6 + .45 * (d - 3.6), d]:
            zm = min(max(z, -5.6), d - .3)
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
    for i in range(1, len(STAZIONI) - 1):
        liscia[i] = np.median(g[i - 1:i + 2, :, 0], axis=0) if STAZIONI[i - 1] != STAZIONI[i] != STAZIONI[i + 1] else g[i, :, 0]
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


def seagull(P, x, y, z):
    """idrovolante SOC sul carrello della catapulta, muso a prua; z = sotto il galleggiante"""
    zf = z + 2.35                                                # asse della fusoliera
    P.cil((x, y + 2.7, zf), (x, y + 3.45, zf), .66, .66, 14)
    P.cil((x, y + 3.45, zf), (x, y + 3.75, zf), .22, .08, 8)
    for a, b in (((-1.35, 0), (1.35, 0)), ((0, -1.35), (0, 1.35))):
        P.asta((x + a[0], y + 3.56, zf + a[1]), (x + b[0], y + 3.56, zf + b[1]), .07, 4)
    P.cil((x, y + .6, zf), (x, y + 2.7, zf), .56, .66, 10)
    P.cil((x, y - 4.1, zf + .25), (x, y + .6, zf), .13, .56, 10)
    P.box(x, y + .35, zf + .45, zf + .9, .7, 1.5, .18)          # abitacolo chiuso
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


# ------------------------------------------------------------------ sopra la coperta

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
        seagull(P, x, -27.6, 13.75)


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
    albero(P, 0, 17.4, 24.0, 40.2, 34.0, 7.0, -1.8, (2.6, 14.6, 31.5))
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


def ringhiere(P, punti_scafo):
    """lungo l'orlo del ponte, tratto per tratto (ai gradini si interrompono)"""
    for y0, y1 in ((-88.4, -44.0), (-44.0, -13.5), (-13.5, 88.8)):
        q = [(w, y, z) for w, y, z in punti_scafo if y0 <= y <= y1
             and abs(z - coperta(y, not (y == y1 and y1 < 80))) < .05]
        q.sort(key=lambda p: p[1])
        for s in (-1, 1):
            ringhiera(P, [(s * max(w - .15, .1), y, z - .03) for w, y, z in q])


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
    v, f = scafo(bvh)
    P.agg(v, f, True)
    orlo = [p for p in v if p[0] > 0]
    ponti(P, r['torri'], mezza(bvh, 80.0, 6.6))
    centro_nave(P)
    torre_di_plancia(P)
    albero_di_prua(P)
    gru_e_catapulte(P)
    aviorimessa_e_poppa(P)
    ringhiere(P, orlo)
    nave = P.oggetto('Scafo')
    torri = []
    for i, t in enumerate(r['torri']):
        q = Pezzi()
        poppa = t['guarda'] == 'poppa'
        lunga = (t['perno'][1] - t['y'][0]) if poppa else (t['y'][1] - t['perno'][1])
        torre(q, lunga)
        if poppa:                                               # a riposo guarda indietro: mezzo giro sul perno
            q.v = [(-x, -y, z) for x, y, z in q.v]
        o = q.oggetto(f'Torre_{i + 1}')
        o.location = (t['perno'][0], t['perno'][1], t['z'][0])
        torri.append(o)
    bpy.context.view_layer.update()
    return nave, torri


def triangoli(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def main():
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    opz = dict(zip(a[::2], a[1::2]))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    nave, torri = costruisci(opz['--originale'], opz.get('--ricetta', RICETTA))
    for o in [nave, *torri]:
        print(o.name, triangoli(o), 'triangoli', tuple(round(x, 2) for x in o.location))
    assert triangoli(nave) <= 43000 and all(triangoli(o) <= 2100 for o in torri), 'troppi triangoli'
    if '--esci' in opz:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opz['--esci']))


if __name__ == '__main__':
    main()
