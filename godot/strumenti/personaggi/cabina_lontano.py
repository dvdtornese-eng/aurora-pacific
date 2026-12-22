# Il pilota in cabina visto da lontano: dallo stesso modello Meshy della versione vicina, ridotto a meno di 300 triangoli.
#   python cabina_lontano.py VICINO.glb USCITA.glb          (python con bpy 5.3; VICINO è quello scritto da cabina.py)
# La forma si riempie e si liscia (via i fili, le fibbie, l'interno), si riduce, e il colore del modello vicino si cuoce in
# un'immagine da 256. Niente ossa: la testa è un pezzo a parte, segnato nella seconda mappa UV (x = 1), e la gira lo shader
# pilota_lontano.gdshader. Il bacino e le gambe non ci sono: da fuori stanno sotto il bordo della cabina.
import bpy, bmesh, sys, os
import numpy as np
import scipy.ndimage as nd
from mathutils import Vector
from mathutils.bvhtree import BVHTree

entrata, uscita = sys.argv[-2:]
TESTA, CORPO = 116, 178              # triangoli per pezzo: la testa è quello che si guarda
LATO = 256                           # punti dell'immagine
SOTTO = -0.60                        # m sotto il centro della testa: qui finisce il busto

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrata)
sc = bpy.context.scene
vicino = next(o for o in sc.objects if o.type == 'MESH' and o.vertex_groups)
for m in list(vicino.modifiers): vicino.modifiers.remove(m)
mondo = vicino.matrix_world.copy(); vicino.parent = None; vicino.data.transform(mondo); vicino.matrix_world.identity()
for o in list(sc.objects):
    if o is not vicino: bpy.data.objects.remove(o)


def solo(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o


def applica(o, tipo, **come):
    solo(o); m = o.modifiers.new('m', tipo)
    for k, v in come.items(): setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier=m.name)


def triangoli(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)


# il pilota pieno, a cubetti di 4 mm: lungo ogni riga parallela a x è dentro chi ha passato un numero dispari di pareti
PASSO, FILO = 0.004, 0.008          # m; quello che è più sottile di due volte FILO (tubi, cinghie, orli) se ne va
bm = bmesh.new(); bm.from_mesh(vicino.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
albero = BVHTree.FromBMesh(bm); bm.free()
co = np.array([v.co for v in vicino.data.vertices]); da = co.min(0) - 6 * PASSO; quanti = np.ceil((co.max(0) - da) / PASSO).astype(int) + 6
pieno = np.zeros(quanti, bool)
for j in range(quanti[1]):
    for k in range(quanti[2]):
        x = da[0] - 1.0; muri = []
        while True:
            p = albero.ray_cast(Vector((x, da[1] + j * PASSO + 1e-5, da[2] + k * PASSO + 1e-5)), Vector((1, 0, 0)))[0]
            if p is None: break
            muri.append(p.x); x = p.x + 1e-5
        for a, b in zip(muri[::2], muri[1::2]):
            pieno[max(0, int(np.ceil((a - da[0]) / PASSO))):int((b - da[0]) / PASSO) + 1, j, k] = True
r = int(FILO / PASSO); palla = np.sum(np.mgrid[-r:r+1, -r:r+1, -r:r+1] ** 2, 0) <= r * r
pieno = nd.binary_opening(nd.binary_closing(pieno, palla), palla)
X, Y, Z = (da[i] + np.arange(quanti[i]) * PASSO for i in range(3)); Y, Z = Y[None, :, None], Z[None, None, :]
collo = -0.112 - 0.42 * Y            # il piano che separa la testa dal bavero: più alto dietro, più basso sotto il mento


def pezzo(nome, dove, quanti_tri):
    """il pezzo più grande dei cubetti scelti, lisciato, poi ridotto a tanti triangoli"""
    cubi, _ = nd.label(pieno & dove); grande = np.argmax(np.bincount(cubi.ravel())[1:]) + 1
    c = np.pad(cubi == grande, 1); punti, facce = {}, []
    for asse in range(3):                # una faccia quadrata dove un cubetto pieno tocca il vuoto
        for verso in (1, -1):
            u, v = np.eye(3, dtype=int)[[(asse + 1) % 3, (asse + 2) % 3]]
            for p in np.argwhere(c & ~np.roll(c, -verso, asse)):
                q = p + (np.eye(3, dtype=int)[asse] if verso > 0 else 0); giro = (q, q + u, q + u + v, q + v)
                facce.append([punti.setdefault(tuple(int(x) for x in g), len(punti)) for g in giro[::verso]])
    me = bpy.data.meshes.new(nome); me.from_pydata(((np.array(list(punti)) - 1.5) * PASSO + da).tolist(), [], facce)
    o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o)
    applica(o, 'SMOOTH', factor=0.5, iterations=12); applica(o, 'REMESH', mode='VOXEL', voxel_size=PASSO * 1.6)
    for _ in range(4):
        t = triangoli(o)
        if t <= quanti_tri: break
        applica(o, 'DECIMATE', decimate_type='COLLAPSE', ratio=quanti_tri / t * 0.995, use_collapse_triangulate=True)
    print(nome, triangoli(o), 'triangoli')
    return o


testa = pezzo('Capo', Z > collo, TESTA)
corpo = pezzo('Corpo', (Z < collo + 0.02) & (Z > SOTTO), CORPO)
for o, quale in ((testa, 1.0), (corpo, 0.0)):
    o.data.uv_layers.new(name='Colore'); s = o.data.uv_layers.new(name='Testa')
    for d in s.data: d.uv = (quale, 0.0)
solo(testa); corpo.select_set(True); bpy.ops.object.join(); lontano = testa; lontano.name = lontano.data.name = 'Lontano'

# le UV: la testa ha più immagine del resto
lontano.data.uv_layers.active = lontano.data.uv_layers['Colore']
solo(lontano); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, scale_to_bounds=False)
bpy.ops.object.mode_set(mode='OBJECT')
uv, segni = lontano.data.uv_layers['Colore'].data, lontano.data.uv_layers['Testa'].data
for d, s in zip(uv, segni):
    if s.uv.x > 0.5: d.uv = d.uv * 1.7
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(margin=0.012, rotate=True, shape_method='CONVEX'); bpy.ops.object.mode_set(mode='OBJECT')
for p in lontano.data.polygons: p.use_smooth = True
lontano.data.update()

# il colore: quello del modello vicino, scurito dove è incavato
im = bpy.data.images.new('colore', LATO, LATO); mt = bpy.data.materials.new('PilotaLontano'); mt.use_nodes = True
nodo = mt.node_tree.nodes.new('ShaderNodeTexImage'); nodo.image = im; mt.node_tree.nodes.active = nodo
lontano.data.materials.clear(); lontano.data.materials.append(mt)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 32
sc.world = bpy.data.worlds.new('w')
bpy.ops.object.select_all(action='DESELECT'); vicino.select_set(True); lontano.select_set(True); bpy.context.view_layer.objects.active = lontano
come = dict(use_selected_to_active=True, cage_extrusion=0.03, max_ray_distance=0.09, margin=6)
def cotta(**k):
    bpy.ops.object.bake(**come, **k); a = np.empty(LATO * LATO * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(-1, 4)
ombra = cotta(type='AO')[:, :3].mean(1, keepdims=True)
colore = cotta(type='DIFFUSE', pass_filter={'COLOR'}); colore[:, :3] *= 0.45 + 0.55 * ombra; colore[:, 3] = 1.0
im.pixels.foreach_set(colore.ravel()); im.update(); im.pack()
pb = next(n for n in mt.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
mt.node_tree.links.new(nodo.outputs['Color'], pb.inputs['Base Color']); pb.inputs['Roughness'].default_value = 0.85
bpy.data.objects.remove(vicino)
bpy.ops.export_scene.gltf(filepath=uscita, export_format='GLB', export_yup=True, export_image_format='WEBP', export_image_quality=90,
                          export_animations=False, export_skins=False, export_tangents=False)
print('fatto', uscita, os.path.getsize(uscita) // 1024, 'KB', triangoli(lontano), 'triangoli')
