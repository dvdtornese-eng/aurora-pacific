"""Pezzi comuni della catena dei modelli (Blender 5.3 come modulo Python: pip install bpy==5.3.1 numpy pillow scipy).

Sistema di lavoro dentro Blender, in metri: x destra, y AVANTI, z alto. L'esportatore glTF lo gira in quello del gioco
(x destra, y alto, -z avanti). Nei file di ricetta e nelle schede i punti sono sempre nel sistema del gioco.
"""
import json
import os
import time

import bpy
import numpy as np
from PIL import Image
from scipy import ndimage

Image.MAX_IMAGE_PIXELS = None
T0 = time.time()


def di(*a):
    print(f'[{time.time() - T0:6.1f}s]', *a, flush=True)


def vuota():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def gioco(p):
    """da Blender (x destra, y avanti, z alto) al gioco (x destra, y alto, -z avanti)"""
    return [round(float(p[0]), 3), round(float(p[2]), 3), round(float(-p[1]), 3)]


def da_gioco(p):
    return np.array([p[0], -p[2], p[1]], float)


# ---------------------------------------------------------------- maglie come matrici

class Maglia:
    """triangoli in numpy: v (n,3), t (m,3), uv (m,3,2) o None"""

    def __init__(self, v, t, uv=None):
        self.v, self.t, self.uv = v, t, uv

    def prendi(self, quali):
        t = self.t[quali]
        usati, nuovi = np.unique(t, return_inverse=True)
        return Maglia(self.v[usati].copy(), nuovi.reshape(-1, 3), None if self.uv is None else self.uv[quali].copy())

    def piu(self, altra):
        """le due maglie in una (con le UV di tutte e due, se ci sono)"""
        uv = None if self.uv is None or altra.uv is None else np.concatenate([self.uv, altra.uv])
        return Maglia(np.concatenate([self.v, altra.v]), np.concatenate([self.t, altra.t + len(self.v)]), uv)

    def centri(self):
        return self.v[self.t].mean(1)

    def normali(self):
        a, b, c = (self.v[self.t[:, i]] for i in range(3))
        n = np.cross(b - a, c - a)
        l = np.linalg.norm(n, axis=1)
        return n / np.maximum(l, 1e-20)[:, None], l / 2

    def pezzi(self):
        """numero del pezzo connesso di ogni triangolo (i vertici doppi sulle cuciture contano come uno)"""
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        _, pos = np.unique(np.round(self.v / max(np.ptp(self.v, axis=0).max(), 1e-9) * 2e5).astype(np.int64), axis=0, return_inverse=True)
        t = pos.reshape(-1)[self.t]
        n = t.max() + 1
        r = np.concatenate([t[:, 0], t[:, 1]])
        c = np.concatenate([t[:, 1], t[:, 2]])
        _, e = connected_components(coo_matrix((np.ones(len(r), np.int8), (r, c)), shape=(n, n)), directed=False)
        return e[t[:, 0]]

    def crea(self, nome, materiale=None, liscia=True):
        m = bpy.data.meshes.new(nome)
        m.vertices.add(len(self.v))
        m.vertices.foreach_set('co', self.v.astype(np.float32).ravel())
        m.loops.add(len(self.t) * 3)
        m.loops.foreach_set('vertex_index', self.t.astype(np.int32).ravel())
        m.polygons.add(len(self.t))
        m.polygons.foreach_set('loop_start', np.arange(len(self.t), dtype=np.int32) * 3)
        m.polygons.foreach_set('use_smooth', np.full(len(self.t), liscia))
        if self.uv is not None:
            m.uv_layers.new(name='UVMap').data.foreach_set('uv', self.uv.astype(np.float32).ravel())
        m.update(calc_edges=True)
        m.validate()
        o = bpy.data.objects.new(nome, m)
        bpy.context.scene.collection.objects.link(o)
        if materiale:
            m.materials.append(materiale)
        return o


def leggi(o):
    """l'oggetto Blender come Maglia, in coordinate del mondo"""
    m = o.data
    m.calc_loop_triangles()
    v = np.empty(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get('co', v)
    w = np.array(o.matrix_world)
    v = v.reshape(-1, 3).astype(float) @ w[:3, :3].T + w[:3, 3]
    t = np.empty(len(m.loop_triangles) * 3, np.int32)
    m.loop_triangles.foreach_get('vertices', t)
    uv = None
    if m.uv_layers:
        l = np.empty(len(m.loop_triangles) * 3, np.int32)
        m.loop_triangles.foreach_get('loops', l)
        u = np.empty(len(m.loops) * 2, np.float32)
        m.uv_layers.active.data.foreach_get('uv', u)
        uv = u.reshape(-1, 2)[l].reshape(-1, 3, 2)
    return Maglia(v, t.reshape(-1, 3), uv)


def importa(file):
    """tutte le maglie di un .glb in una sola, con le immagini del primo materiale: colore, ruvidità, normali"""
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    nuovi = [o for o in bpy.data.objects if o not in prima]
    maglie = [leggi(o) for o in nuovi if o.type == 'MESH' and not o.name.startswith('lod')]
    mat = next((s.material for o in nuovi if o.type == 'MESH' and not o.name.startswith('lod') for s in o.material_slots if s.material), None)
    for o in nuovi:
        bpy.data.objects.remove(o)
    v, t, uv, n = [], [], [], 0
    for m in maglie:
        v.append(m.v), t.append(m.t + n), uv.append(m.uv if m.uv is not None else np.zeros((len(m.t), 3, 2)))
        n += len(m.v)
    return Maglia(np.concatenate(v), np.concatenate(t), np.concatenate(uv)), mat


def fondi(oggetti, nome):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in oggetti:
        o.select_set(True)
    bpy.context.view_layer.objects.active = oggetti[0]
    if len(oggetti) > 1:
        bpy.ops.object.join()
    oggetti[0].name = nome
    return oggetti[0]


def solo(o):
    for x in bpy.context.selected_objects:
        x.select_set(False)
    o.hide_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def applica(o, tipo, **p):
    solo(o)
    m = o.modifiers.new(tipo, tipo)
    for k, x in p.items():
        setattr(m, k, x)
    bpy.ops.object.modifier_apply(modifier=m.name)


def triangoli(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def riduci(o, quanti, unisci=1e-4):
    """salda i vertici doppi e semplifica fino a «quanti» triangoli"""
    solo(o)
    applica(o, 'WELD', merge_threshold=unisci)
    n = triangoli(o)
    if n > quanti:
        applica(o, 'DECIMATE', ratio=quanti / n, use_collapse_triangulate=True)
    applica(o, 'TRIANGULATE')
    return triangoli(o)


def srotola(o, lato_px, angolo=60, margine_px=6):
    """coordinate nuove della texture, isole grandi e dense uguali"""
    solo(o)
    while o.data.uv_layers:
        o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UVMap')
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=np.radians(angolo), island_margin=0.0, area_weight=0.25, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=margine_px / lato_px, shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')


# ---------------------------------------------------------------- cottura (Cycles, processore)

def _nodo_cottura(mat, img):
    nt = mat.node_tree
    n = nt.nodes.get('cottura') or nt.nodes.new('ShaderNodeTexImage')
    n.name = 'cottura'
    n.image = img
    nt.nodes.active = n


def materiale(nome):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    return m


def materiale_emette(nome, img=None, attributo=None, normali=None, fessure=0.0):
    """materiale che emette un'immagine o un attributo di vertice: per copiare i colori senza luci.
    Con «normali» (un'immagine) la cottura delle normali prende anche il rilievo dipinto dell'originale.
    Con «fessure» (metri) il colore si scurisce negli incavi più stretti di così: fra un sacco e l'altro"""
    m = materiale(nome)
    nt = m.node_tree
    if normali:
        b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        b.inputs['Base Color'].default_value = (0, 0, 0, 1)
        t, s, q = nt.nodes.new('ShaderNodeTexImage'), nt.nodes.new('ShaderNodeNormalMap'), nt.nodes.new('ShaderNodeTexImage')
        t.image, q.image = img, normali
        b.inputs['Emission Strength'].default_value = 1.0
        nt.links.new(t.outputs[0], b.inputs['Emission Color'])
        nt.links.new(q.outputs[0], s.inputs['Color'])
        nt.links.new(s.outputs[0], b.inputs['Normal'])
        return m
    nt.nodes.clear()
    u = nt.nodes.new('ShaderNodeOutputMaterial')
    e = nt.nodes.new('ShaderNodeEmission')
    nt.links.new(e.outputs[0], u.inputs[0])
    if img:
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = img
        nt.links.new(t.outputs[0], e.inputs[0])
        if fessure:
            o, x = nt.nodes.new('ShaderNodeAmbientOcclusion'), nt.nodes.new('ShaderNodeVectorMath')
            o.inputs['Distance'].default_value = fessure
            o.samples = 24
            p = nt.nodes.new('ShaderNodeMath')
            p.operation = 'POWER'
            p.inputs[1].default_value = 1.6
            nt.links.new(o.outputs['AO'], p.inputs[0])
            x.operation = 'SCALE'
            nt.links.new(t.outputs[0], x.inputs[0])
            nt.links.new(p.outputs[0], x.inputs['Scale'])
            nt.links.new(x.outputs[0], e.inputs[0])
    elif attributo:
        a = nt.nodes.new('ShaderNodeAttribute')
        a.attribute_name = attributo
        nt.links.new(a.outputs[0], e.inputs[0])
    return m


def immagine_colore(mat):
    """l'immagine del colore di un originale: alcuni Meshy portano per prima quella, nera, della luce propria.
    None se l'originale non ha texture: dà solo la forma, e materiale_emette senza immagine è bianco (le tinte le mette la livrea)"""
    if not mat or not any(n.type == 'TEX_IMAGE' for n in mat.node_tree.nodes):
        return None
    for n in mat.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED' and n.inputs['Base Color'].links:
            q = n.inputs['Base Color'].links[0].from_node
            if q.type == 'TEX_IMAGE':
                return q.image
    return next(n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image.colorspace_settings.name == 'sRGB')


def immagine_normali(mat):
    """l'immagine delle normali di un originale, se ce l'ha"""
    for n in mat.node_tree.nodes if mat else []:
        if n.type == 'NORMAL_MAP' and n.inputs['Color'].links:
            q = n.inputs['Color'].links[0].from_node
            if q.type == 'TEX_IMAGE':
                return q.image
    return None


def cuoci(basso, tipo, lato, alti=None, sporge=0.15, raggio=0.6, campioni=1, margine=8, alto_px=None, spazio='TANGENT'):
    """una mappa di «basso» (da «alti», se ci sono) come matrice in virgola mobile, riga 0 in alto"""
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = campioni
    s.cycles.use_denoising = False
    img = bpy.data.images.new('cotta', lato, alto_px or lato, float_buffer=True, alpha=True)
    img.colorspace_settings.name = 'Non-Color'
    for sl in basso.material_slots:
        _nodo_cottura(sl.material, img)
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in s.objects:
        o.hide_render = not (o == basso or (alti and o in alti))
    for o in alti or []:
        o.select_set(True)
    basso.select_set(True)
    bpy.context.view_layer.objects.active = basso
    arg = dict(type=tipo, margin=margine, margin_type='EXTEND', use_clear=True)
    if alti:
        arg.update(use_selected_to_active=True, cage_extrusion=sporge, max_ray_distance=raggio)
    if tipo == 'NORMAL':
        arg.update(normal_space=spazio)
    bpy.ops.object.bake(**arg)
    px = np.empty(lato * (alto_px or lato) * 4, np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    di('cotta', tipo, lato, 'da', len(alti or []))
    return px.reshape(alto_px or lato, lato, 4)[::-1].copy()


def sfoca(a, r):
    """sfocatura larga fatta a un quarto della misura"""
    q = a[::4, ::4]
    q = ndimage.gaussian_filter(q, [r / 4, r / 4] + [0] * (a.ndim - 2))
    g = ndimage.zoom(q, [a.shape[0] / q.shape[0], a.shape[1] / q.shape[1]] + [1] * (a.ndim - 2), order=1)
    return g[:a.shape[0], :a.shape[1]]


def rumore(p, passo, seme=0):
    """rumore morbido 0..1 su punti (…,3) in metri: vale lo stesso ai due lati di una cucitura della texture"""
    q = np.asarray(p, np.float32) / np.asarray(passo, np.float32) + 1000.0
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    fuori = np.zeros(q.shape[:-1], np.float32)
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = ((i[..., 0] + dx) * 73856093) ^ ((i[..., 1] + dy) * 19349663) ^ ((i[..., 2] + dz) * 83492791) ^ (seme * 2654435761 % (1 << 31))
                h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                fuori += w.astype(np.float32) * (h % 65536).astype(np.float32) / 65535
    return fuori


def srgb(h):
    """'#5B6B78' → colore lineare"""
    c = np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def a_srgb(a):
    a = np.clip(a, 0, 1)
    return np.where(a <= .0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - .055)


def salva(a, via, lineare=False, qualita=92):
    """matrice 0..1 (alto,lato,3) → file immagine; i colori passano in sRGB"""
    b = np.empty(a.shape[:2] + (3,), np.uint8)
    for k in range(0, a.shape[0], 512):
        c = a[k:k + 512, :, :3]
        b[k:k + 512] = (np.clip(c if lineare else a_srgb(c), 0, 1) * 255 + .5).astype(np.uint8)
    os.makedirs(os.path.dirname(via), exist_ok=True)
    Image.fromarray(b).save(via, quality=qualita, method=4) if via.endswith('.webp') else Image.fromarray(b).save(via, quality=qualita)
    di('scritta', os.path.basename(via), f'{os.path.getsize(via) / 1e6:.1f} MB')
    return via


def immagine(via, dati=False):
    i = bpy.data.images.load(via, check_existing=True)
    i.colorspace_settings.name = 'Non-Color' if dati else 'sRGB'
    return i


def materiale_gioco(nome, colore, orm=None, normali=None, ruvido=.6, metallo=0.0, due_facce=False):
    """il materiale che finisce nel .glb: colore, occlusione+ruvidità+metallo, normali"""
    m = materiale(nome)
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Roughness'].default_value = ruvido
    b.inputs['Metallic'].default_value = metallo
    m.use_backface_culling = not due_facce

    def tex(via, dati):
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = immagine(via, dati)
        return t
    if colore:
        nt.links.new(tex(colore, False).outputs[0], b.inputs['Base Color'])
    if orm:
        s = nt.nodes.new('ShaderNodeSeparateColor')
        nt.links.new(tex(orm, True).outputs[0], s.inputs[0])
        nt.links.new(s.outputs[1], b.inputs['Roughness'])
        nt.links.new(s.outputs[2], b.inputs['Metallic'])
        g = bpy.data.node_groups.get('glTF Material Output') or bpy.data.node_groups.new('glTF Material Output', 'ShaderNodeTree')
        if not g.interface.items_tree:
            g.interface.new_socket('Occlusion', in_out='INPUT', socket_type='NodeSocketFloat')
        n = nt.nodes.new('ShaderNodeGroup')
        n.node_tree = g
        nt.links.new(s.outputs[0], n.inputs[0])
    if normali:
        n = nt.nodes.new('ShaderNodeNormalMap')
        nt.links.new(tex(normali, True).outputs[0], n.inputs['Color'])
        nt.links.new(n.outputs[0], b.inputs['Normal'])
    return m


def esporta(oggetti, via, animazioni=False):
    for o in bpy.context.scene.objects:
        o.hide_set(False)
        o.select_set(o in oggetti)
    os.makedirs(os.path.dirname(via), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=via, export_format='GLB', use_selection=True, export_yup=True, export_apply=False,
                              export_tangents=False, export_image_format='AUTO', export_image_quality=92,
                              export_animations=animazioni, export_animation_mode='NLA_TRACKS' if animazioni else 'ACTIONS',
                              export_extras=False, export_cameras=False, export_lights=False)
    di('scritto', os.path.basename(via), f'{os.path.getsize(via) / 1e6:.1f} MB')


def scrivi_json(via, d):
    with open(via, 'w', encoding='utf-8') as f:
        f.write(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
