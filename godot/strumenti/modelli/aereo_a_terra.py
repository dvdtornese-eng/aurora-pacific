"""Un aereo già pronto del gioco, fermo a terra col carrello fuori, in un .glb solo con la sua immagine: è l'«originale» da cui
prepara_edificio.py fa le file di aerei parcheggiati. Dice anche di quanti gradi impennarlo perché tocchi con ruote e ruotino.

  python aereo_a_terra.py uscita.glb corpo.glb [--colore immagine.webp] [--carrello altro.glb] [--elica aereo.glb:x,y,z,scala]… [--vetri x0,x1,y0,y1,z0,z1]…
                                        [--senza nome]… [--gira-elica gradi] [--vetro-scuro] [--solo-fuori]

Ciò che si aggiunge (carrello ed eliche di un altro file) non ha la sua immagine: la tinta gliela dà la ricetta con le «zone».
Con gli aerei nuovi del gioco (vetri e abitacolo veri): «--vetro-scuro» dà ai vetri il punto più scuro dell'immagine, «--solo-fuori»
toglie ciò che a terra non si vede mai (l'abitacolo chiuso) perché non consumi triangoli, «--gira-elica» ferma le pale a un altro angolo,
«--senza» leva un pezzo intero (una canna di mitragliatrice che a terra si smonta).
"""
import argparse

import bpy  # prima di bmesh: sta dentro bpy
import bmesh
import numpy as np
from mathutils import Matrix
from PIL import Image

import base as B
from prepara_edificio import visibili


def punto_scuro(file, lato=16):
    """le coordinate di texture del quadratino più scuro e uniforme dell'immagine"""
    a = np.asarray(Image.open(file).convert('L'), np.float32)
    h, w = a.shape[0] // lato, a.shape[1] // lato
    q = a[:h * lato, :w * lato].reshape(h, lato, w, lato)
    y, x = np.unravel_index((q.mean((1, 3)) + 2 * q.std((1, 3))).argmin(), (h, w))
    return (x + .5) * lato / a.shape[1], 1 - (y + .5) * lato / a.shape[0]


def main():
    p = argparse.ArgumentParser()
    p.add_argument('uscita')
    p.add_argument('corpo')
    p.add_argument('--colore')
    p.add_argument('--carrello')
    p.add_argument('--vetri', action='append', default=[])
    p.add_argument('--elica', action='append', default=[])
    p.add_argument('--senza', action='append', default=[])
    p.add_argument('--gira-elica', type=float, default=0.0)
    p.add_argument('--vetro-scuro', action='store_true')
    p.add_argument('--solo-fuori', action='store_true')
    a = p.parse_args()
    B.vuota()
    bpy.ops.import_scene.gltf(filepath=a.corpo)
    for t in bpy.data.actions:                                   # l'animazione «carrello» finisce con tutto giù
        if t.name.split('_')[0] == 'carrello' or 'carrello' in t.name:
            bpy.context.scene.frame_end = max(bpy.context.scene.frame_end, int(t.frame_range[1]))
            ultimo = t.frame_range[1]
            bpy.context.scene.frame_set(int(np.ceil(ultimo)))
    bpy.context.view_layer.update()
    suoi = [o for o in bpy.data.objects if o.type == 'MESH']
    if a.carrello:
        bpy.ops.import_scene.gltf(filepath=a.carrello)
    for e in a.elica:
        file, dove = e.rsplit(':', 1)
        x, y, z, k = map(float, dove.split(','))
        prima = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=file)
        for o in set(bpy.data.objects) - prima:
            if o.type == 'MESH' and o.name.startswith('Elica'):
                q = B.leggi(o)                                   # il perno è lo zero dell'elica
                q.v = (q.v - np.array(o.matrix_world.translation)) * k + (x, y, z)
                q.crea('Elica_messa')
        for o in set(bpy.data.objects) - prima:
            if not o.name.startswith('Elica_messa'):
                bpy.data.objects.remove(o)
    for v in a.vetri:                                            # cabina col solo telaio: i vetri sono il suo stesso guscio, un filo dentro
        q = np.array(list(map(float, v.split(',')))).reshape(3, 2)
        p = B.leggi(suoi[0]).v
        p = p[((p >= q[:, 0]) & (p <= q[:, 1])).all(1)]
        bm = bmesh.new()
        for x in p.mean(0) + (p - p.mean(0)) * .97:
            bm.verts.new(x)
        g = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=[x for x in set(g['geom_interior'] + g['geom_unused']) if isinstance(x, bmesh.types.BMVert)], context='VERTS')
        d = bpy.data.meshes.new('Vetri')
        bm.to_mesh(d)
        bm.free()
        bpy.context.scene.collection.objects.link(bpy.data.objects.new('Vetri', d))
    pezzi = [o for o in bpy.data.objects if o.type == 'MESH' and o.name not in a.senza]
    posti = [o.matrix_world.copy() for o in pezzi]
    for o in pezzi:
        o.animation_data_clear()
    for o in [o for o in bpy.data.objects if o.name in a.senza]:
        bpy.data.objects.remove(o)
    suoi = [o for o in suoi if o in pezzi]
    for o, m in zip(pezzi, posti):
        o.parent = None
        if a.gira_elica and o.name.startswith('Elica'):          # attorno al suo mozzo, lungo l'asse di volo
            t = Matrix.Translation(m.translation)
            m = t @ Matrix.Rotation(np.radians(a.gira_elica), 4, 'Y') @ t.inverted() @ m
        o.matrix_world = m
        B.solo(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        B.di(o.name, B.triangoli(o), B.leggi(o).v.min(0).round(2), B.leggi(o).v.max(0).round(2))
    ruote = np.concatenate([B.leggi(o).v for o in pezzi])
    av, die = ruote[ruote[:, 1] > ruote[:, 1].min() * .3], ruote[ruote[:, 1] < ruote[:, 1].min() * .5]
    coda = [o for o in pezzi if o.name.startswith('Carrello_coda')]  # un ruotino a parte: la pancia può stare più bassa di lui
    if coda:
        die = np.concatenate([B.leggi(o).v for o in coda])
    d, c = av[av[:, 2].argmin()], die[die[:, 2].argmin()]
    B.di('impenna', round(float(np.degrees(np.arctan2(c[2] - d[2], d[1] - c[1]))), 2), 'ruote', d.round(2), 'ruotino', c.round(2))
    if a.colore:
        m = B.materiale_gioco('vernice', a.colore)
        for o in pezzi:
            o.data.materials.clear()
            o.data.materials.append(m)
    for o in pezzi:                                              # i colori dei vertici del gioco web scurirebbero tutto
        while o.data.color_attributes:
            o.data.color_attributes.remove(o.data.color_attributes[0])
    altri = [o for o in pezzi if o not in suoi]
    for o in altri:
        o.data.materials.clear()
        o.data.materials.append(suoi[0].data.materials[0])
        if not o.data.uv_layers:
            o.data.uv_layers.new(name='UVMap')
        for u in o.data.uv_layers.active.data:
            u.uv = (.5, .5)
    if a.vetro_scuro and a.colore:
        scuro = punto_scuro(a.colore)
        for o in pezzi:
            if o.name.startswith('Vetro'):
                for u in o.data.uv_layers.active.data:
                    u.uv = scuro
    tutto = B.fondi([o for o in pezzi if o in suoi] + altri, 'Aereo')
    if a.solo_fuori:                                             # da ogni parte, anche da sotto: resta tutta la pelle di fuori
        angoli = [(.9, .05, .05), (.05, .9, .05), (.05, .05, .9)]          # un triangolo grande coperto a metà resta
        si = visibili(tutto, 1, (-70, -35, -8, 4, 14, 28, 50, 80), True, [(1 / 3,) * 3, *angoli, (.45, .45, .1), (.1, .45, .45), (.45, .1, .45)])
        B.di('solo fuori:', int(si.sum()), 'triangoli di', len(si))
        bm = bmesh.new()                                         # tolti sul posto: spigoli vivi e normali restano quelli
        bm.from_mesh(tutto.data)
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.where(~si)[0]], context='FACES')
        bm.to_mesh(tutto.data)
        bm.free()
    bpy.ops.export_scene.gltf(filepath=a.uscita, export_format='GLB', export_image_format='AUTO', export_animations=False)
    B.di('scritto', a.uscita)


if __name__ == '__main__':
    main()
