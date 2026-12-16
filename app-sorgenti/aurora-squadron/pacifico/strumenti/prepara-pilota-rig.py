# Aurora Squadron: Pacific 1942 — prepara i PILOTI VIVI (13/12, piano W5a) dai file di Meshy con lo scheletro.
#
#   blender -b -P strumenti/prepara-pilota-rig.py -- pilota-rig.glb src/modelli/pilota-usa.glb [TRIANGOLI] [LATO]
#
# Non fa parte della build: si usa a mano quando cambia il modello. Entrata: il pilota in piedi, braccia aperte (A-pose),
# con lo scheletro umanoide di Meshy (rigging). Cosa fa, in ordine:
# 1. POSA     lo siede: cosce in avanti, mano destra sulla cloche e sinistra sulla manetta (due ossa, come fa poi il
#             gioco). La posa è cotta nella maglia: nel gioco le ossa partono da lì e si muovono poco, così non si
#             deforma niente. Via le gambe sotto il ginocchio (stanno sotto il cruscotto)
# 2. ORIGINE  al centro della testa, muso verso −z del gioco (come il pilota di prima: tettuccio.js lo posa lì)
# 3. OSSA     13: bacino, colonna, petto, collo, testa, e per lato spalla, braccio, avambraccio, mano. Le altre di Meshy
#             passano il loro peso a queste
# 4. LEGGERO  punti saldati, maglia ridotta a TRIANGOLI (la testa tiene più triangoli del resto), UV nuove, colore e
#             normali cotti dal modello intero in un'immagine LATO × LATO
import bpy, bmesh, sys, math, os, tempfile
from mathutils import Vector, Matrix, Quaternion

arg = sys.argv[sys.argv.index('--') + 1:]
entrata, uscita = arg[0], arg[1]
VOLUTI = int(arg[2]) if len(arg) > 2 else 4200
LATO = int(arg[3]) if len(arg) > 3 else 1024
ALTEZZA, SOPRA = 1.8, 0.115          # metri; il centro della testa sta 11,5 cm sotto la cima del casco
# dove stanno i polsi da seduto, dal centro della testa (x a destra del pilota, y su, z indietro: assi del gioco)
CLOCHE, MANETTA = Vector((0.07, -0.56, -0.25)), Vector((-0.27, -0.47, -0.27))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrata)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
corpo = next(o for o in bpy.context.scene.objects if o.type == 'MESH' and o.vertex_groups)
for o in list(bpy.context.scene.objects):
    if o not in (arm, corpo): bpy.data.objects.remove(o)
vista = bpy.context.view_layer
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
if arm.animation_data: arm.animation_data_clear()
for b in arm.pose.bones: b.matrix_basis = Matrix.Identity(4)
vista.update()

def capo(n): return arm.matrix_world @ arm.pose.bones[n].head
def gira(n, q):
    """gira un osso (e chi lo segue) di q, in assi del mondo, attorno al suo capo"""
    b = arm.pose.bones[n]; c = capo(n)
    M = Matrix.Translation(c) @ q.to_matrix().to_4x4() @ Matrix.Translation(-c)
    b.matrix = arm.matrix_world.inverted() @ M @ arm.matrix_world @ b.matrix
    vista.update()
def verso(n, n2, d): gira(n, (capo(n2) - capo(n)).rotation_difference(d))

# il file guarda verso −y di Blender, la destra del pilota è −x. Dal gioco (x destra, y su, z indietro) a qui:
cima = max((corpo.matrix_world @ v.co).z for v in corpo.data.vertices)
testa0 = Vector((capo('Head').x, capo('Head').y, cima - SOPRA))
qui = lambda v: testa0 + Vector((-v.x, v.z, v.y))

# 1. seduto
for l in ('Left', 'Right'):
    s = 1 if l == 'Left' else -1
    verso(l + 'UpLeg', l + 'Leg', Vector((0.22 * s, -1, -0.10)))
def braccio(l, meta, polo):
    a, b, c = l + 'Arm', l + 'ForeArm', l + 'Hand'
    A, B, C = capo(a), capo(b), capo(c)
    la, lb = (B - A).length, (C - B).length
    d = meta - A; m = min(d.length, (la + lb) * 0.985); d.normalize()
    k = (la * la - lb * lb + m * m) / (2 * m); h = math.sqrt(max(0, la * la - k * k))
    p = (polo - d * polo.dot(d)).normalized()
    gomito = A + d * k + p * h
    verso(a, b, gomito - A); verso(b, c, A + d * m - capo(b))
braccio('Right', qui(CLOCHE), Vector((-0.35, 0.35, -1)))
braccio('Left', qui(MANETTA), Vector((0.35, 0.35, -1)))
# le mani: dita in avanti e un poco in giù, sull'impugnatura
for l in ('Left', 'Right'):
    s = 1 if l == 'Left' else -1
    av = (capo(l + 'Hand') - capo(l + 'ForeArm')).normalized()
    gira(l + 'Hand', av.rotation_difference(Vector((-0.10 * s, -1, -0.25)).normalized()))

# cuocio la posa
mod = next(m for m in corpo.modifiers if m.type == 'ARMATURE')
vista.objects.active = corpo; corpo.select_set(True)
bpy.ops.object.modifier_apply(modifier=mod.name)
OSSA = {'Bacino': (None, ['Hips', 'LeftUpLeg', 'RightUpLeg', 'LeftLeg', 'RightLeg', 'LeftFoot', 'RightFoot', 'LeftToeBase', 'RightToeBase']),
        'Colonna': ('Bacino', ['Spine02']), 'Petto': ('Colonna', ['Spine01', 'Spine']), 'Collo': ('Petto', ['neck']),
        'Testa': ('Collo', ['Head', 'head_end', 'headfront'])}
for n, l in (('Sx', 'Left'), ('Dx', 'Right')):
    OSSA['Spalla' + n] = ('Petto', [l + 'Shoulder']); OSSA['Braccio' + n] = ('Spalla' + n, [l + 'Arm'])
    OSSA['Avambraccio' + n] = ('Braccio' + n, [l + 'ForeArm']); OSSA['Mano' + n] = ('Avambraccio' + n, [l + 'Hand'])
CAPI = {n: capo(v[1][0]).copy() for n, v in OSSA.items()}
ginocchio = {l: capo(l + 'Leg').copy() for l in ('Left', 'Right')}

# 2. origine al centro della testa, mezzo giro: il pilota guarda verso +y di Blender (−z nel gioco)
G = Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Translation(-testa0)
corpo.parent = None
corpo.data.transform(G @ corpo.matrix_world); corpo.matrix_world = Matrix.Identity(4)
CAPI = {n: G @ c for n, c in CAPI.items()}; ginocchio = {l: G @ c for l, c in ginocchio.items()}
bpy.data.objects.remove(arm)

# 3. i pesi sulle 13 ossa, massimo 4 per punto
me = corpo.data
vecchi = {g.index: g.name for g in corpo.vertex_groups}
dove = {v: n for n, (_, vv) in OSSA.items() for v in vv}
pesi = []
for v in me.vertices:
    p = {}
    for g in v.groups:
        n = dove.get(vecchi[g.group])
        if n and g.weight > 0: p[n] = p.get(n, 0) + g.weight
    p = dict(sorted(p.items(), key=lambda x: -x[1])[:4]) or {'Petto': 1.0}
    t = sum(p.values()); pesi.append({n: w / t for n, w in p.items()})
corpo.vertex_groups.clear()
gr = {n: corpo.vertex_groups.new(name=n) for n in OSSA}
for i, p in enumerate(pesi):
    for n, w in p.items(): gr[n].add([i], w, 'REPLACE')

# via le gambe oltre il ginocchio
bm = bmesh.new(); bm.from_mesh(me)
yg = min(g.y for g in ginocchio.values()) + 0.03
bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().y > yg and f.calc_center_median().z < CAPI['Bacino'].z + 0.16 and abs(f.calc_center_median().x) < 0.5
    and not any(True for v in f.verts for g in (pesi[v.index],) if any(k.startswith(('Mano', 'Avamb')) for k in g))], context='FACES')
bm.to_mesh(me); bm.free()
print('INTERO', len(me.polygons), 'triangoli')

# 4. la maglia leggera
lieve = corpo.copy(); lieve.data = me.copy(); lieve.name = 'PilotaVivo'; bpy.context.scene.collection.objects.link(lieve)
bm = bmesh.new(); bm.from_mesh(lieve.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0006)
bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0002)
bm.to_mesh(lieve.data); bm.free()
bpy.ops.object.select_all(action='DESELECT'); lieve.select_set(True); vista.objects.active = lieve
# la testa e le mani si tengono più fitte: il resto si riduce di più (il gruppo dice quanto ridurre)
fit = lieve.vertex_groups.new(name='riduci')
for v in lieve.data.vertices:
    w = sum(g.weight for g in v.groups if lieve.vertex_groups[g.group].name in ('Testa', 'ManoSx', 'ManoDx'))
    giu = v.co.z < CAPI['Bacino'].z + 0.1 and w < 0.2
    fit.add([v.index], 0.25 if w > 0.5 else (1.0 if giu else 0.7), 'REPLACE')
for giro in range(6):
    n = sum(len(p.vertices) - 2 for p in lieve.data.polygons)
    if n <= VOLUTI * 1.04: break
    d = lieve.modifiers.new('r', 'DECIMATE'); d.ratio = max(0.02, VOLUTI / n); d.vertex_group = 'riduci'; d.vertex_group_factor = 0.6; d.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=d.name)
lieve.vertex_groups.remove(lieve.vertex_groups['riduci'])
print('LEGGERO', sum(len(p.vertices) - 2 for p in lieve.data.polygons), 'triangoli', len(lieve.data.vertices), 'punti')

for p in lieve.data.polygons: p.use_smooth = True
while lieve.data.uv_layers: lieve.data.uv_layers.remove(lieve.data.uv_layers[0])
lieve.data.uv_layers.new(name='UVMap')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.004, area_weight=0.2)
# la testa vale il doppio dei pixel: è lei che si guarda
bpy.ops.object.mode_set(mode='OBJECT')
uv = lieve.data.uv_layers.active.data
it = lieve.vertex_groups['Testa'].index
def ditesta(p): return sum(next((g.weight for g in lieve.data.vertices[v].groups if g.group == it), 0) for v in p.vertices) / len(p.vertices) > 0.5
for p in lieve.data.polygons:
    if ditesta(p):
        for li in p.loop_indices: uv[li].uv = uv[li].uv * 1.9
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(margin=0.004, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')

s = bpy.context.scene
s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = 8
mat = bpy.data.materials.new('Pilota'); mat.use_nodes = True
nt = mat.node_tree; bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
bsdf.inputs['Metallic'].default_value = 0; bsdf.inputs['Roughness'].default_value = 0.8
imm = {}
for k, cs in (('colore', 'sRGB'), ('normali', 'Non-Color')):
    im = bpy.data.images.new(k, LATO, LATO); im.colorspace_settings.name = cs
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; imm[k] = (im, t)
lieve.data.materials.clear(); lieve.data.materials.append(mat)
# il modello intero: il suo colore come luce propria, così si cuoce il colore puro
for m in corpo.data.materials:
    m.node_tree.nodes; b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Metallic'].default_value = 0
    for li in list(b.inputs['Metallic'].links): m.node_tree.links.remove(li)
bpy.ops.object.select_all(action='DESELECT'); corpo.select_set(True); lieve.select_set(True); vista.objects.active = lieve
b = s.render.bake; b.use_selected_to_active = True; b.cage_extrusion = 0.012; b.max_ray_distance = 0.03; b.margin = 6
b.use_pass_direct = b.use_pass_indirect = False; b.use_pass_color = True
for k, tipo in (('colore', 'DIFFUSE'), ('normali', 'NORMAL')):
    for n in nt.nodes: n.select = False
    imm[k][1].select = True; nt.nodes.active = imm[k][1]
    bpy.ops.object.bake(type=tipo)
nt.links.new(imm['colore'][1].outputs['Color'], bsdf.inputs['Base Color'])
nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(imm['normali'][1].outputs['Color'], nm.inputs['Color']); nt.links.new(nm.outputs['Normal'], bsdf.inputs['Normal'])
for k in imm: imm[k][0].pack()
bpy.data.objects.remove(corpo)

# lo scheletro nuovo
ad = bpy.data.armatures.new('Scheletro'); ao = bpy.data.objects.new('Scheletro', ad); s.collection.objects.link(ao)
bpy.ops.object.select_all(action='DESELECT'); ao.select_set(True); vista.objects.active = ao
bpy.ops.object.mode_set(mode='EDIT')
for n, (padre, _) in OSSA.items():
    e = ad.edit_bones.new(n); e.head = CAPI[n]; e.tail = CAPI[n] + Vector((0, 0.05, 0))
    if padre: e.parent = ad.edit_bones[padre]
bpy.ops.object.mode_set(mode='OBJECT')
lieve.parent = ao; m = lieve.modifiers.new('Scheletro', 'ARMATURE'); m.object = ao
lieve.select_set(True)
for n, c in CAPI.items(): print('CAPO', n, [round(x, 3) for x in (c.x, c.z, -c.y)])
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', use_selection=True, export_yup=True, export_animations=False,
    export_image_format='JPEG', export_jpeg_quality=86, export_tangents=False)
print('SCRITTO', uscita, os.path.getsize(uscita) // 1024, 'KB')
