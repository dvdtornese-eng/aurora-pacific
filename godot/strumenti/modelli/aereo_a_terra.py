"""Un aereo già pronto del gioco, fermo a terra col carrello fuori, in un .glb solo con la sua immagine: è l'«originale» da cui
prepara_edificio.py fa le file di aerei parcheggiati. Dice anche di quanti gradi impennarlo perché tocchi con ruote e ruotino.

  python aereo_a_terra.py uscita.glb corpo.glb [--colore immagine.webp] [--carrello altro.glb] [--elica aereo.glb:x,y,z,scala]… [--vetri x0,x1,y0,y1,z0,z1]…

Ciò che si aggiunge (carrello ed eliche di un altro file) non ha la sua immagine: la tinta gliela dà la ricetta con le «zone».
"""
import argparse

import bpy  # prima di bmesh: sta dentro bpy
import bmesh
import numpy as np

import base as B


def main():
    p = argparse.ArgumentParser()
    p.add_argument('uscita')
    p.add_argument('corpo')
    p.add_argument('--colore')
    p.add_argument('--carrello')
    p.add_argument('--vetri', action='append', default=[])
    p.add_argument('--elica', action='append', default=[])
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
    pezzi = [o for o in bpy.data.objects if o.type == 'MESH']
    posti = [o.matrix_world.copy() for o in pezzi]
    for o in pezzi:
        o.animation_data_clear()
    for o, m in zip(pezzi, posti):
        o.parent = None
        o.matrix_world = m
        B.solo(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        B.di(o.name, B.triangoli(o), B.leggi(o).v.min(0).round(2), B.leggi(o).v.max(0).round(2))
    ruote = np.concatenate([B.leggi(o).v for o in pezzi])
    av, die = ruote[ruote[:, 1] > ruote[:, 1].min() * .3], ruote[ruote[:, 1] < ruote[:, 1].min() * .5]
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
    B.fondi([o for o in pezzi if o in suoi] + altri, 'Aereo')
    bpy.ops.export_scene.gltf(filepath=a.uscita, export_format='GLB', export_image_format='AUTO', export_animations=False)
    B.di('scritto', a.uscita)


if __name__ == '__main__':
    main()
