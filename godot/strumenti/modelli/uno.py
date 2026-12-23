"""Un originale con più materiali (immagini o colori pieni) ridotto a una maglia con una sola immagine, come la vuole prepara_edificio.py.

  python uno.py ricette/uno_<id>.json --originale file.glb --uscita /tmp/modelli/<id>.glb

Nella ricetta:
  togli: [{"oggetto": nome, "y": [a, b], "z": [a, b], "zmax": q, "rosso": true}]   pezzi staccati da levare (y e z: il loro centro)
  tinte: {materiale: "#RRGGBB"}    i colori pieni da cambiare
  riduci: {"spiana": gradi, "tetti": {nome oggetto: triangoli}}   per gli originali pieni di minuteria, che la
          riduzione tutta insieme di prepara_edificio accartoccia: prima le facce piane si fondono, poi ogni oggetto ha il suo tetto
  spegni: {"immagine": inizio del nome, "in": "#RRGGBB"}   nelle tavolozze di colori, rosso e verde vivi diventano quel colore
  lato:  lato dell'immagine, px
Si tolgono pezzi, si cambiano colori e si alleggerisce: la forma resta quella dell'originale.
"""
import argparse
import json

import bpy
import bmesh  # dopo bpy: è lui che lo porta
import numpy as np


def rosso(o, facce, uv):
    """il pezzo è verniciato di rosso nella sua immagine"""
    for n in o.data.materials[facce[0].material_index].node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image.colorspace_settings.name == 'sRGB':
            w, h = n.image.size
            u = facce[0].loops[0][uv].uv
            i = (int((u.y % 1) * (h - 1)) * w + int((u.x % 1) * (w - 1))) * 4
            r, g, b = n.image.pixels[i:i + 3]
            return r > .55 and g < .35 and b < .35
    return False


def levare(o, regole):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    uv = bm.loops.layers.uv.active
    visti, via = set(), []
    for f in bm.faces:
        if f in visti:
            continue
        pila, pezzo = [f], []
        visti.add(f)
        while pila:
            x = pila.pop()
            pezzo.append(x)
            for e in x.edges:
                for y in e.link_faces:
                    if y not in visti:
                        visti.add(y)
                        pila.append(y)
        p = np.array([o.matrix_world @ v.co for x in pezzo for v in x.verts])
        c = (p.min(0) + p.max(0)) / 2
        for q in regole:
            if (all(q[n][0] <= c[k] <= q[n][1] for k, n in enumerate('xyz') if n in q)
                    and p[:, 2].max() <= q.get('zmax', 1e9) and (not q.get('rosso') or rosso(o, pezzo, uv))):
                via += pezzo
                break
    bmesh.ops.delete(bm, geom=via, context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    print(f'{o.name}: via {len(via)} facce')


def alleggerire(o, spiana, tetto):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_limit(bm, angle_limit=np.radians(spiana), verts=bm.verts, edges=bm.edges, delimit={'MATERIAL'})
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    o.data.calc_loop_triangles()
    n = len(o.data.loop_triangles)
    if tetto and n > tetto:
        d = o.modifiers.new('riduci', 'DECIMATE')
        d.ratio = tetto / n
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=d.name)
    o.data.calc_loop_triangles()
    print(f'{o.name}: {n} → {len(o.data.loop_triangles)} triangoli')


def spegnere(immagine, esa):
    """nelle tavolozze (un colore per casella) il rosso e il verde vivi diventano il colore dato"""
    nuovo = [int(esa[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    px = np.array(immagine.pixels[:]).reshape(-1, 4)
    r, g, b = px[:, 0], px[:, 1], px[:, 2]
    vivo = ((r > g + .15) & (r > b + .15)) | ((g > r + .15) & (g > b + .15))
    px[vivo, :3] = nuovo
    immagine.pixels = px.ravel()
    immagine.pack()
    print(f'{immagine.name}: spente {int(vivo.sum())} caselle')


def lineare(esa):
    c = np.array([int(esa[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return (*np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4), 1)


def main():
    a = argparse.ArgumentParser()
    a.add_argument('ricetta')
    a.add_argument('--originale', required=True)
    a.add_argument('--uscita', required=True)
    a = a.parse_args()
    r = json.load(open(a.ricetta, encoding='utf-8'))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.originale)
    maglie = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    for o in maglie:
        regole = [q for q in r.get('togli', []) if q['oggetto'] == o.name]
        if regole:
            levare(o, regole)
        if 'riduci' in r:
            alleggerire(o, r['riduci']['spiana'], r['riduci']['tetti'].get(o.name))
    if 'spegni' in r:
        for i in [i for i in bpy.data.images if i.name.startswith(r['spegni']['immagine'])]:
            spegnere(i, r['spegni']['in'])
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in maglie:
        o.select_set(True)
        if not o.data.uv_layers:
            o.data.uv_layers.new(name='UVMap')
        o.data.uv_layers[0].name = 'UVMap'
    bpy.context.view_layer.objects.active = maglie[0]
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    o = maglie[0]
    bm = bmesh.new()                              # le facce senza area danno isole lunghissime, che schiacciano tutte le altre
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-4)
    bm.to_mesh(o.data)
    bm.free()
    nuovo = o.data.uv_layers.new(name='atlante')
    o.data.uv_layers.active = nuovo
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=np.radians(66), island_margin=0, correct_aspect=False)   # se no la tavolozza 128x4 schiaccia tutto in una striscia
    bpy.ops.object.mode_set(mode='OBJECT')
    u = np.array([d.uv for d in o.data.uv_layers['atlante'].data])
    largo = np.ptp(u, axis=0)
    print('immagine usata', largo.round(3))
    assert largo.min() > .5, 'lo srotolamento usa solo una striscia dell’immagine: i colori andrebbero persi'

    img = bpy.data.images.new('atlante', r['lato'], r['lato'])
    for m in o.data.materials:
        nt = m.node_tree
        principale = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        colore = None
        if principale and principale.inputs['Base Color'].links:
            nodo = principale.inputs['Base Color'].links[0].from_node
            colore = nodo.image if nodo.type == 'TEX_IMAGE' else next((n.image for n in nt.nodes if n.type == 'TEX_IMAGE' and n.image.colorspace_settings.name == 'sRGB'), None)
        tinta = tuple(principale.inputs['Base Color'].default_value) if principale else (.5, .5, .5, 1)
        if m.name in r.get('tinte', {}):
            colore, tinta = None, lineare(r['tinte'][m.name])
        nt.nodes.clear()
        fine, emette = nt.nodes.new('ShaderNodeOutputMaterial'), nt.nodes.new('ShaderNodeEmission')
        nt.links.new(emette.outputs[0], fine.inputs[0])
        if colore:
            t, dove = nt.nodes.new('ShaderNodeTexImage'), nt.nodes.new('ShaderNodeUVMap')
            dove.uv_map = 'UVMap'
            t.image = colore
            nt.links.new(dove.outputs[0], t.inputs[0])
            nt.links.new(t.outputs[0], emette.inputs[0])
        else:
            emette.inputs[0].default_value = tinta
        cotta = nt.nodes.new('ShaderNodeTexImage')
        cotta.image = img
        nt.nodes.active = cotta
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = 1
    bpy.ops.object.bake(type='EMIT', margin=4)
    img.pack()

    uno = bpy.data.materials.new('uno')
    uno.use_nodes = True
    t = uno.node_tree.nodes.new('ShaderNodeTexImage')
    t.image = img
    uno.node_tree.links.new(t.outputs[0], uno.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
    o.data.materials.clear()
    o.data.materials.append(uno)
    for f in o.data.polygons:
        f.material_index = 0
    o.data.uv_layers.remove(o.data.uv_layers['UVMap'])
    bpy.ops.export_scene.gltf(filepath=a.uscita, export_format='GLB', use_selection=True)
    o.data.calc_loop_triangles()
    p = np.array([v.co for v in o.data.vertices])
    print('fatto', len(o.data.loop_triangles), 'triangoli, misure', np.ptp(p, axis=0).round(2))
    # il profilo per il lungo (quota più alta a fette): per dire dov'è la prua
    for k in (0, 1):
        fette = np.linspace(p[:, k].min(), p[:, k].max(), 11)
        print('xy'[k], [round(float(p[(p[:, k] >= x) & (p[:, k] <= y), 2].max()), 2) for x, y in zip(fette, fette[1:])])


if __name__ == '__main__':
    main()
