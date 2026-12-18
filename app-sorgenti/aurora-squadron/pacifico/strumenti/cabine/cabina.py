#!/usr/bin/env python3
# Aurora Squadron: Pacific 1942 — le immagini della visuale COCKPIT, una per aereo (7/12).
# Davide: «per tutti i modelli aerei devi prevedere una immagine del cockpit realistica, non puoi lasciare sotto il mirino
# vuoto». Qui ogni cabina si costruisce in 3D (cruscotto con gli strumenti di quadranti.py, palpebra, collimatore,
# montanti del parabrezza, fianchi, muso) e si fotografa con Cycles dagli occhi del pilota, su fondo trasparente: tutto
# nostro, nessuna foto o modello di altri. La camera guarda lungo il muso; il gioco mette il punto dove guarda il muso
# (cx, cy dell'immagine) sul punto lontano del muso e scala l'immagine con la focale (hud.js, cabinaSotto).
# Serve Blender come modulo di Python (provato con bpy 5.3):  python3 -m venv venv && venv/bin/pip install bpy pillow
#   venv/bin/python strumenti/cabine/cabina.py p51d p51d.png [--scala 1] [--campioni 128]     (p51d, p47, f4u, p38, tbf, sbd, a6m, jfight, c47, g3m, rustwing, f6f, b25)
# Con --scala 1 e 128 campioni una fotografia (2477×2084) prende circa 8 minuti su 4 processori; --scala 0.4 e 32
# campioni bastano per le prove. Ogni processo in parallelo vuole la sua cartella di lavoro: CABINA_LAVORO=/tmp/... .
# Poi: strumenti/cabine/vedi.py p51d.png 900 (i ritagli dello schermo del gioco, per controllare) e
# strumenti/cabine/converti.py p51d.png src/grafica/cabine/p51d.webp. Le misure stampate (IMMAGINE ... cx cy raggio)
# vanno in src/grafica/cabine.js se cambiano FOCALE o gli angoli.
# Misure in metri dagli occhi del pilota: x a destra, y avanti (verso il muso), z in alto.
# I bimotori da trasporto e bombardamento (c47, g3m = il G4M «Betty») si guardano dal seggiolino di SINISTRA: l'aereo si costruisce con
# l'asse in x = 0 e sposta_occhio() sposta tutto a destra, così il montante centrale del parabrezza, la colonnina delle manette e i
# quadranti dei motori stanno a destra del mirino e il mirino resta libero. La geometria della fotografia (cx, cy, raggio) non cambia.
import math, os, sys
import bpy, bmesh
from mathutils import Vector

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import quadranti
from PIL import Image, ImageDraw, ImageFont

LAVORO = os.environ.get('CABINA_LAVORO', '/tmp/cabina-lavoro')
os.makedirs(LAVORO, exist_ok=True)

# ---- la fotografia: quanto si vede attorno al punto dove guarda il muso (tangenti) e la focale in pixel ----
TAN_LATO, TAN_SU, TAN_GIU, FOCALE = math.tan(math.radians(54)), math.tan(math.radians(46)), math.tan(math.radians(52)), 900.0
RAGGIO_ANELLO = 0.0794     # il raggio dell'anello del mirino in focali (hud.js, raggioCabina)

PI = math.pi


# =====================================================================================================================
# materiali
# =====================================================================================================================
def materiale(nome, col, ruvido=0.6, metallo=0.0, rilievo=0.0, grana=400.0, coat=0.0, varia=0.0, macchie=6.0, alfa=1.0,
              luce=0.0, sporco=0.0, riflesso=None):
    """Vernice o metallo: colore, ruvidezza, un rilievo fine (grana), macchie larghe di colore (varia) e lo sporco
    scuro che si raccoglie negli angoli (sporco)."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1)
    b.inputs['Roughness'].default_value = ruvido
    b.inputs['Metallic'].default_value = metallo
    if coat:
        b.inputs['Coat Weight'].default_value = coat
        b.inputs['Coat Roughness'].default_value = 0.06
    if alfa < 1:
        b.inputs['Alpha'].default_value = alfa
    if luce:
        b.inputs['Emission Color'].default_value = (*col, 1)
        b.inputs['Emission Strength'].default_value = luce
    if riflesso is not None:
        b.inputs['Specular IOR Level'].default_value = riflesso
    colore = None
    if rilievo or varia:
        tc = nt.nodes.new('ShaderNodeTexCoord')
    if rilievo:
        n = nt.nodes.new('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = grana
        n.inputs['Detail'].default_value = 5
        nt.links.new(tc.outputs['Object'], n.inputs['Vector'])
        bu = nt.nodes.new('ShaderNodeBump')
        bu.inputs['Strength'].default_value = rilievo
        bu.inputs['Distance'].default_value = 0.0006
        nt.links.new(n.outputs['Fac'], bu.inputs['Height'])
        nt.links.new(bu.outputs['Normal'], b.inputs['Normal'])
    if varia:
        n2 = nt.nodes.new('ShaderNodeTexNoise')
        n2.inputs['Scale'].default_value = macchie
        n2.inputs['Detail'].default_value = 8
        n2.inputs['Roughness'].default_value = 0.65
        nt.links.new(tc.outputs['Object'], n2.inputs['Vector'])
        r = nt.nodes.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].position = 0.25
        r.color_ramp.elements[1].position = 0.75
        r.color_ramp.elements[0].color = (*[c * (1 - varia) for c in col], 1)
        r.color_ramp.elements[1].color = (*[min(1, c * (1 + varia)) for c in col], 1)
        nt.links.new(n2.outputs['Fac'], r.inputs['Fac'])
        nt.links.new(r.outputs['Color'], b.inputs['Base Color'])
        colore = r.outputs['Color']
        # dove è più chiaro è anche più consumato e opaco
        mr = nt.nodes.new('ShaderNodeMapRange')
        mr.inputs['To Min'].default_value = max(0.05, ruvido - 0.12)
        mr.inputs['To Max'].default_value = min(1, ruvido + 0.12)
        nt.links.new(n2.outputs['Fac'], mr.inputs['Value'])
        nt.links.new(mr.outputs['Result'], b.inputs['Roughness'])
    if sporco:
        ao = nt.nodes.new('ShaderNodeAmbientOcclusion')
        ao.inputs['Distance'].default_value = 0.07
        ao.samples = 6
        g = nt.nodes.new('ShaderNodeGamma')
        g.inputs['Gamma'].default_value = 1.0 + sporco * 2.5
        nt.links.new(ao.outputs['Color'], g.inputs['Color'])
        mx = nt.nodes.new('ShaderNodeMix')
        mx.data_type = 'RGBA'
        mx.blend_type = 'MULTIPLY'
        mx.inputs[0].default_value = 1.0
        if colore is not None:
            nt.links.new(colore, mx.inputs[6])
        else:
            mx.inputs[6].default_value = (*col, 1)
        nt.links.new(g.outputs['Color'], mx.inputs[7])
        nt.links.new(mx.outputs[2], b.inputs['Base Color'])
    return m


def materiale_immagine(nome, percorso, ruvido=0.45, coat=0.0, luce=0.0, alfa=False):
    """Una superficie con un'immagine sopra (quadranti, targhette). coat: il vetro lucido sopra il quadrante."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    t = nt.nodes.new('ShaderNodeTexImage')
    t.image = bpy.data.images.load(percorso)
    t.extension = 'EXTEND'
    nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = ruvido
    if coat:
        b.inputs['Coat Weight'].default_value = coat
        b.inputs['Coat Roughness'].default_value = 0.03
    if luce:
        nt.links.new(t.outputs['Color'], b.inputs['Emission Color'])
        b.inputs['Emission Strength'].default_value = luce
    if alfa:
        nt.links.new(t.outputs['Alpha'], b.inputs['Alpha'])
    return m


M = {}


def colori(interno, palpebra=(0.012, 0.012, 0.013), telaio=(0.02, 0.02, 0.021), muso=(0.2, 0.2, 0.1), muso_ruvido=0.7,
           muso_metallo=0.0):
    """I materiali comuni e quelli dell'aereo (interno: il verde dei fianchi; muso: la vernice davanti al parabrezza)."""
    M.clear()
    M['cruscotto'] = materiale('cruscotto', (0.014, 0.014, 0.015), 0.6, rilievo=0.35, grana=900, varia=0.35, macchie=14, sporco=0.5)
    M['nero'] = materiale('nero', (0.012, 0.012, 0.013), 0.42, varia=0.25, macchie=30)
    M['nero_lucido'] = materiale('nero_lucido', (0.010, 0.010, 0.011), 0.22)
    M['gomma'] = materiale('gomma', (0.018, 0.017, 0.016), 0.82, rilievo=0.5, grana=260, varia=0.2, macchie=20)
    M['pelle'] = materiale('pelle', palpebra, 0.7, rilievo=0.6, grana=520, varia=0.3, macchie=18, sporco=0.4, riflesso=0.3)
    M['telaio'] = materiale('telaio', telaio, 0.78, varia=0.3, macchie=25, sporco=0.4, riflesso=0.25)
    M['interno'] = materiale('interno', interno, 0.66, rilievo=0.2, grana=700, varia=0.3, macchie=9, sporco=0.8, riflesso=0.3)
    M['interno_scuro'] = materiale('interno_scuro', tuple(c * 0.3 for c in interno), 0.8, varia=0.25, macchie=9, sporco=0.8, riflesso=0.2)
    M['metallo'] = materiale('metallo', (0.55, 0.55, 0.56), 0.38, 1.0, varia=0.15, macchie=40)
    M['acciaio'] = materiale('acciaio', (0.30, 0.30, 0.31), 0.3, 1.0)
    M['alluminio'] = materiale('alluminio', (0.72, 0.73, 0.75), 0.34, 1.0, varia=0.12, macchie=5)
    M['ottone'] = materiale('ottone', (0.55, 0.42, 0.18), 0.4, 1.0)
    M['rosso'] = materiale('rosso', (0.30, 0.02, 0.015), 0.5, varia=0.2, macchie=40)
    M['giallo'] = materiale('giallo', (0.50, 0.36, 0.03), 0.55, varia=0.2, macchie=40)
    M['verde'] = materiale('verde', (0.03, 0.12, 0.04), 0.55)
    M['bianco'] = materiale('bianco', (0.72, 0.70, 0.62), 0.55)
    M['bachelite'] = materiale('bachelite', (0.10, 0.045, 0.02), 0.3, varia=0.2, macchie=60)
    M['muso'] = materiale('muso', muso, muso_ruvido, muso_metallo, varia=0.14, macchie=3.5, rilievo=0.08, grana=300)
    M['buio'] = materiale('buio', (0.006, 0.006, 0.006), 0.9)
    # il vetro del collimatore: quasi trasparente, un filo verde, lucido
    v = materiale('vetro', (0.55, 0.75, 0.62), 0.02, alfa=0.085)
    v.node_tree.nodes['Principled BSDF'].inputs['Coat Weight'].default_value = 1.0
    M['vetro'] = v
    M['vetro_bordo'] = materiale('vetro_bordo', (0.10, 0.30, 0.22), 0.15, alfa=0.75)
    M['lente'] = materiale('lente', (0.02, 0.03, 0.05), 0.02, coat=1.0)


# =====================================================================================================================
# pezzi
# =====================================================================================================================
def oggetto(nome, bm, mat=None, padre=None):
    me = bpy.data.meshes.new(nome)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    if mat is not None:
        me.materials.append(mat)
    if padre is not None:
        ob.parent = padre
    return ob


def smussa(ob, largo=0.0015, segm=3):
    if largo <= 0:
        return ob
    m = ob.modifiers.new('smusso', 'BEVEL')
    m.width = largo
    m.segments = segm
    m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(35)
    return ob


def scatola(nome, c, misure, mat, smusso=0.0015, rot=None, padre=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * misure[0], v.co.y * misure[1], v.co.z * misure[2]))
    ob = oggetto(nome, bm, mat, padre)
    ob.location = c
    if rot:
        ob.rotation_euler = rot
    return smussa(ob, smusso)


ASSI = {'Z': (0, 0, 0), 'Y': (PI / 2, 0, 0), 'X': (0, PI / 2, 0)}


def cilindro(nome, c, r, lungo, mat, asse='Z', n=32, r2=None, smusso=0.0, rot=None, padre=None):
    """Un cilindro (o tronco di cono: r in fondo, r2 in cima) lungo l'asse dato; in pannello l'asse Z esce verso il pilota."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=lungo)
    for f in bm.faces:
        f.smooth = len(f.verts) == 4
    ob = oggetto(nome, bm, mat, padre)
    ob.location = c
    ob.rotation_euler = rot if rot else ASSI[asse]
    return smussa(ob, smusso)


def sfera(nome, c, r, mat, padre=None, schiaccia=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=r)
    for f in bm.faces:
        f.smooth = True
    ob = oggetto(nome, bm, mat, padre)
    ob.location = c
    ob.scale = schiaccia
    return ob


def anello(nome, c, ri, re, alto, mat, n=48, smusso=0.0012, padre=None, asse='Z'):
    """Una ghiera: da ri a re, alta `alto` lungo l'asse (in pannello: verso il pilota)."""
    bm = bmesh.new()
    giri = []
    for r, z in ((re, 0), (re, alto), (ri, alto), (ri, 0)):
        giri.append([bm.verts.new((r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n), z)) for i in range(n)])
    for k in range(3):
        for i in range(n):
            f = bm.faces.new((giri[k][i], giri[k][(i + 1) % n], giri[k + 1][(i + 1) % n], giri[k + 1][i]))
            f.smooth = True
    ob = oggetto(nome, bm, mat, padre)
    ob.location = c
    ob.rotation_euler = ASSI[asse]
    return smussa(ob, smusso, 2)


def disco(nome, c, r, mat, n=48, padre=None):
    """Un disco con l'immagine sopra (un quadrante), nel piano x-y locale."""
    bm = bmesh.new()
    vv = [bm.verts.new((r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n), 0)) for i in range(n)]
    f = bm.faces.new(vv)
    uv = bm.loops.layers.uv.new()
    for l in f.loops:
        l[uv].uv = (0.5 + 0.5 * l.vert.co.x / r, 0.5 + 0.5 * l.vert.co.y / r)
    ob = oggetto(nome, bm, mat, padre)
    ob.location = c
    return ob


def rettangolo(nome, c, largo, alto, mat, padre=None, rot=None):
    """Un rettangolo con l'immagine sopra (una targhetta), nel piano x-y locale."""
    bm = bmesh.new()
    vv = [bm.verts.new(p) for p in ((-largo / 2, -alto / 2, 0), (largo / 2, -alto / 2, 0), (largo / 2, alto / 2, 0), (-largo / 2, alto / 2, 0))]
    f = bm.faces.new(vv)
    uv = bm.loops.layers.uv.new()
    for l, t in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
        l[uv].uv = t
    ob = oggetto(nome, bm, mat, padre)
    ob.location = c
    if rot:
        ob.rotation_euler = rot
    return ob


def lastra(nome, contorno, spesso, mat, padre=None, smusso=0.0012, z=0.0):
    """Una lastra dal contorno dato (punti x, y in senso antiorario), spessa `spesso` sotto il piano z."""
    bm = bmesh.new()
    sopra = [bm.verts.new((x, y, z)) for x, y in contorno]
    sotto = [bm.verts.new((x, y, z - spesso)) for x, y in contorno]
    bm.faces.new(sopra)
    bm.faces.new(list(reversed(sotto)))
    n = len(contorno)
    for i in range(n):
        bm.faces.new((sopra[i], sotto[i], sotto[(i + 1) % n], sopra[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = oggetto(nome, bm, mat, padre)
    return smussa(ob, smusso, 2)


def spazza(nome, punti, a, b, mat, rif=(0, 1, 0), smusso=0.002, chiuso=False, padre=None):
    """Un profilato rettangolare lungo una linea spezzata: largo `a` di traverso (perpendicolare a rif) e `b` lungo rif."""
    bm = bmesh.new()
    rif = Vector(rif).normalized()
    P = [Vector(p) for p in punti]
    n = len(P)
    giri = []
    for i in range(n):
        if chiuso:
            d = (P[(i + 1) % n] - P[i - 1]).normalized()
        else:
            d = (P[min(n - 1, i + 1)] - P[max(0, i - 1)]).normalized()
        lato = d.cross(rif)
        if lato.length < 1e-6:
            lato = d.cross(Vector((1, 0, 0)))
        lato.normalize()
        altro = lato.cross(d).normalized()
        giri.append([bm.verts.new(P[i] + lato * (sx * a / 2) + altro * (sy * b / 2)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for i in range(n if chiuso else n - 1):
        g0, g1 = giri[i], giri[(i + 1) % n]
        for k in range(4):
            f = bm.faces.new((g0[k], g0[(k + 1) % 4], g1[(k + 1) % 4], g1[k]))
            f.smooth = n > 4
    if not chiuso:
        bm.faces.new(list(reversed(giri[0])))
        bm.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = oggetto(nome, bm, mat, padre)
    return smussa(ob, smusso, 2)


def tubo(nome, punti, raggio, mat, padre=None, n=10, chiuso=False):
    """Un tubo tondo lungo una linea spezzata."""
    bm = bmesh.new()
    P = [Vector(p) for p in punti]
    m = len(P)
    giri = []
    su = Vector((0, 0, 1))
    for i in range(m):
        d = (P[(i + 1) % m] - P[i - 1]).normalized() if chiuso else (P[min(m - 1, i + 1)] - P[max(0, i - 1)]).normalized()
        lato = d.cross(su)
        if lato.length < 1e-4:
            lato = d.cross(Vector((0, 1, 0)))
        lato.normalize()
        altro = lato.cross(d).normalized()
        giri.append([bm.verts.new(P[i] + (lato * math.cos(2 * PI * k / n) + altro * math.sin(2 * PI * k / n)) * raggio) for k in range(n)])
    for i in range(m if chiuso else m - 1):
        g0, g1 = giri[i], giri[(i + 1) % m]
        for k in range(n):
            f = bm.faces.new((g0[k], g0[(k + 1) % n], g1[(k + 1) % n], g1[k]))
            f.smooth = True
    if not chiuso:
        bm.faces.new(list(reversed(giri[0])))
        bm.faces.new(giri[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return oggetto(nome, bm, mat, padre)


def superficie(nome, fn, nu, nv, mat, spesso=0.0, padre=None, liscia=True):
    """Una superficie da una funzione fn(u, v) → punto, con u e v da 0 a 1; spesso: uno spessore verso il basso."""
    bm = bmesh.new()
    g = [[bm.verts.new(fn(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            f = bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
            f.smooth = liscia
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = oggetto(nome, bm, mat, padre)
    if spesso:
        m = ob.modifiers.new('spessore', 'SOLIDIFY')
        m.thickness = spesso
        m.offset = -1
    return ob


def vuoto(nome, pos, rot=(0, 0, 0), padre=None):
    e = bpy.data.objects.new(nome, None)
    bpy.context.scene.collection.objects.link(e)
    e.location = pos
    e.rotation_euler = rot
    if padre is not None:
        e.parent = padre
    return e


# =====================================================================================================================
# targhette e quadranti
# =====================================================================================================================
_Q = None
_n = [0]


def quadrante(nome):
    """Il materiale di un quadrante (l'immagine di quadranti.py col vetro lucido sopra)."""
    global _Q
    if _Q is None:
        _Q = quadranti.tutti()
    chiave = 'q_' + nome
    if chiave not in M:
        p = os.path.join(LAVORO, chiave + '.png')
        _Q[nome].save(p)
        M[chiave] = materiale_immagine(chiave, p, 0.5, coat=1.0)
    return M[chiave]


def targhetta_img(testo, fondo=(14, 14, 15), inchiostro=(226, 220, 196), px=44, margine=10, bordo=None, largo=None):
    giap = quadranti.FONT_JP and any(ord(ch) > 0x2E7F for ch in testo)      # scritte giapponesi (G4M): il loro carattere
    f = ImageFont.truetype(quadranti.FONT_JP if giap else quadranti.FONT, px)
    righe = testo.split('\n')
    w = max(int(f.getlength(r)) for r in righe) + margine * 2
    if largo:
        w = max(w, largo)
    h = int(px * 1.18 * len(righe)) + margine * 2
    im = Image.new('RGB', (w, h), fondo)
    d = ImageDraw.Draw(im)
    for i, r in enumerate(righe):
        d.text((w / 2, margine + px * 1.18 * (i + 0.5)), r, font=f, fill=inchiostro, anchor='mm')
    if bordo:
        d.rectangle([2, 2, w - 3, h - 3], outline=bordo, width=3)
    _n[0] += 1
    p = os.path.join(LAVORO, 'targa%03d.png' % _n[0])
    im.save(p)
    return p, w / h


def targhetta(padre, u, v, testo, alto=0.008, w=0.0006, fondo=(14, 14, 15), inchiostro=(226, 220, 196), bordo=None, rot=None):
    """Una targhetta con la scritta, alta `alto` metri, sul pannello in (u, v)."""
    p, forma = targhetta_img(testo, fondo, inchiostro, bordo=bordo)
    m = materiale_immagine('targa', p, 0.55)
    return rettangolo('targhetta', (u, v, w), alto * forma, alto, m, padre, rot)


def strumento(padre, u, v, r, nome, ghiera=0.008, viti=True):
    """Uno strumento sul pannello: il quadrante in fondo alla ghiera nera, con le quattro viti agli angoli."""
    disco('quadrante', (u, v, 0.0012), r * 0.985, quadrante(nome), padre=padre)
    anello('ghiera', (u, v, 0), r * 0.97, r * 1.11, ghiera, M['nero'], padre=padre)
    if viti:
        for k in range(4):
            a = PI / 4 + k * PI / 2
            vite(padre, u + math.cos(a) * r * 1.27, v + math.sin(a) * r * 1.27, 0.0026, giro=k * 0.9 + u * 40)


def vite(padre, u, v, r=0.0026, giro=0.0, mat=None):
    cilindro('vite', (u, v, 0.0007), r, 0.0014, mat or M['acciaio'], 'Z', 12, padre=padre)
    scatola('taglio', (u, v, 0.0014), (r * 1.7, r * 0.28, 0.0004), M['buio'], 0, rot=(0, 0, giro), padre=padre)


def interruttore(padre, u, v, su=True, guardia=None, etichetta=None, lato=0.0):
    """Un interruttore a levetta col suo dado; guardia: il coperchio rosso; etichetta: la targhetta sopra."""
    cilindro('dado', (u, v, 0.0015), 0.0058, 0.003, M['metallo'], 'Z', 6, padre=padre)
    cilindro('collo', (u, v, 0.004), 0.0036, 0.005, M['acciaio'], 'Z', 12, padre=padre)
    inc = (0.5 if su else -0.5)
    cilindro('levetta', (u + lato * 0.004, v + inc * 0.008, 0.012), 0.0017, 0.016, M['metallo'], 'Z', 10, r2=0.0026,
             rot=(-inc * 1.0, lato * 0.5, 0), padre=padre)
    if guardia:
        scatola('guardia', (u, v + 0.004, 0.011), (0.013, 0.024, 0.016), M[guardia], 0.002, rot=(-0.35, 0, 0), padre=padre)
    if etichetta:
        targhetta(padre, u, v + 0.017, etichetta, 0.006)


def manopola(padre, u, v, r=0.011, alto=0.012, mat='nero', segno=True):
    cilindro('manopola', (u, v, alto / 2), r, alto, M[mat], 'Z', 20, r2=r * 0.86, smusso=0.001, padre=padre)
    if segno:
        scatola('segno', (u, v + r * 0.5, alto + 0.0002), (0.0016, r * 0.8, 0.0006), M['bianco'], 0, padre=padre)


def spia(padre, u, v, colore='rosso', r=0.006):
    anello('portaspia', (u, v, 0), r * 0.8, r * 1.25, 0.004, M['metallo'], 16, 0.0006, padre)
    sfera('spia', (u, v, 0.003), r * 0.85, M[colore], padre, (1, 1, 0.6))


# =====================================================================================================================
# le parti comuni della cabina
# =====================================================================================================================
def cappa(C):
    """La palpebra sopra il cruscotto: una cappa di tela e pelle da un fianco all'altro, più alta al centro, col
    rotolo imbottito sul bordo verso il pilota."""
    xs, y0, y1, zc = C['largo'], C['cappa_y0'], C['cappa_y1'], C['cappa_z']
    esp = C.get('cappa_esp', 2.6)
    z_bordo = lambda y: C['bordo'](y) + 0.012

    def fn(u, v):
        y = y0 + (y1 - y0) * v
        x = -xs + 2 * xs * u
        zz = zc + C.get('cappa_sale', 0.0) * v
        return (x, y, zz - (zz - z_bordo(y)) * abs(x / xs) ** esp)
    superficie('cappa', fn, 36, 10, M['pelle'], spesso=0.012)
    # il rotolo imbottito
    pp = [fn(i / 36, 0) for i in range(37)]
    tubo('rotolo', [(p[0], p[1] - 0.004, p[2] - 0.010) for p in pp], C.get('rotolo', 0.016), M['pelle'], n=12)


def fianchi(C):
    """I fianchi della cabina sotto il bordo, con i correntini, le guide del tettuccio sul bordo, la paratia dietro il
    cruscotto, il pavimento e il fondo buio dove stanno i piedi."""
    xs = C['largo']
    for s in (-1, 1):
        yf = max(C['cappa_y1'], C.get('muro_y', 0.0))    # (18/12) col vano dei piedi aperto il fianco arriva fino alla paratia di fuoco
        def fn(u, v, s=s, yf=yf):
            y = -0.45 + (yf + 0.45) * u
            return (s * xs, y, C['bordo'](y) - (C['bordo'](y) + 0.95) * v)
        superficie('fianco', fn, 30, 6, M['interno'])
        # la guida sul bordo
        pp = [(s * (xs - 0.004), -0.45 + (C['cappa_y1'] + 0.45) * i / 30, C['bordo'](-0.45 + (C['cappa_y1'] + 0.45) * i / 30) + 0.004) for i in range(31)]
        spazza('guida', pp, 0.03, 0.024, M['telaio'], rif=(0, 0, 1), smusso=0.004)
        # correntini lungo il fianco e ordinate
        for k, dz in enumerate((0.10, 0.22, 0.36)):
            spazza('correntino', [(s * (xs - 0.006), y, C['bordo'](y) - dz) for y in (-0.4, 0.0, 0.3, C['pannello_y'] + 0.02)], 0.016, 0.012,
                   M['interno'], rif=(1, 0, 0), smusso=0.002)
        for y in (0.02, 0.26, 0.47):
            scatola('ordinata', (s * (xs - 0.008), y, C['bordo'](y) - 0.45), (0.018, 0.02, 0.9), M['interno'], 0.003)
    # la paratia dietro il cruscotto e il fondo
    yp = C['pannello_y']
    def sotto_cappa(x, y):
        zz = C['cappa_z'] + C.get('cappa_sale', 0.0) * (y - C['cappa_y0']) / (C['cappa_y1'] - C['cappa_y0'])
        return zz - (zz - C['bordo'](y) - 0.012) * abs(x / xs) ** C.get('cappa_esp', 2.6) - 0.004
    # (18/12) paratia_giu: dove finisce in basso la paratia dietro il cruscotto. Di base arriva al pavimento (il vano dei piedi resta
    # nel buio); con la pedaliera in vista (C['pedaliera_vista'], F6F e B-25) finisce sotto il cruscotto e sotto si apre il vano dei
    # piedi, che pedaliera() riempie: prima sotto la barra restava un muro verde vuoto
    zmin = C.get('paratia_giu', -0.96)
    for yy, mat in ((yp + 0.03, 'interno_scuro'), (C.get('muro_y', C['cappa_y1'] - 0.01), 'buio')):
        superficie('paratia', lambda u, v, yy=yy: ((-1 + 2 * u) * xs, yy, zmin + (sotto_cappa((-1 + 2 * u) * xs, yy) - zmin) * v), 24, 4, M[mat], liscia=False)
    if not C.get('pedaliera_vista'):
        scatola('pavimento', (0, 0.3, -0.95), (xs * 2, 1.6, 0.01), M['buio'], 0)
        # la pedaliera, nel buio
        for s in (-1, 1):
            scatola('pedale', (s * 0.14, yp + 0.30, -0.66), (0.085, 0.012, 0.11), M['metallo'], 0.004, rot=(0.35, 0, 0))
            scatola('braccio', (s * 0.14, yp + 0.36, -0.60), (0.02, 0.02, 0.26), M['interno_scuro'], 0.003)


def muso(C):
    """Il muso davanti al parabrezza, visto dall'alto: la groppa della fusoliera che scende verso l'elica."""
    y0, y1 = C['cappa_y1'] - 0.03, C['muso_y']
    w0, w1 = C['muso_largo']
    z0, z1 = C['muso_z']
    cade = C.get('muso_cade', 0.5)
    fascia = C.get('muso_fascia')       # mezza larghezza della fascia antiriflesso (P-51D): fuori è alluminio

    def punto(x_rel, v):
        y = y0 + (y1 - y0) * v
        w = w0 + (w1 - w0) * v
        z = z0 + (z1 - z0) * (v ** C.get('muso_curva', 1.0))
        x = x_rel * w
        pp = C.get('muso_piatto', 3.0)
        return (x, y, z - cade * (1 - max(0.0, 1 - abs(x_rel) ** pp) ** (1 / pp)))
    if fascia:
        f0, f1 = fascia
        def frac(v):
            return (f0 + (f1 - f0) * v) / (w0 + (w1 - w0) * v)
        superficie('muso_fascia', lambda u, v: punto((-1 + 2 * u) * frac(v), v), 16, 24, M['muso'])
        for s in (-1, 1):
            superficie('muso_lato', lambda u, v, s=s: punto(s * (frac(v) + (0.999 - frac(v)) * u), v), 14, 24, M['alluminio'])
    else:
        superficie('muso', lambda u, v: punto(-0.999 + 1.998 * u, v), 40, 24, M['muso'])
    # le giunzioni dei pannelli della cappottatura
    for v in C.get('muso_giunti', (0.3, 0.62)):
        pp = [punto(-0.97 + 1.94 * i / 30, v) for i in range(31)]
        tubo('giunto', [(p[0], p[1], p[2] + 0.0005) for p in pp], 0.0025, M['buio'], n=6)


def parabrezza(C):
    """I montanti del parabrezza (due davanti, ai lati del vetro piano), la traversa in basso e in alto, e l'arco
    dove comincia il tettuccio."""
    b, t = C['montante_basso'], C['montante_alto']
    la, sp = C.get('montante', (0.024, 0.04))
    for s in (-1, 1):
        spazza('montante', [(s * b[0], b[1], b[2]), (s * t[0], t[1], t[2])], la, sp, M['telaio'], rif=(0, 1, 0.3), smusso=0.004)
    spazza('traversa_bassa', [(-b[0], b[1], b[2]), (b[0], b[1], b[2])], 0.03, 0.03, M['telaio'], rif=(0, 0, 1), smusso=0.004)
    if C.get('traversa_alta', False):
        spazza('traversa_alta', [(-t[0], t[1], t[2]), (t[0], t[1], t[2])], la, sp, M['telaio'], rif=(0, 1, 0), smusso=0.004)
    # l'arco: dal bordo di un fianco, sopra la testa, al bordo dell'altro
    a = C['arco']
    xs = C['largo']
    def arco_p(k, n=40):
        th = PI * k / n
        e = a.get('esp', 0.8)
        cx = math.copysign(abs(math.cos(th)) ** e, math.cos(th))
        sz = math.sin(th) ** e
        y = a['y'] + a['avanti'] * sz
        return (xs * cx * a.get('stringe', 1.0) if sz > 0.3 else xs * cx * (1 - (1 - a.get('stringe', 1.0)) * sz / 0.3), y, C['bordo'](a['y']) + (a['z'] - C['bordo'](a['y'])) * sz)
    spazza('arco', [arco_p(k) for k in range(41)], a.get('spesso', 0.022), a.get('largo', 0.045), M['telaio'], rif=(0, 1, 0), smusso=0.004)
    # il bordo basso dei vetri laterali: dal piede dell'arco al piede del montante
    for s in (-1, 1):
        spazza('longherina', [(s * (xs - 0.004), a['y'], C['bordo'](a['y']) + 0.012), (s * (xs - 0.004), (a['y'] + b[1]) / 2, C['bordo']((a['y'] + b[1]) / 2) + 0.012),
                              (s * max(b[0], xs - 0.03), b[1], C['bordo'](b[1]) + 0.012)], 0.026, 0.03, M['telaio'], rif=(0, 0, 1), smusso=0.004)
    for extra in C.get('telai', ()):
        spazza('telaio', extra['punti'], extra.get('a', 0.02), extra.get('b', 0.03), M['telaio'], rif=extra.get('rif', (0, 1, 0)), smusso=0.004)


def vetro_collimatore(C, forma='rettangolo', y=0.50, inclina=0.30, mezza=0.068, su=0.070, giu=0.054, bracci=True):
    """La lastra di vetro del collimatore, col centro dove guarda il muso (x = 0, z = 0): l'anello del gioco ci sta
    dentro tutto (raggio dell'anello a questa distanza: 0,0794 · y). forma: rettangolo, arco (in alto tondo), tondo."""
    n = 40
    if forma == 'tondo':
        r = max(mezza, su)
        cont = [(r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n) + (su - r)) for i in range(n)]
        cont = [(x, max(-giu, z)) for x, z in cont]
    elif forma == 'arco':
        cont = [(mezza, -giu)] + [(mezza * math.cos(PI * i / 20), su - mezza + mezza * math.sin(PI * i / 20)) for i in range(21)] + [(-mezza, -giu)]
    else:
        c = 0.016
        cont = [(mezza, -giu), (mezza, su - c)] + [(mezza - c + c * math.cos(PI / 2 * i / 6), su - c + c * math.sin(PI / 2 * i / 6)) for i in range(1, 7)] + \
               [(-mezza + c - c * math.sin(PI / 2 * i / 6), su - c + c * math.cos(PI / 2 * i / 6)) for i in range(1, 7)] + [(-mezza, -giu)]
    e = vuoto('vetro_collimatore', (0, y, 0), (PI / 2 + inclina, 0, 0))
    # il vetro e, appena più largo dietro, il suo bordo verde (lo spessore del vetro visto di taglio)
    lastra('vetro', cont, 0.004, M['vetro'], e, smusso=0)
    cx = sum(p[0] for p in cont) / len(cont)
    cz = sum(p[1] for p in cont) / len(cont)
    fuori = [(cx + (x - cx) * 1.0 + math.copysign(0.0016, x - cx), cz + (z - cz) + math.copysign(0.0016, z - cz)) for x, z in cont]
    bm = bmesh.new()
    a = [bm.verts.new((x, z, -0.002)) for x, z in cont]
    bb = [bm.verts.new((x, z, -0.002)) for x, z in fuori]
    for i in range(len(cont) - 1):
        bm.faces.new((a[i], a[i + 1], bb[i + 1], bb[i]))
    oggetto('vetro_bordo', bm, M['vetro_bordo'], e)
    if bracci:
        for s in (-1, 1):
            scatola('braccio', (s * (mezza + 0.004), -giu + 0.022, -0.006), (0.008, 0.05, 0.012), M['nero'], 0.002, padre=e)
            scatola('morsetto', (s * (mezza + 0.001), -giu + 0.03, 0.0), (0.012, 0.014, 0.012), M['nero'], 0.002, padre=e)
    return e


def barra(C, cima=(0, 0.42, -0.40), base=(0, 0.50, -0.86), impugnatura='caccia'):
    """La barra di comando tra le gambe: l'asta e l'impugnatura col grilletto."""
    spazza('asta', [base, cima], 0.022, 0.022, M['telaio'], rif=(1, 0, 0), smusso=0.006)
    e = vuoto('impugnatura', cima, (-0.25, 0, 0))
    cilindro('manico', (0, 0, 0.055), 0.0145, 0.12, M['gomma'], 'Z', 20, r2=0.0165, smusso=0.004, padre=e)
    scatola('testa', (0, -0.004, 0.118), (0.032, 0.036, 0.028), M['nero'], 0.006, padre=e)
    cilindro('pulsante', (-0.012, -0.022, 0.126), 0.006, 0.006, M['rosso'], 'Y', 12, padre=e)
    scatola('grilletto', (0, 0.022, 0.095), (0.01, 0.012, 0.04), M['acciaio'], 0.003, padre=e)


# =====================================================================================================================
# la scena, la luce, la fotografia
# =====================================================================================================================
def scena(scala=1.0, campioni=160):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = campioni
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.cycles.caustics_reflective = False
    s.cycles.caustics_refractive = False
    s.render.film_transparent = True
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.render.image_settings.color_depth = '8'
    largo = 2 * TAN_LATO * FOCALE
    alto = (TAN_SU + TAN_GIU) * FOCALE
    s.render.resolution_x = int(round(largo))
    s.render.resolution_y = int(round(alto))
    s.render.resolution_percentage = int(round(100 * scala))
    try:
        s.view_settings.view_transform = 'AgX'
        s.view_settings.look = 'AgX - Medium High Contrast'
    except Exception as e:
        print('vista:', e)
    s.view_settings.exposure = float(os.environ.get('CABINA_ESPOSIZIONE', '0.4'))
    # la camera agli occhi del pilota, guarda lungo il muso; l'immagine scende più sotto che sopra (shift)
    cam = bpy.data.cameras.new('occhi')
    cam.sensor_fit = 'HORIZONTAL'
    cam.sensor_width = 36.0
    cam.lens = 18.0 / TAN_LATO
    cam.shift_y = -((TAN_GIU - TAN_SU) / 2) / (2 * TAN_LATO)
    cam.clip_start = 0.05
    cam.clip_end = 100
    ob = bpy.data.objects.new('occhi', cam)
    s.collection.objects.link(ob)
    ob.rotation_euler = (PI / 2, 0, 0)
    s.camera = ob
    return s


def luce(sole_alto=50, sole_giro=-28, forza_cielo=0.3, forza_sole=6.0, mare=(0.02, 0.06, 0.09)):
    """Il cielo del Pacifico a metà mattina e il sole davanti, alto, un poco a sinistra: accende il muso, la palpebra
    e il fianco destro, e lascia il cruscotto in ombra, leggibile con la luce del cielo."""
    s = bpy.context.scene
    w = bpy.data.worlds.new('cielo')
    s.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes['Background']
    sky = nt.nodes.new('ShaderNodeTexSky')
    for tipo in ('MULTIPLE_SCATTERING', 'NISHITA', 'HOSEK_WILKIE'):
        try:
            sky.sky_type = tipo
            break
        except Exception:
            continue
    try:
        sky.sun_elevation = math.radians(sole_alto)
        sky.sun_rotation = math.radians(sole_giro)
        sky.sun_disc = False
    except Exception as e:
        print('cielo:', e)
    # sotto l'orizzonte il mare, scuro
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(tc.outputs['Generated'], sep.inputs['Vector'])
    ramp = nt.nodes.new('ShaderNodeMapRange')
    ramp.inputs['From Min'].default_value = -0.04
    ramp.inputs['From Max'].default_value = 0.02
    nt.links.new(sep.outputs['Z'], ramp.inputs['Value'])
    mix = nt.nodes.new('ShaderNodeMix')
    mix.data_type = 'RGBA'
    nt.links.new(ramp.outputs['Result'], mix.inputs[0])
    mix.inputs[6].default_value = (*mare, 1)
    nt.links.new(sky.outputs['Color'], mix.inputs[7])
    nt.links.new(mix.outputs[2], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = forza_cielo
    sole = bpy.data.lights.new('sole', 'SUN')
    sole.energy = forza_sole
    sole.angle = math.radians(4)
    sole.color = (1.0, 0.96, 0.9)
    ob = bpy.data.objects.new('sole', sole)
    s.collection.objects.link(ob)
    # da dove viene: alto sole_alto gradi, girato sole_giro gradi da +y (avanti) in senso orario visto dall'alto
    az, el = math.radians(sole_giro), math.radians(sole_alto)
    d = Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)))   # verso il sole
    ob.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()


def fotografa(uscita):
    s = bpy.context.scene
    s.render.filepath = uscita
    bpy.ops.render.render(write_still=True)
    im = Image.open(uscita)
    f = FOCALE * s.render.resolution_percentage / 100
    print('IMMAGINE %s  largo %d alto %d  cx %.1f cy %.1f  raggio %.1f' % (
        os.path.basename(uscita), im.width, im.height, im.width / 2, TAN_SU * f, RAGGIO_ANELLO * f))


def pannello(C, contorno, spesso=0.004, inclina=0.0):
    """Il cruscotto: una lastra nera dal contorno dato (u a destra, v in alto dal centro), davanti al pilota. Rende il
    riferimento (vuoto) in cui si montano gli strumenti: x = u, y = v, z = verso il pilota."""
    e = vuoto('pannello', (0, C['pannello_y'], C['pannello_z']), (PI / 2 + inclina, 0, 0))
    lastra('cruscotto', contorno, spesso, M['cruscotto'], e, smusso=0.0012)
    return e


# =====================================================================================================================
# il cruscotto montato, le righe dipinte, i collimatori, i ripiani ai lati
# =====================================================================================================================
def tondo_rett(u0, v0, u1, v1, r, n=6):
    """Il contorno (antiorario) di un rettangolo con gli angoli tondi."""
    pts = []
    for cx, cy, a0 in ((u1 - r, v1 - r, 0), (u0 + r, v1 - r, PI / 2), (u0 + r, v0 + r, PI), (u1 - r, v0 + r, 3 * PI / 2)):
        for i in range(n + 1):
            a = a0 + PI / 2 * i / n
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def riga(padre, punti, largo=0.0028, mat='giallo', chiuso=True, w=0.0005):
    """Una riga dipinta sul pannello (il contorno giallo degli strumenti di volo)."""
    spazza('riga', [(u, v, w) for u, v in punti], largo, 0.0005, M[mat], rif=(0, 0, 1), smusso=0, chiuso=chiuso, padre=padre)


def cruscotto(C):
    e = pannello(C, C['contorno'], inclina=C.get('pannello_inclina', 0.0))
    for u, v, r, nome in C['strumenti']:
        strumento(e, u, v, r, nome)
    for r in C.get('righe', ()):
        riga(e, **r)
    for it in C.get('interruttori', ()):
        interruttore(e, *it)
    for sp in C.get('spie', ()):
        spia(e, *sp)
    for mn in C.get('manopole', ()):
        manopola(e, *mn)
    for tg in C.get('targhette', ()):
        targhetta(e, *tg)
    for u, v in C.get('viti', ()):
        vite(e, u, v, 0.0034, giro=u * 31 + v * 17, mat=M['metallo'])
    return e


def collimatore_k14(C):
    """Il K-14 del P-51D: il corpo largo e basso sulla palpebra, il cuscinetto di gomma verso il pilota, la lente
    tonda in cima e la lastra rettangolare."""
    zc, y = C['cappa_z'], C['mirino_y']
    cima = C.get('mirino_cima', -0.074)
    alto = cima - zc
    scatola('k14_base', (0, y + 0.01, zc + 0.006), (0.12, 0.15, 0.014), M['nero'], 0.004)
    scatola('k14_corpo', (0, y + 0.015, zc + alto / 2 + 0.004), (0.150, 0.115, alto), M['nero'], 0.010)
    scatola('k14_cuscino', (0, y - 0.052, cima - 0.022), (0.115, 0.03, 0.046), M['gomma'], 0.013)
    cilindro('k14_lente_bordo', (0, y + 0.02, cima + 0.002), 0.044, 0.006, M['nero_lucido'], 'Z', 36)
    cilindro('k14_lente', (0, y + 0.02, cima + 0.0055), 0.037, 0.002, M['lente'], 'Z', 36)
    # la manopola della distanza a sinistra, la scala dell'apertura alare sul davanti, il cavo
    cilindro('k14_manopola', (-0.086, y + 0.02, zc + alto * 0.55), 0.022, 0.02, M['nero'], 'X', 24, smusso=0.002)
    cilindro('k14_scala', (0.04, y - 0.045, zc + alto * 0.45), 0.017, 0.008, M['bianco'], 'Y', 24)
    cilindro('k14_scala_c', (0.04, y - 0.05, zc + alto * 0.45), 0.011, 0.008, M['nero'], 'Y', 24)
    tubo('k14_cavo', [(0.07, y + 0.05, zc + 0.02), (0.11, y + 0.07, zc + 0.03), (0.15, y + 0.10, zc + 0.012), (0.20, y + 0.16, zc + 0.006)], 0.005, M['gomma'])
    vetro_collimatore(C, 'rettangolo', y=y + 0.02, inclina=0.32, mezza=C.get('vetro_mezza', 0.082), su=C.get('vetro_su', 0.088), giu=-cima - 0.004)


def collimatore_tondo(C, forma='arco', corpo=0.036, paraluce=True):
    """I collimatori a riflessione col corpo cilindrico (Mk VIII del P-47, Mk 8 del Corsair): la lampada in basso,
    il tubo, la lente in cima, la lastra tra due braccetti."""
    zc, y = C['cappa_z'], C['mirino_y']
    cima = C.get('mirino_cima', -0.074)
    alto = cima - zc
    scatola('mir_base', (0, y + 0.02, zc + 0.005), (0.10, 0.12, 0.012), M['nero'], 0.004)
    cilindro('mir_corpo', (0, y + 0.02, zc + alto / 2 + 0.004), corpo, alto, M['nero'], 'Z', 36, smusso=0.003)
    cilindro('mir_ghiera', (0, y + 0.02, cima - 0.004), corpo + 0.006, 0.012, M['nero_lucido'], 'Z', 36, smusso=0.002)
    cilindro('mir_lente', (0, y + 0.02, cima + 0.0035), corpo - 0.004, 0.002, M['lente'], 'Z', 36)
    # la lampada sporge dietro, il cuscinetto piccolo davanti, il reostato a destra
    cilindro('mir_lampada', (0, y + 0.075, zc + alto * 0.45), 0.02, 0.06, M['nero'], 'Y', 24, smusso=0.003)
    scatola('mir_cuscino', (0, y - 0.03, cima - 0.02), (0.07, 0.024, 0.036), M['gomma'], 0.01)
    cilindro('mir_reostato', (0.06, y + 0.02, zc + alto * 0.4), 0.014, 0.022, M['nero'], 'X', 20, smusso=0.002)
    tubo('mir_cavo', [(0.0, y + 0.10, zc + 0.03), (-0.05, y + 0.12, zc + 0.02), (-0.12, y + 0.16, zc + 0.008), (-0.2, y + 0.2, zc + 0.004)], 0.005, M['gomma'])
    vetro_collimatore(C, forma, y=y + 0.02, inclina=0.32, mezza=C.get('vetro_mezza', 0.078), su=C.get('vetro_su', 0.090), giu=-cima - 0.004)


def collimatore_l3(C):
    """Il collimatore del P-38 (tipo L-3 / Lynn): piccolo, il corpo a scatola stretta e la lastra quasi quadrata."""
    zc, y = C['cappa_z'], C['mirino_y']
    cima = C.get('mirino_cima', -0.074)
    alto = cima - zc
    scatola('l3_base', (0, y + 0.02, zc + 0.005), (0.09, 0.12, 0.012), M['nero'], 0.004)
    scatola('l3_corpo', (0, y + 0.03, zc + alto / 2 + 0.004), (0.085, 0.10, alto), M['nero'], 0.008)
    cilindro('l3_lente_bordo', (0, y + 0.02, cima + 0.002), 0.038, 0.006, M['nero_lucido'], 'Z', 36)
    cilindro('l3_lente', (0, y + 0.02, cima + 0.0055), 0.032, 0.002, M['lente'], 'Z', 36)
    cilindro('l3_lampada', (0, y - 0.035, zc + alto * 0.5), 0.022, 0.03, M['nero'], 'Y', 24, smusso=0.003)
    cilindro('l3_vite', (0.052, y + 0.03, zc + alto * 0.5), 0.011, 0.02, M['metallo'], 'X', 16, smusso=0.002)
    vetro_collimatore(C, 'rettangolo', y=y + 0.02, inclina=0.32, mezza=C.get('vetro_mezza', 0.074), su=C.get('vetro_su', 0.086), giu=-cima - 0.004)


def consolle(C):
    """I ripiani ai lati del pilota: a sinistra le manette e i volantini del trim, a destra la radio e gli
    interruttori; sulle pareti qualche scatola e i cavi."""
    xs, b = C['largo'], C['bordo']
    zs = b(0.3) - 0.17
    yp = C['pannello_y']
    scatola('ripiano_sx', (-xs + 0.065, 0.30, zs), (0.13, 0.66, 0.02), M['interno'], 0.004)
    q = vuoto('manette', (-xs + 0.075, 0.42, zs + 0.01))
    scatola('manette_cassa', (0, 0, 0.04), (0.075, 0.22, 0.08), M['nero'], 0.014, padre=q)
    for i, (dx, col, lung, pomo) in enumerate(C.get('leve', ((-0.02, 'nero', 0.11, 0.016), (0.004, 'rosso', 0.09, 0.011), (0.026, 'giallo', 0.085, 0.011)))):
        ang = 0.55 - i * 0.3
        base = Vector((dx, -0.03 + i * 0.035, 0.07))
        cima = base + Vector((0, math.sin(ang), math.cos(ang))) * lung
        spazza('leva', [tuple(base), tuple(cima)], 0.005, 0.01, M['metallo'], rif=(1, 0, 0), smusso=0.001, padre=q)
        sfera('pomo', tuple(cima), pomo, M[col], q)
    cilindro('trim', (-xs + 0.115, 0.20, zs + 0.035), 0.06, 0.014, M['nero'], 'X', 30, smusso=0.003)
    cilindro('trim2', (-xs + 0.055, 0.08, zs + 0.016), 0.045, 0.012, M['nero'], 'Z', 30, smusso=0.003)
    scatola('carrello_guida', (-xs + 0.012, yp - 0.10, zs - 0.03), (0.02, 0.05, 0.16), M['nero'], 0.004)
    cilindro('carrello_pomo', (-xs + 0.045, yp - 0.10, zs + 0.03), 0.016, 0.03, M['rosso'], 'X', 20, smusso=0.004)
    scatola('carrello_leva', (-xs + 0.025, yp - 0.10, zs + 0.03), (0.03, 0.012, 0.012), M['metallo'], 0.002)
    # destra
    scatola('ripiano_dx', (xs - 0.065, 0.30, zs), (0.13, 0.66, 0.02), M['interno'], 0.004)
    r = vuoto('radio', (xs - 0.07, 0.46, zs + 0.012))
    scatola('radio_cassa', (0, 0, 0.03), (0.105, 0.17, 0.06), M['nero'], 0.006, padre=r)
    for i in range(5):
        scatola('radio_tasto', (-0.03 + i * 0.015, 0.04, 0.064), (0.009, 0.014, 0.008), M['bianco' if i != 2 else 'rosso'], 0.002, padre=r)
    e = vuoto('radio_sopra', (xs - 0.07, 0.43, zs + 0.072))
    manopola(e, -0.02, 0.0, 0.012, 0.012)
    manopola(e, 0.022, -0.01, 0.009, 0.01)
    scatola('interruttori_cassa', (xs - 0.07, 0.22, zs + 0.03), (0.11, 0.2, 0.04), M['nero'], 0.004)
    e2 = vuoto('interruttori_sopra', (xs - 0.07, 0.22, zs + 0.05))
    for i in range(4):
        for j in range(2):
            interruttore(e2, -0.027 + j * 0.05, -0.07 + i * 0.045, su=(i + j) % 3 != 0)
    cilindro('ossigeno_reg', (xs - 0.012, yp - 0.12, zs + 0.11), 0.04, 0.02, M['nero'], 'X', 30, smusso=0.003)
    cilindro('ossigeno_disco', (xs - 0.024, yp - 0.12, zs + 0.11), 0.018, 0.004, M['verde'], 'X', 30)
    # scatole e cavi sulle pareti
    for s in (-1, 1):
        scatola('scatola_parete', (s * (xs - 0.02), 0.50 if s < 0 else 0.33, b(0.4) - 0.07), (0.035, 0.11, 0.07), M['interno'], 0.006)
        tubo('cavo_parete', [(s * (xs - 0.012), yv, b(yv) - 0.045 - 0.006 * math.sin(yv * 9)) for yv in (-0.3, -0.1, 0.1, 0.3, 0.5, yp)], 0.006, M['gomma'])
        tubo('cavo_parete2', [(s * (xs - 0.012), yv, b(yv) - 0.16 - 0.005 * math.cos(yv * 7)) for yv in (-0.3, 0.0, 0.3, yp)], 0.004, M['alluminio'])


def piantone(C):
    """Sotto il cruscotto, al centro: la scatola del selettore della benzina e degli interruttori delle armi."""
    yp, zp = C['pannello_y'], C['pannello_z']
    fondo = min(v for _, v in C['contorno'])
    e = vuoto('piantone', (0, yp - 0.035, zp + fondo - 0.085), (PI / 2 - 0.5, 0, 0))
    lastra('piantone_faccia', tondo_rett(-0.10, -0.085, 0.10, 0.085, 0.012), 0.05, M['cruscotto'], e)
    cilindro('selettore', (0, -0.01, 0.006), 0.036, 0.012, M['nero_lucido'], 'Z', 30, smusso=0.002, padre=e)
    scatola('selettore_freccia', (0, 0.0, 0.016), (0.012, 0.06, 0.008), M['rosso'], 0.002, rot=(0, 0, 0.6), padre=e)
    for i in range(4):
        interruttore(e, -0.066 + i * 0.044, 0.055, su=i % 2 == 0, guardia='rosso' if i == 3 else None)
    spia(e, -0.07, -0.04, 'rosso')
    spia(e, 0.07, -0.04, 'verde')
    targhetta(e, 0, -0.065, C.get('targa_piantone', 'FUEL  SELECTOR'), 0.008)
    scatola('piantone_cassa', (0, yp + 0.03, zp + fondo - 0.13), (0.19, 0.12, 0.22), M['interno_scuro'], 0.006)


def volantino(C, mozzo=(0, 0.50, -0.47)):
    """Il volantino del P-38: la colonna, il mozzo e le due impugnature a corna."""
    x, y, z = mozzo
    spazza('colonna', [(0.16, y + 0.20, -0.92), (0.16, y + 0.10, z - 0.06), (0.10, y + 0.02, z - 0.01), (x, y, z)], 0.03, 0.03, M['telaio'], rif=(1, 0, 0), smusso=0.008)
    cilindro('mozzo', (x, y - 0.012, z), 0.03, 0.03, M['nero'], 'Y', 24, smusso=0.004)
    cilindro('mozzo_borchia', (x, y - 0.03, z), 0.018, 0.006, M['alluminio'], 'Y', 24)
    for s in (-1, 1):
        pp = [(x + s * 0.03, y - 0.012, z), (x + s * 0.10, y - 0.012, z - 0.012), (x + s * 0.15, y - 0.014, z + 0.02), (x + s * 0.165, y - 0.018, z + 0.07), (x + s * 0.158, y - 0.02, z + 0.13)]
        tubo('corno', pp, 0.012, M['nero'], n=12)
        tubo('impugnatura', pp[2:], 0.0165, M['gomma'], n=12)
        sfera('corno_cima', pp[-1], 0.018, M['gomma'])
    cilindro('pulsante_volantino', (x + 0.158, y - 0.036, z + 0.125), 0.007, 0.01, M['rosso'], 'Y', 12)


def gondole(C):
    """I due motori del P-38 ai lati del muso: le gondole con le ogive, e l'ala che le lega alla fusoliera."""
    for s in (-1, 1):
        cx, cz = s * 2.44, -0.74
        def fn(u, v, cx=cx, cz=cz):
            y = -0.6 + 3.3 * v
            r = 0.45 * (1 - 0.5 * max(0.0, (v - 0.72) / 0.28) ** 1.6) * (0.85 + 0.15 * min(1.0, v / 0.3))
            a = 2 * PI * u
            return (cx + r * math.cos(a), y, cz + r * 1.12 * math.sin(a))
        superficie('gondola', fn, 36, 30, M['muso'])
        def og(u, v, cx=cx, cz=cz):
            y = 2.7 + 0.5 * v
            r = 0.225 * math.sqrt(max(0.0, 1 - v * v * 0.98))
            a = 2 * PI * u
            return (cx + r * math.cos(a), y, cz + r * math.sin(a))
        superficie('ogiva', og, 30, 12, M['acciaio'])
        # l'ala tra fusoliera e gondola, e fuori dalla gondola
        for x0, x1 in ((s * 0.45, s * 2.1), (s * 2.8, s * 6.5)):
            def ala(u, v, x0=x0, x1=x1):
                x = x0 + (x1 - x0) * u
                y = 1.25 - 2.1 * v - 0.25 * abs(x) / 6.5
                return (x, y, -0.98 + 0.10 * math.sin(PI * min(1.0, v * 1.6)) + 0.03 * abs(x))
            superficie('ala', ala, 10, 12, M['muso'])


# =====================================================================================================================
# i bombardieri bimotori (G4M, C-47): il pilota siede a sinistra, la cabina è larga, il tetto è pieno
# =====================================================================================================================
def sposta_occhio(dx):
    """La cabina si costruisce con l'asse dell'aereo in x = 0 e il pilota nel seggiolino di sinistra: alla fine tutti i
    pezzi si spostano di dx verso destra e la camera (che resta in x = 0) si trova così a sinistra dell'asse. Il montante
    centrale del parabrezza e i quadranti dei motori finiscono a destra del mirino, e il mirino resta libero."""
    for ob in bpy.context.scene.objects:
        if ob.parent is None and ob.type not in ('CAMERA', 'LIGHT'):
            ob.location.x += dx


def serra_tetto(C, ys, xs_long, z0, z_lato, y0, y1, esp=2.4, a=0.04, b=0.04):
    """Il tetto a vetri della serra del G4M: solo i telai. Le centine (archi da un lato all'altro) alle quote ys, e i correnti
    lungo la cabina agli x di xs_long (in frazione della mezza larghezza); tra i telai si vede il cielo."""
    xm = C['largo']
    zr = lambda x: z_lato + (z0 - z_lato) * (1 - abs(x / xm) ** esp)
    for y in ys:
        spazza('centina_vetri', [(xm * (-1 + 2 * i / 32), y, zr(xm * (-1 + 2 * i / 32))) for i in range(33)], a, b, M['telaio'], rif=(0, 1, 0), smusso=0.004)
    for f in xs_long:
        x = xm * f
        spazza('corrente_vetri', [(x, y0, zr(x)), (x, y1, zr(x))], a, b, M['telaio'], rif=(0, 0, 1), smusso=0.004)


def muso_fusoliera(C, y0, y1, w, z, h, curva=1.2):
    """Il muso lungo e liscio di un bimotore, un corpo chiuso (non una lastra come muso()): dal parabrezza in avanti la groppa
    scende piano fino alla punta tonda. w: mezza larghezza (inizio, fine); z: quota della groppa (inizio, fine); h: mezza altezza."""
    def fn(u, v):
        top = z[0] + (z[1] - z[0]) * v ** curva
        ww = w[0] + (w[1] - w[0]) * v
        hh = h[0] + (h[1] - h[0]) * v
        rr = math.sqrt(max(0.0, 1 - ((v - 0.82) / 0.18) ** 2)) if v > 0.82 else 1.0
        a = 2 * PI * u
        return (ww * rr * math.cos(a), y0 + (y1 - y0) * v, top - hh + hh * rr * math.sin(a))
    superficie('muso_fusoliera', fn, 40, 32, M['muso'])
    for v in C.get('muso_giunti', ()):
        pp = [fn(0.25 + 0.5 * i / 30, v) for i in range(31)]
        tubo('giunto', [(p[0], p[1], p[2] + 0.0005) for p in pp], 0.0025, M['buio'], n=6)


def riempimento(pos, energia=10.0, lato=0.7):
    """Una luce morbida e debole che guarda in alto, dentro la cabina: fa leggere il soffitto pieno (la luce del giorno che
    entra dai vetri e rimbalza). pos: dove, già nelle misure della fotografia (x = 0 sono gli occhi del pilota)."""
    l = bpy.data.lights.new('riempimento', 'AREA')
    l.energy = energia
    l.size = lato
    ob = bpy.data.objects.new('riempimento', l)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    ob.rotation_euler = (PI, 0, 0)


def tetto(C, y0, y1, z0, z_lato, spesso=0.02, esp=2.4, mat='interno'):
    """Il soffitto pieno della cabina (nei caccia c'è il vetro): dal bordo del parabrezza indietro, alto al centro (z0) e
    più basso sui lati (z_lato), con le centine che lo attraversano."""
    xs = C['largo']
    def fn(u, v):
        x = -xs + 2 * xs * u
        return (x, y0 + (y1 - y0) * v, z_lato + (z0 - z_lato) * (1 - abs(x / xs) ** esp))
    superficie('tetto', fn, 32, 8, M[mat], spesso=-spesso)
    for k in range(C.get('centine', 3)):
        y = y0 + (y1 - y0) * (k + 0.5) / C.get('centine', 3)
        spazza('centina', [fn(i / 32, (y - y0) / (y1 - y0)) for i in range(33)], 0.035, 0.03, M['telaio'], rif=(0, 1, 0), smusso=0.004)


def volante(C, mozzo, r=0.165, apertura=22):
    """Il volante dei bimotori: la colonna che sale dal pavimento, il mozzo e un cerchio aperto in alto con le due
    impugnature di gomma (apertura: i gradi lasciati liberi in alto)."""
    x, y, z = mozzo
    spazza('colonna', [(x, y + 0.34, -0.95), (x, y + 0.16, z - 0.26), (x, y + 0.04, z)], 0.05, 0.05, M['telaio'], rif=(1, 0, 0), smusso=0.01)
    cilindro('mozzo', (x, y - 0.012, z), 0.05, 0.07, M['nero'], 'Y', 28, smusso=0.005)
    cilindro('mozzo_borchia', (x, y - 0.05, z), 0.032, 0.008, M['alluminio'], 'Y', 28)
    cz = z + 0.02
    a0, a1 = 90 + apertura, 450 - apertura          # da in alto a sinistra, per il basso, a in alto a destra
    pp = [(x + r * math.cos(math.radians(a)), y - 0.03, cz + r * math.sin(math.radians(a))) for a in [a0 + (a1 - a0) * i / 40 for i in range(41)]]
    tubo('cerchio', pp, 0.0145, M['nero'], n=12)
    for sl in (slice(0, 7), slice(34, 41)):
        tubo('impugnatura', pp[sl], 0.0185, M['gomma'], n=12)
    for pt in (pp[0], pp[-1]):
        sfera('cima_impugnatura', pt, 0.0185, M['gomma'])      # chiude l'estremità del tubo
    for a in (205, 335):
        b = (x + r * math.cos(math.radians(a)), y - 0.03, cz + r * math.sin(math.radians(a)))
        tubo('razza', [(x, y - 0.03, z), b], 0.011, M['nero'], n=8)
    cilindro('pulsante_volante', (pp[4][0], pp[4][1] - 0.02, pp[4][2]), 0.008, 0.012, M['rosso'], 'Y', 12)


def piedistallo(C, x, y, ztop, largo=0.19):
    """La colonnina in mezzo tra i due piloti: la cassa con le manette (due nere), le eliche (azzurre) e le miscele (rosse),
    i volantini del trim sui lati."""
    scatola('piedistallo', (x, y + 0.08, (ztop - 0.95) / 2 - 0.02), (largo, 0.34, ztop + 0.95), M['interno_scuro'], 0.006)
    scatola('piedistallo_cima', (x, y + 0.04, ztop - 0.012), (largo + 0.02, 0.30, 0.024), M['nero'], 0.006)
    scatola('fessura', (x, y + 0.04, ztop + 0.0005), (0.012, 0.22, 0.002), M['buio'], 0)
    # sei leve a coppie: manette (nere), eliche (azzurre), miscele (rosse), una per motore
    for i, col in enumerate(('nero', 'nero', 'azzurro', 'azzurro', 'rosso', 'rosso')):
        lx = x - 0.07 + 0.028 * i
        base_ = Vector((lx, y + 0.12, ztop))
        ang = 0.45 - 0.07 * (i // 2)
        cima = base_ + Vector((0, -math.sin(ang), math.cos(ang))) * (0.16 + 0.015 * (i // 2))
        spazza('leva', [tuple(base_), tuple(cima)], 0.007, 0.011, M['metallo'], rif=(1, 0, 0), smusso=0.001)
        sfera('pomo', tuple(cima), 0.017 if col == 'nero' else 0.014, M[col])
    for sg in (-1, 1):
        cilindro('trim_ruota', (x + sg * (largo / 2 + 0.014), y + 0.12, ztop - 0.10), 0.07, 0.018, M['nero'], 'X', 32, smusso=0.003)
        cilindro('trim_mozzo', (x + sg * (largo / 2 + 0.026), y + 0.12, ztop - 0.10), 0.014, 0.01, M['alluminio'], 'X', 16)
    scatola('piedistallo_targa', (x, y - 0.08, ztop - 0.028), (0.14, 0.004, 0.018), M['bianco'], 0)


def consolle_bimotore(C):
    """I ripiani ai lati: a sinistra il volantino del trim e la cassetta dei fusibili, a destra la radio e un pannello di
    interruttori; sulle pareti scatole e cavi."""
    xs, b, yp = C['largo'], C['bordo'], C['pannello_y']
    zs = b(0.3) - 0.17
    scatola('ripiano_sx', (-xs + 0.065, 0.30, zs), (0.13, 0.66, 0.02), M['interno'], 0.004)
    scatola('ripiano_dx', (xs - 0.065, 0.30, zs), (0.13, 0.66, 0.02), M['interno'], 0.004)
    cilindro('trim', (-xs + 0.07, 0.22, zs + 0.055), 0.065, 0.016, M['nero'], 'X', 30, smusso=0.003)
    cilindro('trim_borchia', (-xs + 0.082, 0.22, zs + 0.055), 0.016, 0.008, M['alluminio'], 'X', 16)
    scatola('fusibili', (-xs + 0.06, 0.46, zs + 0.04), (0.10, 0.16, 0.06), M['nero'], 0.005)
    for i in range(6):
        cilindro('fusibile', (-xs + 0.06, 0.41 + 0.02 * i, zs + 0.073), 0.006, 0.01, M['metallo'] if i % 2 else M['rosso'], 'Z', 10)
    r = vuoto('radio', (xs - 0.07, 0.40, zs + 0.012))
    scatola('radio_cassa', (0, 0, 0.03), (0.105, 0.20, 0.06), M['nero'], 0.006, padre=r)
    for i in range(5):
        scatola('radio_tasto', (-0.03 + i * 0.015, 0.05, 0.064), (0.009, 0.014, 0.008), M['bianco' if i != 2 else 'rosso'], 0.002, padre=r)
    manopola(vuoto('radio_sopra', (xs - 0.07, 0.38, zs + 0.072)), -0.02, 0.0, 0.012, 0.012)
    scatola('interruttori_cassa', (xs - 0.07, 0.16, zs + 0.03), (0.11, 0.2, 0.04), M['nero'], 0.004)
    e2 = vuoto('interruttori_sopra', (xs - 0.07, 0.16, zs + 0.05))
    for i in range(4):
        for j in range(2):
            interruttore(e2, -0.027 + j * 0.05, -0.07 + i * 0.045, su=(i + j) % 3 != 0)
    for s_ in (-1, 1):
        scatola('scatola_parete', (s_ * (xs - 0.02), 0.50 if s_ < 0 else 0.33, b(0.4) - 0.07), (0.035, 0.11, 0.07), M['interno'], 0.006)
        tubo('cavo_parete', [(s_ * (xs - 0.012), yv, b(yv) - 0.045 - 0.006 * math.sin(yv * 9)) for yv in (-0.3, -0.1, 0.1, 0.3, 0.5, yp)], 0.006, M['gomma'])
        tubo('cavo_parete2', [(s_ * (xs - 0.012), yv, b(yv) - 0.16 - 0.005 * math.cos(yv * 7)) for yv in (-0.3, 0.0, 0.3, yp)], 0.004, M['alluminio'])


def pannello_alto(C, centro, mezzo, rows, targa=None):
    """Il pannello sopra la testa (C-47): una lastra sotto il soffitto, vista dal basso, con file di interruttori. centro:
    (x, y, z); mezzo: (mezza larghezza, mezza lunghezza); rows: lista di file (v, [interruttori (u, su, etichetta)])."""
    e = vuoto('pannello_alto', centro, (PI, 0, 0))
    lastra('pannello_alto', tondo_rett(-mezzo[0], -mezzo[1], mezzo[0], mezzo[1], 0.012), 0.012, M['cruscotto'], e)
    for v, sw in rows:
        for u, su, et, *guardia in sw:
            interruttore(e, u, v, su, guardia[0] if guardia else None, et)
    if targa:
        for tg in targa:
            targhetta(e, *tg)
    return e


def gondola_g(C, x, z, r, y0, y1, ogiva=0.30, mat='muso'):
    """I due motori sulle ali, ai lati (il pilota li vede dal vetro laterale): la gondola tonda con il labbro di alluminio,
    il motore scuro nella bocca e l'ogiva dell'elica. Le misure sono più vicine all'asse del vero: servono a mostrare
    il motore nell'angolo dell'immagine."""
    for s_ in (-1, 1):
        cx = s_ * x
        def corpo(u, v, cx=cx):
            yy = y0 + (y1 - y0) * v
            rr = r * (0.78 + 0.22 * passo(v / 0.30)) * (1 - 0.07 * max(0.0, (v - 0.85) / 0.15))
            a = 2 * PI * u
            return (cx + rr * math.cos(a), yy, z + rr * 1.04 * math.sin(a))
        superficie('gondola', corpo, 40, 24, M[mat])
        anello('labbro', (cx, y1 + 0.02, z), r * 0.80, r * 0.97, 0.07, M['alluminio'], 48, asse='Y')
        cilindro('motore_bocca', (cx, y1 - 0.06, z), r * 0.80, 0.12, M['buio'], 'Y', 36)
        for k in range(14):
            a = 2 * PI * k / 14
            cilindro('cilindro_motore', (cx + r * 0.62 * math.cos(a), y1 - 0.01, z + r * 0.62 * math.sin(a)), r * 0.095, 0.06, M['acciaio'], 'Y', 10)
        def og(u, v, cx=cx):
            yy = y1 + 0.02 + ogiva * v
            rr = r * 0.30 * math.sqrt(max(0.0, 1 - v * v * 0.98))
            a = 2 * PI * u
            return (cx + rr * math.cos(a), yy, z + rr * math.sin(a))
        superficie('ogiva', og, 30, 12, M['acciaio'])
        for k in range(3):
            a = PI / 2 + k * 2 * PI / 3
            spazza('pala', [(cx + r * 0.22 * math.cos(a), y1 + 0.06, z + r * 0.22 * math.sin(a)), (cx + r * 1.6 * math.cos(a), y1 + 0.08, z + r * 1.6 * math.sin(a))],
                   0.09, 0.012, M['nero'], rif=(0, 1, 0), smusso=0.002)


def ala_piana(C, x0, x1, z, y_bordo, corda, sale=0.03, mat='muso', rastremata=0.25):
    """Il dorso dell'ala che esce dalla fusoliera, visto dall'alto: il bordo d'attacco arretra verso la punta."""
    for s_ in (-1, 1):
        def fn(u, v, s_=s_):
            x = x0 + (x1 - x0) * u
            return (s_ * x, y_bordo - rastremata * (x - x0) - corda * v, z + sale * (x - x0) / max(0.1, x1 - x0) + 0.05 * math.sin(PI * min(1.0, v * 1.4)))
        superficie('ala', fn, 12, 10, M[mat], spesso=0.04)


# =====================================================================================================================
# gli aerei
# =====================================================================================================================
def passo(t):
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def base(**k):
    """Le misure comuni a tutte le cabine; ogni aereo cambia le sue."""
    C = dict(
        largo=0.35, bordo=lambda y: -0.30 + 0.105 * passo((y - 0.1) / 0.9),
        cappa_y0=0.60, cappa_y1=1.0, cappa_z=-0.13, cappa_sale=-0.06, cappa_esp=2.6, rotolo=0.015,
        pannello_y=0.70, pannello_z=-0.31, mirino_y=0.635, mirino_cima=-0.074,
        muso_y=3.3, muso_largo=(0.45, 0.40), muso_z=(-0.19, -0.33), muso_cade=0.5, muso_curva=1.15, muso_giunti=(0.28, 0.6), muso_piatto=4.5,
        montante_basso=(0.20, 1.0, -0.19), montante_alto=(0.14, 0.71, 0.37), montante=(0.024, 0.04),
        arco=dict(y=0.60, avanti=0.10, z=0.40, esp=0.75, stringe=0.92, spesso=0.017, largo=0.03),
    )
    C.update(k)
    return C


COL = (-0.276, -0.203, -0.105, 0.0, 0.105, 0.203, 0.276)
R1, R2, R3 = 0.078, -0.020, -0.110


def p51d():
    C = base(
        contorno=[(-0.31, -0.155), (-0.105, -0.155), (-0.105, -0.185), (0.105, -0.185), (0.105, -0.155), (0.31, -0.155),
                  (0.31, 0.075), (0.255, 0.135), (-0.255, 0.135), (-0.31, 0.075)],
        strumenti=[
            (COL[0], R1, 0.026, 'aspirazione'), (COL[1], R1, 0.036, 'bussola'), (COL[2], R1, 0.040, 'velocita'), (COL[3], R1, 0.040, 'giro'),
            (COL[4], R1, 0.040, 'orizzonte'), (COL[5], R1, 0.036, 'pressione'), (COL[6], R1, 0.026, 'carburatore'),
            (COL[0], R2, 0.028, 'orologio'), (COL[1], R2, 0.034, 'accelerometro'), (COL[2], R2, 0.040, 'altimetro'), (COL[3], R2, 0.040, 'virata'),
            (COL[4], R2, 0.040, 'salita'), (COL[5], R2, 0.036, 'giri'), (COL[6], R2, 0.028, 'liquido'),
            (COL[2] - 0.03, R3, 0.026, 'ossigeno_p'), (COL[2] + 0.04, R3, 0.026, 'ossigeno'), (COL[4], R3, 0.027, 'idraulica'),
            (COL[5], R3, 0.036, 'tripla'), (COL[6], R3, 0.027, 'benzina'),
        ],
        righe=[dict(punti=tondo_rett(-0.158, -0.070, 0.158, 0.128, 0.018), mat='giallo')],
        interruttori=[(COL[0] + 0.01, R3 + 0.005, True, None, 'IGN'), (COL[1] - 0.012, R3 + 0.005, False, None, 'GEN'), (COL[1] + 0.03, R3 + 0.005, True, None, 'BAT'),
                      (0.02, R3 - 0.005, True, 'rosso', None)],
        spie=[(COL[0] - 0.008, R3 - 0.03, 'rosso'), (COL[0] + 0.02, R3 - 0.03, 'verde'), (0.055, R3 + 0.01, 'giallo', 0.005)],
        manopole=[(COL[3], -0.158, 0.012, 0.012)],
        targhette=[(COL[5], R1 - 0.047, 'MANIFOLD PRESS', 0.0055), (COL[5], R2 - 0.047, 'TACHOMETER', 0.0055), (COL[1], R1 - 0.047, 'REMOTE COMPASS', 0.0055),
                   (0.0, 0.126, 'P-51D   DO NOT EXCEED 505 MPH IAS', 0.006), (COL[5] + 0.037, R3 - 0.035, 'COOLANT', 0.005)],
        viti=[(-0.29, -0.14), (0.29, -0.14), (-0.29, 0.06), (0.29, 0.06), (-0.2, 0.125), (0.2, 0.125), (-0.12, -0.145), (0.12, -0.145)],
        muso_fascia=(0.26, 0.22), muso_piatto=7.0, muso_cade=0.45,
    )
    colori(interno=(0.12, 0.165, 0.065), muso=(0.105, 0.10, 0.05), muso_ruvido=0.8)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_k14(C); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def arco_pts(cx, cy, r, a0, a1, n=8):
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / n), cy + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def p47():
    """P-47D a goccia: cabina larga, cruscotto con gli angoli alti tondi, collimatore Mk VIII a lastra ad arco, il
    grande muso tondo del motore stellare."""
    c = (-0.30, -0.22, -0.115, 0.0, 0.115, 0.22, 0.30)
    C = base(
        largo=0.40, bordo=lambda y: -0.31 + 0.115 * passo((y - 0.1) / 0.9), cappa_esp=2.2,
        contorno=[(-0.34, -0.155), (-0.09, -0.155), (-0.09, -0.175), (0.09, -0.175), (0.09, -0.155), (0.34, -0.155)]
                 + arco_pts(0.23, 0.03, 0.11, 0, PI / 2) + arco_pts(-0.23, 0.03, 0.11, PI / 2, PI),
        strumenti=[
            (c[1], R1, 0.030, 'orologio'), (c[2], R1, 0.040, 'velocita'), (c[3], R1, 0.040, 'giro'), (c[4], R1, 0.040, 'orizzonte'), (c[5], R1, 0.036, 'pressione'),
            (c[0], R2, 0.027, 'aspirazione'), (c[1], R2, 0.034, 'bussola'), (c[2], R2, 0.040, 'altimetro'), (c[3], R2, 0.040, 'virata'), (c[4], R2, 0.040, 'salita'),
            (c[5], R2, 0.036, 'giri'), (c[6], R2, 0.027, 'turbo'),
            (c[0], R3, 0.026, 'ossigeno_p'), (c[1], R3, 0.030, 'idraulica'), (c[2], R3, 0.030, 'accelerometro'), (c[4], R3, 0.034, 'teste'), (c[5], R3, 0.034, 'olio_t'),
            (c[6], R3, 0.027, 'benzina'),
        ],
        interruttori=[(-0.045, R3 + 0.01, True, None, 'IGN'), (0.0, R3 + 0.01, True, None, 'BAT'), (0.045, R3 + 0.01, False, None, 'GEN')],
        spie=[(-0.03, 0.128, 'rosso', 0.005), (0.0, 0.128, 'giallo', 0.005), (0.03, 0.128, 'verde', 0.005), (c[6], R1 - 0.04, 'rosso', 0.006)],
        manopole=[(-0.03, -0.145, 0.011, 0.012), (0.03, -0.145, 0.011, 0.012)],
        targhette=[(c[5], R1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], R2 - 0.047, 'TACHOMETER', 0.0055), (c[6], R2 - 0.037, 'TURBO RPM', 0.005),
                   (c[4], R3 - 0.044, 'CYL HEAD TEMP', 0.005), (c[0] + 0.01, R1 - 0.02, 'P-47D\nTHUNDERBOLT', 0.014)],
        viti=[(-0.32, -0.14), (0.32, -0.14), (-0.32, 0.02), (0.32, 0.02), (-0.16, 0.127), (0.16, 0.127)],
        muso_y=3.0, muso_largo=(0.62, 0.68), muso_z=(-0.19, -0.30), muso_cade=0.62, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.35, 0.72, 0.93),
        montante_basso=(0.23, 1.02, -0.19), montante_alto=(0.165, 0.715, 0.395), montante=(0.028, 0.045),
        arco=dict(y=0.60, avanti=0.10, z=0.43, esp=0.68, stringe=0.92, spesso=0.02, largo=0.034),
        targa_piantone='FUEL  SELECTOR  VALVE', vetro_mezza=0.080,
    )
    colori(interno=(0.06, 0.10, 0.055), muso=(0.10, 0.095, 0.05), muso_ruvido=0.78)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_tondo(C, 'arco', corpo=0.034); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def f4u():
    """F4U Corsair: il muso lunghissimo blu mare, il collimatore Mk 8 con la lastra tonda, cruscotto largo con gli
    angoli tagliati."""
    c = (-0.275, -0.19, -0.095, 0.0, 0.095, 0.19, 0.275)
    a1, a2, a3 = 0.066, -0.032, -0.116
    C = base(
        largo=0.38, bordo=lambda y: -0.29 + 0.095 * passo((y - 0.1) / 0.9), cappa_esp=3.0,
        contorno=[(-0.32, -0.155), (0.32, -0.155), (0.32, 0.01), (0.235, 0.125), (-0.235, 0.125), (-0.32, 0.01)],
        strumenti=[
            (c[1], a1, 0.038, 'altimetro'), (c[2], a1, 0.038, 'velocita'), (c[3], a1, 0.038, 'giro'), (c[4], a1, 0.038, 'orizzonte'), (c[5], a1, 0.036, 'pressione'),
            (c[0], a2, 0.028, 'orologio'), (c[1], a2, 0.034, 'accelerometro'), (c[2], a2, 0.038, 'virata'), (c[3], a2, 0.038, 'salita'), (c[4], a2, 0.036, 'bussola'),
            (c[5], a2, 0.036, 'giri'), (c[6], a2, 0.028, 'teste'),
            (c[0], a3, 0.026, 'idraulica'), (c[1], a3, 0.027, 'ossigeno'), (c[4], a3, 0.030, 'tripla'), (c[5], a3, 0.030, 'olio_t'), (c[6], a3, 0.026, 'benzina'),
        ],
        righe=[dict(punti=[(-0.24, -0.082), (0.24, -0.082)], mat='bianco', chiuso=False, largo=0.002)],
        interruttori=[(-0.105, a3 + 0.005, True, None, 'MASTER'), (-0.065, a3 + 0.005, True, None, 'GUNS'), (-0.025, a3 + 0.005, False, 'rosso', None), (0.03, a3 + 0.005, True, None, 'SIGHT')],
        spie=[(c[0] - 0.012, a1 - 0.012, 'rosso', 0.006), (c[0] + 0.012, a1 - 0.012, 'verde', 0.006), (c[6], a1 - 0.012, 'giallo', 0.006)],
        manopole=[(0.0, -0.14, 0.011, 0.012)],
        targhette=[(c[5], a1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], a2 - 0.047, 'TACHOMETER', 0.0055), (c[0], a1 + 0.012, 'WHEELS', 0.005), (c[6], a1 + 0.012, 'HOOK', 0.005),
                   (0.0, 0.113, 'F4U-1D   CORSAIR', 0.007)],
        viti=[(-0.305, -0.14), (0.305, -0.14), (-0.305, 0.0), (0.305, 0.0), (-0.21, 0.112), (0.21, 0.112)],
        muso_y=4.6, muso_largo=(0.56, 0.62), muso_z=(-0.19, -0.42), muso_cade=0.6, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.2, 0.45, 0.7, 0.9),
        montante_basso=(0.19, 1.04, -0.19), montante_alto=(0.14, 0.72, 0.385), montante=(0.028, 0.042),
        arco=dict(y=0.62, avanti=0.08, z=0.41, esp=0.92, stringe=0.95, spesso=0.02, largo=0.034),
        targa_piantone='FUEL  TANK  SELECTOR', vetro_mezza=0.088, vetro_su=0.088,
    )
    colori(interno=(0.10, 0.155, 0.05), muso=(0.012, 0.025, 0.06), muso_ruvido=0.32)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_tondo(C, 'tondo', corpo=0.04); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def p38():
    """P-38 Lightning: cruscotto largo con gli strumenti doppi dei due motori, il volantino al posto della barra, il
    tettuccio a telai, il muso corto e i due motori ai lati."""
    C = base(
        largo=0.37,
        contorno=[(-0.33, -0.155), (-0.10, -0.155), (-0.10, -0.105), (0.10, -0.105), (0.10, -0.155), (0.33, -0.155), (0.33, 0.09), (0.29, 0.135), (-0.29, 0.135), (-0.33, 0.09)],
        strumenti=[
            (-0.285, R1, 0.026, 'aspirazione'), (-0.21, R1, 0.038, 'velocita'), (-0.115, R1, 0.038, 'giro'), (-0.02, R1, 0.038, 'orizzonte'), (0.075, R1, 0.036, 'salita'),
            (0.17, R1, 0.038, 'pressione2'), (0.265, R1, 0.038, 'giri2'),
            (-0.285, R2, 0.028, 'orologio'), (-0.21, R2, 0.038, 'altimetro'), (-0.115, R2, 0.038, 'virata'), (-0.02, R2, 0.036, 'bussola'), (0.075, R2, 0.032, 'accelerometro'),
            (0.17, R2, 0.036, 'liquido2'), (0.265, R2, 0.036, 'olio2'),
            (-0.27, R3 - 0.005, 0.026, 'ossigeno_p'), (-0.2, R3 - 0.005, 0.026, 'ossigeno'), (-0.135, R3 - 0.005, 0.024, 'idraulica'),
            (0.15, R3 - 0.005, 0.028, 'benzina'), (0.215, R3 - 0.005, 0.028, 'benzina2'), (0.285, R3 - 0.005, 0.024, 'carburatore'),
        ],
        righe=[dict(punti=tondo_rett(0.122, -0.066, 0.315, 0.128, 0.014), mat='bianco', largo=0.002)],
        interruttori=[(-0.06, -0.075, True, None, 'L'), (-0.02, -0.075, True, None, 'IGN'), (0.02, -0.075, True, None, 'R'), (0.06, -0.075, False, 'rosso', None)],
        spie=[(0.075, R2 - 0.05, 'rosso', 0.005), (0.095, R2 - 0.05, 'verde', 0.005)],
        targhette=[(0.2175, 0.121, 'ENGINES   L  -  R', 0.006), (-0.115, R1 - 0.047, 'DIRECTIONAL GYRO', 0.005), (-0.21, 0.125, 'P-38J', 0.008)],
        viti=[(-0.315, -0.14), (0.315, -0.14), (-0.315, 0.075), (0.315, 0.075), (-0.12, -0.14), (0.12, -0.14), (0.0, 0.125)],
        muso_y=2.7, muso_largo=(0.42, 0.24), muso_z=(-0.19, -0.37), muso_cade=0.5, muso_curva=1.4, muso_piatto=2.8, muso_giunti=(0.3, 0.65),
        montante_basso=(0.21, 1.0, -0.19), montante_alto=(0.17, 0.70, 0.34), montante=(0.03, 0.045), traversa_alta=True,
        arco=dict(y=0.60, avanti=0.08, z=0.385, esp=0.42, stringe=0.80, spesso=0.024, largo=0.038),
        telai=[dict(punti=[(sx * 0.17, 0.70, 0.34), (sx * 0.27, 0.66, 0.375)], a=0.028, b=0.04) for sx in (-1, 1)]
              + [dict(punti=[(sx * 0.28, 0.67, 0.375), (sx * 0.30, 0.2, 0.39), (sx * 0.30, -0.4, 0.39)], a=0.03, b=0.03, rif=(0, 0, 1)) for sx in (-1, 1)],
        targa_piantone='FUEL  -  LEFT    RIGHT', vetro_mezza=0.076, vetro_su=0.086,
        leve=((-0.024, 'nero', 0.11, 0.016), (-0.004, 'nero', 0.11, 0.016), (0.02, 'rosso', 0.09, 0.011), (0.034, 'rosso', 0.09, 0.011)),
    )
    colori(interno=(0.12, 0.165, 0.065), muso=(0.105, 0.097, 0.055), muso_ruvido=0.8)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_l3(C); consolle(C); piantone(C)
    volantino(C)
    gondole(C)
    return C


AEREI = {'p51d': p51d, 'p47': p47, 'f4u': f4u, 'p38': p38}



def tbf():
    """TBF Avenger (16/12): cabina larga con il tettuccio lungo, cruscotto a due file, collimatore tondo, il grande muso del Wright Cyclone."""
    c = (-0.30, -0.22, -0.115, 0.0, 0.115, 0.22, 0.30)
    C = base(
        largo=0.40, bordo=lambda y: -0.31 + 0.115 * passo((y - 0.1) / 0.9), cappa_esp=2.2,
        contorno=[(-0.34, -0.155), (-0.09, -0.155), (-0.09, -0.175), (0.09, -0.175), (0.09, -0.155), (0.34, -0.155)]
                 + arco_pts(0.23, 0.03, 0.11, 0, PI / 2) + arco_pts(-0.23, 0.03, 0.11, PI / 2, PI),
        strumenti=[
            (c[1], R1, 0.030, 'orologio'), (c[2], R1, 0.040, 'velocita'), (c[3], R1, 0.040, 'giro'), (c[4], R1, 0.040, 'orizzonte'), (c[5], R1, 0.036, 'pressione'),
            (c[0], R2, 0.027, 'aspirazione'), (c[1], R2, 0.034, 'bussola'), (c[2], R2, 0.040, 'altimetro'), (c[3], R2, 0.040, 'virata'), (c[4], R2, 0.040, 'salita'),
            (c[5], R2, 0.036, 'giri'), (c[6], R2, 0.027, 'teste'),
            (c[0], R3, 0.026, 'ossigeno_p'), (c[1], R3, 0.030, 'idraulica'), (c[2], R3, 0.030, 'accelerometro'), (c[4], R3, 0.034, 'teste'), (c[5], R3, 0.034, 'olio_t'),
            (c[6], R3, 0.027, 'benzina'),
        ],
        interruttori=[(-0.045, R3 + 0.01, True, None, 'IGN'), (0.0, R3 + 0.01, True, None, 'BAT'), (0.045, R3 + 0.01, False, None, 'GEN')],
        spie=[(-0.03, 0.128, 'rosso', 0.005), (0.0, 0.128, 'giallo', 0.005), (0.03, 0.128, 'verde', 0.005), (c[6], R1 - 0.04, 'rosso', 0.006)],
        manopole=[(-0.03, -0.145, 0.011, 0.012), (0.03, -0.145, 0.011, 0.012)],
        targhette=[(c[5], R1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], R2 - 0.047, 'TACHOMETER', 0.0055), (c[6], R2 - 0.037, 'CYL TEMP', 0.005),
                   (c[4], R3 - 0.044, 'CYL HEAD TEMP', 0.005), (c[0] + 0.01, R1 - 0.02, 'TBF-1C\nAVENGER', 0.014)],
        viti=[(-0.32, -0.14), (0.32, -0.14), (-0.32, 0.02), (0.32, 0.02), (-0.16, 0.127), (0.16, 0.127)],
        muso_y=3.0, muso_largo=(0.62, 0.68), muso_z=(-0.19, -0.30), muso_cade=0.62, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.35, 0.72, 0.93),
        montante_basso=(0.23, 1.02, -0.19), montante_alto=(0.165, 0.715, 0.395), montante=(0.028, 0.045),
        arco=dict(y=0.60, avanti=0.10, z=0.43, esp=0.68, stringe=0.92, spesso=0.02, largo=0.034),
        targa_piantone='FUEL  SELECTOR  VALVE', vetro_mezza=0.080,
    )
    colori(interno=(0.09, 0.12, 0.05), muso=(0.07, 0.08, 0.10), muso_ruvido=0.78)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_tondo(C, 'arco', corpo=0.034); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def sbd():
    """SBD Dauntless (16/12): due posti, cruscotto stretto con gli angoli tagliati, collimatore tondo, muso del Cyclone."""
    c = (-0.275, -0.19, -0.095, 0.0, 0.095, 0.19, 0.275)
    a1, a2, a3 = 0.066, -0.032, -0.116
    C = base(
        largo=0.38, bordo=lambda y: -0.29 + 0.095 * passo((y - 0.1) / 0.9), cappa_esp=3.0,
        contorno=[(-0.32, -0.155), (0.32, -0.155), (0.32, 0.01), (0.235, 0.125), (-0.235, 0.125), (-0.32, 0.01)],
        strumenti=[
            (c[1], a1, 0.038, 'altimetro'), (c[2], a1, 0.038, 'velocita'), (c[3], a1, 0.038, 'giro'), (c[4], a1, 0.038, 'orizzonte'), (c[5], a1, 0.036, 'pressione'),
            (c[0], a2, 0.028, 'orologio'), (c[1], a2, 0.034, 'accelerometro'), (c[2], a2, 0.038, 'virata'), (c[3], a2, 0.038, 'salita'), (c[4], a2, 0.036, 'bussola'),
            (c[5], a2, 0.036, 'giri'), (c[6], a2, 0.028, 'teste'),
            (c[0], a3, 0.026, 'idraulica'), (c[1], a3, 0.027, 'ossigeno'), (c[4], a3, 0.030, 'tripla'), (c[5], a3, 0.030, 'olio_t'), (c[6], a3, 0.026, 'benzina'),
        ],
        righe=[dict(punti=[(-0.24, -0.082), (0.24, -0.082)], mat='bianco', chiuso=False, largo=0.002)],
        interruttori=[(-0.105, a3 + 0.005, True, None, 'MASTER'), (-0.065, a3 + 0.005, True, None, 'GUNS'), (-0.025, a3 + 0.005, False, 'rosso', None), (0.03, a3 + 0.005, True, None, 'SIGHT')],
        spie=[(c[0] - 0.012, a1 - 0.012, 'rosso', 0.006), (c[0] + 0.012, a1 - 0.012, 'verde', 0.006), (c[6], a1 - 0.012, 'giallo', 0.006)],
        manopole=[(0.0, -0.14, 0.011, 0.012)],
        targhette=[(c[5], a1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], a2 - 0.047, 'TACHOMETER', 0.0055), (c[0], a1 + 0.012, 'WHEELS', 0.005), (c[6], a1 + 0.012, 'DIVE BRAKES', 0.005),
                   (0.0, 0.113, 'SBD-3   DAUNTLESS', 0.007)],
        viti=[(-0.305, -0.14), (0.305, -0.14), (-0.305, 0.0), (0.305, 0.0), (-0.21, 0.112), (0.21, 0.112)],
        muso_y=3.6, muso_largo=(0.56, 0.62), muso_z=(-0.19, -0.42), muso_cade=0.6, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.2, 0.45, 0.7, 0.9),
        montante_basso=(0.19, 1.04, -0.19), montante_alto=(0.14, 0.72, 0.385), montante=(0.028, 0.042),
        arco=dict(y=0.62, avanti=0.08, z=0.41, esp=0.92, stringe=0.95, spesso=0.02, largo=0.034),
        targa_piantone='FUEL  TANK  SELECTOR', vetro_mezza=0.088, vetro_su=0.088,
    )
    colori(interno=(0.11, 0.14, 0.06), muso=(0.06, 0.07, 0.09), muso_ruvido=0.32)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_tondo(C, 'tondo', corpo=0.04); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def a6m():
    """A6M Zero (16/12): cabina stretta grigio-verde, cruscotto piccolo, collimatore a lastra rettangolare, muso corto scuro."""
    c = (-0.275, -0.19, -0.095, 0.0, 0.095, 0.19, 0.275)
    a1, a2, a3 = 0.066, -0.032, -0.116
    C = base(
        largo=0.33, bordo=lambda y: -0.29 + 0.095 * passo((y - 0.1) / 0.9), cappa_esp=3.0,
        contorno=[(-0.32, -0.155), (0.32, -0.155), (0.32, 0.01), (0.235, 0.125), (-0.235, 0.125), (-0.32, 0.01)],
        strumenti=[
            (c[1], a1, 0.038, 'altimetro'), (c[2], a1, 0.038, 'velocita'), (c[3], a1, 0.038, 'giro'), (c[4], a1, 0.038, 'orizzonte'), (c[5], a1, 0.036, 'pressione'),
            (c[0], a2, 0.028, 'orologio'), (c[1], a2, 0.034, 'accelerometro'), (c[2], a2, 0.038, 'virata'), (c[3], a2, 0.038, 'salita'), (c[4], a2, 0.036, 'bussola'),
            (c[5], a2, 0.036, 'giri'), (c[6], a2, 0.028, 'teste'),
            (c[0], a3, 0.026, 'idraulica'), (c[1], a3, 0.027, 'ossigeno'), (c[4], a3, 0.030, 'tripla'), (c[5], a3, 0.030, 'olio_t'), (c[6], a3, 0.026, 'benzina'),
        ],
        righe=[dict(punti=[(-0.24, -0.082), (0.24, -0.082)], mat='bianco', chiuso=False, largo=0.002)],
        interruttori=[(-0.105, a3 + 0.005, True, None, 'MASTER'), (-0.065, a3 + 0.005, True, None, 'GUNS'), (-0.025, a3 + 0.005, False, 'rosso', None), (0.03, a3 + 0.005, True, None, 'SIGHT')],
        spie=[(c[0] - 0.012, a1 - 0.012, 'rosso', 0.006), (c[0] + 0.012, a1 - 0.012, 'verde', 0.006), (c[6], a1 - 0.012, 'giallo', 0.006)],
        manopole=[(0.0, -0.14, 0.011, 0.012)],
        targhette=[(c[5], a1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], a2 - 0.047, 'TACHOMETER', 0.0055), (c[0], a1 + 0.012, 'GEAR', 0.005), (c[6], a1 + 0.012, 'FLAPS', 0.005),
                   (0.0, 0.113, 'A6M2   ZERO-SEN', 0.007)],
        viti=[(-0.305, -0.14), (0.305, -0.14), (-0.305, 0.0), (0.305, 0.0), (-0.21, 0.112), (0.21, 0.112)],
        muso_y=3.2, muso_largo=(0.56, 0.62), muso_z=(-0.19, -0.42), muso_cade=0.6, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.2, 0.45, 0.7, 0.9),
        montante_basso=(0.19, 1.04, -0.19), montante_alto=(0.14, 0.72, 0.385), montante=(0.028, 0.042),
        arco=dict(y=0.62, avanti=0.08, z=0.41, esp=0.92, stringe=0.95, spesso=0.02, largo=0.034),
        targa_piantone='FUEL  TANK  SELECTOR', vetro_mezza=0.088, vetro_su=0.088,
    )
    colori(interno=(0.16, 0.17, 0.11), muso=(0.02, 0.022, 0.03), muso_ruvido=0.32)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_l3(C); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def jfight():
    """Japanese Fighter (16/12): caccia giapponese con muso lungo, cabina grigio-verde, collimatore a lastra."""
    c = (-0.30, -0.22, -0.115, 0.0, 0.115, 0.22, 0.30)
    C = base(
        largo=0.40, bordo=lambda y: -0.31 + 0.115 * passo((y - 0.1) / 0.9), cappa_esp=2.2,
        contorno=[(-0.34, -0.155), (-0.09, -0.155), (-0.09, -0.175), (0.09, -0.175), (0.09, -0.155), (0.34, -0.155)]
                 + arco_pts(0.23, 0.03, 0.11, 0, PI / 2) + arco_pts(-0.23, 0.03, 0.11, PI / 2, PI),
        strumenti=[
            (c[1], R1, 0.030, 'orologio'), (c[2], R1, 0.040, 'velocita'), (c[3], R1, 0.040, 'giro'), (c[4], R1, 0.040, 'orizzonte'), (c[5], R1, 0.036, 'pressione'),
            (c[0], R2, 0.027, 'aspirazione'), (c[1], R2, 0.034, 'bussola'), (c[2], R2, 0.040, 'altimetro'), (c[3], R2, 0.040, 'virata'), (c[4], R2, 0.040, 'salita'),
            (c[5], R2, 0.036, 'giri'), (c[6], R2, 0.027, 'teste'),
            (c[0], R3, 0.026, 'ossigeno_p'), (c[1], R3, 0.030, 'idraulica'), (c[2], R3, 0.030, 'accelerometro'), (c[4], R3, 0.034, 'teste'), (c[5], R3, 0.034, 'olio_t'),
            (c[6], R3, 0.027, 'benzina'),
        ],
        interruttori=[(-0.045, R3 + 0.01, True, None, 'IGN'), (0.0, R3 + 0.01, True, None, 'BAT'), (0.045, R3 + 0.01, False, None, 'GEN')],
        spie=[(-0.03, 0.128, 'rosso', 0.005), (0.0, 0.128, 'giallo', 0.005), (0.03, 0.128, 'verde', 0.005), (c[6], R1 - 0.04, 'rosso', 0.006)],
        manopole=[(-0.03, -0.145, 0.011, 0.012), (0.03, -0.145, 0.011, 0.012)],
        targhette=[(c[5], R1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], R2 - 0.047, 'TACHOMETER', 0.0055), (c[6], R2 - 0.037, 'CYL TEMP', 0.005),
                   (c[4], R3 - 0.044, 'CYL HEAD TEMP', 0.005), (c[0] + 0.01, R1 - 0.02, 'J-FIGHTER', 0.014)],
        viti=[(-0.32, -0.14), (0.32, -0.14), (-0.32, 0.02), (0.32, 0.02), (-0.16, 0.127), (0.16, 0.127)],
        muso_y=3.0, muso_largo=(0.62, 0.68), muso_z=(-0.19, -0.30), muso_cade=0.62, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.35, 0.72, 0.93),
        montante_basso=(0.23, 1.02, -0.19), montante_alto=(0.165, 0.715, 0.395), montante=(0.028, 0.045),
        arco=dict(y=0.60, avanti=0.10, z=0.43, esp=0.68, stringe=0.92, spesso=0.02, largo=0.034),
        targa_piantone='FUEL  SELECTOR  VALVE', vetro_mezza=0.080,
    )
    colori(interno=(0.15, 0.16, 0.11), muso=(0.03, 0.03, 0.035), muso_ruvido=0.78)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_l3(C); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    return C


def c47():
    """C-47 Skytrain (18/12): cabina larga con il pilota nel seggiolino di sinistra, parabrezza piatto con il montante
    centrale a destra del mirino, soffitto con il pannello degli interruttori, cruscotto verde oliva con gli strumenti
    doppi dei due motori (R-1830), colonnina con manette, eliche e miscele in mezzo, volante, muso liscio e i motori ai lati."""
    eo = 0.40                                        # quanto il pilota sta a sinistra dell'asse
    q = 0.028                                        # raggio degli strumenti dei motori
    S1, S2 = 0.078, -0.032                           # le due file dei sei strumenti di volo
    E1, E2, E3 = 0.092, 0.016, -0.060                # le tre file dei motori
    cs = (-0.158, -0.088, 0.088, 0.158)              # le colonne dei motori: sinistro (due) e destro (due)
    C = base(
        largo=0.70, bordo=lambda y: -0.30 + 0.06 * passo((y - 0.1) / 0.9),
        cappa_y0=0.74, cappa_y1=1.20, cappa_z=-0.180, cappa_sale=-0.03, cappa_esp=7.0, rotolo=0.014,
        pannello_y=0.88, pannello_z=-0.36,
        contorno=tondo_rett(-0.66, -0.20, 0.66, 0.16, 0.018),
        strumenti=[
            (-0.52, S1, 0.038, 'velocita'), (-0.40, S1, 0.038, 'orizzonte'), (-0.28, S1, 0.038, 'altimetro'),
            (-0.52, S2, 0.038, 'virata'), (-0.40, S2, 0.038, 'giro'), (-0.28, S2, 0.038, 'salita'),
            (-0.615, 0.082, 0.020, 'orologio'), (-0.615, 0.010, 0.022, 'aspirazione'),
            (0.28, S1, 0.038, 'velocita'), (0.40, S1, 0.038, 'orizzonte'), (0.52, S1, 0.038, 'altimetro'),
            (0.28, S2, 0.038, 'virata'), (0.40, S2, 0.038, 'bussola'), (0.52, S2, 0.038, 'salita'),
            (0.615, 0.082, 0.020, 'orologio'), (0.615, 0.010, 0.022, 'aspirazione'),
            # i due motori: a sinistra giri e pressione, olio, teste e benzina; a destra la stessa serie (le lancette un po' diverse)
            (cs[0], E1, q, 'giri'), (cs[1], E1, q, 'pressione'), (cs[0], E2, q, 'olio_p'), (cs[1], E2, q, 'olio_t'), (cs[0], E3, q, 'teste'), (cs[1], E3, q, 'benzina'),
            (cs[2], E1, q, 'giriB'), (cs[3], E1, q, 'pressioneB'), (cs[2], E2, q, 'olio_pB'), (cs[3], E2, q, 'olio_tB'), (cs[2], E3, q, 'testeB'), (cs[3], E3, q, 'benzinaB'),
            (0.0, 0.070, 0.026, 'carburatore2'), (0.0, -0.005, 0.026, 'olio_t2'),
            (-0.50, -0.125, 0.026, 'idraulica'), (-0.41, -0.125, 0.022, 'ossigeno_p'), (-0.33, -0.125, 0.022, 'amperometro'),
            (0.33, -0.125, 0.022, 'pressione_b'), (0.42, -0.125, 0.026, 'idraulica'), (0.51, -0.125, 0.022, 'ossigeno_p'),
        ],
        righe=[dict(punti=tondo_rett(-0.585, -0.092, -0.215, 0.125, 0.014), mat='bianco', largo=0.0018),
               dict(punti=tondo_rett(0.215, -0.092, 0.585, 0.125, 0.014), mat='bianco', largo=0.0018),
               dict(punti=tondo_rett(-0.205, -0.098, 0.205, 0.125, 0.014), mat='giallo', largo=0.0018)],
        interruttori=[(-0.17, -0.150, True, None, 'L MAG'), (-0.12, -0.150, True, None, 'R MAG'), (0.12, -0.150, True, None, 'L MAG'), (0.17, -0.150, True, None, 'R MAG'),
                      (-0.06, -0.150, False, 'rosso', None), (0.06, -0.150, False, 'rosso', None), (0.0, -0.150, True, None, 'BAT')],
        spie=[(-0.035, -0.060, 'rosso', 0.005), (0.035, -0.060, 'verde', 0.005), (-0.035, -0.035, 'giallo', 0.005), (0.035, -0.035, 'verde', 0.005)],
        manopole=[(-0.62, -0.150, 0.011, 0.012), (0.62, -0.150, 0.011, 0.012)],
        targhette=[(-0.123, 0.141, 'LEFT  ENGINE', 0.0065), (0.123, 0.141, 'RIGHT  ENGINE', 0.0065), (0.0, 0.141, 'C-47', 0.0075),
                   (cs[0], E1 - 0.04, 'TACH', 0.0045), (cs[1], E1 - 0.04, 'MAN PRESS', 0.0045), (cs[2], E1 - 0.04, 'TACH', 0.0045), (cs[3], E1 - 0.04, 'MAN PRESS', 0.0045),
                   (-0.40, 0.131, 'PILOT', 0.005), (0.40, 0.131, 'COPILOT', 0.005)],
        viti=[(-0.64, -0.18), (0.64, -0.18), (-0.64, 0.14), (0.64, 0.14), (-0.20, 0.145), (0.20, 0.145), (-0.20, -0.18), (0.20, -0.18)],
        muso_y=3.3, muso_largo=(0.62, 0.34), muso_z=(-0.125, -0.34), muso_cade=0.25, muso_curva=1.2, muso_piatto=3.2, muso_giunti=(0.35, 0.62),
        montante_basso=(0.67, 1.22, -0.11), montante_alto=(0.62, 1.04, 0.50), montante=(0.05, 0.06), traversa_alta=True,
        arco=dict(y=-0.25, avanti=0.30, z=0.55, esp=0.40, stringe=1.0, spesso=0.05, largo=0.06),
        telai=[
            dict(punti=[(0.0, 1.23, -0.11), (0.0, 1.06, 0.50)], a=0.055, b=0.06, rif=(0, 1, 0.3)),                    # il montante centrale
            dict(punti=[(0.34, 1.22, -0.11), (0.32, 1.05, 0.50)], a=0.04, b=0.05, rif=(0, 1, 0.3)),                   # e uno a destra
            dict(punti=[(-0.67, 1.22, 0.19), (0.67, 1.22, 0.19)], a=0.035, b=0.04, rif=(0, 0, 1)),                    # la traversa dei pannelli alti
        ] + [dict(punti=[(sx * 0.696, 0.62, -0.26), (sx * 0.69, 0.60, 0.42)], a=0.045, b=0.05, rif=(1, 0, 0)) for sx in (-1, 1)]
          + [dict(punti=[(sx * 0.69, 0.30, 0.40), (sx * 0.685, 0.62, 0.42), (sx * 0.65, 1.04, 0.48)], a=0.045, b=0.045, rif=(0, 0, 1)) for sx in (-1, 1)]
          + [dict(punti=[(sx * 0.69, 0.05, -0.06), (sx * 0.695, 0.62, -0.06)], a=0.03, b=0.03, rif=(0, 0, 1)) for sx in (-1, 1)],
    )
    C.update(pedaliera_vista=True, paratia_giu=-0.56, muro_y=1.55)        # (18/12) il vano dei piedi aperto, vedi pedaliera()
    colori(interno=(0.115, 0.135, 0.065), palpebra=(0.016, 0.017, 0.012), telaio=(0.045, 0.055, 0.028), muso=(0.062, 0.066, 0.030), muso_ruvido=0.7)
    M['cruscotto'] = materiale('cruscotto', (0.045, 0.052, 0.026), 0.62, rilievo=0.35, grana=900, varia=0.35, macchie=14, sporco=0.5)
    M['azzurro'] = materiale('azzurro', (0.03, 0.08, 0.30), 0.45)
    fianchi(C); cappa(C); parabrezza(C); cruscotto(C); consolle_bimotore(C)
    muso_fusoliera(C, 1.0, 3.3, (0.62, 0.30), (-0.20, -0.34), (0.55, 0.32))
    tetto(C, 0.30, 1.06, 0.55, 0.40)
    pannello_alto(C, (0.0, 0.62, 0.500), (0.17, 0.20), [
        (0.15, [(-0.11, True, 'L'), (-0.055, True, 'IGN'), (0.0, False, 'BAT'), (0.055, True, 'IGN'), (0.11, True, 'R')]),
        (0.045, [(-0.11, True, 'PUMP'), (-0.055, False, 'HEAT'), (0.0, True, 'LAND'), (0.055, False, 'NAV'), (0.11, True, 'PUMP')]),
        (-0.06, [(-0.11, False, 'INST'), (-0.055, True, 'CABIN'), (0.0, True, 'PITOT'), (0.055, False, 'ANTI'), (0.11, True, 'DOME')]),
    ], targa=[(0.0, 0.195, 'OVERHEAD', 0.006), (0.0, -0.145, 'ENGINE  START  -  LIGHTS', 0.0055)])
    volante(C, (-eo, 0.48, -0.46))
    piedistallo(C, 0.0, 0.60, -0.52)
    pedaliera(C, x=0.21, cx=-eo, y=1.0, z=-0.74, grande=True)
    luce_vano((0.0, 0.55, -0.40), energia=5.0, lato=0.9)
    gondola_g(C, 3.2, -1.05, 0.60, -0.8, 2.9, ogiva=0.30)
    ala_piana(C, 0.70, 7.0, -1.75, 0.45, 3.4)
    riempimento((0.0, 0.30, -0.10), energia=4.0)
    sposta_occhio(eo)
    return C


def muso_vetri():
    """I telai del muso di vetro del G4M (cinque correnti e tre cerchi che si stringono verso la punta, lontana e bassa):
    la groppa del muso scende piano davanti al parabrezza e si vede appena sopra il cruscotto."""
    def pt(t, x0):
        return (x0 * (1 - t) ** 0.9, 1.17 + 2.43 * t, -0.17 - 0.17 * t ** 0.8)
    r = [dict(punti=[pt(t / 12, x0) for t in range(13)], a=0.018, b=0.018, rif=(0, 0, 1)) for x0 in (-0.52, -0.26, 0.0, 0.26, 0.52)]
    for t in (0.22, 0.46, 0.72):
        r.append(dict(punti=[pt(t, -0.52 + 1.04 * i / 10) for i in range(11)], a=0.018, b=0.018, rif=(0, 1, 0)))
    return r


def g3m():
    """Mitsubishi G4M «Betty» (18/12; nel gioco l'id è g3m): la serra di vetro in alto davanti, il pilota a sinistra, il
    parabrezza a pannelli piani con molti telai e il montante centrale a destra del mirino, il volante, due serie di strumenti
    dei motori con le targhette giapponesi e inglesi, la colonnina con le manette in mezzo, il cruscotto verde-grigio opaco,
    l'interno verde chiaro «amber-gray». Il muso è un lungo vetro (solo i telai) che scende; le gondole stanno ai lati. [DA VERIFICARE:
    la disposizione degli strumenti e le scritte giapponesi sono plausibili, non copiate da un aereo vero.]"""
    eo = 0.30
    q = 0.026
    S1, S2 = 0.045, -0.050
    E1, E2, E3 = 0.060, -0.005, -0.070
    cs = (-0.100, -0.035, 0.090, 0.155)
    C = base(
        largo=0.56, bordo=lambda y: -0.28 + 0.05 * passo((y - 0.1) / 0.9),
        cappa_y0=0.66, cappa_y1=1.10, cappa_z=-0.150, cappa_sale=-0.03, cappa_esp=6.0, rotolo=0.012,
        pannello_y=0.78, pannello_z=-0.32,
        contorno=tondo_rett(-0.52, -0.175, 0.52, 0.125, 0.016),
        strumenti=[
            (-0.405, S1, 0.036, 'velocita_j'), (-0.30, S1, 0.036, 'orizzonte'), (-0.195, S1, 0.036, 'altimetro_j'),
            (-0.405, S2, 0.036, 'virata'), (-0.30, S2, 0.036, 'giro'), (-0.195, S2, 0.036, 'salita_j'),
            (-0.485, 0.085, 0.020, 'orologio'), (-0.485, 0.015, 0.024, 'bussola'),
            (-0.485, -0.060, 0.022, 'aspirazione'),
            # i due motori: a sinistra una serie (giri, pressione, olio, olio caldo, teste, benzina), a destra la stessa
            (cs[0], E1, q, 'giri_j'), (cs[1], E1, q, 'pressione_j'), (cs[0], E2, q, 'olio_p_j'), (cs[1], E2, q, 'olio_t_j'), (cs[0], E3, q, 'teste'), (cs[1], E3, q, 'benzina'),
            (cs[2], E1, q, 'giriB_j'), (cs[3], E1, q, 'pressioneB_j'), (cs[2], E2, q, 'olio_pB_j'), (cs[3], E2, q, 'olio_tB_j'), (cs[2], E3, q, 'testeB'), (cs[3], E3, q, 'benzinaB'),
            (0.027, 0.040, 0.022, 'carburatore2'),
            (0.25, S1, 0.034, 'velocita'), (0.35, S1, 0.034, 'altimetro'), (0.45, S1, 0.034, 'salita'),
            (0.25, S2, 0.034, 'virata'), (0.35, S2, 0.034, 'orizzonte'), (0.45, S2, 0.034, 'giro'),
            (-0.43, -0.125, 0.022, 'idraulica'), (-0.35, -0.125, 0.020, 'ossigeno_p'), (0.38, -0.125, 0.022, 'amperometro'), (0.46, -0.125, 0.020, 'pressione_b'),
        ],
        righe=[dict(punti=tondo_rett(-0.455, -0.090, -0.150, 0.100, 0.012), mat='bianco', largo=0.0016)],
        interruttori=[(-0.10, -0.140, True, None, '左'), (-0.05, -0.140, True, None, '右'), (0.05, -0.140, True, None, 'L'), (0.10, -0.140, True, None, 'R'),
                      (0.0, -0.140, False, 'rosso', None), (-0.20, -0.145, True, None, None), (-0.25, -0.145, False, None, None)],
        spie=[(-0.03, -0.095, 'rosso', 0.005), (0.03, -0.095, 'verde', 0.005), (0.0, 0.098, 'giallo', 0.005)],
        manopole=[(-0.49, -0.140, 0.011, 0.012), (0.49, -0.140, 0.011, 0.012)],
        targhette=[(-0.068, 0.104, '左発動機  L ENG', 0.0062), (0.123, 0.104, '右発動機  R ENG', 0.0062), (0.027, 0.104, 'G4M', 0.007),
                   (-0.30, 0.104, '一式陸攻', 0.0075), (0.35, 0.104, 'NO.2  INSTRUMENTS', 0.0048), (-0.30, -0.100, 'GYRO', 0.0045),
                   (-0.485, 0.052, 'TIME', 0.004), (0.027, 0.010, 'CARB', 0.004)],
        viti=[(-0.50, -0.155), (0.50, -0.155), (-0.50, 0.105), (0.50, 0.105), (-0.17, 0.107), (0.17, 0.107), (-0.17, -0.155), (0.17, -0.155)],
        muso_y=2.0, muso_largo=(0.40, 0.18), muso_z=(-0.30, -0.45), muso_cade=0.3, muso_curva=1.2, muso_piatto=3.0, muso_giunti=(0.5,),
        montante_basso=(0.56, 1.16, -0.16), montante_alto=(0.50, 1.00, 0.38), montante=(0.04, 0.05), traversa_alta=True,
        arco=dict(y=-0.25, avanti=0.25, z=0.41, esp=0.5, stringe=1.0, spesso=0.045, largo=0.05),
        telai=[
            dict(punti=[(0.0, 1.17, -0.16), (0.0, 1.01, 0.38)], a=0.045, b=0.05, rif=(0, 1, 0.3)),                    # il montante centrale
            dict(punti=[(0.28, 1.16, -0.16), (0.26, 1.00, 0.38)], a=0.035, b=0.045, rif=(0, 1, 0.3)),                 # un montante a destra
            dict(punti=[(-0.56, 1.16, 0.17), (0.0, 1.17, 0.17), (0.56, 1.16, 0.17)], a=0.03, b=0.04, rif=(0, 0, 1)),  # la traversa dei pannelli alti
        ] + [dict(punti=[(sx * 0.558, 0.64, -0.24), (sx * 0.55, 0.62, 0.30)], a=0.032, b=0.04, rif=(1, 0, 0)) for sx in (-1, 1)]
          + [dict(punti=[(sx * 0.55, 0.40, -0.24), (sx * 0.54, 0.38, 0.30)], a=0.03, b=0.035, rif=(1, 0, 0)) for sx in (-1, 1)]
          + [dict(punti=[(sx * 0.55, 0.30, 0.29), (sx * 0.55, 0.62, 0.30), (sx * 0.50, 1.00, 0.36)], a=0.04, b=0.04, rif=(0, 0, 1)) for sx in (-1, 1)]
          + muso_vetri(),
    )
    C.update(pedaliera_vista=True, paratia_giu=-0.50, muro_y=1.50)        # (18/12) il vano dei piedi aperto, vedi pedaliera()
    colori(interno=(0.215, 0.215, 0.125), palpebra=(0.014, 0.015, 0.014), telaio=(0.105, 0.11, 0.07), muso=(0.045, 0.075, 0.036), muso_ruvido=0.62)
    M['cruscotto'] = materiale('cruscotto', (0.034, 0.044, 0.037), 0.72, rilievo=0.35, grana=900, varia=0.3, macchie=14, sporco=0.5)
    M['azzurro'] = materiale('azzurro', (0.03, 0.08, 0.30), 0.45)
    fianchi(C); cappa(C); parabrezza(C); cruscotto(C); consolle_bimotore(C)
    serra_tetto(C, (0.50, 0.78), (-0.5, 0.0, 0.5), 0.40, 0.28, 0.30, 1.0, a=0.03, b=0.032)
    volante(C, (-eo, 0.46, -0.43), r=0.15)
    piedistallo(C, 0.0, 0.56, -0.46, largo=0.17)
    pedaliera(C, x=0.19, cx=-eo, y=0.95, z=-0.70, grande=True)
    luce_vano((0.0, 0.55, -0.40), energia=5.0, lato=0.9)
    gondola_g(C, 3.6, -0.95, 0.52, -0.5, 3.2, ogiva=0.28)
    ala_piana(C, 0.60, 7.0, -1.35, 0.45, 3.2)
    riempimento((0.0, 0.30, -0.10), energia=4.0)
    sposta_occhio(eo)
    return C


# =====================================================================================================================
# (18/12, Davide: «visuali di plancia che lasciano spazio vuoto sotto la cloche») il vano dei piedi in vista: F6F e B-25
# =====================================================================================================================
def luce_vano(pos, energia=6.0, lato=0.6, rot=(0, 0, 0)):
    """Una luce morbida sul vano dei piedi, che altrimenti resta nel buio sotto il cruscotto (guarda in basso di base)."""
    l = bpy.data.lights.new('luce_vano', 'AREA')
    l.energy = energia
    l.size = lato
    l.color = (1.0, 0.93, 0.82)
    ob = bpy.data.objects.new('luce_vano', l)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = pos
    ob.rotation_euler = rot


def pedaliera(C, x=0.215, y=0.94, z=-0.74, pavimento_z=-0.945, muro_y=None, larghezza=None, grande=False, cx=0.0):
    """Il vano dei piedi sotto il cruscotto, aperto e illuminato: il pavimento di lamiera con le nervature che sale verso la
    paratia di fuoco, due pedali con la punta a staffa e il tacco, i bracci, la barra di compensazione, tubi e cavi lungo la
    paratia. Sulla barra (o sul volante) in basso non resta più il muro vuoto. Misure in metri dagli occhi del pilota (x a destra,
    y avanti, z in alto). `grande`: bimotori, pedali più larghi."""
    xs = larghezza or C['largo'] * 1.01
    muro_y = muro_y or C.get('muro_y', 1.45)
    yp = C['pannello_y']
    M['pavimento'] = materiale('pavimento', (0.075, 0.095, 0.045), 0.55, 0.25, rilievo=0.5, grana=180, varia=0.3, macchie=12, sporco=0.7)
    M['lamiera_vano'] = materiale('lamiera_vano', (0.15, 0.19, 0.09), 0.6, 0.15, rilievo=0.25, grana=500, varia=0.25, macchie=10, sporco=0.8)
    # il pavimento: dal fondo (pavimento_z) sotto il pilota sale piano verso la paratia di fuoco
    def fn(u, v):
        yy = yp + 0.02 + (muro_y - yp - 0.02) * v
        zz = pavimento_z + (z + 0.20 - pavimento_z) * passo(max(0.0, (v - 0.35) / 0.65))
        return (-xs + 2 * xs * u, yy, zz)
    superficie('vano_pavimento', fn, 14, 18, M['pavimento'], spesso=0.012, liscia=False)
    # nervature trasversali e due longheroni
    for k in range(7):
        v = 0.08 + 0.13 * k
        spazza('nervatura', [fn(i / 14, v) for i in range(15)], 0.022, 0.016, M['lamiera_vano'], rif=(0, 0, 1), smusso=0.003)
    for sx in (-0.58, 0.58):
        spazza('longherone', [fn((sx + 1) / 2, k / 10) for k in range(11)], 0.04, 0.02, M['lamiera_vano'], rif=(0, 0, 1), smusso=0.003)
    # la paratia di fuoco, vista dal basso: lamiera con tre fasci di cavi e un serbatoio dell'olio idraulico
    for cx in (-0.30, -0.08, 0.20):
        tubo('cavi_paratia', [(cx + 0.02 * math.sin(i), muro_y - 0.03, z + 0.30 - 0.06 * i) for i in range(6)], 0.014, M['gomma'])
    cilindro('serbatoio_idr', (-0.30 * xs / 0.4, muro_y - 0.08, z + 0.06), 0.06, 0.16, M['acciaio'], 'Z', 24, smusso=0.004)
    # i pedali
    k = 1.5 if grande else 1.25
    for s in (-1, 1):
        px = cx + s * x * (1.15 if grande else 1.0)
        e = vuoto('pedale', (px, y, z), (-0.55, 0, 0))
        scatola('pedale_piastra', (0, 0, 0.0), (0.095 * k, 0.014, 0.125 * k), M['acciaio'], 0.004, padre=e)
        for t in range(4):       # i tacchetti antiscivolo
            scatola('pedale_tacchetto', (0, -0.009, -0.045 * k + 0.03 * t * k), (0.085 * k, 0.006, 0.008), M['nero'], 0.0015, padre=e)
        scatola('pedale_tacco', (0, -0.03, -0.07 * k), (0.07 * k, 0.05, 0.012), M['acciaio'], 0.003, padre=e)
        tubo('pedale_staffa', [(-0.045 * k, -0.01, 0.062 * k), (-0.045 * k, -0.035, 0.07 * k), (0.045 * k, -0.035, 0.07 * k), (0.045 * k, -0.01, 0.062 * k)], 0.005, M['acciaio'], padre=e, n=8)
        # il braccio che scende a una cerniera nel pavimento e il cilindro del freno
        spazza('pedale_braccio', [(px, y + 0.02, z - 0.04), (px, y + 0.06, z - 0.14), (px, y + 0.10, z - 0.24)], 0.026, 0.022, M['acciaio'], rif=(1, 0, 0), smusso=0.004)
        cilindro('pedale_cerniera', (px, y + 0.10, z - 0.25), 0.017, 0.09, M['acciaio'], 'X', 16, smusso=0.003)
        cilindro('pedale_freno', (px + s * 0.05, y + 0.07, z - 0.12), 0.013, 0.12, M['alluminio'], 'Z', 14, smusso=0.003, rot=(0.5, 0, 0))
    # la barra che lega i due pedali alla paratia, e un cavo di comando per lato
    spazza('pedale_barra', [(cx - x - 0.05, y + 0.12, z - 0.25), (cx + x + 0.05, y + 0.12, z - 0.25)], 0.014, 0.014, M['acciaio'], rif=(0, 0, 1), smusso=0.003)
    for s in (-1, 1):
        tubo('cavo_timone', [(cx + s * (x + 0.03), y + 0.1, z - 0.22), (s * (xs * 0.82), y + 0.25, z - 0.20), (s * (xs * 0.82), muro_y - 0.05, z - 0.10)], 0.005, M['acciaio'])
    # la ghiera di gomma dove la barra attraversa il pavimento (si vede appena, in fondo all'immagine)
    return M['pavimento']


def f6f():
    """F6F Hellcat (18/12, al posto della copia del Corsair): vetro piatto antiproiettile in mezzo con due montanti ai lati e due
    montanti laterali, il tettuccio basso e largo a telaio quasi rettangolare, il cruscotto a due piani con la gobba in mezzo,
    il collimatore Mk 8, il muso blu mare più corto del Corsair, e sotto il cruscotto il vano dei piedi con la pedaliera in vista. Il
    cruscotto e i quadranti sono disegnati da noi su una disposizione plausibile [DA VERIFICARE con una fotografia vera]."""
    c = (-0.285, -0.19, -0.095, 0.0, 0.095, 0.19, 0.285)
    a1, a2, a3 = 0.074, -0.026, -0.110
    C = base(
        largo=0.40, bordo=lambda y: -0.30 + 0.10 * passo((y - 0.1) / 0.9), cappa_esp=2.5,
        contorno=[(-0.335, -0.158), (0.335, -0.158), (0.335, 0.045), (0.295, 0.126), (0.105, 0.126), (0.105, 0.150), (-0.105, 0.150), (-0.105, 0.126), (-0.295, 0.126), (-0.335, 0.045)],
        strumenti=[
            (c[0], a1, 0.027, 'aspirazione'), (c[1], a1, 0.038, 'velocita'), (c[2], a1, 0.040, 'orizzonte'), (c[3], a1, 0.040, 'giro'), (c[4], a1, 0.038, 'altimetro'),
            (c[5], a1, 0.036, 'pressione'), (c[6], a1, 0.028, 'carburatore'),
            (c[0], a2, 0.028, 'orologio'), (c[1], a2, 0.034, 'bussola'), (c[2], a2, 0.038, 'virata'), (c[3], a2, 0.038, 'salita'), (c[4], a2, 0.034, 'accelerometro'),
            (c[5], a2, 0.036, 'giri'), (c[6], a2, 0.028, 'teste'),
            (c[0], a3, 0.026, 'idraulica'), (c[1], a3, 0.027, 'ossigeno'), (c[2], a3, 0.030, 'olio_t'), (c[4], a3, 0.030, 'tripla'), (c[5], a3, 0.030, 'liquido'), (c[6], a3, 0.026, 'benzina'),
        ],
        righe=[dict(punti=[(-0.255, -0.080), (0.255, -0.080)], mat='bianco', chiuso=False, largo=0.002)],
        interruttori=[(-0.06, a3 + 0.004, True, None, 'MASTER'), (-0.02, a3 + 0.004, True, None, 'GUNS'), (0.02, a3 + 0.004, False, 'rosso', None), (0.06, a3 + 0.004, True, None, 'SIGHT')],
        spie=[(c[0] - 0.012, a1 - 0.012, 'rosso', 0.006), (c[0] + 0.012, a1 - 0.012, 'verde', 0.006), (c[6], a1 - 0.012, 'giallo', 0.006), (-0.05, 0.138, 'verde', 0.005)],
        manopole=[(0.0, -0.140, 0.011, 0.012), (-0.30, -0.140, 0.010, 0.011)],
        targhette=[(c[5], a1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[5], a2 - 0.047, 'TACHOMETER', 0.0055), (c[0], a1 + 0.012, 'WHEELS', 0.005), (c[6], a1 + 0.012, 'HOOK', 0.005),
                   (0.0, 0.140, 'F6F-3   HELLCAT', 0.0075)],
        viti=[(-0.315, -0.14), (0.315, -0.14), (-0.315, 0.02), (0.315, 0.02), (-0.20, 0.112), (0.20, 0.112)],
        muso_y=3.4, muso_largo=(0.56, 0.64), muso_z=(-0.19, -0.38), muso_cade=0.58, muso_curva=1.0, muso_piatto=2.4, muso_giunti=(0.25, 0.55, 0.85),
        # il vetro piatto in mezzo (montanti ai lati, traversa in alto) e due montanti più fuori, il tettuccio basso e quasi quadrato
        montante_basso=(0.15, 1.04, -0.19), montante_alto=(0.135, 0.73, 0.33), montante=(0.030, 0.044), traversa_alta=True,
        arco=dict(y=0.60, avanti=0.10, z=0.385, esp=0.56, stringe=0.97, spesso=0.02, largo=0.036),
        telai=[dict(punti=[(sx * 0.31, 1.00, -0.17), (sx * 0.29, 0.70, 0.32)], a=0.026, b=0.036, rif=(0, 1, 0.3)) for sx in (-1, 1)]
              + [dict(punti=[(-0.15, 0.95, -0.10), (0.15, 0.95, -0.10)], a=0.020, b=0.026, rif=(0, 0, 1))],
        targa_piantone='FUEL  TANK  SELECTOR', vetro_mezza=0.086, vetro_su=0.088,
        pedaliera_vista=True, paratia_giu=-0.50, muro_y=1.50,
    )
    colori(interno=(0.12, 0.16, 0.06), muso=(0.010, 0.022, 0.055), muso_ruvido=0.30)
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_tondo(C, 'tondo', corpo=0.038); consolle(C); piantone(C)
    barra(C, cima=(0, 0.46, -0.43), base=(0, 0.56, -0.9))
    pedaliera(C)
    luce_vano((0.0, 0.55, -0.40), energia=5.0, lato=0.7)
    return C


def vetri_muso_b25():
    """I telai del muso di vetro del B-25 (corto: cinque correnti e due cerchi che si stringono verso la punta, vicina e bassa)."""
    def pt(t, x0):
        return (x0 * (1 - t) ** 0.8, 1.16 + 1.30 * t, -0.19 - 0.20 * t ** 0.8)
    r = [dict(punti=[pt(t / 10, x0) for t in range(11)], a=0.02, b=0.02, rif=(0, 0, 1)) for x0 in (-0.50, -0.25, 0.0, 0.25, 0.50)]
    for t in (0.30, 0.62):
        r.append(dict(punti=[pt(t, -0.50 + 1.0 * i / 10) for i in range(11)], a=0.02, b=0.02, rif=(0, 1, 0)))
    return r


def b25():
    """B-25 Mitchell (18/12, al posto della copia della cabina del Corsair e del TBF): bimotore con il pilota nel seggiolino di
    sinistra, parabrezza a pannelli piani con il montante centrale a destra del mirino, tetto pieno col pannello alto, cruscotto
    nero con i due gruppi dei motori in mezzo, la colonnina con manette, eliche e miscele, il volante a corna aperte, il
    muso di vetro corto, le gondole dei motori ai lati e sotto il cruscotto il vano dei piedi con la pedaliera. Interno verde
    cromato [DA VERIFICARE: la disposizione degli strumenti è plausibile, non copiata da un B-25 vero]."""
    eo = 0.36
    q = 0.027
    S1, S2 = 0.074, -0.030
    E1, E2, E3 = 0.088, 0.014, -0.058
    cs = (-0.150, -0.085, 0.085, 0.150)
    C = base(
        largo=0.64, bordo=lambda y: -0.30 + 0.06 * passo((y - 0.1) / 0.9),
        cappa_y0=0.72, cappa_y1=1.16, cappa_z=-0.170, cappa_sale=-0.03, cappa_esp=7.0, rotolo=0.014,
        pannello_y=0.86, pannello_z=-0.34,
        contorno=tondo_rett(-0.60, -0.19, 0.60, 0.15, 0.018),
        strumenti=[
            (-0.50, S1, 0.037, 'velocita'), (-0.385, S1, 0.037, 'orizzonte'), (-0.27, S1, 0.037, 'altimetro'),
            (-0.50, S2, 0.037, 'virata'), (-0.385, S2, 0.037, 'giro'), (-0.27, S2, 0.037, 'salita'),
            (-0.57, 0.075, 0.020, 'orologio'), (-0.57, 0.005, 0.022, 'aspirazione'),
            (0.27, S1, 0.037, 'velocita'), (0.385, S1, 0.037, 'altimetro'), (0.50, S1, 0.037, 'orizzonte'),
            (0.27, S2, 0.037, 'salita'), (0.385, S2, 0.037, 'bussola'), (0.50, S2, 0.037, 'virata'),
            (0.57, 0.075, 0.020, 'orologio'), (0.57, 0.005, 0.022, 'aspirazione'),
            (cs[0], E1, q, 'giri'), (cs[1], E1, q, 'pressione'), (cs[0], E2, q, 'olio_p'), (cs[1], E2, q, 'olio_t'), (cs[0], E3, q, 'teste'), (cs[1], E3, q, 'benzina'),
            (cs[2], E1, q, 'giriB'), (cs[3], E1, q, 'pressioneB'), (cs[2], E2, q, 'olio_pB'), (cs[3], E2, q, 'olio_tB'), (cs[2], E3, q, 'testeB'), (cs[3], E3, q, 'benzinaB'),
            (0.0, 0.066, 0.024, 'carburatore2'), (0.0, -0.004, 0.024, 'olio_t2'), (0.0, -0.074, 0.024, 'amperometro'),
            (-0.47, -0.125, 0.024, 'idraulica'), (-0.39, -0.125, 0.020, 'ossigeno_p'), (-0.31, -0.125, 0.020, 'amperometro'),
            (0.31, -0.125, 0.020, 'pressione_b'), (0.39, -0.125, 0.024, 'idraulica'), (0.47, -0.125, 0.020, 'ossigeno_p'),
        ],
        righe=[dict(punti=tondo_rett(-0.545, -0.090, -0.215, 0.115, 0.014), mat='bianco', largo=0.0018),
               dict(punti=tondo_rett(0.215, -0.090, 0.545, 0.115, 0.014), mat='bianco', largo=0.0018),
               dict(punti=tondo_rett(-0.205, -0.098, 0.205, 0.115, 0.014), mat='giallo', largo=0.0018)],
        interruttori=[(-0.17, -0.148, True, None, 'L MAG'), (-0.12, -0.148, True, None, 'R MAG'), (0.12, -0.148, True, None, 'L MAG'), (0.17, -0.148, True, None, 'R MAG'),
                      (-0.06, -0.148, False, 'rosso', None), (0.06, -0.148, False, 'rosso', None), (0.0, -0.148, True, None, 'BAT')],
        spie=[(-0.035, -0.038, 'rosso', 0.005), (0.035, -0.038, 'verde', 0.005), (-0.035, -0.105, 'giallo', 0.005), (0.035, -0.105, 'verde', 0.005)],
        manopole=[(-0.575, -0.148, 0.011, 0.012), (0.575, -0.148, 0.011, 0.012)],
        targhette=[(-0.118, 0.131, 'LEFT  ENGINE', 0.0065), (0.118, 0.131, 'RIGHT  ENGINE', 0.0065), (0.0, 0.131, 'B-25J', 0.0075),
                   (cs[0], E1 - 0.04, 'TACH', 0.0045), (cs[1], E1 - 0.04, 'MAN PRESS', 0.0045), (cs[2], E1 - 0.04, 'TACH', 0.0045), (cs[3], E1 - 0.04, 'MAN PRESS', 0.0045),
                   (-0.385, 0.121, 'PILOT', 0.005), (0.385, 0.121, 'CO-PILOT', 0.005)],
        viti=[(-0.58, -0.17), (0.58, -0.17), (-0.58, 0.13), (0.58, 0.13), (-0.20, 0.135), (0.20, 0.135), (-0.20, -0.17), (0.20, -0.17)],
        muso_y=2.3, muso_largo=(0.60, 0.30), muso_z=(-0.18, -0.30), muso_cade=0.25, muso_curva=1.2, muso_piatto=3.2, muso_giunti=(0.35, 0.62),
        montante_basso=(0.62, 1.18, -0.11), montante_alto=(0.57, 1.02, 0.46), montante=(0.048, 0.058), traversa_alta=True,
        arco=dict(y=-0.25, avanti=0.28, z=0.50, esp=0.42, stringe=1.0, spesso=0.05, largo=0.06),
        telai=[
            dict(punti=[(0.0, 1.19, -0.11), (0.0, 1.03, 0.46)], a=0.052, b=0.058, rif=(0, 1, 0.3)),                  # il montante centrale
            dict(punti=[(-0.31, 1.18, -0.11), (-0.29, 1.025, 0.46)], a=0.036, b=0.046, rif=(0, 1, 0.3)),              # uno a sinistra
            dict(punti=[(0.31, 1.18, -0.11), (0.29, 1.025, 0.46)], a=0.036, b=0.046, rif=(0, 1, 0.3)),                # e uno a destra
            dict(punti=[(-0.63, 1.19, 0.16), (0.63, 1.19, 0.16)], a=0.03, b=0.04, rif=(0, 0, 1)),                     # la traversa dei pannelli alti
        ] + [dict(punti=[(sx * 0.636, 0.62, -0.26), (sx * 0.63, 0.60, 0.40)], a=0.042, b=0.048, rif=(1, 0, 0)) for sx in (-1, 1)]
          + [dict(punti=[(sx * 0.63, 0.30, 0.38), (sx * 0.625, 0.62, 0.40), (sx * 0.60, 1.03, 0.46)], a=0.042, b=0.042, rif=(0, 0, 1)) for sx in (-1, 1)]
          + vetri_muso_b25(),
        pedaliera_vista=True, paratia_giu=-0.56, muro_y=1.55,
    )
    colori(interno=(0.20, 0.205, 0.075), palpebra=(0.014, 0.015, 0.012), telaio=(0.075, 0.08, 0.04), muso=(0.060, 0.064, 0.034), muso_ruvido=0.7)
    M['cruscotto'] = materiale('cruscotto', (0.012, 0.013, 0.013), 0.6, rilievo=0.35, grana=900, varia=0.35, macchie=14, sporco=0.5)
    M['azzurro'] = materiale('azzurro', (0.03, 0.08, 0.30), 0.45)
    fianchi(C); cappa(C); parabrezza(C); cruscotto(C); consolle_bimotore(C)
    muso_fusoliera(C, 1.0, 2.3, (0.60, 0.30), (-0.18, -0.30), (0.50, 0.30))
    tetto(C, 0.30, 1.04, 0.52, 0.38)
    pannello_alto(C, (0.0, 0.62, 0.480), (0.17, 0.20), [
        (0.15, [(-0.11, True, 'L'), (-0.055, True, 'MAG'), (0.0, False, 'BAT'), (0.055, True, 'MAG'), (0.11, True, 'R')]),
        (0.045, [(-0.11, True, 'FUEL'), (-0.055, False, 'HEAT'), (0.0, True, 'LAND'), (0.055, False, 'NAV'), (0.11, True, 'FUEL')]),
        (-0.06, [(-0.11, False, 'INST'), (-0.055, True, 'DOME'), (0.0, True, 'PITOT'), (0.055, False, 'DEICE'), (0.11, True, 'COWL')]),
    ], targa=[(0.0, 0.195, 'OVERHEAD', 0.006), (0.0, -0.145, 'IGNITION  -  FUEL  -  LIGHTS', 0.0055)])
    volante(C, (-eo, 0.46, -0.45), r=0.15, apertura=42)
    piedistallo(C, 0.0, 0.58, -0.50)
    pedaliera(C, x=0.20, cx=-eo, grande=True)
    gondola_g(C, 3.1, -1.00, 0.56, -0.8, 3.0, ogiva=0.30)
    ala_piana(C, 0.70, 7.0, -1.70, 0.45, 3.3)
    riempimento((0.0, 0.30, -0.10), energia=4.0)
    luce_vano((0.0, 0.55, -0.40), energia=5.0, lato=0.9)
    sposta_occhio(eo)
    return C


def principale():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument('aereo')
    ap.add_argument('uscita')
    ap.add_argument('--scala', type=float, default=1.0)
    ap.add_argument('--campioni', type=int, default=160)
    ap.add_argument('--segno', action='store_true', help="mette una pallina rossa lontana dove guarda il muso, per verificare cx e cy")
    a = ap.parse_args()
    scena(a.scala, a.campioni)
    AEREI[a.aereo]()
    luce(**LUCE.get(a.aereo, {}))
    if a.segno:
        sfera('segno', (0, 60, 0), 1.0, materiale('segno', (1, 0, 0), luce=8))
    fotografa(a.uscita)


LUCE = {}

def rustwing():
    """Rustwing Relic (18/12): caccia d'anteguerra a motore radiale, ala bassa, tettuccio a serra largo e basso (mezza larghezza 0,5 m, il vetro
    sta solo 19 cm sopra gli occhi), parabrezza molto inclinato, cappottatura tonda e grossa che arriva quasi all'altezza degli occhi, tutto
    arrugginito. Le misure della cabina sono prese dal modello (src/aerei/rustwing.js, tettuccio e occhi [0, 0,98, -0,6]): bordo del vetro
    0,55 m sotto gli occhi che sale a 0,24 davanti, base del parabrezza a 0,75 m davanti, palpebra 0,26 sotto gli occhi. [DA VERIFICARE]
    la forma vera: il tipo reale dell'aereo non si conosce."""
    c = (-0.22, -0.11, 0.0, 0.11, 0.22)
    r1, r2, r3 = 0.078, -0.020, -0.110
    C = base(
        largo=0.50, bordo=lambda y: -0.55 + 0.32 * passo((y - 0.10) / 0.65), cappa_y0=0.50, cappa_y1=1.0, cappa_z=-0.27, cappa_sale=0.0, cappa_esp=2.4,
        pannello_y=0.55, pannello_z=-0.47, mirino_y=0.52, mirino_cima=-0.10,
        contorno=[(-0.285, -0.155), (0.285, -0.155), (0.285, 0.095), (0.235, 0.135), (-0.235, 0.135), (-0.285, 0.095)],
        strumenti=[
            (c[0], r1, 0.030, 'aspirazione'), (c[1], r1, 0.038, 'velocita'), (c[2], r1, 0.040, 'orizzonte'), (c[3], r1, 0.038, 'altimetro'), (c[4], r1, 0.036, 'giri'),
            (c[0], r2, 0.027, 'orologio'), (c[1], r2, 0.032, 'accelerometro'), (c[2], r2, 0.038, 'giro'), (c[3], r2, 0.036, 'salita'), (c[4], r2, 0.032, 'pressione'),
            (c[0], r3, 0.026, 'idraulica'), (c[1], r3, 0.028, 'olio_t'), (c[2], r3, 0.030, 'bussola'), (c[3], r3, 0.028, 'teste'), (c[4], r3, 0.026, 'benzina'),
        ],
        interruttori=[(-0.045, r3 - 0.035, True, None, 'IGN'), (0.0, r3 - 0.035, True, None, 'BAT'), (0.045, r3 - 0.035, False, 'rosso', None)],
        spie=[(-0.03, 0.118, 'rosso', 0.005), (0.0, 0.118, 'giallo', 0.005), (0.03, 0.118, 'verde', 0.005)],
        manopole=[(-0.12, -0.140, 0.011, 0.012), (0.12, -0.140, 0.011, 0.012)],
        targhette=[(c[4], r1 - 0.047, 'MANIFOLD PRESS', 0.0055), (c[4], r2 - 0.044, 'TACHOMETER', 0.0055), (c[3], r3 - 0.04, 'CYL HEAD TEMP', 0.005),
                   (c[0] + 0.01, r1 - 0.02, 'RELIC', 0.014)],
        viti=[(-0.27, -0.14), (0.27, -0.14), (-0.27, 0.07), (0.27, 0.07), (-0.14, 0.122), (0.14, 0.122)],
        muso_y=3.5, muso_largo=(0.55, 1.05), muso_z=(-0.24, -0.13), muso_cade=0.5, muso_curva=0.8, muso_piatto=2.2, muso_giunti=(0.25, 0.5, 0.8),
        montante_basso=(0.24, 0.75, -0.24), montante_alto=(0.17, 0.27, 0.185), montante=(0.026, 0.04),
        arco=dict(y=0.27, avanti=0.08, z=0.19, esp=0.8, stringe=0.92, spesso=0.02, largo=0.036),
        targa_piantone='FUEL  SELECTOR  VALVE', vetro_mezza=0.080,
    )
    colori(interno=(0.17, 0.155, 0.10), telaio=(0.28, 0.20, 0.10), muso=(0.14, 0.125, 0.10), muso_ruvido=0.5, muso_metallo=0.3)
    C.update(pedaliera_vista=True, paratia_giu=-0.50, muro_y=1.25)     # sotto il cruscotto il vano dei piedi in vista (18/12), non il muro buio
    fianchi(C); cappa(C); muso(C); parabrezza(C); cruscotto(C); collimatore_tondo(C, 'tondo', corpo=0.036); consolle(C); piantone(C)
    barra(C, cima=(0, 0.40, -0.52), base=(0, 0.50, -0.95))
    pedaliera(C, x=0.17, y=0.82, z=-0.68)
    luce_vano((0.0, 0.50, -0.38), energia=4.5, lato=0.7)
    return C


AEREI.update({'tbf': tbf, 'sbd': sbd, 'a6m': a6m, 'jfight': jfight, 'c47': c47, 'g3m': g3m, 'f6f': f6f, 'b25': b25, 'rustwing': rustwing})

if __name__ == '__main__':
    principale()
