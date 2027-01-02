"""Il paracadutista di prima con testa, casco e occhiali del pilota nuovo e, per l'americano, la stoffa pulita.

  blender -b --factory-startup --python-exit-code 1 --python paracadutista_nuovo.py -- para.glb pilota.glb uscita.glb usa|giap <cartella di ridotto.py>

Ossa, nomi, posa e zero restano quelli di prima (paracadutista.gd non cambia). Scrive anche uscita_lontano.glb."""
import bpy, bmesh, sys, os, math, types, collections
import numpy as np
from mathutils import Matrix, Vector

PARA, PILOTA, ESCE, NAZ, LIB = sys.argv[sys.argv.index('--') + 1:][:5]
sys.modules['scipy'] = sys.modules['scipy.ndimage'] = types.ModuleType('scipy')      # di ridotto.py serve solo la cottura, che non lo usa
sys.modules['scipy'].ndimage = sys.modules['scipy']
sys.path.insert(0, LIB)
from ridotto import cuoci, triangoli

TETTO, TESTA = 4500, 850
CENTRO = {'usa': (0.0, -0.075, -0.222), 'giap': (0.002, -0.115, -0.192)}[NAZ]        # il centro della testa di prima, fra le orecchie
ZONE = {'viso': (0, 0, 512, 512), 'casco': (768, 0, 256, 256), 'cuoio': (512, 256, 128, 128), 'tela': (640, 256, 128, 128), 'occhi': (768, 256, 128, 128),
        'seta': (896, 256, 128, 128), 'gomma': (512, 384, 128, 128), 'metallo': (640, 384, 128, 128), 'vetro': (768, 384, 128, 128), 'oliva': (896, 384, 128, 128),
        'giubbotto': (512, 0, 256, 128), 'montone': (512, 128, 256, 128)}                # dove stanno nell'atlante del pilota (y dal basso)
TINTA = np.array((0.29, 0.224, 0.165), np.float32)                                   # il cuoio dei calzoni del pilota (stoffa.py)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def importa(f):
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    return [o for o in bpy.data.objects if o not in prima]


def immagini(o):
    nt = o.data.materials[0].node_tree
    pb = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')

    def risali(presa):
        n = presa.links[0].from_node
        while n.type != 'TEX_IMAGE':
            n = next(i for i in n.inputs if i.links and i.type in ('RGBA', 'VECTOR')).links[0].from_node
        return n.image
    return risali(pb.inputs['Base Color']), risali(pb.inputs['Normal'])


def pixel(im):
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(h, w, 4).copy()                                    # riga 0 in basso, come le UV di Blender


def ridim(a, w, h):
    H, W = a.shape[:2]
    y = np.clip((np.arange(h) + 0.5) * H / h - 0.5, 0, H - 1)
    x = np.clip((np.arange(w) + 0.5) * W / w - 0.5, 0, W - 1)
    y0, x0 = y.astype(int), x.astype(int)
    y1, x1 = np.minimum(y0 + 1, H - 1), np.minimum(x0 + 1, W - 1)
    fy, fx = (y - y0)[:, None, None].astype(np.float32), (x - x0)[None, :, None].astype(np.float32)
    return a[y0][:, x0] * (1 - fy) * (1 - fx) + a[y0][:, x1] * (1 - fy) * fx + a[y1][:, x0] * fy * (1 - fx) + a[y1][:, x1] * fy * fx


def dominante(o):
    nomi = {g.index: g.name for g in o.vertex_groups}
    dv = [nomi[max(v.groups, key=lambda g: g.weight).group] if v.groups else '' for v in o.data.vertices]
    return [collections.Counter(dv[i] for i in p.vertices).most_common(1)[0][0] for p in o.data.polygons]


def togli(o, via):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in via], context='FACES')
    bm.to_mesh(o.data)
    bm.free()


def solo(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def riduci(o, quanti):
    bm = bmesh.new()                                                    # il glb ha i punti doppi lungo i tagli: senza cucirli la riduzione apre fessure
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0003)
    bm.to_mesh(o.data)
    bm.free()
    t = triangoli(o)
    if t > quanti:
        solo(o)
        m = o.modifiers.new('m', 'DECIMATE')
        m.ratio, m.use_collapse_triangulate = quanti / t, True
        bpy.ops.object.modifier_move_to_index(modifier=m.name, index=0)
        bpy.ops.object.modifier_apply(modifier=m.name)


di_para = importa(PARA)
M = next(o for o in di_para if o.type == 'MESH' and o.vertex_groups)
scheletro = next(o for o in di_para if o.type == 'ARMATURE')
di_pil = importa(PILOTA)
Q = next(o for o in di_pil if o.type == 'MESH' and o.vertex_groups and not o.name.startswith('Pilota_corto'))
col_m, nor_m = immagini(M)
col_q, nor_q = immagini(Q)

# ---- la testa del pilota al posto di quella di prima: stessa grandezza, mento un poco basso
uv_ = Q.data.uv_layers.active.data                                                     # via anche lo straccetto di collo preso dalla stoffa (metà alta)
togli(Q, [p.index for p, d in zip(Q.data.polygons, dominante(Q)) if d not in ('Testa', 'Collo') or sum(uv_[i].uv.y for i in p.loop_indices) / p.loop_total > 0.5])
for m in list(Q.modifiers):
    Q.modifiers.remove(m)
Q.data.transform(Q.matrix_world)
Q.parent = None
Q.matrix_world = Matrix.Identity(4)
Q.data.transform(Matrix.Translation(CENTRO) @ Matrix.Rotation(math.radians(-9), 4, 'X') @ Matrix.Scale(1.07, 4) @ Matrix.Translation((0, -0.022, 0.0)))
# il bavero ha pesi di Testa come la testa: si tiene ciò che sta basso e largo attorno al collo, o è chiaro e dietro
_col, _uv = pixel(col_m), M.data.uv_layers.active.data


def bavero(p):
    c, u = p.center, sum((_uv[i].uv for i in p.loop_indices), Vector((0, 0))) / p.loop_total
    chiaro = _col[int(u.y % 1 * (_col.shape[0] - 1)), int(u.x % 1 * (_col.shape[1] - 1)), :3].mean() > 0.5
    dietro = c.y < CENTRO[1] and (chiaro or math.hypot(c.x - CENTRO[0], c.y - CENTRO[1]) > 0.11)        # davanti no: resterebbero naso e mento vecchi
    return c.z < CENTRO[2] - 0.04 and (abs(c.x - CENTRO[0]) > 0.11 or dietro) or c.z < CENTRO[2] - 0.13


togli(M, [p.index for p, d in zip(M.data.polygons, dominante(M)) if d == 'Testa' and not bavero(p)])
riduci(Q, TESTA)
riduci(M, TETTO - triangoli(Q))

# ---- un'immagine sola: quella di prima schiacciata nei tre quarti alti, i pezzi della testa nella striscia in basso
uv_m, uv_q = M.data.uv_layers.active.data, Q.data.uv_layers.active.data


def pulita(a):
    """l'americano: via il marmo dalla stoffa scura; cinghie, salvagente e pelo chiari restano"""
    H, W = a.shape[:2]
    lum = a[:, :, :3].mean(2)
    r = 3
    sf = lum.copy()
    for asse in (0, 1):
        sf = sum(np.roll(sf, k, asse) for k in range(-r, r + 1)) / (2 * r + 1)
    largo = sf.copy()
    for asse in (0, 1):
        largo = sum(np.roll(largo, k, asse) for k in range(-9, 10, 3)) / 7
    scuro = sf < 0.52
    med = np.median(lum[scuro])
    z = np.zeros((H, W), np.float32)                                    # la quota nel mondo di ogni punto: stivali più scuri
    z[:] = 0.0
    M.data.calc_loop_triangles()
    for t in M.data.loop_triangles:
        p = np.array([uv_m[i].uv for i in t.loops]) * (W, H) - 0.5
        zz = np.array([M.data.vertices[i].co.z for i in t.vertices])
        lo = np.maximum(np.floor(p.min(0)).astype(int) - 1, 0)
        hi = np.minimum(np.ceil(p.max(0)).astype(int) + 1, (W - 1, H - 1))
        X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        e1, e2 = p[1] - p[0], p[2] - p[0]
        det = e1[0] * e2[1] - e2[0] * e1[1]
        if abs(det) < 1e-9:
            continue
        b1 = ((X - p[0, 0]) * e2[1] - (Y - p[0, 1]) * e2[0]) / det
        b2 = ((Y - p[0, 1]) * e1[0] - (X - p[0, 0]) * e1[1]) / det
        ok = (b1 >= -0.15) & (b2 >= -0.15) & (b1 + b2 <= 1.15)
        z[Y[ok], X[ok]] = zz[0] + b1[ok] * (zz[1] - zz[0]) + b2[ok] * (zz[2] - zz[0])
    ombra = np.clip(0.45 + 0.55 * largo / med, 0.75, 1.2)
    ombra *= np.where(z < -1.62, 0.78, 1.0)                             # stivali
    caso = np.random.default_rng(45).random((H // 6 + 2, W // 6 + 2, 1)).astype(np.float32) - 0.5
    ombra *= 1 + ridim(caso, W, H)[:, :, 0] * 0.10
    nuovo = a.copy()
    nuovo[scuro, :3] = np.clip(TINTA[None, :] * ombra[scuro][:, None], 0, 1)
    chiari = ~scuro
    nuovo[chiari, :3] = nuovo[chiari, :3] * np.array((0.93, 0.89, 0.80), np.float32)     # il bianco sparato diventa tela e pelo
    return nuovo, scuro


base_col, base_nor = pixel(col_m), pixel(nor_m)
L = base_col.shape[1]
assert base_col.shape[:2] == (L, L)
if NAZ == 'usa':
    base_col, scuro = pulita(base_col)
    piatte = ridim(scuro[:, :, None].astype(np.float32), base_nor.shape[1], base_nor.shape[0])[:, :, 0] > 0.5
    base_nor[piatte, :3] = (0.5, 0.5, 1.0)


def atlante(base, della_testa):
    N = base.shape[0]
    s = N / 1024
    a = np.zeros((N, N, 4), np.float32) + 1
    a[N // 4:] = ridim(base, N, N - N // 4)
    sorg = ridim(della_testa, 1024, 1024)
    for nome, (X, Y, W, H) in POSTI.items():
        x, y, w, h = ZONE[nome]
        a[int(Y * s):int((Y + H) * s), int(X * s):int((X + W) * s)] = ridim(sorg[y:y + h, x:x + w], int(W * s), int(H * s))
    return a


POSTI = {'viso': (0, 0, 256, 256), 'casco': (256, 0, 256, 256)}
for k, nome in enumerate(n for n in ZONE if n not in POSTI and n not in ('giubbotto', 'montone')):      # i due del busto non servono
    POSTI[nome] = (512 + 128 * (k % 4), 128 * (k // 4), 128, 128)
assert all(X + W <= 1024 and Y + H <= 256 for X, Y, W, H in POSTI.values()), POSTI

for d in uv_m:
    d.uv.y = 0.25 + 0.75 * d.uv.y
for p in Q.data.polygons:
    c = sum((uv_q[i].uv for i in p.loop_indices), Vector((0, 0))) / len(p.loop_indices) * 1024
    nome = min((n for n in ZONE if n in POSTI), key=lambda n: max(ZONE[n][0] - c.x, c.x - ZONE[n][0] - ZONE[n][2], ZONE[n][1] - c.y, c.y - ZONE[n][1] - ZONE[n][3]))
    x, y, w, h = ZONE[nome]
    X, Y, W, H = POSTI[nome]
    for i in p.loop_indices:
        u = uv_q[i].uv
        uv_q[i].uv = ((X + min(max((u.x * 1024 - x) / w, 0), 1) * W) / 1024, (Y + min(max((u.y * 1024 - y) / h, 0), 1) * H) / 1024)


def immagine(nome, a, srgb):
    im = bpy.data.images.new(nome + '_n', a.shape[1], a.shape[0], alpha=False)
    if not srgb:
        im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel())
    im.pack()
    return im


col = atlante(base_col, pixel(col_q))
nor = atlante(base_nor, pixel(nor_q))
for im in list(bpy.data.images):
    if im.name.startswith(('colore', 'normali')):
        im.name = 'vecchia_' + im.name
col_n, nor_n = immagine('colore', col, True), immagine('normali', nor, False)
col_n.name, nor_n.name = 'colore', 'normali'

# ---- colori dei punti (le ombre del pilota sulla testa, bianco sul resto), poi testa e corpo diventano una maglia sola
attr_q = Q.data.color_attributes.active_color
nome_c = attr_q.name if attr_q else 'Col'
if not M.data.color_attributes:
    a_ = M.data.color_attributes.new(nome_c, attr_q.data_type if attr_q else 'BYTE_COLOR', attr_q.domain if attr_q else 'CORNER')
    for d in a_.data:
        d.color = (1, 1, 1, 1)
Q.data.uv_layers.active.name = M.data.uv_layers.active.name
Q.vertex_groups.clear()
Q.vertex_groups.new(name='Testa').add(range(len(Q.data.vertices)), 1.0, 'REPLACE')
Q.data.materials.clear()
Q.data.materials.append(M.data.materials[0])
bpy.ops.object.select_all(action='DESELECT')
Q.select_set(True)
M.select_set(True)
bpy.context.view_layer.objects.active = M
bpy.ops.object.join()
for o in di_pil:
    try:
        bpy.data.objects.remove(o)
    except ReferenceError:
        pass

mat = M.data.materials[0]
nt = mat.node_tree
nt.nodes.clear()
out, pb = nt.nodes.new('ShaderNodeOutputMaterial'), nt.nodes.new('ShaderNodeBsdfPrincipled')
t, n, nm = nt.nodes.new('ShaderNodeTexImage'), nt.nodes.new('ShaderNodeTexImage'), nt.nodes.new('ShaderNodeNormalMap')
mix, vc = nt.nodes.new('ShaderNodeMix'), nt.nodes.new('ShaderNodeVertexColor')
mix.data_type, mix.blend_type = 'RGBA', 'MULTIPLY'
mix.inputs[0].default_value = 1.0
vc.layer_name = M.data.color_attributes.active_color.name
t.image, n.image = col_n, nor_n
for a_, b_ in ((t.outputs[0], mix.inputs[6]), (vc.outputs[0], mix.inputs[7]), (mix.outputs[2], pb.inputs['Base Color']), (n.outputs[0], nm.inputs['Color']),
               (nm.outputs[0], pb.inputs['Normal']), (pb.outputs[0], out.inputs[0])):
    nt.links.new(a_, b_)
pb.inputs['Roughness'].default_value, pb.inputs['Metallic'].default_value = 0.85, 0.0
mat.name = 'Paracadutista'
mat.use_backface_culling = True
M.name = M.data.name = 'Paracadutista'
for p in M.data.polygons:
    p.use_smooth = True
solo(M)
bpy.ops.object.vertex_group_limit_total(limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
for a_ in list(bpy.data.actions):
    bpy.data.actions.remove(a_)
for o in list(sc.objects):
    if o not in (M, scheletro):
        bpy.data.objects.remove(o)
if M.data.has_custom_normals:                          # quelle importate restano rivoltate dopo tagli e riduzione: si rifanno dalle facce
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
assert not M.data.has_custom_normals
bpy.ops.export_scene.gltf(filepath=ESCE, export_format='GLB', export_skins=True, export_yup=True, export_image_format='WEBP',
                          export_image_quality=88, export_animations=False, export_tangents=False)
c = np.array([v.co for v in M.data.vertices])
assert triangoli(M) <= TETTO + 60 and {g.name for g in M.vertex_groups} >= {'Bacino', 'Petto', 'Testa', 'BraccioDx', 'AvambraccioDx', 'BraccioSx',
                                                                           'AvambraccioSx', 'CosciaDx', 'GambaDx', 'CosciaSx', 'GambaSx'}
print('PARA', ESCE, os.path.getsize(ESCE) // 1024, 'KB', triangoli(M), 'triangoli, da', c.min(0).round(2), 'a', c.max(0).round(2))

# ---- da lontano: la sagoma di prima (294 triangoli), ricolorata col colore nuovo
M.parent = None
M.modifiers.clear()
bpy.data.objects.remove(scheletro)
lon = next(o for o in importa(PARA.replace('.glb', '_lontano.glb')) if o.type == 'MESH')
prima_ = triangoli(lon)
for u in list(lon.data.uv_layers):
    lon.data.uv_layers.remove(u)
lon.data.uv_layers.new(name='Colore')
for m_ in list(lon.data.materials):                                    # i nomi di prima restano liberi per quelli nuovi
    m_.name = 'vecchio_' + m_.name
for im in bpy.data.images:
    if im.name.startswith('colore'):
        im.name = 'vecchio_' + im.name
cuoci(M, lon, 256)
lon.data.materials[0].use_backface_culling = True
bpy.data.objects.remove(M)
fuori = ESCE.replace('.glb', '_lontano.glb')
bpy.ops.export_scene.gltf(filepath=fuori, export_format='GLB', export_yup=True, export_image_format='WEBP', export_image_quality=90,
                          export_animations=False, export_skins=False, export_tangents=False)
assert triangoli(lon) == prima_
print('PARA', fuori, os.path.getsize(fuori) // 1024, 'KB', triangoli(lon), 'triangoli')
