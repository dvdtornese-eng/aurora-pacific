"""Rimette in sesto un originale povero ma sano: un solido chiuso, curve morbide, texture con pannelli, chiodi e usura.

  python risana.py ricette/b5n.json --originale aereo-b5n.glb --uscita /tmp/lavoro/b5n-risanato.glb [--lato 2048]

Non inventa la forma: i pezzi sono quelli del file di partenza. Li chiude, li arrotonda, li unisce in un solido solo e dà loro una
texture nuova, perché quella vecchia è inservibile. Il risultato è l'«originale» che poi passa a prepara_aereo.py come tutti.
Quando arriva un modello migliore questo passo si salta: basta cambiare --originale e le misure della ricetta.

ricetta["risana"]  (metri, sistema del gioco dopo «posa», cioè muso a -z, apertura vera, x al centro, y e z del file):
  posa       {"muso": "+x", "apertura": 15.52}
  saldatura  distanza sotto cui due vertici sono lo stesso
  pezzi      nome → scatola [[x0,x1],[y0,y1],[z0,z1]]: ogni pezzo staccato prende il nome della prima scatola che lo contiene;
             "via": true lo toglie; "specchia": true butta i pezzi di sinistra e rifà la sinistra uguale alla destra. Chi non sta in nessuna scatola si chiama «cellula»
  morbido    {"giri": 2, "spigolo": 40}: suddivisioni, e angolo oltre il quale uno spigolo resta vivo
  vernici    nome del pezzo → {"tinta", "ruvido", "metallo"}
  linee      elenco di {"asse": "x|y|z|corda", "linee": […], "dove", "pezzo"}: giunti fra le lamiere
  corda      {"x": […], "davanti": […], "dietro": […]}: bordi dell'ala, per le linee a parti di corda
  vetri      {"pezzo", "montanti": {"z": […], "x": […], "y": […]}, "mezza": m, "sopra": y}
  consumo    elenco di {"dove", "quanto"}: dove la vernice è scrostata e si vede il metallo
  fumo       elenco di {"da": [x,y,z], "lungo": m, "largo": m}: nero degli scarichi, verso la coda
"""
import argparse
import json
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as B  # noqa: E402
import livrea as L  # noqa: E402

BASE = '#808080'


def posa(o, r):
    v = {'-x': (-1, 0, 0), '+x': (1, 0, 0), '-y': (0, -1, 0), '+y': (0, 1, 0)}[r['muso']]
    g = Matrix.Rotation(math.pi, 4, 'Z') if r['muso'] == '-y' else Vector(v).rotation_difference(Vector((0, 1, 0))).to_matrix().to_4x4()
    o.data.transform(g @ o.matrix_world)
    o.parent, o.matrix_world = None, Matrix.Identity(4)
    x = np.array([v.co.x for v in o.data.vertices])
    s = r['apertura'] / np.ptp(x)
    o.data.transform(Matrix.Translation((-(x.min() + x.max()) / 2 * s, 0, 0)) @ Matrix.Scale(s, 4))


def isole(bm):
    visti = set()
    for v in list(bm.verts):
        if v in visti:
            continue
        pila, g = [v], []
        visti.add(v)
        while pila:
            a = pila.pop()
            g.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in visti:
                    visti.add(b)
                    pila.append(b)
        yield g


def separa(o, r):
    """i pezzi staccati, ognuno chiuso e arrotondato: elenco di (nome, oggetto)"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=r['saldatura'])
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=r['saldatura'] / 4)
    pezzi = []
    for g in isole(bm):
        p = np.array([(v.co.x, v.co.z, -v.co.y) for v in g])
        nome, via, doppio = 'cellula', False, False
        for k, d in r['pezzi'].items():
            s = np.array(d['scatola'], float)
            if np.all(p.min(0) >= s[:, 0]) and np.all(p.max(0) <= s[:, 1]):
                nome, via, doppio = k, d.get('via', False), d.get('specchia', False)
                break
        facce = {f for v in g for f in v.link_faces}
        if via or len(facce) < 4 or doppio and p[:, 0].mean() < 0:
            continue
        nuovo = bmesh.new()
        mappa = {v: nuovo.verts.new(v.co) for v in g}
        for f in facce:
            try:
                nuovo.faces.new([mappa[v] for v in f.verts])
            except ValueError:
                pass                                              # faccia doppia
        chiudi(nuovo)
        me = bpy.data.meshes.new(nome)
        arrotonda(nuovo, r['morbido'])
        nuovo.to_mesh(me)
        nuovo.free()
        n = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(n)
        pezzi.append((nome, n))
        if doppio:
            m = bpy.data.objects.new(nome, me.copy())
            m.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
            m.data.flip_normals()
            bpy.context.scene.collection.objects.link(m)
            pezzi.append((nome, m))
    bm.free()
    return pezzi


def chiudi(bm):
    for _ in range(4):
        troppi = [e for e in bm.edges if len(e.link_faces) > 2]
        if troppi:                                                # fogli interni: via le facce più piccole
            via = {min(e.link_faces, key=lambda f: f.calc_area()) for e in troppi}
            bmesh.ops.delete(bm, geom=list(via), context='FACES')
        bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context='EDGES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bordo = [e for e in bm.edges if e.is_boundary]
        if not bordo:
            break
        bmesh.ops.holes_fill(bm, edges=bordo, sides=0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)


def arrotonda(bm, m):
    # da triangoli a quadrilateri dove si può: la suddivisione viene liscia invece che a grinze
    bmesh.ops.join_triangles(bm, faces=[f for f in bm.faces if len(f.verts) == 3], angle_face_threshold=math.radians(28), angle_shape_threshold=math.radians(60))
    if not m['giri']:
        return
    piega = bm.edges.layers.float.get('crease_edge') or bm.edges.layers.float.new('crease_edge')
    limite = math.radians(m['spigolo'])
    for e in bm.edges:
        a = e.calc_face_angle(0)
        e[piega] = 1.0 if a > limite * 1.4 else max(0.0, (a - limite) / (limite * .4)) if a > limite else 0.0
    me = bpy.data.meshes.new('t')
    bm.to_mesh(me)
    o = bpy.data.objects.new('t', me)
    bpy.context.scene.collection.objects.link(o)
    s = o.modifiers.new('s', 'SUBSURF')
    s.levels = s.render_levels = m['giri']
    s.uv_smooth = 'NONE'
    s.boundary_smooth = 'PRESERVE_CORNERS'
    d = bpy.context.evaluated_depsgraph_get()
    n = bpy.data.meshes.new_from_object(o.evaluated_get(d))
    bm.clear()
    bm.from_mesh(n)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bpy.data.objects.remove(o)


def unisci(pezzi):
    """un solido solo. Ogni pezzo porta il suo numero in un materiale: dopo l'unione si sa ancora chi è chi"""
    nomi = list(dict.fromkeys(n for n, _ in pezzi))
    mat = [bpy.data.materials.new('p_' + n) for n in nomi]
    for n, o in pezzi:
        for m in mat:
            o.data.materials.append(m)
        for f in o.data.polygons:
            f.material_index = nomi.index(n)
    pezzi = sorted(pezzi, key=lambda q: -len(q[1].data.polygons))
    tutto = pezzi[0][1]
    for n, o in pezzi[1:]:
        m = tutto.modifiers.new('u', 'BOOLEAN')
        m.solver, m.operation, m.object = 'MANIFOLD', 'UNION', o
        d = bpy.context.evaluated_depsgraph_get()
        nuova = bpy.data.meshes.new_from_object(tutto.evaluated_get(d), depsgraph=d)
        tutto.modifiers.clear()
        if len(nuova.polygons) <= len(tutto.data.polygons) * .5:
            B.di('ATTENZIONE: unione fallita con', n, len(o.data.polygons))
            continue
        tutto.data = nuova
        bpy.data.objects.remove(o)
    bm = bmesh.new()
    bm.from_mesh(tutto.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    # dove due pezzi si incrociano restano schegge lunghe e sottili: via le più grosse che si possono togliere tenendo chiuso il solido
    for d in (1e-3, 5e-4, 2e-4, 1e-4, 1e-5):
        q = bm.copy()
        bmesh.ops.dissolve_degenerate(q, edges=q.edges, dist=d)
        bmesh.ops.triangulate(q, faces=q.faces)
        aperti = sum(not e.is_manifold for e in q.edges)
        if not aperti:
            q.to_mesh(tutto.data)
            B.di('schegge tolte fino a', d)
            break
        q.free()
    bm.free()
    tutto.name = 'Risanato'
    B.di('unito:', len(tutto.data.polygons), 'triangoli, spigoli aperti', aperti)
    return tutto, nomi


# ------------------------------------------------------------------ texture

def linea(d, mezza, px):
    """copertura 0..1 di una riga larga 2·mezza alla distanza d, anche se è più sottile di un punto"""
    return np.clip((mezza - np.abs(d)) / px + .5, 0, 1) * min(1, 2 * mezza / px + .35)


def dipingi(o, nomi, r, lato):
    ids = o.data.attributes.new('pezzo', 'FLOAT_COLOR', 'CORNER')
    k = np.empty(len(o.data.polygons), np.int32)
    o.data.polygons.foreach_get('material_index', k)
    c = np.repeat((k / 32).astype(np.float32), 3)
    ids.data.foreach_set('color', np.stack([c, c, c, np.ones_like(c)], -1).ravel())
    m = B.materiale_emette('ids', attributo='pezzo')
    o.data.materials.clear()
    o.data.materials.append(m)
    o.data.polygons.foreach_set('material_index', np.zeros(len(k), np.int32))
    quale = np.rint(B.cuoci(o, 'EMIT', lato, margine=6)[..., 0] * 32).astype(np.int8)
    q = B.cuoci(o, 'POSITION', lato, margine=6)
    pieno = q[..., 3] > .5
    p = np.stack([q[..., 0], q[..., 2], -q[..., 1]], -1)
    n = L._normali(o, lato)
    px = 1 / L._px_metro(p, pieno)
    B.di(f'texture: {px * 1000:.1f} mm per punto')
    col = np.broadcast_to(B.srgb(BASE), (lato, lato, 3)).copy()
    ruv, met = np.full((lato, lato), .55, np.float32), np.zeros((lato, lato), np.float32)
    alto, riga, chiodi = (np.zeros((lato, lato), np.float32) for _ in range(3))
    tono = np.ones((lato, lato), np.float32)
    ax = np.abs(p[..., 0])
    C = r.get('corda')
    corda = None
    if C:
        da, a = np.interp(ax, C['x'], C['davanti']), np.interp(ax, C['x'], C['dietro'])
        corda = (p[..., 2] - da) / (a - da)
    for i, g in enumerate(r.get('linee', [])):
        w = L._dove({**g.get('dove', {}), 'sfuma': .004}, p, n)
        if 'pezzo' in g:
            w = w * np.isin(quale, [nomi.index(x) for x in g['pezzo']])
        asse = g['asse']
        v = corda * (a - da) if asse == 'corda' else ax if asse == 'x' else p[..., 'xyz'.index(asse)]
        lungo = p[..., 2] if asse == 'x' else ax if asse == 'corda' else (p[..., 1] + ax if asse == 'z' else p[..., 2])
        cella = np.zeros((lato, lato), np.float32)
        for u in g['linee']:
            t = u * (a - da) if asse == 'corda' else u
            d = v - t
            cella += d > 0
            l = linea(d, .0025, px) * w
            riga = np.maximum(riga, l)
            for s in (-.016, .016):                               # chiodi ai due lati del giunto, uno ogni 4 centimetri
                chiodi = np.maximum(chiodi, linea(d - s, .003, px) * (np.abs((lungo / .04) % 1 - .5) < .22) * w)
        tono *= 1 + (((np.sin(cella * 12.9898 + i * 78.233) * 43758.5453) % 1) - .5) * .07 * w
    alto -= riga * .0012 - chiodi * .0005
    # sporco che corre all'indietro, macchie larghe, giunti più scuri
    corre = B.rumore(p, [.05, .05, .9], 3) * .6 + B.rumore(p, [.018, .018, .4], 4) * .4
    lum = tono * (1 + (corre - .5) * .16) * (1 + (B.rumore(p, [.7, .5, 1.1], 5) - .5) * .20) * (1 + (B.rumore(p, [.02, .02, .02], 6) - .5) * .06)
    lum = lum * (1 - .42 * riga) * (1 - .12 * chiodi) * (1 - .10 * L.ndimage.gaussian_filter(riga, .012 / px) * 3)
    for f in r.get('fumo', []):
        for s in ((1, -1) if f['da'][0] else (1,)):
            z = p[..., 2] - f['da'][2]
            t = np.clip(z / f['lungo'], 0, 1)
            largo = f['largo'] * (.35 + .65 * t)
            dist = np.hypot(p[..., 0] - f['da'][0] * s, p[..., 1] - f['da'][1] - f.get('scende', 0) * t)
            k = np.exp(-(dist / largo) ** 2) * (z > -.02) * (1 - t) ** .8 * (.55 + .45 * corre)
            lum = lum * (1 - .75 * np.clip(k * 1.3, 0, 1))
            ruv = ruv + .25 * k
    col = col * lum[..., None]
    for g in r.get('consumo', []):
        w = L._dove(g['dove'], p, n)
        s = .5 * B.rumore(p, [.10, .10, .16], 7) + .3 * B.rumore(p, [.03, .03, .05], 8) + .2 * B.rumore(p, [.011, .011, .016], 9)
        k = np.clip((s - (1 - g['quanto'])) * 22, 0, 1) * w
        col += (B.srgb(r.get('metallo', '#B6B8B6')) - col) * k[..., None]
        met, ruv = np.maximum(met, k * .8), ruv + (.38 - ruv) * k
        alto -= k * .0003
    for nome, v in r.get('vernici', {}).items():
        k = quale == nomi.index(nome)
        if 'dove' in v:
            k = k & (L._dove(v['dove'], p, n) > .5)
        k = L.ndimage.gaussian_filter(k.astype(np.float32), .6)
        col += (B.srgb(v['tinta']) * (1 + (lum - 1) * .7)[..., None] - col) * k[..., None]
        ruv, met = ruv + (v.get('ruvido', .5) - ruv) * k, met + (v.get('metallo', 0) - met) * k
    V = r.get('vetri')
    if V:
        k = np.isin(quale, [nomi.index(x) for x in V['pezzo']]) & (p[..., 1] > np.interp(p[..., 2], V['davanzale']['z'], V['davanzale']['y']))
        telaio = np.zeros((lato, lato), np.float32)
        for asse, val in V['montanti'].items():
            for u in val:
                d = (ax if asse == 'x' else p[..., 'xyz'.index(asse)]) - u
                telaio = np.maximum(telaio, linea(d, V['mezza'], px))
        dav = p[..., 1] - np.interp(p[..., 2], V['davanzale']['z'], V['davanzale']['y'])
        telaio = np.maximum(telaio, linea(dav, V['mezza'], px))
        w = L.ndimage.gaussian_filter(k.astype(np.float32), .6) * (1 - telaio)
        fondo = B.srgb(V.get('tinta', '#4c5160')) * (.75 + .5 * B.rumore(p, [.3, .25, .5], 11))[..., None]
        col += (fondo - col) * w[..., None]
        ruv += (.12 - ruv) * w
        alto -= w * .004
    # dal rilievo in metri alla mappa delle normali: la pendenza lungo i due assi della texture
    gy, gx = np.gradient(L.ndimage.gaussian_filter(alto, .5), px)
    nn = np.stack([-gx, gy, np.ones_like(gx)], -1)
    nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    return np.clip(col, 0, 1), np.stack([np.ones_like(ruv), np.clip(ruv, .1, 1), np.clip(met, 0, 1)], -1), nn * .5 + .5


def main():
    a = argparse.ArgumentParser()
    a.add_argument('ricetta')
    a.add_argument('--originale', required=True)
    a.add_argument('--uscita', required=True)
    a.add_argument('--lato', type=int, default=4096)
    a.add_argument('--fino', default='', choices=['', 'forma'])
    a = a.parse_args()
    r = json.load(open(a.ricetta, encoding='utf-8'))['risana']
    B.vuota()
    bpy.ops.import_scene.gltf(filepath=a.originale)
    for o in list(bpy.context.scene.objects):
        if o.type != 'MESH' or o.name.startswith('lod'):
            bpy.data.objects.remove(o)
    o = next(iter(bpy.context.scene.objects))
    posa(o, r['posa'])
    pezzi = separa(o, r)
    bpy.data.objects.remove(o)
    B.di('pezzi:', [(n, len(x.data.polygons)) for n, x in pezzi])
    tutto, nomi = unisci(pezzi)
    B.solo(tutto)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(r['morbido'].get('ombra', 35)))
    if a.fino == 'forma':
        bpy.ops.wm.save_as_mainfile(filepath=a.uscita[:-4] + '.blend')
        return
    B.srotola(tutto, a.lato)
    col, orm, nor = dipingi(tutto, nomi, r, a.lato)
    base = a.uscita[:-4]
    f = [B.salva(col, base + '_colore.png'), B.salva(orm, base + '_orm.png', True), B.salva(nor, base + '_normali.png', True)]
    tutto.data.materials.clear()
    tutto.data.materials.append(B.materiale_gioco('Risanato', *f))
    B.esporta([tutto], a.uscita)


if __name__ == '__main__':
    main()
