"""Toglie da un pezzo la pelle che non si vede da nessuna parte: doppi fondi, tubi dentro la fusoliera, seconde pareti.

Gli originali presi da internet ne sono pieni (nel TBD metà dei triangoli e un terzo della texture): tolta quella, triangoli e pixel vanno
tutti alla pelle che si guarda. Ogni pezzo si giudica DA SOLO, come se gli altri non ci fossero: così resta tutto ciò che si scopre
girando un flap, un timone o l'elica. Un triangolo si vede se da uno dei suoi punti parte un raggio che esce all'aperto, o se lo si incontra
guardando da fuori o dal posto di pilotaggio. Attorno a ciò che si vede resta un bordo di BORDO metri, così la riduzione non apre fessure.
"""
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

BORDO = 0.04
PUNTI = ((1 / 3, 1 / 3, 1 / 3), (.8, .1, .1), (.1, .8, .1), (.1, .1, .8))


def sfera(n):
    i = np.arange(n) + .5; f = np.arccos(1 - 2 * i / n); t = np.pi * (1 + 5 ** .5) * i
    return np.c_[np.cos(t) * np.sin(f), np.sin(t) * np.sin(f), np.cos(f)]


def visti_da_fuori(albero, centro, raggio, quanti, caso):
    """raggi a caso che attraversano la sfera attorno al pezzo: i triangoli che incontrano per primi"""
    visti = set()
    versi = caso.normal(size=(quanti, 3)); versi /= np.linalg.norm(versi, axis=1)[:, None]
    lati = caso.normal(size=(quanti, 3)); lati -= (lati * versi).sum(1)[:, None] * versi; lati /= np.linalg.norm(lati, axis=1)[:, None]
    parte = centro + lati * (raggio * np.sqrt(caso.random(quanti)))[:, None] - versi * raggio * 1.5
    for p, v in zip(parte.tolist(), versi.tolist()):
        i = albero.ray_cast(p, v)[2]
        if i is not None:
            visti.add(i)
    return visti


def visti_dagli_occhi(albero, occhi):
    """la testa del pilota si muove di 12 cm: da ogni posizione si guarda tutto intorno"""
    visti = set(); versi = [Vector(v) for v in sfera(12000)]
    for o in occhi:
        for d in ((0, 0, 0), (.12, 0, 0), (-.12, 0, 0), (0, .12, 0), (0, -.12, 0), (0, 0, .1), (0, 0, -.1)):
            p = Vector(o) + Vector(d)
            for v in versi:
                i = albero.ray_cast(p, v)[2]
                if i is not None:
                    visti.add(i)
    return visti


def togli_nascosti(oggetti, occhi=(), raggi=600000, solo=None, bordo=BORDO):
    """toglie i triangoli nascosti da un pezzo, o da più oggetti che nel gioco sono un pezzo solo (si fanno ombra fra loro). `occhi`: punti nel
    riferimento del pezzo. `solo`: da quale oggetto togliere, gli altri fanno solo ombra. Restituisce (tolti, totale)"""
    oggetti = list(oggetti) if isinstance(oggetti, (list, tuple)) else [oggetti]
    maglie = []
    for o in oggetti:
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3]); bm.verts.index_update(); bm.faces.index_update()
        maglie.append(bm)
    p = np.concatenate([np.array([[v.co[:] for v in f.verts] for f in bm.faces]).reshape(-1, 3, 3) for bm in maglie]); n = len(p)
    albero = BVHTree.FromPolygons(p.reshape(-1, 3).tolist(), np.arange(n * 3).reshape(-1, 3).tolist(), all_triangles=True, epsilon=0)
    vede = np.zeros(n, bool); norma = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    norma /= np.maximum(np.linalg.norm(norma, axis=1), 1e-20)[:, None]
    lo, hi = p.min((0, 1)), p.max((0, 1)); caso = np.random.default_rng(7)
    subito = visti_da_fuori(albero, (lo + hi) / 2, np.linalg.norm(hi - lo) / 2, raggi, caso) | visti_dagli_occhi(albero, occhi)
    vede[list(subito)] = True
    if solo is not None:                                                          # le facce degli altri non serve giudicarle
        vede |= np.concatenate([np.full(len(bm.faces), o is not solo) for o, bm in zip(oggetti, maglie)])
    versi = sfera(96); versi_v = [Vector(v) for v in versi]
    for pesi in PUNTI:
        q = np.einsum('k,ikj->ij', np.array(pesi), p) + norma * .001
        for i in np.where(~vede)[0]:
            da = Vector(q[i])
            for k in np.where(versi @ norma[i] > .02)[0]:
                if albero.ray_cast(da, versi_v[k])[0] is None:
                    vede[i] = True; break
    tolti = primo = 0
    for o, bm in zip(oggetti, maglie):
        suoi = vede[primo:primo + len(bm.faces)]; primo += len(bm.faces)
        via = [f for f, si in zip(bm.faces, _col_bordo(bm, suoi, bordo)) if not si] if solo in (None, o) else []; tolti += len(via)
        if via:
            bmesh.ops.delete(bm, geom=via, context='FACES'); bm.to_mesh(o.data)
        bm.free()
    return tolti, n


def _col_bordo(bm, vede, bordo):
    """si cammina sulla pelle, da vertice a vertice, per «bordo» metri oltre ciò che si vede: anche quella resta"""
    lontano = {}; pila = []
    for f in bm.faces:
        if vede[f.index]:
            for v in f.verts:
                if v not in lontano:
                    lontano[v] = 0.0; pila.append(v)
    while pila:
        nuova = []
        for v in pila:
            for e in v.link_edges:
                w = e.other_vert(v); d = lontano[v] + e.calc_length()
                if d < bordo and d < lontano.get(w, 9):
                    lontano[w] = d; nuova.append(w)
        pila = nuova
    return [vede[f.index] or bordo > 0 and any(v in lontano for v in f.verts) for f in bm.faces]
