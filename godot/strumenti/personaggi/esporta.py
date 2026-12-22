# Dai due pezzi (dividi.py) e dalla loro luce (cuoci_luce.py) al .glb del gioco, con le sue immagini accanto.
# Le immagini: «colore» è la luce già cotta, da 0 a TETTO, scritta con la curva 2,2; «orm» è aria, ruvidezza e quanto arriva del sole.
# uso: python -I esporta.py <diviso.blend> <cotta.npz> <usa|giap> <uscita.glb> [lato]
import json, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
import pelle

ENTRA, COTTA, CHI, ESCE = sys.argv[1:5]
LATO = int(sys.argv[5]) if len(sys.argv) > 5 else 2048
TETTO = 2.0             # lo stesso di volto.gdshader
SOLE_PIENO = 1.34       # quanto vale il sole sul gesso dove arriva tutto
OZ = pelle.VOLTI[CHI]['OZ']
bpy.ops.wm.open_mainfile(filepath=ENTRA)
sc = bpy.context.scene
o, b = bpy.data.objects['Volto'], bpy.data.objects['Busto']
for x in list(bpy.data.objects):
    if x not in (o, b):
        bpy.data.objects.remove(x)


def pulisci(a, forza, raggio=2):
    """toglie la grana del calcolo della luce, tiene pori, peli e bordi (media fra vicini che si somigliano)"""
    l = np.log(a + .01)
    somma, pesi = np.zeros_like(l), np.zeros(l.shape[:2] + (1,), l.dtype)
    g = gaussian_filter(l, (.7, .7, 0))
    for i in range(-raggio, raggio + 1):
        for j in range(-raggio, raggio + 1):
            k = np.exp(-((np.roll(g, (i, j), (0, 1)) - g) ** 2).sum(2, keepdims=True) / forza ** 2 - (i * i + j * j) / (raggio * 1.2) ** 2)
            somma += np.roll(l, (i, j), (0, 1)) * k
            pesi += k
    return np.exp(somma / pesi) - .01


def riempi(a, vuoto):
    """il colore del bordo continua fuori dall'isola: senza, da lontano entra il nero"""
    return a[tuple(distance_transform_edt(vuoto, return_distances=False, return_indices=True))]


def grande(a, lato):
    k = lato // a.shape[0]
    return a if k <= 1 else np.repeat(np.repeat(a, k, 0), k, 1)


def piccola(a, lato):
    k = a.shape[0] // lato
    return a if k <= 1 else a.reshape(lato, k, lato, k, -1).mean((1, 3))


def labbra(me, lato):
    """dove il labbro gira dentro la bocca il cielo non arriva: senza, a bocca chiusa fra le labbra correva un filo di luce"""
    pelle_qui, bocca = ({i for p in me.polygons if (p.material_index > 0) == d for i in p.vertices} for d in (False, True))
    orlo = pelle_qui & bocca
    uv = me.uv_layers['UVMap'].data
    vuoto, mm = np.ones((lato, lato), bool), []
    for p in me.polygons:
        if p.material_index:
            continue
        giro = list(p.loop_indices)
        for a, c in zip(giro, giro[1:] + giro[:1]):
            i, j = me.loops[a].vertex_index, me.loops[c].vertex_index
            if i in orlo and j in orlo:
                q, r = np.array(uv[a].uv) * lato, np.array(uv[c].uv) * lato
                mm.append(np.linalg.norm(q - r) / max((me.vertices[i].co - me.vertices[j].co).length * 1000, 1e-3))
                for t in np.linspace(0, 1, int(np.linalg.norm(q - r) * 2) + 2):
                    x, y = (q + (r - q) * t).astype(int)
                    vuoto[(lato - 1 - y) % lato, x % lato] = False
    k = float(np.median(mm))            # quanti punti dell'immagine fa un millimetro
    print('orlo delle labbra:', len(orlo), 'punti,', round(k, 2), 'pixel al millimetro')
    return np.clip((distance_transform_edt(vuoto) / k - .8) / 2.2, .04, 1)[:, :, None]


def immagine(nome, a, dati=False):
    lato = a.shape[0]
    i = bpy.data.images.new(nome, lato, lato, alpha=False)
    if dati:
        i.colorspace_settings.name = 'Non-Color'
    q = np.ones((lato, lato, 4), np.float32)
    q[:, :, :3] = a[::-1].clip(0, 1)
    i.pixels.foreach_set(q.ravel())
    i.pack()
    return i


cotta = np.load(COTTA)
for x, n in ((o, 'volto'), (b, 'busto')):
    volto = n == 'volto'
    luce, normali, ruvido = (cotta[f'{n}_{k}'] for k in ('luce', 'normali', 'ruvido'))
    vuoto = ruvido.mean(2) < .01
    aria = gaussian_filter(riempi(cotta[n + '_aria'].mean(2, keepdims=True), vuoto), (.8, .8, 0))
    luce = pulisci(riempi(luce, grande(vuoto, luce.shape[0])), .22 if volto else .30)
    if volto:       # in fondo alle narici la pelle trasparente diventa rosso fuoco: lì deve essere buio
        k = np.clip((grande(aria, luce.shape[0]) - .10) / .22, 0, 1)
        grigia = luce.mean(2, keepdims=True) * np.array([1.25, .85, .75])
        luce = (luce * (.35 + .65 * k) + grigia * .65 * (1 - k)) * (.35 + .65 * k)
        r, g = luce[:, :, :1], np.maximum(luce[:, :, 1:2], 1e-4)     # sul naso e sulle orecchie la luce che passa la pelle arrossa troppo
        luce = np.concatenate([np.where(r > 2 * g, 2 * g + (r - 2 * g) * .45, r), luce[:, :, 1:]], 2)
        aria = aria * labbra(o.data, aria.shape[0])
    # seta e pelo bianchi al sole non devono rubare l'occhio al volto (un lembo della sciarpa sta nel pezzo del volto: si riconosce perché è grigio)
    forte = luce.max(2, keepdims=True)
    panno = np.clip((luce.min(2, keepdims=True) / np.maximum(forte, 1e-4) - .62) / .12, 0, 1) if volto else 1
    luce = luce * (1 + (np.where(forte > .46, .46 + (forte - .46) * .45, forte) / np.maximum(forte, 1e-4) - 1) * panno)
    sole = gaussian_filter(riempi(cotta[n + '_chiave'][:, :, :1], vuoto), (.8, .8, 0)) / SOLE_PIENO
    prima = '' if volto else 'busto_'
    tre = (immagine(prima + 'colore', (piccola(luce, LATO).clip(0, TETTO) / TETTO) ** (1 / 2.2)),
           immagine(prima + 'orm', np.concatenate([aria, riempi(ruvido[:, :, 1:2], vuoto), sole], 2), True),
           immagine(prima + 'normali', piccola(riempi(normali, grande(vuoto, normali.shape[0])), LATO), True))
    # un materiale normale: Godot ci legge le immagini, poi personaggio.gd ci mette i suoi shader
    m = x.data.materials[0]
    m.use_backface_culling = True
    nt = m.node_tree
    nt.nodes.clear()
    nodi = [nt.nodes.new('ShaderNodeTexImage') for _ in tre]
    for t, i in zip(nodi, tre):
        t.image = i
    p, canali, rilievo = (nt.nodes.new(k) for k in ('ShaderNodeBsdfPrincipled', 'ShaderNodeSeparateColor', 'ShaderNodeNormalMap'))
    for da, a in ((p.outputs[0], nt.nodes.new('ShaderNodeOutputMaterial').inputs[0]), (nodi[0].outputs[0], p.inputs['Base Color']),
                  (nodi[1].outputs[0], canali.inputs[0]), (canali.outputs[1], p.inputs['Roughness']), (canali.outputs[2], p.inputs['Metallic']),
                  (nodi[2].outputs[0], rilievo.inputs['Color']), (rilievo.outputs[0], p.inputs['Normal'])):
        nt.links.new(da, a)
for m in o.data.materials[1:]:
    for q in [q for q in m.node_tree.nodes if q.type == 'TEX_IMAGE' and q.image and q.image.name.startswith('butta')]:
        m.node_tree.nodes.remove(q)
b.name = b.data.name = 'Panni'          # nel .glb i nomi sono unici, e Busto è l'osso
# due ossa: il busto e la testa, col peso che sfuma nel collo
ar = bpy.data.armatures.new('Scheletro')
A = bpy.data.objects.new('Scheletro', ar)
sc.collection.objects.link(A)
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active = A
bpy.ops.object.mode_set(mode='EDIT')
busto, testa = ar.edit_bones.new('Busto'), ar.edit_bones.new('Testa')
busto.head, busto.tail = (0, .03, -.46), (0, .03, -.28)
testa.head, testa.tail = (0, .02, -.255), (0, .02, -.05)
testa.parent = busto
bpy.ops.object.mode_set(mode='OBJECT')
for x in (o, b):
    x.vertex_groups.clear()
    w = pelle.liscio(-.325, -.220, np.array([v.co.z for v in x.data.vertices]) - OZ * .6)
    gruppi = [(x.vertex_groups.new(name='Testa'), w), (x.vertex_groups.new(name='Busto'), 1 - w)]
    for g, quanto in gruppi:
        for i in np.nonzero(quanto > 0)[0]:
            g.add([int(i)], float(quanto[i]), 'REPLACE')
    x.parent = A
    x.modifiers.new('a', 'ARMATURE').object = A
bpy.ops.export_scene.gltf(filepath=ESCE, export_format='GLB', export_morph=True, export_morph_normal=False, export_skins=True, export_yup=True,
                          export_image_format='WEBP', export_image_quality=92, export_animations=False, export_tangents=False)
# Godot tira fuori le immagini da un .glb solo se accanto non ci sono già: rifacendo un volto restavano quelle di prima
glb = open(ESCE, 'rb').read()
lungo = struct.unpack('<I', glb[12:16])[0]
J, dati = json.loads(glb[20:20 + lungo]), glb[28 + lungo:]
for i in J['images']:
    v = J['bufferViews'][i['bufferView']]
    with open(f"{ESCE[:-4]}_{i['name']}.webp", 'wb') as f:
        f.write(dati[v.get('byteOffset', 0):][:v['byteLength']])
print('glb', len(glb) // 1024, 'KB, triangoli', [len(x.data.polygons) for x in (o, b)], 'immagini', [i['name'] for i in J['images']])
