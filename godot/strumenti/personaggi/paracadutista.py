# L'uomo appeso al paracadute, dal pilota intero di Meshy con le ossa di Meshy (posa in piedi, 120.000 triangoli).
#   python paracadutista.py ORIGINALE-rig.glb USCITA.glb usa|giap     (python con bpy 5.3 e scipy; scrive anche USCITA_lontano.glb)
# Lo mette appeso: braccia alzate con le mani chiuse sulle bretelle, gambe che penzolano, mento un poco basso. Poi lo riduce, rimpicciolisce
# le texture e gli dà 11 ossa dritte (un giro attorno a x lo piega avanti e indietro, senza sapere com'erano le ossa di Meshy).
# La versione da lontano è un pezzo solo, senza ossa, col colore cotto.
# Assi in Godot: x destra, y alto, -z avanti; lo zero è fra le mani, dove le bretelle si attaccano alla calotta.
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ridotto import scalda, solidifica, pezzo, cuoci, triangoli

entrata, uscita, tipo = sys.argv[-3:]
TRIANGOLI, LONTANO, COLORE, NORMALI = 4500, 294, 1024, 512
CALDO = {'usa': (1.10, 0.97, 0.84), 'giap': (1.02, 0.99, 0.97)}[tipo]             # come in cabina.py
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrata)
sc = bpy.context.scene
vecchio = next(o for o in sc.objects if o.type == 'ARMATURE')
maglia = next(o for o in sc.objects if o.type == 'MESH' and o.vertex_groups)
S = vecchio.matrix_world
capo = {b.name: S @ b.head_local for b in vecchio.data.bones}
padre = {b.name: b.parent.name if b.parent else None for b in vecchio.data.bones}
ordine = [b.name for b in vecchio.data.bones]                      # i padri vengono prima dei figli
co = np.array([maglia.matrix_world @ v.co for v in maglia.data.vertices])
nomi = {g.index: g.name for g in maglia.vertex_groups}
peso = {n: np.zeros(len(co)) for n in ordine}
for v in maglia.data.vertices:
    for g in v.groups: peso[nomi[g.group]][v.index] = g.weight
tutto = sum(peso.values()); peso = {n: w / np.maximum(tutto, 1e-6) for n, w in peso.items()}
# l'originale guarda verso -y: a destra del pilota c'è -x, che è il «Right» di Meshy
DX, SX = 'Right', 'Left'

# le mani si chiudono: dalle nocche in poi le dita girano verso il palmo, come attorno alla bretella
NOCCHE, DITA, CHIUSA = 0.085, 0.09, math.radians(125)
palmo = {}
for l in (SX, DX):
    mia = np.nonzero(peso[l + 'Hand'] > 0.5)[0]; polso = np.array(capo[l + 'Hand'])
    c = co[mia].mean(0); assi = np.linalg.svd(co[mia] - c, full_matrices=False)[2]
    avanti = (c - polso) / np.linalg.norm(c - polso)
    n = assi[2] * (-1 if assi[2][0] * (1 if l == SX else -1) > 0 else 1)          # il palmo guarda il corpo
    n = n - avanti * (n @ avanti); n /= np.linalg.norm(n); palmo[l] = Vector(n)
    p = co[mia] - polso; t = p @ avanti - NOCCHE; lato = p @ n; resto = p - np.outer(p @ avanti, avanti) - np.outer(lato, n)
    r0 = DITA / CHIUSA; a = np.clip(t / DITA, 0, 1) * CHIUSA; oltre = np.maximum(0, t - DITA); r = r0 - lato
    q = np.outer(NOCCHE + r * np.sin(a) + oltre * np.cos(a), avanti) + np.outer(r0 - r * np.cos(a) + oltre * np.sin(a), n) + resto
    co[mia] = np.where((t > 0)[:, None], polso + q, co[mia])

# la posa: per ogni osso la matrice che porta dal posto vecchio al nuovo
muovi = {}


def segue(n):
    return muovi[padre[n]] if padre[n] else Matrix.Identity(4)


def attorno(punto, giro):
    return Matrix.Translation(punto) @ giro.to_matrix().to_4x4() @ Matrix.Translation(-Vector(punto))


def punta(n, fine, meta, torci=0.0):
    """l'osso che va da n a fine si gira finché punta a meta, poi si torce attorno a sé"""
    M = segue(n); da = M @ capo[n]; ora = (M @ capo[fine]) - da; via = Vector(meta) - da
    q = ora.rotation_difference(via); t = Matrix.Rotation(torci, 3, via.normalized()).to_quaternion()
    muovi[n] = attorno(da, t @ q) @ M
    return muovi[n]


def piega(n, x=0.0, y=0.0, z=0.0):
    M = segue(n); muovi[n] = attorno(M @ capo[n], Matrix(Matrix.Rotation(z, 3, 'Z') @ Matrix.Rotation(y, 3, 'Y') @ Matrix.Rotation(x, 3, 'X')).to_quaternion()) @ M


G = math.radians
for n in ordine:
    if n in muovi: continue
    lato = 1 if n.startswith(SX) else -1; osso = n.removeprefix(SX).removeprefix(DX)
    if osso == 'Hips': piega(n, x=G(4))
    elif osso in ('neck', 'Head'): piega(n, x=G(9), z=G(4))         # x positivo: verso il basso davanti
    elif osso == 'Arm':
        spalla = segue(n) @ capo[n]; su, giu = (capo[n[:-3] + 'ForeArm'] - capo[n]).length, (capo[n[:-3] + 'Hand'] - capo[n[:-3] + 'ForeArm']).length
        mano = Vector((0.27 * lato, spalla.y - 0.17, spalla.z + 0.33 + (0.03 if lato > 0 else 0)))
        via = mano - spalla; d = min(via.length, (su + giu) * 0.985); via.normalize()
        fuori = Vector((lato, -0.45, -0.7)); fuori = (fuori - via * fuori.dot(via)).normalized()
        x = (su * su - giu * giu + d * d) / (2 * d); gomito = spalla + via * x + fuori * math.sqrt(max(0, su * su - x * x))
        punta(n, n[:-3] + 'ForeArm', gomito); punta(n[:-3] + 'ForeArm', n[:-3] + 'Hand', mano)
        # il palmo deve guardare in dentro e avanti: la torsione che manca si divide fra braccio, avambraccio e polso
        asse = (mano - gomito).normalized(); ora = muovi[n[:-3] + 'ForeArm'].to_3x3() @ palmo[SX if lato > 0 else DX]
        vuole = Vector((-lato, -0.15, 0)); ora = (ora - asse * ora.dot(asse)).normalized(); vuole = (vuole - asse * vuole.dot(asse)).normalized()
        manca = math.atan2(asse.dot(ora.cross(vuole)), ora.dot(vuole))
        print(n, 'torsione', round(math.degrees(manca)))
        punta(n, n[:-3] + 'ForeArm', gomito, manca * 0.35); punta(n[:-3] + 'ForeArm', n[:-3] + 'Hand', mano, manca * 0.3)
        M = muovi[n[:-3] + 'ForeArm']
        muovi[n[:-3] + 'Hand'] = attorno(mano, (Matrix.Rotation(manca * 0.35, 3, asse)).to_quaternion() @ (asse * 0 + (M.to_3x3() @ (capo[n[:-3] + 'Hand'] - capo[n[:-3] + 'ForeArm']))).rotation_difference(Vector((0, -0.55, 0.85)))) @ M
    elif osso == 'UpLeg': piega(n, x=G(-24 if lato > 0 else -14), y=G((9 if lato > 0 else 7) * lato))
    elif osso == 'Leg': piega(n, x=G(36 if lato > 0 else 20), y=G(-2 * lato))
    elif osso == 'Foot': piega(n, x=G(28))
    else: muovi[n] = segue(n)

nuovo = np.zeros_like(co); uno = np.c_[co, np.ones(len(co))]
for n in ordine: nuovo += peso[n][:, None] * (uno @ np.array(muovi[n])[:3].T)
posto = {n: muovi[n] @ capo[n] for n in ordine}
zero = (posto[SX + 'Hand'] + posto[DX + 'Hand']) / 2 + Vector((0, 0, 0.10))
gira = Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Translation(-zero)              # da qui guarda verso +y, che in Godot è -z
nuovo = np.c_[nuovo, np.ones(len(co))] @ np.array(gira)[:3].T

# 11 ossa: quelle di Meshy si riuniscono
OSSA = [('Bacino', None, 'Hips', ['Hips', 'Spine02']), ('Petto', 'Bacino', 'Spine01', ['Spine01', 'Spine', 'neck', SX + 'Shoulder', DX + 'Shoulder']),
        ('Testa', 'Petto', 'Head', ['Head', 'head_end', 'headfront'])]
for l, s in (('Dx', DX), ('Sx', SX)):
    OSSA += [('Braccio' + l, 'Petto', s + 'Arm', [s + 'Arm']), ('Avambraccio' + l, 'Braccio' + l, s + 'ForeArm', [s + 'ForeArm', s + 'Hand']),
             ('Coscia' + l, 'Bacino', s + 'UpLeg', [s + 'UpLeg']), ('Gamba' + l, 'Coscia' + l, s + 'Leg', [s + 'Leg', s + 'Foot', s + 'ToeBase'])]
materiale = maglia.data.materials[0]
maglia.parent = None; maglia.matrix_world.identity(); maglia.modifiers.clear(); maglia.vertex_groups.clear()
maglia.data.vertices.foreach_set('co', nuovo.astype(np.float32).ravel())
for nome, _, _, vecchi in OSSA:
    g = maglia.vertex_groups.new(name=nome); w = sum(peso[v] for v in vecchi)
    for i in np.nonzero(w > 0.02)[0]: g.add([int(i)], float(w[i]), 'REPLACE')
for o in list(sc.objects):
    if o is not maglia: bpy.data.objects.remove(o)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)

bpy.ops.object.select_all(action='DESELECT'); maglia.select_set(True); bpy.context.view_layer.objects.active = maglia
if maglia.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=0.0002); bpy.ops.object.mode_set(mode='OBJECT')
d = maglia.modifiers.new('m', 'DECIMATE'); d.ratio = TRIANGOLI / triangoli(maglia); d.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier='m')
for p in maglia.data.polygons: p.use_smooth = True
bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)

ar = bpy.data.armatures.new('Scheletro'); scheletro = bpy.data.objects.new('Scheletro', ar); sc.collection.objects.link(scheletro)
bpy.context.view_layer.objects.active = scheletro; bpy.ops.object.mode_set(mode='EDIT')
for nome, _, da, _ in OSSA:
    b = ar.edit_bones.new(nome); b.head = gira @ posto[da]; b.tail = b.head + Vector((0, 0, 0.08)); b.roll = 0
for nome, p, _, _ in OSSA:
    if p: ar.edit_bones[nome].parent = ar.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
maglia.name = maglia.data.name = 'Paracadutista'; maglia.parent = scheletro; maglia.modifiers.new('ossa', 'ARMATURE').object = scheletro

# le texture: colore e normali, più piccole; il resto è un numero solo
pb = next(n for n in materiale.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
def immagine(presa):
    n = presa.links[0].from_node if presa.links else None
    while n and n.type != 'TEX_IMAGE': n = next(i for i in n.inputs if i.links and i.name in ('Color', 'Image', 'Vector')).links[0].from_node
    return n.image if n else None
col, nor = immagine(pb.inputs['Base Color']), immagine(pb.inputs['Normal'])
for im, nome, lato in ((col, 'colore', COLORE), (nor, 'normali', NORMALI)):
    if im: im.scale(lato, lato); im.name = nome; im.pack()
scalda(maglia, col, 'Testa', CALDO)
for k, v in (('Metallic', 0.0), ('Roughness', 0.85)):
    for l in list(pb.inputs[k].links): materiale.node_tree.links.remove(l)
    pb.inputs[k].default_value = v
for l in list(pb.inputs['Emission Color'].links): materiale.node_tree.links.remove(l)
pb.inputs['Emission Strength'].default_value = 0.0
materiale.name = 'Paracadutista'; materiale.use_backface_culling = True
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', export_skins=True, export_yup=True, export_image_format='WEBP',
                          export_image_quality=88, export_animations=False, export_tangents=False)
c = np.array([v.co for v in maglia.data.vertices])
print('fatto', uscita, os.path.getsize(uscita) // 1024, 'KB', triangoli(maglia), 'triangoli, da', c.min(0).round(2), 'a', c.max(0).round(2))

maglia.parent = None; maglia.modifiers.clear(); bpy.data.objects.remove(scheletro)
pieno, da, _, _ = solidifica(maglia)
lontano = pezzo('Lontano', pieno, da, LONTANO); lontano.data.uv_layers.new(name='Colore'); cuoci(maglia, lontano, 256)
lontano.data.materials[0].use_backface_culling = True         # a due facce Godot lo mette in ombra tutto intero
bpy.data.objects.remove(maglia); uscita = uscita.replace('.glb', '_lontano.glb')
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', export_yup=True, export_image_format='WEBP', export_image_quality=90,
                          export_animations=False, export_skins=False, export_tangents=False)
print('fatto', uscita, os.path.getsize(uscita) // 1024, 'KB', triangoli(lontano), 'triangoli')
