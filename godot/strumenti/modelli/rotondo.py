"""Arrotonda un originale fatto di pochi triangoli: una fusoliera a dodici lati torna rotonda.

Ogni triangolo diventa una pezza curva (triangoli PN, Vlachos 2001) guidata dalle normali del file, cioè dalla rotondità che l'autore ha già
disegnato con la luce. I vertici dell'originale non si muovono e le texture restano al loro posto; gli spigoli vivi restano vivi, ma se sono
curvi (il labbro della cappottatura) si arrotondano anche loro. Due triangoli vicini fanno lo stesso bordo: non si aprono fessure.
"""
import bmesh
import bpy
import numpy as np

VIVO = np.cos(np.radians(8))


def _versore(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v * 0


def _tiro(a, b, na, altra):
    """il punto di controllo vicino ad `a` del bordo a-b: na = normale del nostro triangolo in a, altra = quella del vicino (None se non c'è)"""
    e = b - a
    if altra is None or na @ altra > VIVO:
        n = na if altra is None else _versore(na + altra)
        return a + (e - (e @ n) * n) / 3
    t = _versore(np.cross(na, altra))                       # spigolo vivo: la curva segue lo spigolo, se il bordo gli corre lungo
    d = (e @ t) * t
    return a + (d if np.linalg.norm(d) > .8 * np.linalg.norm(e) else e) / 3


def arrotonda(o, livelli=3, fino=.03):
    """suddivide ogni lato in `livelli` parti; nessun punto si sposta più di `fino` metri dalla faccia piatta. Restituisce lo spostamento massimo"""
    me = o.data
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3]); bm.to_mesh(me); bm.free()
    nf = len(me.polygons)
    co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    giri = np.empty(nf * 3, np.int32); me.loops.foreach_get('vertex_index', giri)
    no = np.empty(nf * 9); me.corner_normals.foreach_get('vector', no); no = no.reshape(-1, 3, 3)
    mat = np.empty(nf, np.int32); me.polygons.foreach_get('material_index', mat)
    uv = []
    for l in me.uv_layers:
        u = np.empty(nf * 6); l.data.foreach_get('uv', u); uv.append((l.name, u.reshape(-1, 3, 2)))
    scala = np.ptp(co, axis=0).max()
    _, posto = np.unique(np.round(co / scala * 2e6).astype(np.int64), axis=0, return_inverse=True)      # i vertici doppi delle cuciture contano per uno
    f = giri.reshape(-1, 3); g = posto.reshape(-1)[f]; p = co[f]
    bordi = {}
    for i in range(nf):
        for k in range(3):
            a, b = g[i, k], g[i, (k + 1) % 3]
            if a != b:
                bordi.setdefault((min(a, b), max(a, b)), []).append((i, k))
    def vicino(i, k):
        """normali del triangolo accanto ai due capi del lato k: (nel primo capo, nel secondo)"""
        a, b = g[i, k], g[i, (k + 1) % 3]
        chi = [q for q in bordi.get((min(a, b), max(a, b)), []) if q[0] != i]
        if len(chi) != 1:
            return None, None
        j, _ = chi[0]; dove = g[j].tolist()
        return no[j, dove.index(a)], no[j, dove.index(b)]
    n = livelli
    griglia = [(x, y, n - x - y) for x in range(n + 1) for y in range(n + 1 - x)]; quale = {q: t for t, q in enumerate(griglia)}
    pesi = np.array(griglia) / n
    facce = []
    for x in range(n):
        for y in range(n - x):
            z = n - x - y
            facce.append((quale[x, y, z], quale[x + 1, y, z - 1], quale[x, y + 1, z - 1]))
            if z >= 2:
                facce.append((quale[x + 1, y, z - 1], quale[x + 1, y + 1, z - 2], quale[x, y + 1, z - 1]))
    u, v, w = pesi.T
    punti = np.empty((nf, len(griglia), 3)); massimo = 0.0
    for i in range(nf):
        A, B, C = p[i]; nA, nB, nC = no[i]
        (ab0, ab1), (bc0, bc1), (ca0, ca1) = vicino(i, 0), vicino(i, 1), vicino(i, 2)
        ab, ba = _tiro(A, B, nA, ab0), _tiro(B, A, nB, ab1); bc, cb = _tiro(B, C, nB, bc0), _tiro(C, B, nC, bc1); ca, ac = _tiro(C, A, nC, ca0), _tiro(A, C, nA, ca1)
        E = (ab + ba + bc + cb + ca + ac) / 6; m = E + (E - (A + B + C) / 3) / 2
        q = (np.outer(u ** 3, A) + np.outer(v ** 3, B) + np.outer(w ** 3, C) + np.outer(3 * u * u * v, ab) + np.outer(3 * u * v * v, ba) + np.outer(3 * v * v * w, bc)
             + np.outer(3 * v * w * w, cb) + np.outer(3 * w * w * u, ca) + np.outer(3 * w * u * u, ac) + np.outer(6 * u * v * w, m))
        piatto = pesi @ p[i]; d = q - piatto; l = np.linalg.norm(d, axis=1); massimo = max(massimo, l.max())
        punti[i] = piatto + d * np.minimum(1, fino / np.maximum(l, 1e-12))[:, None]
    fc = np.array(facce); m = len(griglia)
    tutte = (fc[None] + np.arange(nf)[:, None, None] * m).reshape(-1, 3)
    nuova = bpy.data.meshes.new(me.name + '_tonda')
    nuova.from_pydata(punti.reshape(-1, 3).tolist(), [], tutte.tolist())
    for s in me.materials:
        nuova.materials.append(s)
    nuova.polygons.foreach_set('material_index', np.repeat(mat, len(fc)))
    for nome, q in uv:
        largo = np.einsum('mk,fkd->fmd', pesi, q); l = nuova.uv_layers.new(name=nome)
        l.data.foreach_set('uv', largo[:, fc].reshape(-1))
    nuova.polygons.foreach_set('use_smooth', np.ones(len(nuova.polygons), bool)); nuova.update()
    o.data = nuova
    bm = bmesh.new(); bm.from_mesh(nuova); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=scala * 2e-6)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=scala * 1e-6); bm.to_mesh(nuova); bm.free()
    return massimo
