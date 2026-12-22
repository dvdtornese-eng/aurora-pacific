# La luce del palco cotta sui due pezzi di dividi.py, guardando il busto originale di Meshy: luci grandi e morbide, ombre vere, luce che entra nella pelle.
# Nessun telefono la può calcolare mentre si gioca, tutti possono mostrarla. Per ogni pezzo: luce (0..2), normali, aria (dove la luce non arriva),
# ruvidezza e chiave (dove arriva davvero il sole: serve ai riflessi).
# uso: python -I cuoci_luce.py <diviso.blend> <cotta.npz> <lato> <campioni> [volto,busto]     (2048 e 56 per il volto, 28 per il busto: mezz'ora su 4 nuclei)
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
import pelle

ENTRA, ESCE, LATO, CAMPIONI = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
PEZZI = (sys.argv[5] if len(sys.argv) > 5 else 'volto,busto').split(',')
bpy.ops.wm.open_mainfile(filepath=ENTRA)
sc = bpy.context.scene
o, b, alto = (bpy.data.objects[n] for n in ('Volto', 'Busto', 'Alto'))
sc.render.engine = 'CYCLES'
sc.cycles.use_denoising = False         # sui fogli non funziona: la grana la toglie esporta.py
cotta = sc.render.bake
cotta.margin, cotta.use_selected_to_active, cotta.cage_extrusion, cotta.max_ray_distance = 8, True, .004, .012
pelle.luci(sc)
altre_luci = [x for x in sc.objects if x.type == 'LIGHT'][1:]


def cuoci(x, nome, lato, tipo, campioni):
    im = bpy.data.images.new(nome, lato, lato, alpha=False, float_buffer=True)
    im.colorspace_settings.name = 'Linear Rec.709' if tipo == 'COMBINED' else 'Non-Color'
    for m in x.data.materials:
        t = m.node_tree.nodes.new('ShaderNodeTexImage')
        t.image = im if m is x.data.materials[0] else bpy.data.images.new('butta', 8, 8)
        m.node_tree.nodes.active = t
    bpy.ops.object.select_all(action='DESELECT')
    x.select_set(True)
    alto.select_set(True)
    bpy.context.view_layer.objects.active = x
    o.hide_render, b.hide_render = x is not o, x is not b
    sc.cycles.samples = campioni
    inizio = time.time()
    bpy.ops.object.bake(type=tipo)
    a = np.empty(lato * lato * 4, np.float32)
    im.pixels.foreach_get(a)
    print('cotta', nome, lato, round(time.time() - inizio), 's', flush=True)
    return a.reshape(lato, lato, 4)[::-1, :, :3].copy()


R = dict(np.load(ESCE)) if os.path.exists(ESCE) else {}
m = alto.data.materials[0]
lucido = [n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'][0].inputs['Specular IOR Level']
gesso = bpy.data.materials.new('Gesso')
gesso.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value = 0
for x, n in ((o, 'volto'), (b, 'busto')):
    if n not in PEZZI:
        continue
    R[n + '_luce'] = cuoci(x, n + '_luce', LATO, 'COMBINED', CAMPIONI)
    R[n + '_normali'] = cuoci(x, n + '_normali', LATO if n == 'volto' else LATO // 2, 'NORMAL', 4)
    R[n + '_aria'] = cuoci(x, n + '_aria', LATO // 2, 'AO', max(24, CAMPIONI // 3))
    lucido.default_value = .5           # senza riflessi Blender scrive ruvidezza 1 dappertutto
    R[n + '_ruvido'] = cuoci(x, n + '_ruvido', LATO // 2, 'ROUGHNESS', 1)
    lucido.default_value = 0
    # il sole da solo su un busto di gesso
    mondo, sc.world = sc.world, None
    alto.data.materials[0] = gesso
    for q in altre_luci:
        q.hide_render = True
    R[n + '_chiave'] = cuoci(x, n + '_chiave', LATO // 2, 'COMBINED', max(16, CAMPIONI // 4))
    for q in altre_luci:
        q.hide_render = False
    alto.data.materials[0] = m
    sc.world = mondo
np.savez(ESCE, **R)
