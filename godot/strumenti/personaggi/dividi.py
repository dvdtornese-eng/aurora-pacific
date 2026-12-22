# Dal volto ridotto (volto.py) due pezzi, ognuno con la sua mappa: «Volto», la pelle e tutto ciò che una forma muove, e «Busto», casco, colletto e
# giubbotto, che non hanno forme e così pesano un quarto. Il busto originale di Meshy resta nel file, con la pelle vera addosso: lo guarda cuoci_luce.py.
# uso: python -I dividi.py <volto.blend> <usa|giap> <diviso.blend>
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh, numpy as np
from scipy.spatial import cKDTree
import pelle

ENTRA, CHI, ESCE = sys.argv[1:4]
ZOCC, OZ = pelle.VOLTI[CHI]['zocc'], pelle.VOLTI[CHI]['OZ']
bpy.ops.wm.open_mainfile(filepath=ENTRA)
sc = bpy.context.scene
o, alto = bpy.data.objects['Volto'], bpy.data.objects['Alto']
alto.hide_set(False)
alto.hide_render = False
for p in alto.data.polygons:
    p.use_smooth = True
alto.data.materials[0] = alto.data.materials[0].copy()
e_pelle = pelle.maschera(alto, CHI)
pelle.prepara(alto, CHI, e_pelle)
pelle.materiale(alto)


def solo_attivo(x):
    bpy.ops.object.select_all(action='DESELECT')
    x.select_set(True)
    bpy.context.view_layer.objects.active = x


def seleziona(me, facce):
    for q in (me.vertices, me.edges):
        q.foreach_set('select', np.zeros(len(q), bool))
    me.polygons.foreach_set('select', facce)


solo_attivo(o)
me = o.data
for k in me.shape_keys.key_blocks[1:]:
    k.value = 0         # Blender 5.3 le crea accese: la luce si cuocerebbe su una smorfia
# 1. che cosa è volto
co = np.array([v.co for v in me.vertices])
quanto = e_pelle[cKDTree(np.array([v.co for v in alto.data.vertices])).query(co)[1]]
base = np.array([v.co for v in me.shape_keys.key_blocks[0].data])
mosso = np.zeros(len(co), bool)
for k in me.shape_keys.key_blocks[1:]:
    mosso |= np.linalg.norm(np.array([v.co for v in k.data]) - base, axis=1) > 2e-5
volto = np.array([p.material_index > 0 or mosso[list(p.vertices)].any() or quanto[list(p.vertices)].min() > .45 for p in me.polygons])
print('facce: volto', volto.sum(), 'busto', (~volto).sum())
seleziona(me, ~volto)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_mode(type='FACE')
bpy.ops.mesh.separate(type='SELECTED')
bpy.ops.object.mode_set(mode='OBJECT')
b = [x for x in bpy.context.selected_objects if x is not o][0]
b.name = b.data.name = 'Busto'
solo_attivo(b)
b.shape_key_clear()
while len(b.data.materials) > 1:
    b.data.materials.pop(index=len(b.data.materials) - 1)
b.data.materials[0] = bpy.data.materials.new('Busto')
o.data.materials[0] = bpy.data.materials.new('Volto')
# 2. mappe nuove: il busto tiene le isole di Meshy, il volto si riapre
for x in (o, b):
    x.data.uv_layers[0].name = 'UVMap'
solo_attivo(b)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
sc.tool_settings.use_uv_select_sync = True
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(rotate=True, scale=True, margin=.0025)
bpy.ops.object.mode_set(mode='OBJECT')
solo_attivo(o)
seleziona(o.data, np.array([p.material_index == 0 for p in o.data.polygons]))
bpy.ops.object.mode_set(mode='EDIT')


# il taglio passa sotto la mandibola, dove c'è sempre ombra: volto e collo sono due isole e il volto prende quasi tutto il foglio
def sotto(f):
    c = f.calc_center_median()
    return f.material_index == 0 and c.z - OZ < -.246 + .050 * (c.x / .062) ** 2


bm = bmesh.from_edit_mesh(o.data)
for e in bm.edges:
    e.seam = len(e.link_faces) == 2 and sotto(e.link_faces[0]) != sotto(e.link_faces[1])
bmesh.update_edit_mesh(o.data)
bpy.ops.uv.unwrap(method='MINIMUM_STRETCH', fill_holes=True, iterations=40, no_flip=True, margin=.004)
bpy.ops.uv.average_islands_scale()
bm = bmesh.from_edit_mesh(o.data)
mappa = bm.loops.layers.uv['UVMap']
for f in bm.faces:
    if sotto(f):
        for l in f.loops:
            l[mappa].uv *= .45
bmesh.update_edit_mesh(o.data)
bpy.ops.uv.pack_islands(rotate=True, rotate_method='ANY', scale=True, margin=.004)
bpy.ops.object.mode_set(mode='OBJECT')
# seconda mappa: la zona degli occhi vista di fronte (104 x 36 mm), la usa volto.gdshader; tutto il resto sta fuori dal riquadro
me = o.data
occhi = me.uv_layers.new(name='Occhi')
me.uv_layers.active = me.uv_layers['UVMap']
me.uv_layers['UVMap'].active_render = True
for p in me.polygons:
    c = p.center
    dentro = p.material_index == 0 and c.y < -.03 and abs(c.x) < .058 and abs(c.z - ZOCC) < .024
    for k in p.loop_indices:
        v = me.vertices[me.loops[k].vertex_index].co
        occhi.data[k].uv = ((v.x + .052) / .104, (v.z - ZOCC + .018) / .036) if dentro else (-1, -1)
# 3. la pelle ha le normali della sola pelle: contando anche le pareti della bocca, il bordo delle labbra guardava in su e brillava bianco
di_pelle, dentro_bocca = np.zeros((len(me.vertices), 3)), np.zeros((len(me.vertices), 3))
for p in me.polygons:
    for i in p.vertices:
        (di_pelle if p.material_index == 0 else dentro_bocca)[i] += np.array(p.normal) * p.area
tocca = (np.abs(di_pelle).sum(1) > 0) & (np.abs(dentro_bocca).sum(1) > 0)
di_pelle /= np.linalg.norm(di_pelle, axis=1, keepdims=True) + 1e-12
N = np.empty(len(me.loops) * 3, np.float32)
me.corner_normals.foreach_get('vector', N)
N = N.reshape(-1, 3)
for p in me.polygons:
    if p.material_index == 0:
        for k in p.loop_indices:
            i = me.loops[k].vertex_index
            if tocca[i]:
                N[k] = di_pelle[i]
me.normals_split_custom_set(N.tolist())
bpy.ops.wm.save_as_mainfile(filepath=ESCE)
