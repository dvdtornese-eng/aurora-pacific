# Il posto dietro a chi parla, sfocato come in un ritratto: il ponte della portaerei o il campo di volo, con le navi, gli aerei, gli edifici e le
# palme del gioco e il sole dove sta per il volto (pelle.SOLE).
# uso: python -I ponte.py <usa|giap|campo-usa|campo-giap> <uscita.webp> [lato] [campioni]      (1024 e 96: qualche minuto)
import math, os, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector
from PIL import Image
import pelle

CHI, ESCE = sys.argv[1:3]
LATO = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
CAMPIONI = int(sys.argv[4]) if len(sys.argv) > 4 else 96
MEZZI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'mezzi')
# metri, prua verso +y: altezza del ponte, dove sta la camera e dove guarda, aerei parcheggiati (modello, x, y, gradi)
SCENA = {
    'usa': dict(nave='navi/yorktown/yorktown', ponte=17.18, occhio=(-1.5, -62, 1.62), mira=(6.5, 0, 1.9), aerei=[
        ('aerei/sbd/sbd', -8.2, -43, 205), ('aerei/sbd/sbd', -8.6, -31, 205), ('aerei/sbd/sbd', -8.8, -18, 205),
        ('aerei/sbd/sbd', 6.6, -36, 150), ('aerei/sbd/sbd', -8.8, -4, 205)]),
    'giap': dict(nave='navi/akagi/akagi', ponte=19.94, occhio=(2.5, -58, 1.62), mira=(1.5, 0, 1.9), aerei=[
        ('aerei/a6m/a6m', 9.0, -42, 155), ('aerei/a6m/a6m', 9.4, -30, 155), ('aerei/a6m/a6m', -6.6, -37, 208),
        ('aerei/a6m/a6m', -6.8, -24, 208), ('aerei/a6m/a6m', 9.4, -15, 155)]),
    # a terra non c'è nave: edifici (modello, x, y, gradi), terra battuta e una fila di palme
    'campo-usa': dict(ponte=0, occhio=(0, -62, 1.62), mira=(3.5, 0, 2.6), aerei=[
        ('aerei/p40/p40', -8.4, -42, 205), ('aerei/p40/p40', -9.4, -27, 205), ('aerei/p40/p40', 13.5, -40, 150), ('aerei/p40/p40', -10.2, -10, 205)],
        edifici=[('edifici/torre_controllo/torre_controllo', 6.5, -24, 20), ('edifici/baracca_grande/baracca_grande', -26, 6, 12),
                 ('edifici/magazzini/magazzini', 30, 14, -30)]),
    'campo-giap': dict(ponte=0, occhio=(0, -62, 1.62), mira=(3.5, 0, 2.6), aerei=[
        ('aerei/a6m/a6m', 9.0, -42, 155), ('aerei/a6m/a6m', 9.8, -28, 155), ('aerei/a6m/a6m', -13.5, -40, 208), ('aerei/a6m/a6m', 10.6, -12, 155)],
        edifici=[('edifici/magazzini/magazzini', -28, 8, 24), ('edifici/torre_controllo/torre_controllo', -4.5, -20, 0),
                 ('edifici/baracca_grande/baracca_grande', 34, 30, -25)]),
}[CHI]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def porta(modello):
    via = os.path.join(MEZZI, modello)
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=via + '.glb')
    nuovi = [x for x in bpy.data.objects if x not in prima]
    # nel gioco i colori li mette Vestito: qui si riprendono i file accanto al modello
    for m in {k.material for x in nuovi for k in x.material_slots if k.material}:
        if 'vetro' in m.name.lower():
            continue
        nt = m.node_tree
        b = [q for q in nt.nodes if q.type == 'BSDF_PRINCIPLED'][0]
        for l in [l for l in nt.links if l.to_socket in (b.inputs['Metallic'], b.inputs['Roughness'])]:
            nt.links.remove(l)
        b.inputs['Metallic'].default_value, b.inputs['Roughness'].default_value = 0, .6
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(os.path.abspath(via + ('_ponte' if 'ponte' in m.name.lower() else '') + '_colore.webp'))
        nt.links.new(t.outputs[0], b.inputs['Base Color'])
    v = bpy.data.objects.new('v', None)
    sc.collection.objects.link(v)
    for x in nuovi:
        if x.parent is None:
            x.parent = v
        if 'Carrello' in x.name:
            x.scale = (1, 1, 1)
    return v, nuovi


def nodo(nt, tipo, **valori):
    q = nt.nodes.new(tipo)
    for nome, v in valori.items():
        q.inputs[nome].default_value = v
    return q


if 'nave' in SCENA:
    porta(SCENA['nave'])[0].location = (0, 0, -SCENA['ponte'])
for modello, x, y, giro in SCENA.get('edifici', []):
    v = porta(modello)[0]
    v.location, v.rotation_euler = (x, y, 0), (0, 0, math.radians(giro))
for modello, x, y, giro in SCENA['aerei']:
    v, pezzi = porta(modello)
    bpy.context.view_layer.update()
    basso = min((p.matrix_world @ Vector(c)).z for p in pezzi if p.type == 'MESH' and 'Elica' not in p.name for c in p.bound_box)
    v.rotation_mode = 'ZXY'
    v.rotation_euler = (math.radians(9), 0, math.radians(giro))     # muso in su: poggiano sul ruotino di coda
    v.location = (x, y, -basso + (.55 if 'nave' in SCENA else .40))


def palme():
    """la fila di palme in fondo al campo: il disegno che il gioco usa da lontano, sempre rivolto alla camera"""
    m = bpy.data.materials.new('Palme')
    nt = m.node_tree
    b, t = nt.nodes['Principled BSDF'], nt.nodes.new('ShaderNodeTexImage')
    t.image = bpy.data.images.load(os.path.abspath(os.path.join(MEZZI, '..', 'isole', 'texture', 'palma_lontana.png')))
    nt.links.new(t.outputs[0], b.inputs['Base Color'])
    nt.links.new(t.outputs[1], b.inputs['Alpha'])
    b.inputs['Roughness'].default_value = .7
    caso = np.random.default_rng(42)
    vicine = [(-13, -14, 15), (-17.5, -6, 17), (17, -10, 16), (22, -16, 14), (13.5, 2, 17), (1.5, 6, 15)]
    for x, y, alta in vicine + [(caso.uniform(-150, 150), caso.uniform(70, 125), caso.uniform(11, 17)) for _ in range(150)]:
        bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, alta * .49), rotation=(math.pi / 2, 0, math.atan2(-x, y + 62)))
        o = bpy.context.object
        o.scale = (alta * caso.choice((-1, 1)), alta, 1)
        for q, l in zip(o.data.uv_layers[0].data, ((0, 0), (.5, 0), (.5, 1), (0, 1))):     # a sinistra del foglio c'è la palma di lato
            q.uv = l
        o.data.materials.append(m)


# il mare fino all'orizzonte, oppure la terra battuta del campo
m = bpy.data.materials.new('Mare' if 'nave' in SCENA else 'Terra')
nt = m.node_tree
b = nt.nodes['Principled BSDF']
if 'nave' not in SCENA:
    palme()
    macchie, tinte = nodo(nt, 'ShaderNodeTexNoise', Scale=.09, Detail=8), nt.nodes.new('ShaderNodeValToRGB')
    tinte.color_ramp.elements[0].position, tinte.color_ramp.elements[1].position = .42, .60
    tinte.color_ramp.elements[0].color, tinte.color_ramp.elements[1].color = (.055, .075, .025, 1), (.34, .27, .18, 1)
    nt.links.new(nt.nodes.new('ShaderNodeTexCoord').outputs['Object'], macchie.inputs['Vector'])
    nt.links.new(macchie.outputs[0], tinte.inputs[0])
    nt.links.new(tinte.outputs[0], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = .95
else:
    b.inputs['Base Color'].default_value, b.inputs['Roughness'].default_value = (.012, .035, .06, 1), .25
    onde, rilievo = nodo(nt, 'ShaderNodeTexNoise', Scale=.12, Detail=6), nodo(nt, 'ShaderNodeBump', Distance=2.0)
    nt.links.new(nt.nodes.new('ShaderNodeTexCoord').outputs['Object'], onde.inputs['Vector'])
    nt.links.new(onde.outputs[0], rilievo.inputs['Height'])
    nt.links.new(rilievo.outputs[0], b.inputs['Normal'])
bpy.ops.mesh.primitive_plane_add(size=60000, location=(0, 0, -SCENA['ponte'] - .2 * ('nave' in SCENA)))
bpy.context.object.data.materials.append(m)
# il sole e il cielo dell'alba, con nuvole basse appena accennate: sfocate, bastano due rumori
sole = bpy.data.lights.new('Sole', 'SUN')
sole.energy, sole.color, sole.angle = 3.4, (1, .80, .58), .02
s = bpy.data.objects.new('Sole', sole)
s.rotation_euler = Vector(pelle.SOLE).to_track_quat('Z', 'Y').to_euler()
sc.collection.objects.link(s)
sc.world = bpy.data.worlds.new('w')
nt = sc.world.node_tree
dove, alto, tinte, quante = (nt.nodes.new(k) for k in ('ShaderNodeTexCoord', 'ShaderNodeSeparateXYZ', 'ShaderNodeValToRGB', 'ShaderNodeValToRGB'))
schiaccia, nuvole = nodo(nt, 'ShaderNodeMapping', Scale=(1.2, 1.2, 6)), nodo(nt, 'ShaderNodeTexNoise', Scale=2.2, Detail=7)
mischia = nt.nodes.new('ShaderNodeMix')
mischia.data_type = 'RGBA'
mischia.inputs['B'].default_value = (.95, .80, .68, 1)
for da, a in ((dove.outputs['Generated'], alto.inputs[0]), (alto.outputs[2], tinte.inputs[0]), (dove.outputs['Generated'], schiaccia.inputs['Vector']),
              (schiaccia.outputs[0], nuvole.inputs['Vector']), (nuvole.outputs[0], quante.inputs[0]), (quante.outputs[0], mischia.inputs['Factor']),
              (tinte.outputs[0], mischia.inputs['A']), (mischia.outputs['Result'], nt.nodes['Background'].inputs[0])):
    nt.links.new(da, a)
nt.nodes['Background'].inputs[1].default_value = .8
quante.color_ramp.elements[0].position, quante.color_ramp.elements[1].position = .50, .72
e = tinte.color_ramp.elements
e[0].color, e[1].color = (.62, .52, .47, 1), (.10, .19, .38, 1)
for p, c in ((.10, (.55, .50, .52, 1)), (.28, (.33, .40, .54, 1))):
    e.new(p).color = c
# una camera da ritratto, messa a fuoco a un metro
cam = sc.camera = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
sc.collection.objects.link(cam)
cam.location = SCENA['occhio']
cam.rotation_euler = (Vector(SCENA['mira']) - Vector(SCENA['occhio'])).to_track_quat('-Z', 'Y').to_euler()
cam.data.angle, cam.data.clip_end = math.radians(56), 60000
cam.data.dof.use_dof, cam.data.dof.focus_distance, cam.data.dof.aperture_fstop = True, 1.0, 1.5
sc.render.engine = 'CYCLES'
sc.cycles.samples, sc.cycles.use_denoising = CAMPIONI, True
sc.render.resolution_x = sc.render.resolution_y = LATO
sc.view_settings.view_transform = 'Raw'
sc.render.image_settings.file_format = 'OPEN_EXR'
with tempfile.TemporaryDirectory() as d:
    sc.render.filepath = os.path.join(d, 'ponte.exr')
    bpy.ops.render.render(write_still=True)
    i = bpy.data.images.load(sc.render.filepath)
    a = np.empty(LATO * LATO * 4, np.float32)
    i.pixels.foreach_get(a)
a = a.reshape(LATO, LATO, 4)[::-1, :, :3]
# scritto come il colore dei volti: da 0 a 2, curva 2,2. Una grana di mezzo gradino toglie le strisce dal cielo sfocato
a = (a.clip(0, 2) / 2) ** (1 / 2.2) * 255 + np.random.default_rng(1942).random(a.shape)
Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(ESCE, quality=98, method=6)
print('ponte', CHI, os.path.getsize(ESCE) // 1024, 'KB')
