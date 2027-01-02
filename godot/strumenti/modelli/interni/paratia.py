# La paratia del muso del B-26: nel gioco è lamiera dell'aereo, in ombra, e quasi non prende luce (abitacolo.gdshaderinc le dà 0,03).
# Le si mette davanti un pannello con la vernice e la luce dei mobili di cabina (0,2), con tre nervature perché non sia una lastra.
#   blender -b --factory-startup --python-exit-code 1 --python paratia.py -- interni.glb b26.glb uscita.glb
import bpy, sys
from mathutils import Vector

ENTRA, CORPO, ESCE = sys.argv[sys.argv.index('--') + 1:]
Y = 5.83                      # piano della paratia, in coordinate Blender (z = -5,83 nel gioco); il pilota sta a y minore
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=CORPO)
C = bpy.data.objects['Corpo']
V, F = [], []
for p in C.data.polygons:
    q = [C.matrix_world @ C.data.vertices[i].co for i in p.vertices]
    if all(abs(v.y - Y) < 0.02 for v in q) and (C.matrix_world.to_3x3() @ p.normal).y < -0.9:
        F.append([len(V) + k for k in range(len(q))])
        V += [Vector((v.x, Y - 0.012, v.z)) for v in q]
assert len(F) >= 20, 'paratia non trovata'
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)

bpy.ops.import_scene.gltf(filepath=ENTRA)
I = bpy.data.objects['Interni']
tris = lambda: sum(len(p.vertices) - 2 for p in I.data.polygons)
prima = tris()
colore = I.data.color_attributes[0]

# riquadri dell'atlante (coordinate Blender, v dal basso): lamiera verde rivettata e un suo pezzo liscio per le nervature
VERDE, LISCIA = (0.01, 0.51, 0.49, 0.99), (0.085, 0.60, 0.14, 0.70)
UV = [[(VERDE[0] + (V[i].x + 0.8) / 1.6 * 0.48, VERDE[1] + (V[i].z + 0.85) / 1.52 * 0.48) for i in f] for f in F]
TINTE = [[0.55 + 0.25 * min(1.0, max(0.0, (V[i].z + 0.5) / 0.9)) for i in f] for f in F]


def scatola(x0, x1, z0, z1):
    """nervatura: sporge di 28 mm verso il pilota (fronte e quattro fianchi)"""
    n = len(V)
    V.extend(Vector((x, y, z)) for y in (Y - 0.012, Y - 0.040) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1)))
    for quad, tinta in (((4, 5, 6, 7), 1.0), ((0, 1, 5, 4), 0.28), ((3, 7, 6, 2), 0.95), ((0, 4, 7, 3), 0.40), ((1, 2, 6, 5), 0.40)):
        F.append([n + k for k in quad])
        UV.append([(LISCIA[0], LISCIA[1]), (LISCIA[2], LISCIA[1]), (LISCIA[2], LISCIA[3]), (LISCIA[0], LISCIA[3])])
        TINTE.append([tinta] * 4)


for x in (-0.36, 0.36):
    scatola(x - 0.018, x + 0.018, -0.50, 0.56)
scatola(-0.66, 0.66, 0.285, 0.315)

me = bpy.data.meshes.new('paratia')
me.from_pydata(V, [], F)
me.materials.append(I.data.materials[0])
uv = me.uv_layers.new(name=I.data.uv_layers[0].name)
col = me.color_attributes.new(colore.name, colore.data_type, colore.domain)
for p in me.polygons:
    assert p.normal.y < 0.5, 'faccia girata via dal pilota'
    for k, li in enumerate(p.loop_indices):
        uv.data[li].uv = UV[p.index][k]
        t = TINTE[p.index][k]
        col.data[li if colore.domain == 'CORNER' else me.loops[li].vertex_index].color = (t, t, t, 1)
O = bpy.data.objects.new('paratia', me)
bpy.context.collection.objects.link(O)
bpy.ops.object.select_all(action='DESELECT')
O.select_set(True)
I.select_set(True)
bpy.context.view_layer.objects.active = I
bpy.ops.object.join()
print('PARATIA', ESCE.split('/')[-1], 'Interni', prima, '->', tris(), 'triangoli')
bpy.ops.export_scene.gltf(filepath=ESCE, export_format='GLB', export_yup=True, export_image_format='NONE',
                          export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_animations=False)
