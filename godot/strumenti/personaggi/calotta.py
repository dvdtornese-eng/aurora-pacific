# La calotta del paracadute: dal modello della community di Meshy (2,2 milioni di triangoli, verde, funi spezzate) a quella del gioco.
#   python calotta.py <calotta-b-lucasmedeirosanjo.glb>      scrive personaggi/paracadute/calotta.glb e le sue due immagini
# La forma si ricampiona dall'originale: dal centro parte un raggio in ogni direzione e il punto più lontano che tocca è la stoffa. Nessuna
# misura è inventata, a parte la scala (7,3 metri, 24 piedi) e la lunghezza delle funi. Due facce separate, fuori e dentro, perché in Godot
# un materiale a due facce prende ombra dappertutto. Le funi seguono quelle dell'originale spicchio per spicchio, intere, e finiscono in due
# mazzi, dove il pilota ha le mani. Il verde diventa seta: resta solo il chiaro e lo scuro delle pieghe.
# Assi in Godot: y alto, bocca in basso, zero al centro della bocca, metri. Serve bpy 5.3, numpy, scipy e Pillow.
import bpy, math, pathlib, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

LARGA, FUNI, MANI = 7.3, 7.0, 0.21       # m: diametro, dalla bocca alle mani, quanto è fuori dal centro ogni mano
GIRI, FILE, SPESSA = 100, 15, 0.03       # punti attorno (cinque per spicchio), dal foro in cima all'orlo, m fra fuori e dentro
FILO = 0.012                             # m: raggio di una fune, un po' più grossa del vero perché si veda
TAGLIO, L, A = 0.272, 1024, 512          # quota dell'originale sotto cui ci sono solo funi; immagini: tutto il giro per dalla cima all'orlo
SETA = np.array([0.80, 0.775, 0.70])     # il bianco un po' giallo della seta, a colori lineari
VIA = pathlib.Path(__file__).resolve().parents[2] / 'personaggi/paracadute'

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[-1])
alta = next(o for o in bpy.data.objects if o.type == 'MESH')
alta.rotation_mode = 'XYZ'; alta.rotation_euler = (0, 0, 0)      # le coordinate del glb, con y in alto, sono quelle dei punti
me = alta.data
P = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', P); P = P.reshape(-1, 3)
if np.ptp(P[:, 2]) > np.ptp(P[:, 1]):                            # Blender mette z in alto: si torna agli assi del glb
    P = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1); me.vertices.foreach_set('co', P.ravel()); me.update()
me.calc_loop_triangles()
T = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get('vertices', T); T = T.reshape(-1, 3)
stoffa = T[(P[T][:, :, 1] > TAGLIO).all(1)]
albero = BVHTree.FromPolygons(P.tolist(), stoffa.tolist())
raggio, giro = np.hypot(P[:, 0], P[:, 2]), np.arctan2(P[:, 2], P[:, 0])
scala = LARGA / 2 / np.percentile(raggio, 99.9)

# le funi: dove sono, a metà strada fra l'orlo e il punto in cui l'originale comincia a spezzarle
fascia = abs(P[:, 1] - 0.18) < 0.02
pieni = np.sort(giro[fascia]); stacchi = np.flatnonzero(np.diff(pieni) > 0.05)
gruppi = np.split(pieni, stacchi + 1)
if pieni[0] + 2 * math.pi - pieni[-1] < 0.05: gruppi[0] = np.r_[gruppi.pop() - 2 * math.pi, gruppi[0]]
angoli = np.array([g.mean() for g in gruppi]); print(len(angoli), 'funi', np.degrees(angoli).round(1))

# la stoffa: per ogni direzione attorno, dal foro in cima all'orlo
CENTRO = Vector((0, 0.30, 0))
def tocca(a, e):
    """il punto più lontano della stoffa guardando dal centro, con `a` attorno ed `e` in alto"""
    v = Vector((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)))
    p = albero.ray_cast(CENTRO + v * 3.0, -v, 3.0)[0]
    return p if p is not None and (p - CENTRO).length > 0.3 else None


attorno = np.linspace(-math.pi, math.pi, GIRI, endpoint=False) + angoli[0] % (2 * math.pi / GIRI)
griglia = np.zeros((GIRI, FILE, 3))
for i, a in enumerate(attorno):
    alzi = np.radians(np.arange(-6, 90, 0.5)); trovati = [tocca(a, e) for e in alzi]
    k = [j for j, p in enumerate(trovati) if p is not None]
    linea = np.array([trovati[j] for j in k[::-1]])              # dalla cima all'orlo
    lungo = np.r_[0, np.cumsum(np.linalg.norm(np.diff(linea, axis=0), axis=1))]
    griglia[i] = np.stack([np.interp(np.linspace(0, lungo[-1], FILE), lungo, linea[:, x]) for x in range(3)], 1)
orlo = griglia[:, -1, 1].min(); print('orlo a', orlo.round(3), 'foro largo', (2 * scala * np.hypot(griglia[:, 0, 0], griglia[:, 0, 2]).mean()).round(2), 'm')
zero = np.array([0, orlo, 0])
fuori = (griglia - zero) * scala


def maglia(nome, punti, facce, uv):
    m = bpy.data.meshes.new(nome); m.from_pydata(np.asarray(punti).tolist(), [], facce); l = m.uv_layers.new(name='UVMap')
    for f in m.polygons:
        f.use_smooth = True
        for c, v in zip(f.loop_indices, f.vertices): l.data[c].uv = uv[v]
    o = bpy.data.objects.new(nome, m); bpy.context.scene.collection.objects.link(o); return o


# una colonna di punti in più chiude il giro senza che l'immagine torni indietro
f = np.concatenate([fuori, fuori[:1]]); n = GIRI + 1
dx = np.roll(fuori, -1, 0) - np.roll(fuori, 1, 0); dy = np.gradient(fuori, axis=1)
norma = np.cross(dx, dy); norma /= np.linalg.norm(norma, axis=2, keepdims=True)
if (norma * (fuori - [0, 0.5, 0])).sum(2).mean() < 0: norma = -norma
d = fuori - norma * SPESSA * np.r_[0.35, np.ones(FILE - 2), 0.35][None, :, None]; d = np.concatenate([d, d[:1]])
uv = np.stack(np.meshgrid(np.linspace(0, 1, n), 1 - np.linspace(0, 1, FILE), indexing='ij'), 2).reshape(-1, 2)   # uguali fuori e dentro
q = [(i * FILE + j, i * FILE + j + 1, (i + 1) * FILE + j + 1, (i + 1) * FILE + j) for i in range(GIRI) for j in range(FILE - 1)]
prova = np.cross(f[1, 5] - f[0, 5], f[0, 6] - f[0, 5]) @ norma[0, 5]
if prova > 0: q = [x[::-1] for x in q]
k = n * FILE
cupola = maglia('Cupola', np.r_[f.reshape(-1, 3), d.reshape(-1, 3)], q + [tuple(v + k for v in x[::-1]) for x in q], np.r_[uv, uv])
intera = maglia('Fuori', f.reshape(-1, 3), q, uv)                # su questa si cuociono le immagini: la faccia di dentro usa le stesse

# le funi: tre lati, dall'orlo alle mani
punti, facce = [], []
for a in angoli:
    i = int(np.argmin(np.abs(np.angle(np.exp(1j * (attorno - a)))))); su = fuori[i, -1]
    giu = np.array([MANI if su[0] > 0 else -MANI, -FUNI, 0.0]); asse = (giu - su) / np.linalg.norm(giu - su)
    u = np.cross(asse, [0, 0, 1.0]); u /= np.linalg.norm(u); w = np.cross(asse, u); b = len(punti)
    for centro in (su, giu): punti += [centro + FILO * (u * math.cos(t) + w * math.sin(t)) for t in (0, 2.0944, 4.18879)]
    facce += [(b + j, b + (j + 1) % 3, b + 3 + (j + 1) % 3, b + 3 + j) for j in range(3)]
funi = maglia('Funi', punti, facce, np.full((len(punti), 2), 0.5))
bpy.context.view_layer.objects.active = funi; funi.select_set(True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')

# le pieghe: rilievo e ombra dell'originale cotti sulla griglia
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.world = bpy.data.worlds.new('w')
sc.render.bake.normal_g = 'POS_Y'
me.vertices.foreach_set('co', ((P - zero) * scala).astype(np.float32).ravel()); me.update()
mt = bpy.data.materials.new('Seta'); mt.use_nodes = True; nodi = mt.node_tree.nodes
quadro = nodi.new('ShaderNodeTexImage'); nodi.active = quadro; cupola.data.materials.append(mt); intera.data.materials.append(mt)
cupola.hide_render = funi.hide_render = True                     # se no fanno ombra sull'originale


def cotta(nome, dati, **come):
    im = bpy.data.images.new(nome, L, A, float_buffer=True, is_data=dati); quadro.image = im
    bpy.ops.object.select_all(action='DESELECT'); alta.select_set(True); intera.select_set(True); bpy.context.view_layer.objects.active = intera
    bpy.ops.object.bake(use_selected_to_active=True, cage_extrusion=0.10, max_ray_distance=0.30, margin=0, **come)
    a = np.empty(L * A * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(A, L, 4)[::-1, :, :3].copy()


rilievo = cotta('rilievo', True, type='NORMAL'); ombra = cotta('ombra', True, type='AO').mean(2); tinta = cotta('tinta', False, type='DIFFUSE', pass_filter={'COLOR'}).mean(2)
# dove l'originale ha la faccia girata al contrario o un buco si copia lo stesso punto dello spicchio accanto
rotti = (rilievo[..., 2] < 0.6) | (np.linalg.norm(rilievo, axis=2) < 0.3) | (tinta < 1e-4); print('punti rotti', rotti.mean().round(4))
for passo in [x * v for x in range(1, 11) for v in (1, -1)]:
    s = round(passo * L / len(angoli)); buoni = rotti & ~np.roll(rotti, s, 1)
    for im in (rilievo, ombra, tinta): im[buoni] = np.roll(im, s, 1)[buoni]
    rotti &= ~buoni
rilievo[rotti] = (0.5, 0.5, 1.0); ombra[rotti] = np.median(ombra); tinta[rotti] = np.median(tinta); print('rimasti', rotti.mean().round(4))
tinta = np.clip(tinta / np.median(tinta), 0.55, 1.25)            # macchie e cuciture dell'originale, senza il suo verde
colore = SETA * (0.80 + 0.20 * tinta[..., None]) * (0.45 + 0.55 * np.clip(ombra * 1.15, 0, 1))[..., None]
srgb = np.where(colore < 0.0031308, colore * 12.92, 1.055 * np.clip(colore, 1e-6, 1) ** (1 / 2.4) - 0.055)
Image.fromarray((np.clip(srgb, 0, 1) * 255).astype(np.uint8)).save(VIA / 'calotta_colore.webp', quality=88)
Image.fromarray((np.clip(rilievo, 0, 1) * 255).astype(np.uint8)).save(VIA / 'calotta_normali.webp', quality=92)

# nel glb vanno forma e nome del materiale; le immagini le mette la scena (paracadutista.gd), così Godot le comprime
nodi.remove(quadro); bpy.data.objects.remove(intera)
fune = bpy.data.materials.new('Fune'); funi.data.materials.append(fune)
for m, r in ((mt, 0.75), (fune, 0.9)):
    m.use_backface_culling = True; b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED') if m.node_tree else None
    if b: b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = 0.0; b.inputs['Base Color'].default_value = (*(SETA * 0.8), 1)
bpy.data.objects.remove(alta)
for o in (cupola, funi):                                         # gli assi di Blender: z in alto
    c = np.array([v.co for v in o.data.vertices]); o.data.vertices.foreach_set('co', np.stack([c[:, 0], -c[:, 2], c[:, 1]], 1).ravel()); o.data.update()
    o.data.calc_loop_triangles(); print(o.name, len(o.data.loop_triangles), 'triangoli')
bpy.ops.export_scene.gltf(filepath=str(VIA / 'calotta.glb'), export_yup=True, export_tangents=True, export_image_format='NONE', export_animations=False)
