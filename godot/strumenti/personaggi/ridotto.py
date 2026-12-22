# Pezzi in comune fra cabina.py, cabina_lontano.py e paracadutista.py (python con bpy 5.3, numpy e scipy). Non si esegue da solo.
import bpy, bmesh
import numpy as np
import scipy.ndimage as nd
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PASSO, FILO = 0.004, 0.008          # m: lato dei cubetti; quello che è più sottile di due volte FILO (tubi, cinghie, orli) se ne va


def solo(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o


def applica(o, tipo, **come):
    solo(o); m = o.modifiers.new('m', tipo)
    for k, v in come.items(): setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier=m.name)


def triangoli(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)


def solidifica(vicino):
    """il corpo pieno, a cubetti: lungo ogni riga parallela a x è dentro chi ha passato un numero dispari di pareti. Torna anche
    l'angolo da cui si contano e le coordinate Y e Z dei cubetti, per scegliere una zona"""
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
    return pieno, da, (da[1] + np.arange(quanti[1]) * PASSO)[None, :, None], (da[2] + np.arange(quanti[2]) * PASSO)[None, None, :]


def pezzo(nome, scelti, da, quanti_tri):
    """il pezzo più grande dei cubetti scelti, lisciato, poi ridotto a tanti triangoli"""
    cubi, _ = nd.label(scelti); grande = np.argmax(np.bincount(cubi.ravel())[1:]) + 1
    c = np.pad(cubi == grande, 1); punti, facce = {}, []
    for asse in range(3):                # una faccia quadrata dove un cubetto pieno tocca il vuoto
        for verso in (1, -1):
            u, v = np.eye(3, dtype=int)[[(asse + 1) % 3, (asse + 2) % 3]]
            for p in np.argwhere(c & ~np.roll(c, -verso, asse)):
                q = p + (np.eye(3, dtype=int)[asse] if verso > 0 else 0); giro = (q, q + u, q + u + v, q + v)
                facce.append([punti.setdefault(tuple(int(x) for x in g), len(punti)) for g in giro[::verso]])
    me = bpy.data.meshes.new(nome); me.from_pydata(((np.array(list(punti)) - 1.5) * PASSO + da).tolist(), [], facce)
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o)
    applica(o, 'SMOOTH', factor=0.5, iterations=12); applica(o, 'REMESH', mode='VOXEL', voxel_size=PASSO * 1.6)
    for _ in range(4):
        t = triangoli(o)
        if t <= quanti_tri: break
        applica(o, 'DECIMATE', decimate_type='COLLAPSE', ratio=quanti_tri / t * 0.995, use_collapse_triangulate=True)
    print(nome, triangoli(o), 'triangoli')
    return o


def cuoci(vicino, lontano, lato, grandi=lambda ciclo: 1.0):
    """le UV di `lontano` (mappa «Colore») e la sua immagine: il colore di `vicino`, scurito dove è incavato. `grandi`: di quanto
    ingrandire l'immagine di un angolo di faccia"""
    sc = bpy.context.scene; lontano.data.uv_layers.active = lontano.data.uv_layers['Colore']
    solo(lontano); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    for i, d in enumerate(lontano.data.uv_layers['Colore'].data): d.uv = d.uv * grandi(i)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(margin=0.012, rotate=True, shape_method='CONVEX'); bpy.ops.object.mode_set(mode='OBJECT')
    for p in lontano.data.polygons: p.use_smooth = True
    lontano.data.update()
    im = bpy.data.images.new('colore', lato, lato); mt = bpy.data.materials.new('PilotaLontano'); mt.use_nodes = True
    nodo = mt.node_tree.nodes.new('ShaderNodeTexImage'); nodo.image = im; mt.node_tree.nodes.active = nodo
    lontano.data.materials.clear(); lontano.data.materials.append(mt)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 32; sc.world = bpy.data.worlds.new('w')
    bpy.ops.object.select_all(action='DESELECT'); vicino.select_set(True); lontano.select_set(True); bpy.context.view_layer.objects.active = lontano

    def cotta(**k):
        bpy.ops.object.bake(use_selected_to_active=True, cage_extrusion=0.03, max_ray_distance=0.09, margin=6, **k)
        a = np.empty(lato * lato * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(-1, 4)
    ombra = cotta(type='AO')[:, :3].mean(1, keepdims=True)
    colore = cotta(type='DIFFUSE', pass_filter={'COLOR'}); colore[:, :3] *= 0.45 + 0.55 * ombra; colore[:, 3] = 1.0
    im.pixels.foreach_set(colore.ravel()); im.update(); im.pack()
    pb = next(n for n in mt.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    mt.node_tree.links.new(nodo.outputs['Color'], pb.inputs['Base Color']); pb.inputs['Roughness'].default_value = 0.85


def scalda(maglia, im, gruppo, caldo):
    """scalda la pelle: solo i punti dell'immagine dentro i triangoli della testa, non il pelo chiaro del bavero"""
    L, A = im.size
    px = np.empty(L * A * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(A, L, 4)
    testa = maglia.vertex_groups[gruppo].index
    peso = np.array([next((g.weight for g in v.groups if g.group == testa), 0.0) for v in maglia.data.vertices])
    uv = maglia.data.uv_layers.active.data
    dentro = np.zeros((A, L), bool)
    maglia.data.calc_loop_triangles()
    for t in maglia.data.loop_triangles:
        if peso[list(t.vertices)].mean() < 0.6: continue
        p = np.array([uv[l].uv for l in t.loops]) * (L, A)
        x0, y0 = np.floor(p.min(0)).astype(int) - 1; x1, y1 = np.ceil(p.max(0)).astype(int) + 1
        X, Y = np.meshgrid(np.arange(max(x0, 0), min(x1, L)), np.arange(max(y0, 0), min(y1, A)))
        a, b, c = p; d = (b[0]-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9: continue
        u = ((X-a[0])*(c[1]-a[1]) - (c[0]-a[0])*(Y-a[1])) / d; w = ((b[0]-a[0])*(Y-a[1]) - (X-a[0])*(b[1]-a[1])) / d
        ok = (u > -0.05) & (w > -0.05) & (u + w < 1.05)
        dentro[Y[ok], X[ok]] = True
    c = px[dentro, :3]; k = np.clip((0.72 - c.mean(1, keepdims=True)) / 0.1, 0, 1)
    px[dentro, :3] = np.clip(c * (1 + (np.array(caldo, np.float32) - 1) * k), 0, 1)
    im.pixels.foreach_set(px.ravel()); im.update(); im.pack()
