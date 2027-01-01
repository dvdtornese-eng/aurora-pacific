"""Collimatore a riflessione delle cabine da caccia: due varianti (usa, jp), in mezzi/armi/mirino_<t>.glb.
Metri; origine al centro del vetro; davanti = +Y di Blender (-Z nel gioco), pilota dalla parte di -Y.
Il materiale «vetro» è trasparente e il suo nodo si chiama «Vetro».

  python mirino.py CARTELLA        # con bpy, oppure: blender -b -P mirino.py -- CARTELLA
"""
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

SU = Vector((0.0, -math.sqrt(0.5), math.sqrt(0.5)))     # lungo la lastra, che si piega verso chi guarda
FUORI = Vector((1.0, 0.0, 0.0))


def materiale(nome, colore, metallo, ruvido, alfa=1.0):
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*colore, alfa)
    b.inputs['Metallic'].default_value = metallo
    b.inputs['Roughness'].default_value = ruvido
    if alfa < 1.0:
        b.inputs['Alpha'].default_value = alfa
        m.blend_method = 'BLEND'
    return m


def nuovo(nome, bm, mat, smusso=0.0, giri=2):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    if smusso:
        mod = o.modifiers.new('smusso', 'BEVEL')
        mod.width, mod.segments, mod.limit_method, mod.angle_limit = smusso, giri, 'ANGLE', math.radians(35)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return o


def cassa(nome, centro, lati, mat, smusso=0.003, giri=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=lati, verts=bm.verts)
    bmesh.ops.translate(bm, vec=centro, verts=bm.verts)
    return nuovo(nome, bm, mat, smusso, giri)


def tondo(nome, centro, raggio, alto, mat, asse='Z', lati=28, smusso=0.0015, raggio2=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lati, radius1=raggio, radius2=raggio if raggio2 is None else raggio2, depth=alto)
    giro = {'Z': Matrix.Identity(3), 'X': Matrix.Rotation(math.pi / 2, 3, 'Y'), 'Y': Matrix.Rotation(-math.pi / 2, 3, 'X')}[asse]
    bmesh.ops.rotate(bm, matrix=giro, verts=bm.verts)
    bmesh.ops.translate(bm, vec=centro, verts=bm.verts)
    return nuovo(nome, bm, mat, smusso, 2)


def contorno(largo, alto, raggio, passi=5):
    """rettangolo con gli angoli tondi, nel piano (FUORI, SU)"""
    punti = []
    for sx, sy, da in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(passi + 1):
            a = math.radians(da + 90 * i / passi)
            punti.append((sx * (largo / 2 - raggio) + raggio * math.cos(a), sy * (alto / 2 - raggio) + raggio * math.sin(a)))
    return punti


def lastra(nome, fuori, dentro, spesso, mat):
    """una cornice (o, senza «dentro», un vetro) sul piano inclinato"""
    n = FUORI.cross(SU).normalized()
    bm = bmesh.new()
    strati = []
    for z in (-spesso / 2, spesso / 2):
        giri = []
        for anello in (fuori, dentro) if dentro else (fuori,):
            giri.append([bm.verts.new(FUORI * x + SU * y + n * z) for x, y in anello])
        strati.append(giri)
    a, b = strati
    if dentro:
        for faccia in (a, b):
            for i in range(len(faccia[0])):
                j = (i + 1) % len(faccia[0])
                bm.faces.new((faccia[0][i], faccia[0][j], faccia[1][j], faccia[1][i]))
    else:
        bm.faces.new(a[0])
        bm.faces.new(b[0])
    for k in range(len(a)):
        for i in range(len(a[k])):
            j = (i + 1) % len(a[k])
            bm.faces.new((a[k][i], a[k][j], b[k][j], b[k][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return nuovo(nome, bm, mat)


def asta(nome, da, a, raggio, mat, lati=14):
    da, a = Vector(da), Vector(a)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lati, radius1=raggio, radius2=raggio, depth=(a - da).length)
    bmesh.ops.rotate(bm, matrix=(a - da).to_track_quat('Z', 'Y').to_matrix(), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(da + a) / 2, verts=bm.verts)
    return nuovo(nome, bm, mat)


def pomello(nome, centro, raggio, spesso, mat, chiaro, verso=1):
    """manopola zigrinata con la vite in mezzo, con l'asse di lato"""
    c = Vector(centro)
    tondo(nome, c, raggio, spesso, mat, 'X', 24)
    for i in range(18):                                     # zigrinatura
        a = math.tau * i / 18
        asta(f'{nome}_z{i}', c + Vector((-spesso / 2 * 0.85, math.cos(a) * raggio, math.sin(a) * raggio)),
             c + Vector((spesso / 2 * 0.85, math.cos(a) * raggio, math.sin(a) * raggio)), raggio * 0.09, mat, 6)
    tondo(nome + '_vite', c + Vector((verso * (spesso / 2 + 0.001), 0, 0)), raggio * 0.38, 0.003, chiaro, 'X', 14, 0.0005)


def mirino(tipo, cartella):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    smalto = materiale('smalto', (0.012, 0.013, 0.015), 0.45, 0.38)
    crespo = materiale('smalto_crespo', (0.022, 0.024, 0.026), 0.25, 0.7)
    acciaio = materiale('acciaio', (0.16, 0.17, 0.18), 0.85, 0.32)
    gomma = materiale('gomma', (0.016, 0.014, 0.013), 0.0, 0.92)
    ottone = materiale('ottone', (0.30, 0.20, 0.07), 0.9, 0.35)
    lente = materiale('lente', (0.015, 0.05, 0.075), 0.6, 0.06)
    vetro = materiale('vetro', (0.45, 0.68, 0.72), 0.0, 0.04, 0.14)
    usa = tipo == 'usa'

    largo, alto = (0.096, 0.072) if usa else (0.084, 0.080)
    raggio = 0.011 if usa else 0.018
    fuori = contorno(largo, alto, raggio)
    dentro = contorno(largo - 0.009, alto - 0.009, raggio - 0.004)
    lastra('cornice', fuori, dentro, 0.0052, acciaio)
    lastra('Vetro', dentro, None, 0.0016, vetro)

    basso = -SU * (alto / 2)                                # il bordo basso della lastra
    alto_lente = basso.z - 0.012                            # la lente sta subito sotto
    # i due bracci che tengono la lastra, con la vite dello snodo
    for s in (-1, 1):
        x = s * (largo / 2 + 0.0035)
        piede = Vector((x, basso.y, alto_lente - 0.008))
        snodo = Vector((x, basso.y * 0.55, basso.z * 0.55))
        asta(f'braccio_a{s}', piede, snodo, 0.0032, smalto)
        asta(f'braccio_b{s}', snodo, Vector((x, snodo.y - 0.006 * 0.7, snodo.z + 0.006 * 0.7)), 0.0032, smalto)
        tondo(f'snodo{s}', snodo, 0.0055, 0.005, ottone if not usa else acciaio, 'X', 16, 0.0006)
    # la forcella: la traversa che li porta, attraverso il collo della lente
    asta('forcella', (-largo / 2 - 0.007, basso.y, alto_lente - 0.008), (largo / 2 + 0.007, basso.y, alto_lente - 0.008), 0.0042, smalto)
    cassa('supporto', Vector((0, basso.y, alto_lente - 0.011)), (0.052, 0.016, 0.012), acciaio, 0.002)
    # la torretta con la lente
    cy = basso.y * 0.35
    tondo('ghiera', Vector((0, cy, alto_lente - 0.004)), 0.0345, 0.008, smalto, 'Z', 32)
    tondo('anello', Vector((0, cy, alto_lente + 0.001)), 0.029, 0.003, acciaio, 'Z', 32, 0.0007)
    tondo('vetro_lente', Vector((0, cy, alto_lente + 0.0026)), 0.0235, 0.0012, lente, 'Z', 32, 0.0004)
    collo = 0.030 if usa else 0.040
    tondo('collo', Vector((0, cy, alto_lente - 0.008 - collo / 2)), 0.031, collo, crespo, 'Z', 28)
    for i in range(10):
        a = math.tau * i / 10 + 0.3
        tondo(f'vite_g{i}', Vector((0.031 * math.cos(a), cy + 0.031 * math.sin(a), alto_lente + 0.0002)), 0.0017, 0.0016, acciaio, 'Z', 8, 0)
    sotto = alto_lente - 0.008 - collo
    # la cassa della lampada
    corpo = Vector((0.086, 0.118, 0.058)) if usa else Vector((0.078, 0.108, 0.064))
    centro = Vector((0, cy - 0.012, sotto - corpo.z / 2 + 0.006))
    cassa('corpo', centro, corpo, smalto, 0.011 if usa else 0.006, 3)
    cassa('coperchio', centro + Vector((0, 0, corpo.z / 2 + 0.001)), (corpo.x * 0.82, corpo.y * 0.82, 0.006), crespo, 0.002)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tondo(f'vite_c{sx}{sy}', centro + Vector((sx * corpo.x * 0.34, sy * corpo.y * 0.34, corpo.z / 2 + 0.0045)), 0.0028, 0.002, acciaio, 'Z', 10, 0.0004)
    faccia = centro.y - corpo.y / 2                         # quella verso il pilota
    if usa:
        # il paraurti di gomma sopra la faccia verso il pilota
        cassa('paraurti', Vector((0, faccia - 0.006, centro.z + 0.016)), (corpo.x * 1.06, 0.020, 0.024), gomma, 0.009, 3)
        cassa('targa', Vector((0, faccia - 0.001, centro.z - 0.012)), (0.036, 0.003, 0.014), acciaio, 0.0008)
        pomello('manopola_dx', (corpo.x / 2 + 0.007, centro.y - 0.022, centro.z - 0.004), 0.014, 0.011, smalto, acciaio, 1)
        pomello('manopola_sx', (-corpo.x / 2 - 0.006, centro.y + 0.016, centro.z), 0.010, 0.009, smalto, acciaio, -1)
    else:
        # lo sportello tondo della lampada e il suo anello
        tondo('sportello', Vector((0, faccia - 0.006, centro.z)), 0.024, 0.012, crespo, 'Y', 28)
        tondo('sportello_anello', Vector((0, faccia - 0.0125, centro.z)), 0.017, 0.003, acciaio, 'Y', 28, 0.0006)
        tondo('sportello_vite', Vector((0, faccia - 0.0145, centro.z)), 0.006, 0.003, ottone, 'Y', 12, 0.0006)
        pomello('manopola_dx', (corpo.x / 2 + 0.008, centro.y - 0.020, centro.z + 0.004), 0.015, 0.012, smalto, ottone, 1)
        tondo('lampadina', Vector((-corpo.x / 2 - 0.004, centro.y - 0.018, centro.z + 0.012)), 0.007, 0.010, ottone, 'X', 14)
    # il cavo, lo zoccolo e la colonna che entra nel cruscotto
    base = centro.z - corpo.z / 2
    cassa('zoccolo', Vector((0, centro.y + 0.008, base - 0.006)), (corpo.x * 0.9, corpo.y * 0.72, 0.012), acciaio, 0.0025)
    # la staffa va in avanti, dentro il cruscotto: da dove si guarda non penzola niente
    davanti = centro.y + corpo.y * 0.30
    for sx in (-1, 1):
        asta(f'staffa{sx}', (sx * 0.022, davanti, base - 0.008), (sx * 0.022, davanti + 0.085, base - 0.040), 0.0065, smalto)
    asta('staffa_t', (-0.022, davanti + 0.085, base - 0.040), (0.022, davanti + 0.085, base - 0.040), 0.0065, smalto)
    cavo = [Vector((-0.024, davanti, base - 0.010)), Vector((-0.036, davanti + 0.040, base - 0.030)), Vector((-0.030, davanti + 0.080, base - 0.050))]
    for i in range(len(cavo) - 1):
        asta(f'cavo{i}', cavo[i], cavo[i + 1], 0.0045, gomma, 10)

    # tutto in due pezzi: il corpo (una superficie per materiale) e il vetro
    pezzi = [o for o in bpy.context.scene.objects if o.name != 'Vetro']
    bpy.ops.object.select_all(action='DESELECT')
    for o in pezzi:
        o.select_set(True)
    bpy.context.view_layer.objects.active = pezzi[0]
    bpy.ops.object.join()
    pezzi[0].name = 'Mirino'
    for o in bpy.context.scene.objects:
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        o.data.calc_loop_triangles()
        print(tipo, o.name, len(o.data.loop_triangles))
    bpy.ops.export_scene.gltf(filepath=str(cartella / f'mirino_{tipo}.glb'), export_format='GLB', export_yup=True,
                              export_texcoords=False, export_tangents=False, export_animations=False)


for t in ('usa', 'jp'):
    mirino(t, Path(sys.argv[-1]))
