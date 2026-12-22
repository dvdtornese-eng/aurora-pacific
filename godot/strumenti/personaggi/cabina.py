# Il pilota seduto in cabina, dal modello del gioco web (Meshy, già seduto e con lo scheletro) a quello per Godot.
#   python cabina.py ENTRATA.glb USCITA.glb usa|giap        (python con bpy 5.3)
# Cosa cambia: niente numeri compressi (Godot non legge KHR_mesh_quantization); le 13 ossa stanno tutte dritte, così un giro
# attorno a y è un giro a sinistra dell'aereo e chi lo muove non deve sapere com'erano fatte; la pelle dell'americano, che
# Meshy ha fatto verdastra, è scaldata nella texture; le mani, che erano aperte, si chiudono sui comandi; il taglio delle gambe
# (sotto il cruscotto) è netto e senza fili. Il resto della forma e la posa sono quelli del file di partenza.
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ridotto import scalda

entrata, uscita, tipo = sys.argv[-3:]
CALDO = {'usa': (1.10, 0.97, 0.84), 'giap': (1.02, 0.99, 0.97)}[tipo]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrata)
vecchio = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
maglia = next(o for o in bpy.context.scene.objects if o.type == 'MESH' and o.vertex_groups)
for o in list(bpy.context.scene.objects):
    if o not in (vecchio, maglia): bpy.data.objects.remove(o)
bpy.context.view_layer.update()
capi = {b.name: (vecchio.matrix_world @ b.head_local).copy() for b in vecchio.data.bones}
padri = {b.name: b.parent.name if b.parent else None for b in vecchio.data.bones}

# la posa che si vede diventa la forma della maglia
bpy.context.view_layer.objects.active = maglia
for m in list(maglia.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
mondo = maglia.matrix_world.copy(); maglia.parent = None
maglia.data.transform(mondo); maglia.matrix_world = Matrix.Identity(4)
bpy.data.objects.remove(vecchio)

ar = bpy.data.armatures.new('Scheletro'); nuovo = bpy.data.objects.new('Scheletro', ar); bpy.context.scene.collection.objects.link(nuovo)
bpy.context.view_layer.objects.active = nuovo; bpy.ops.object.mode_set(mode='EDIT')
for n, c in capi.items():
    b = ar.edit_bones.new(n); b.head = c; b.tail = c + Vector((0, 0, 0.06)); b.roll = 0
for n, p in padri.items():
    if p: ar.edit_bones[n].parent = ar.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
maglia.name = 'Pilota'; maglia.parent = nuovo
maglia.modifiers.new('ossa', 'ARMATURE').object = nuovo

# le mani: dalle nocche in poi le dita si piegano verso il palmo, un poco alla volta, come attorno a un'impugnatura
NOCCHE, DITA, CHIUSA = 0.085, 0.085, math.radians(165)      # m dal polso, m di dita, quanto si chiudono in tutto
co = np.array([v.co for v in maglia.data.vertices])
for l, palmo in (('Dx', Vector((-1, 0, 0))), ('Sx', Vector((1, 0, 0)))):
    g = maglia.vertex_groups['Mano' + l].index
    w = np.array([next((x.weight for x in v.groups if x.group == g), 0.0) for v in maglia.data.vertices])
    polso = capi['Mano' + l]; mia = np.nonzero(w > 0.5)[0]
    punta = Vector(co[mia].mean(0)) - polso; avanti = punta.normalized()
    verso = (palmo - avanti * palmo.dot(avanti)).normalized(); raggio = DITA / CHIUSA
    for i in mia:
        p = Vector(co[i]) - polso; t = p.dot(avanti) - NOCCHE
        if t <= 0: continue
        lato = p.dot(verso); resto = p - avanti * p.dot(avanti) - verso * lato
        a = min(t / DITA, 1.0) * CHIUSA; oltre = max(0.0, t - DITA)
        # la linea di mezzo della mano diventa un arco di cerchio col centro dalla parte del palmo
        r = raggio - lato
        q = avanti * (NOCCHE + r * math.sin(a) + oltre * math.cos(a)) + verso * (raggio - r * math.cos(a) + oltre * math.sin(a)) + resto
        maglia.data.vertices[i].co = polso + q
    print('mano', l, 'lunga', round(max((Vector(co[i]) - polso).dot(avanti) for i in mia), 3))

# le gambe: taglio dritto poco prima del ginocchio, via i fili e i pezzetti staccati
bac = maglia.vertex_groups['Bacino'].index
bm = bmesh.new(); bm.from_mesh(maglia.data); strato = bm.verts.layers.deform.verify()
gambe = [f for f in bm.faces if all(v[strato].get(bac, 0) > 0.5 for v in f.verts)]
fronte = np.percentile([v.co.y for f in gambe for v in f.verts], 99) - 0.05
geo = list({x for f in gambe for x in (*f.verts, *f.edges)}) + gambe
bmesh.ops.bisect_plane(bm, geom=geo, plane_co=(0, fronte, 0), plane_no=(0, 1, 0), clear_outer=True)
# pezzi staccati: lungo i bordi della texture i punti sono doppi, quindi si guarda chi sta nello stesso posto
posto = lambda v: tuple(round(x, 4) for x in v.co)
vicini, qui = {}, {}
for v in bm.verts: qui.setdefault(posto(v), []).append(v)
for e in bm.edges:
    i, j = posto(e.verts[0]), posto(e.verts[1]); vicini.setdefault(i, set()).add(j); vicini.setdefault(j, set()).add(i)
visti, isole = set(), []
for q in qui:
    if q in visti: continue
    pila, isola = [q], []; visti.add(q)
    while pila:
        x = pila.pop(); isola += qui[x]
        for y in vicini.get(x, ()):
            if y not in visti: visti.add(y); pila.append(y)
    isole.append(isola)
butta = [v for i in isole if len(i) < 40 and np.mean([v[strato].get(bac, 0) for v in i]) > 0.5 for v in i]
bmesh.ops.delete(bm, geom=butta, context='VERTS'); bm.to_mesh(maglia.data); bm.free(); maglia.data.update()
print('tagliate a', round(fronte, 3), 'tolti', len(butta), 'punti staccati')

mt = maglia.data.materials[0]; nodi = mt.node_tree.nodes
principale = next(n for n in nodi if n.type == 'BSDF_PRINCIPLED')
im = principale.inputs['Base Color'].links[0].from_node.image
scalda(maglia, im, 'Testa', CALDO)
im.name = 'colore'
for n in nodi:
    if n.type == 'TEX_IMAGE' and n.image is not im: n.image.name = 'normali'
mt.name = 'Pilota'; mt.use_backface_culling = True
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', export_skins=True, export_yup=True, export_image_format='WEBP',
                          export_image_quality=88, export_animations=False, export_tangents=False)
print('fatto', uscita, os.path.getsize(uscita) // 1024, 'KB', len(maglia.data.loop_triangles), 'triangoli', len(capi), 'ossa')
