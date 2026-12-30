"""La copia lontana di una nave, fatta dalla nave finita: una pelle sola (voxel), semplificata, con gli spigoli vivi e la tinta
cotta da quella vicina, occlusione compresa. I fili e le antenne più sottili della grana spariscono interi: niente pezzi sospesi.

  python lontano.py fubuki [--triangoli 5800] [--grana .3] [--togli 8]      rifà mezzi/navi/fubuki/fubuki_lontano.*
"""
import argparse
import json
import os

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import base as B


def da_fuori(q, corpo, altri, raggi=48):
    """quali triangoli si vedono da fuori: un raggio dal loro centro arriva lontano senza toccare niente"""
    v, t, n = [], [], 0
    for m in [corpo] + altri:
        v.append(m.v)
        t.append(m.t + n)
        n += len(m.v)
    albero = BVHTree.FromPolygons(np.concatenate(v).tolist(), np.concatenate(t).tolist())
    k = np.arange(raggi) + .5
    al, az = np.arccos(1 - 1.3 * k / raggi), np.pi * (1 + 5 ** .5) * k          # fino a poco sotto l'orizzonte
    d = np.stack([np.cos(az) * np.sin(al), np.sin(az) * np.sin(al), np.cos(al)], 1)
    a = q.v[q.t]
    c = a.mean(1)
    norm = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    norm /= np.linalg.norm(norm, axis=1, keepdims=True) + 1e-9
    si = np.zeros(len(c), bool)
    verso = norm @ d.T
    c = c + norm * .02
    D = [Vector(x) for x in d]
    for i in range(len(c)):
        p = Vector(c[i])
        for j in np.flatnonzero(verso[i] > .05):
            if albero.ray_cast(p, D[j], 400)[0] is None:
                si[i] = True
                break
    B.di('da fuori si vedono', int(si.sum()), 'triangoli su', len(si))
    return si


def forma(copie, quanti, grana, togli, nome='Lontano', gonfia=None):
    from prepara_nave import grandi_pezzi
    piani = [c for c in copie if c.data.materials[0].name.startswith('ponte')]      # il ponte di volo è già leggero e resta piatto
    quanti -= sum(B.triangoli(c) for c in piani)
    corpo = B.fondi([c for c in copie if c not in piani], 'Corpo')
    B.solo(corpo)
    B.applica(corpo, 'WELD', merge_threshold=.01)
    if gonfia:                                                   # alberi più sottili della grana: solo qui si ingrossano, o spariscono
        quota, di = gonfia
        normali = [v.normal.copy() for v in corpo.data.vertices]
        for v, n in zip(corpo.data.vertices, normali):
            if v.co.z > quota:
                v.co += n * di
    if piani:                                                    # sotto il ponte lo scafo è aperto: gli serve uno spessore
        B.applica(corpo, 'SOLIDIFY', thickness=.7, offset=-1)
    B.applica(corpo, 'REMESH', mode='VOXEL', voxel_size=grana)
    if piani:
        B.riduci(corpo, 70000)
    q = B.leggi(corpo)
    if piani:
        q = q.prendi(da_fuori(q, B.leggi(corpo), [B.leggi(c) for c in piani]))
    q = q.prendi(grandi_pezzi(q, togli))
    bpy.data.objects.remove(corpo)
    o = q.crea(nome)
    B.riduci(o, quanti)
    q = B.leggi(o)                                               # la semplificazione può staccare un moncone: via anche quello
    q = q.prendi(grandi_pezzi(q, togli))
    bpy.data.objects.remove(o)
    o = q.crea(nome)
    o.data.set_sharp_from_angle(angle=np.radians(35))
    if piani:
        o.data.materials.append(piani[0].data.materials[0])
        o = B.fondi([o] + piani, nome)
        for p in o.data.polygons:
            p.material_index = 0
    B.di('lontano', B.triangoli(o), 'triangoli')
    return o


def tinta(o, pezzi, colori, orm, lato):
    """la tinta da lontano: colore della nave vicina per l'ombra delle rientranze, che da lontano nessun'altra mappa darebbe"""
    from prepara_nave import spoglio
    o.data.materials.clear()
    o.data.materials.append(spoglio('lontano'))
    B.srotola(o, lato, 66, 3)
    nomi = [p.data.materials[0].name for p in pezzi]
    sporge = max(o.dimensions) * .004

    def cotta(mappe):
        em = {k: B.materiale_emette('e_' + k, img=B.immagine(v)) for k, v in mappe.items()}
        for p, n in zip(pezzi, nomi):
            p.data.materials[0] = em[n]
        return B.cuoci(o, 'EMIT', lato, pezzi, sporge, sporge * 4, 4, 4)[..., :3]
    c = cotta(colori)
    a = cotta(orm)[..., :1]                                      # letta come colore: più scura del vero, corretta qui sotto
    a = np.clip(a, 0, 1) ** (1 / 2.2)
    o.data.materials[0] = spoglio('lontano')
    return c * (.15 + .85 * a)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('id')
    p.add_argument('--triangoli', type=int, default=5800)
    p.add_argument('--grana', type=float, default=.3)
    p.add_argument('--togli', type=float, default=8)
    a = p.parse_args()
    from prepara_nave import MEZZI
    d = os.path.join(MEZZI, a.id)
    B.vuota()
    bpy.ops.import_scene.gltf(filepath=f'{d}/{a.id}.glb')
    pezzi = [o for o in bpy.data.objects if o.type == 'MESH']
    copie = []
    for o in pezzi:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        c.parent = None
        c.matrix_world = o.matrix_world
        B.solo(c)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        copie.append(c)
    o = forma(copie, a.triangoli, a.grana, a.togli)
    nomi = {q.data.materials[0].name for q in pezzi}
    file = lambda n, m: f'{d}/{a.id}_{m}.webp' if n == 'vernice' else f'{d}/{a.id}_{n}_{m}.webp'
    via = f'{d}/{a.id}_lontano_colore.webp'
    lato = bpy.data.images.load(via).size[0]
    B.salva(tinta(o, pezzi, {n: file(n, 'colore') for n in nomi}, {n: file(n, 'orm') for n in nomi}, lato), via)
    o.data.validate(clean_customdata=False)
    B.esporta([o], f'{d}/{a.id}_lontano.glb')
    s = json.load(open(f'{d}/scheda.json'))
    s['triangoli']['lontano'] = B.triangoli(o)
    B.scrivi_json(f'{d}/scheda.json', s)


if __name__ == '__main__':
    main()
