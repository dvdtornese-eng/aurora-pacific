"""Una nave di un'altra classe ricavata da una già finita del gioco, senza rifare le texture.

  python parente.py [id …]        le ricette stanno tutte in ricette/parenti.json (senza id: tutte)

Parte dai .glb di mezzi/navi/<base>/ (scafo e torri), li ritaglia e li rimette secondo la ricetta e scrive mezzi/navi/<id>/.
Le immagini restano quelle della base: nella scheda c'è «veste», e di suo la nave porta solo la forma e il colore da lontano.
La geometria è quella dell'originale: qui si allunga, si stringe, si toglie, si sposta e si ripete. Niente forme inventate.

Nella ricetta i punti sono quelli di Blender sulla BASE (x destra, y avanti, z alto); lunghezza e larghezza nuove si applicano dopo.
  togli:  [scatola]                                 via ciò che sta nella scatola ({"x": [a, b], "y": …, "z": …})
  copia:  [{"da": scatola, "sposta": [x, y, z], "scala": [..]}]   ripetuto altrove (la scala è attorno al piede della scatola)
  sposta: come «copia», ma l'originale se ne va
  torri:  [[quale della base, [x, y, z] del perno, "prua"|"poppa", scala, canne | null]]
          canne: {"via": scatola} le toglie, {"doppie": {"da": scatola, "dx": m}} le raddoppia, {"terza": {"da": scatola, "dx": m}}
          aggiunge a una binata la canna di mezzo (la scatola ne prende una, dx la porta al centro); scatole attorno al perno, sulla base
  copre:  [scatola]                                 ciò che è dipinto lì (il numero di un'altra nave) prende la tinta dello scafo accanto
  tetto:  triangoli da vicino da non superare (quelli che la nave aveva: il telefono non deve pesare di più)
  piano:  true chiude i tagli con coperchi piatti e di una tinta sola (vedi coperchi())
In «copia» e «sposta» c'è anche «inclina»: [x, y], quanto il pezzo pende salendo (alberi a treppiede, fumaioli inclinati).
"""
import json
import os
import shutil
import sys

import bpy
import bmesh  # dopo bpy: è lui che lo porta
import numpy as np
from mathutils import Matrix, Vector

import base as B
import lontano as L
from consegna import consegna
from prepara_nave import MEZZI, _scatola

QUI = os.path.dirname(os.path.abspath(__file__))


def dentro(p, q):
    return all(q[n][0] <= p[i] <= q[n][1] for i, n in enumerate('xyz') if n in q)


def normali(mesh):
    """le normali della base, tenute in un attributo che tagli e saldature non toccano (o None)"""
    a = mesh.attributes.get('n0')
    if a is None:
        return None
    n = np.empty(len(a.data) * 3, np.float32)
    a.data.foreach_get('vector', n)
    return n.reshape(-1, 3)


def volta_normali(mesh, matrice):
    """le normali tenute seguono la forma quando si stira o si specchia"""
    n = normali(mesh)
    if n is None:
        return
    n = n @ np.array(matrice.to_3x3().inverted().transposed(), np.float32).T
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    mesh.attributes['n0'].data.foreach_set('vector', n.astype(np.float32).ravel())


def chiudi(bm, scatola):
    """richiude il buco lasciato da un taglio: la faccia nuova prende il colore dell'orlo"""
    largo = {n: (a - 1.5, b + 1.5) for n, (a, b) in scatola.items()}
    orlo = [e for e in bm.edges if e.is_boundary and all(dentro(v.co, largo) for v in e.verts)]
    if not orlo:
        return
    uv = bm.loops.layers.uv.active
    nuove = bmesh.ops.holes_fill(bm, edges=orlo, sides=0)['faces']
    for f in nuove:
        vicina = next((l for e in f.edges for g in e.link_faces if g is not f and g not in nuove for l in g.loops), None)
        if uv and vicina:
            for l in f.loops:
                l[uv].uv = vicina[uv].uv


def incidi(bm, scatola):
    """taglia di netto le facce sui piani della scatola: senza, ai bordi restano i denti dei triangoli lunghi"""
    largo = {n: (a - .01, b + .01) for n, (a, b) in scatola.items()}
    for i, n in enumerate('xyz'):
        for q in scatola.get(n, ()):
            tocca = [f for f in bm.faces if all(max(v.co[j] for v in f.verts) >= largo[m][0] and min(v.co[j] for v in f.verts) <= largo[m][1]
                                                for j, m in enumerate('xyz') if m in largo)]
            geom = list({v for f in tocca for v in f.verts}) + list({e for f in tocca for e in f.edges}) + tocca
            no, co = [0, 0, 0], [0, 0, 0]
            no[i], co[i] = 1, q
            bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=co, plane_no=no)


EPS = 2e-3


def coperchi(bm, scatola, punti, doghe=None):
    """come chiudi(), ma un piano della scatola alla volta: coperchi piatti, di una tinta sola. Un buco solo per tutti i piani
    veniva fuori storto e macchiato, come un telo buttato sopra. `punti`: nell'immagine, la tinta di coperta e quella di murata"""
    largo = {n: (a - .01, b + .01) for n, (a, b) in scatola.items()}
    piani = [(i, q, 1 if k == 0 else -1) for i, n in enumerate('xyz') for k, q in enumerate(scatola.get(n, ()))]
    uv = bm.loops.layers.uv.active
    centro = [sum(scatola.get(n, (0, 0))) / 2 for n in 'xyz']
    for i, q, verso in sorted(piani, key=lambda p: (p[0] != 2, p[0])):     # prima le coperte, poi i fianchi
        sul = lambda v: abs(v.co[i] - q) < EPS and dentro(v.co, largo)
        orlo = [e for e in bm.edges if (e.is_boundary or e.is_wire) and all(sul(v) for v in e.verts)]
        if not orlo:
            continue
        grado = {}
        for e in orlo:
            for v in e.verts:
                grado[v] = grado.get(v, 0) + 1
        capi = [v for v, g in grado.items() if g % 2]           # catene aperte: si chiudono lungo lo spigolo della scatola
        for j, q2, _ in piani:
            qui = [v for v in capi if j != i and abs(v.co[j] - q2) < EPS]
            qui.sort(key=lambda v: v.co[3 - i - j])
            for a, b in zip(qui[::2], qui[1::2]):
                orlo.append(bm.edges.get((a, b)) or bm.edges.new((a, b)))
                capi.remove(a)
                capi.remove(b)
        asse = [0, 0, 0]
        asse[i] = verso
        orlo = list(dict.fromkeys(orlo))                        # chiudendo le catene un lato può tornare due volte
        nuove = [f for f in bmesh.ops.triangle_fill(bm, edges=orlo, use_beauty=True, normal=asse)['geom']
                 if isinstance(f, bmesh.types.BMFace)]
        a, b = [k for k in range(3) if k != i]
        if i == 2 and doghe and nuove:                          # il coperchio va inciso dove passano le strisce della coperta
            p, spessa = doghe['passo'], doghe['largo']
            ys = [v.co.y for f in nuove for v in f.verts]
            geom = set(nuove)
            for k in range(int(np.floor(min(ys) / p)), int(np.ceil(max(ys) / p)) + 1):
                for y in (k * p, k * p + spessa):
                    pezzi = list(geom) + list({e for f in geom for e in f.edges}) + list({v for f in geom for v in f.verts})
                    tagli = bmesh.ops.bisect_plane(bm, geom=pezzi, dist=1e-5, plane_co=(0, y, 0), plane_no=(0, 1, 0))
                    geom = {g for g in geom if g.is_valid} | {g for g in tagli['geom'] if isinstance(g, bmesh.types.BMFace)}
            nuove = list(geom)
        for f in nuove:
            f.smooth = False
            f.normal_update()
            if f.normal[i] * verso < 0:
                f.normal_flip()
            tinta = punti[0 if i == 2 else 1]
            if i == 2 and doghe and (f.calc_center_median().y / doghe['passo']) % 1.0 < doghe['largo'] / doghe['passo']:
                tinta = punti[2]
            for l in f.loops:                                   # un fazzoletto di un paio di punti: la trama resta definita
                l[uv].uv = tinta + Vector((l.vert.co[a] - centro[a], l.vert.co[b] - centro[b])) * 2e-5


COPERTA = {}                                                    # una tinta di coperta per nave: i coperchi vicini sono uguali


def tinte(bm, scatola, immagine, doghe=None):
    """due punti puliti dell'immagine attorno alla scatola: uno di coperta e uno di murata (luce piena, rilievo piatto, tinta comune)"""
    def leggi(f):
        img = bpy.data.images.load(f)
        w, h = img.size
        px = np.empty(w * h * 4, np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        return px.reshape(h, w, 4)[..., :3]
    colore, orm, nm = (leggi(immagine.replace('_colore', k)) for k in ('_colore', '_orm', '_normali'))
    uv = bm.loops.layers.uv.active
    largo = {n: (a - 8, b + 8) for n, (a, b) in scatola.items()}
    base = scatola.get('z', [0])[0]

    def a(m, u):
        return m[int((u.y % 1) * (m.shape[0] - 1)), int((u.x % 1) * (m.shape[1] - 1))]
    fuori = []
    for coperta in (True, False):
        campioni = []                                           # (colore con la sua ombra, punto, piatto?, peso)
        for f in bm.faces:
            c = f.calc_center_median()
            if coperta:                                         # la coperta vera: le facce in piano sotto il taglio, lì attorno
                if f.normal.z < .9 or not 2 < c.z < base + .5 or not dentro(c, {'y': largo.get('y', (-1e9, 1e9))}):
                    continue
            elif abs(f.normal.z) > .3 or not base < c.z < base + 4 or not dentro(c, largo):
                continue
            centro = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
            peso = f.calc_area() / (len(f.loops) + 1)
            for u in [centro] + [centro.lerp(l[uv].uv, .6) for l in f.loops]:
                piatto = abs(a(nm, u)[0] - .5) < .06 and abs(a(nm, u)[1] - .5) < .06
                campioni.append((a(colore, u) * a(orm, u)[0], u, piatto, peso))
        piatti = [x for x in campioni if x[2]]
        if not piatti:
            raise SystemExit(f'nessuna tinta pulita attorno a {scatola}')
        meta = sum(x[0] * x[3] for x in campioni) / sum(x[3] for x in campioni)      # la tinta media di ciò che si vede lì
        fuori.append(min(piatti, key=lambda x: float(np.abs(x[0] - meta).sum()))[1].copy())
    if doghe:                                                   # il punto di una striscia: cercato sulla coperta dove passa
        p, spessa = doghe['passo'], doghe['largo']
        righe = []
        for f in bm.faces:
            if f.normal.z < .9 or not 2 < f.calc_center_median().z < base + .5 or len(f.loops) != 3:
                continue
            q = [l.vert.co for l in f.loops]
            t = [l[uv].uv for l in f.loops]
            basso, alto = min(v.y for v in q), max(v.y for v in q)
            for k in range(int(np.ceil(basso / p)), int(np.floor(alto / p)) + 1):
                y = k * p + spessa / 2
                capi = []                                        # dove la riga attraversa il triangolo
                for j in range(3):
                    da, al = q[j], q[(j + 1) % 3]
                    if (da.y - y) * (al.y - y) < 0:
                        capi.append(t[j].lerp(t[(j + 1) % 3], (y - da.y) / (al.y - da.y)))
                if len(capi) == 2:
                    righe += [capi[0].lerp(capi[1], h) for h in (.2, .4, .6, .8)]
        righe = [u for u in righe if abs(a(nm, u)[0] - .5) < .06 and abs(a(nm, u)[1] - .5) < .06]
        if not righe:
            raise SystemExit(f'nessuna striscia attorno a {scatola}')
        righe.sort(key=lambda u: float(a(colore, u).sum() * a(orm, u)[0]))
        fuori.append(righe[int(len(righe) * .85)].copy())        # la riga è sottile: i punti più chiari sono i suoi
    fuori[0] = COPERTA.setdefault(immagine, fuori[0])
    return fuori


def pezzo(o, scatola):
    """copia delle facce che hanno il centro nella scatola"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    incidi(bm, scatola)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not dentro(f.calc_center_median(), scatola)], context='FACES')
    c = o.copy()
    c.data = o.data.copy()
    bpy.context.scene.collection.objects.link(c)
    bm.to_mesh(c.data)
    bm.free()
    return c


def via(o, scatola, immagine=None, doghe=None):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    incidi(bm, scatola)
    bm.normal_update()
    facce = [f for f in bm.faces if dentro(f.calc_center_median(), scatola)]
    if not facce:
        raise SystemExit(f'scatola vuota: {scatola}')
    punti = tinte(bm, scatola, immagine, doghe) if immagine else None
    bmesh.ops.delete(bm, geom=facce, context='FACES')
    if punti:
        coperchi(bm, scatola, punti, doghe)
    else:
        chiudi(bm, scatola)
    bm.to_mesh(o.data)
    bm.free()


def posa(o, q):
    """il pezzo della scatola «da» messo altrove, anche in un'altra misura (attorno al centro del suo piede)"""
    p = pezzo(o, q['da'])
    d = q['da']
    if q.get('chiuso'):                                          # un blocco staccato dallo scafo: si chiudono i fianchi tagliati
        bm = bmesh.new()
        bm.from_mesh(p.data)
        chiudi(bm, d)
        bm.to_mesh(p.data)
        bm.free()
    piede = Vector((sum(d['x']) / 2, sum(d['y']) / 2, d.get('z', [0])[0]))
    s = q.get('scala', (1, 1, 1))
    pende = Matrix.Identity(4)
    pende[0][2], pende[1][2] = q.get('inclina', (0, 0))          # salendo si va di lato o in avanti
    m = Matrix.Translation(piede + Vector(q.get('sposta', (0, 0, 0)))) @ pende @ Matrix.Diagonal((*s, 1)) @ Matrix.Translation(-piede)
    p.data.transform(m)
    volta_normali(p.data, m)
    if s[0] * s[1] * s[2] < 0:                                   # specchiato: le facce tornano a guardare in fuori
        p.data.flip_normals()
    return p


def copri(o, scatola, immagine):
    """via ciò che è dipinto nella scatola: le facce prendono il punto di tinta comune dello scafo lì dietro, alla stessa quota.
    Cambiano solo le coordinate nell'immagine: le immagini restano quelle della base, piene e da telefono"""
    img = bpy.data.images.load(immagine)
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    px = px.reshape(h, w, 4)[..., :3] @ np.array([.3, .6, .1])
    bm = bmesh.new()
    bm.from_mesh(o.data)
    incidi(bm, scatola)
    bm.normal_update()
    uv = bm.loops.layers.uv.active
    y0 = scatola['y'][0]
    for lato in (-1, 1):
        accanto = []
        for f in bm.faces:
            c = f.calc_center_median()
            if f.normal.x * lato > .6 and c.x * lato > 0 and y0 - 9 < c.y < y0 - 2 and scatola['z'][0] < c.z < scatola['z'][1]:
                u = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
                accanto.append((float(px[int((u.y % 1) * (h - 1)), int((u.x % 1) * (w - 1))]), u.x, u.y))
        accanto.sort()
        _, ux, uy = accanto[len(accanto) // 2]
        for f in bm.faces:
            c = f.calc_center_median()
            if c.x * lato > 0 and dentro(c, scatola):
                for l in f.loops:
                    l[uv].uv = (ux, uy)
    bm.to_mesh(o.data)
    bm.free()


def rattoppa(scafo, torri, immagine):
    """sotto le torri dell'originale la coperta è scura (nel colore o nell'ombra cotta: non prendeva luce): con torri più piccole o
    spostate si vede un buco. Le facce scure e piane lì sotto prendono un punto di coperta pulito e di colore comune alla stessa quota"""
    def leggi(f, pesi):
        img = bpy.data.images.load(f)
        w, h = img.size
        px = np.empty(w * h * 4, np.float32)
        img.pixels.foreach_get(px)
        bpy.data.images.remove(img)
        return px.reshape(h, w, 4)[..., :3] @ np.array(pesi)
    luce = leggi(immagine, [.3, .6, .1])
    ombra = leggi(immagine.replace('_colore', '_orm'), [1, 0, 0])      # rosso dell'ORM: quanta luce arriva
    bm = bmesh.new()
    bm.from_mesh(scafo.data)
    bm.normal_update()
    uv = bm.loops.layers.uv.active

    def di(f):
        u = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)

        def a(m):
            return m[int((u.y % 1) * (m.shape[0] - 1)), int((u.x % 1) * (m.shape[1] - 1))]
        return a(luce), a(ombra), u
    piane = [(f, f.calc_center_median()) for f in bm.faces if f.normal.z > .8]
    zone = []
    for o in torri:
        c = o.matrix_world.translation
        bassi = [o.matrix_world @ v.co for v in o.data.vertices if (o.matrix_world @ v.co).z < c.z + 1]
        zone.append((c.copy(), 1.6 * max(abs(p.x - c.x) for p in bassi)))

    def sotto(p, c, r):
        return abs(p.z - c.z) < .7 and (p.x - c.x) ** 2 + (p.y - c.y) ** 2 < r * r
    for c, r in zone:
        attorno = [di(f) for f, p in piane if abs(p.z - c.z) < .7 and not any(sotto(p, *q) for q in zone)]
        if not attorno:
            continue
        aperta = np.median([x[1] for x in attorno])
        attorno = sorted((x for x in attorno if x[1] >= aperta), key=lambda x: x[0])
        comune, _, punto = attorno[len(attorno) // 2]
        for f, p in piane:
            if sotto(p, c, r):
                chiaro, aria, _ = di(f)
                if chiaro < .7 * comune or aria < .7 * aperta:
                    for l in f.loops:
                        l[uv].uv = punto
    bm.to_mesh(scafo.data)
    bm.free()


def parente(i, r):
    COPERTA.clear()
    da = r['base']
    d_base = f'{MEZZI}/{da}'
    sb = json.load(open(f'{d_base}/scheda.json', encoding='utf-8'))
    B.vuota()
    bpy.ops.import_scene.gltf(filepath=f'{d_base}/{da}.glb')
    oggetti = {o.name: o for o in bpy.data.objects if o.type == 'MESH'}
    nome_scafo = 'Scafo' if 'Scafo' in oggetti else 'Nave'        # le portaerei: «Nave», col «Ponte» e gli ascensori a parte
    scafo = oggetti[nome_scafo]
    piani = [o for n, o in sorted(oggetti.items()) if n == 'Ponte' or n.startswith('Ascensore_')]
    for o in oggetti.values():
        o.parent = None
    for o in piani:
        B.solo(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    B.solo(scafo)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if r.get('normali'):                                        # base a pezzi: saldando si rifarebbero, e la mappa cotta non torna più
        n = np.empty(len(scafo.data.loops) * 3, np.float32)
        scafo.data.corner_normals.foreach_get('vector', n)
        scafo.data.attributes.new('n0', 'FLOAT_VECTOR', 'CORNER').data.foreach_set('vector', n)
    B.applica(scafo, 'WELD', merge_threshold=1e-5)
    bpy.context.view_layer.update()
    rattoppa(scafo, [o for n, o in sorted(oggetti.items()) if n.startswith('Torre_')], f'{d_base}/{da}_colore.webp')

    for q in r.get('copre', []):
        copri(scafo, q, f'{d_base}/{da}_colore.webp')

    # ciò che si copia e si sposta si prende dalla nave intatta, prima di togliere
    nuovi = [posa(scafo, q) for q in r.get('copia', []) + r.get('sposta', [])]
    coperte = f'{d_base}/{da}_colore.webp' if r.get('piano') else None
    doghe = None                                                # le strisce di coperta della base, se la sua livrea ne ha
    ricetta = os.path.join(QUI, 'ricette', f'{da}.json')
    if coperte and os.path.exists(ricetta):
        doghe = json.load(open(ricetta, encoding='utf-8')).get('livrea', {}).get('doghe')
    for q in [s['da'] for s in r.get('sposta', [])] + r.get('togli', []):
        via(scafo, q, coperte, doghe)
    if nuovi:
        scafo = B.fondi([scafo] + nuovi, nome_scafo)

    # le torri: copie di quelle della base, poste dove vuole la ricetta
    guarda_base = {t['nome']: t['guarda'] for t in sb.get('torri', [])}
    torri = []
    for n, (quale, dove, guarda, scala, canne) in enumerate(r.get('torri', [])):
        src = oggetti[f'Torre_{quale}']
        o = src.copy()
        o.data = src.data.copy()
        bpy.context.scene.collection.objects.link(o)
        o.data.transform(src.matrix_world.to_3x3().to_4x4())      # in coordinate del mondo, col perno nello zero
        o.rotation_mode = 'XYZ'
        o.rotation_euler = (0, 0, 0)
        o.scale = (1, 1, 1)
        if canne and 'via' in canne:                             # una binata che diventa singola
            via(o, canne['via'])
        if canne and 'doppie' in canne:                          # una singola che diventa binata: la sua canna due volte, ai lati
            d = canne['doppie']
            canne_nuove = [posa(o, {'da': d['da'], 'sposta': [k * d['dx'], 0, 0]}) for k in (-1, 1)]
            via(o, d['da'])
            o = B.fondi([o] + canne_nuove, o.name)
        if canne and 'terza' in canne:                           # una binata che diventa trinata
            d = canne['terza']
            o = B.fondi([o, posa(o, {'da': d['da'], 'sposta': [d['dx'], 0, 0]})], o.name)
        if guarda != guarda_base[f'Torre_{quale}']:
            o.data.transform(Matrix.Rotation(np.pi, 4, 'Z'))
        o.data.transform(Matrix.Scale(scala, 4))
        o.location = src.matrix_world.translation if dove == 'base' else Vector(dove)
        torri.append((o, guarda))
    for nome, o in oggetti.items():
        if nome.startswith('Torre_'):
            bpy.data.objects.remove(o)
    for n, (o, _) in enumerate(torri):
        o.name = f'Torre_{n + 1}'
        o.data.name = o.name

    # le misure vere, dopo: per il lungo tutta la nave, in larghezza anche, in altezza solo sopra il mare
    bpy.context.view_layer.update()
    ys = [v.co.y for v in scafo.data.vertices]
    xs = [v.co.x for v in scafo.data.vertices]
    ky = r['lunghezza'] / (max(ys) - min(ys))
    kx = r['larghezza'] / (max(xs) - min(xs))
    kz = r.get('altezza', (kx + ky) / 2)

    def misura(p):
        return Vector((p[0] * kx, p[1] * ky, p[2] * (kz if p[2] > 0 else 1.0)))
    for v in scafo.data.vertices:
        v.co = misura(v.co)
    for o, _ in torri:
        o.location = misura(o.location)
        o.data.transform(Matrix.Scale((kx + ky) / 2, 4))
    volta_normali(scafo.data, Matrix.Diagonal((kx, ky, kz, 1)))
    for o in piani:
        o.location = misura(o.location)
        o.data.transform(Matrix.Diagonal((kx, ky, kz, 1)))
    scafo.data.update()
    bpy.context.view_layer.update()

    pezzi = [scafo] + [o for o, _ in torri] + piani
    troppi = sum(B.triangoli(o) for o in pezzi) - r.get('tetto', 10 ** 9)
    if troppi > 0:                                               # i pezzi ripetuti si ripagano semplificando appena lo scafo
        B.applica(scafo, 'DECIMATE', ratio=1 - (troppi + 40) / B.triangoli(scafo), use_collapse_triangulate=True)
    if (n := normali(scafo.data)) is not None:                  # le facce nuove (zero) prendono la normale loro
        scafo.data.attributes.remove(scafo.data.attributes['n0'])
        scafo.data.normals_split_custom_set(n.tolist())
    fuori = f'{MEZZI}/{i}'
    os.makedirs(fuori, exist_ok=True)
    B.esporta(pezzi, f'{fuori}/{i}.glb')
    vicino = sum(B.triangoli(o) for o in pezzi)
    scatola = _scatola(pezzi)

    # la copia lontana, coi colori presi dalle immagini della base
    copie = []
    for o in pezzi:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        B.solo(c)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        copie.append(c)
    lont = L.forma(copie, r.get('lontano', 5800), r.get('grana', .3), r.get('togli_sotto', sb.get('lontano_togli_sotto', 8)), gonfia=r.get('gonfia'))
    lato = bpy.data.images.load(f'{d_base}/{da}_lontano_colore.webp').size[0]
    nomi = {m: '' if m == 'vernice' else m + '_' for m in sb.get('materiali', ['vernice'])}
    col = L.tinta(lont, pezzi, {m: f'{d_base}/{da}_{v}colore.webp' for m, v in nomi.items()}, {m: f'{d_base}/{da}_{v}orm.webp' for m, v in nomi.items()}, lato)
    B.salva(col, f'{fuori}/{i}_lontano_colore.webp')
    lont.data.validate(clean_customdata=False)
    B.esporta([lont], f'{fuori}/{i}_lontano.glb')

    prima = json.load(open(f'{fuori}/scheda.json', encoding='utf-8')) if os.path.exists(f'{fuori}/scheda.json') else {}
    s = {'id': i, 'categoria': 'nave', 'nome': r['nome'], 'versione': 1, 'veste': da}
    s['misure'] = [round(scatola[1][k] - scatola[0][k], 2) for k in range(3)]
    s['scatola'] = scatola
    s.update(scena=f'res://mezzi/navi/{i}/{i}.tscn', dal=r.get('dal', prima.get('dal', '1941-12-07')), al=r.get('al', prima.get('al', '1945-08-15')), licenza=sb['licenza'],
             triangoli={'vicino': vicino, 'lontano': B.triangoli(lont)}, texture_px=sb['texture_px'], uso=r['uso'])
    s['materiali'] = sb.get('materiali', ['vernice'])
    s['lontano_da'] = sb['lontano_da']
    s['pescaggio'] = sb['pescaggio']
    s['torri'] = [{'nome': o.name, 'centro': B.gioco(o.location), 'guarda': g} for o, g in torri]
    punti = {}
    for k, v in sb['punti'].items():                                  # i punti della base (in coordinate di gioco) seguono le misure
        punti[k] = [B.gioco(misura(B.da_gioco(p))) for p in v]
    for k, v in r.get('punti', {}).items():
        punti[k] = [B.gioco(misura(p)) for p in v]
    s['punti'] = punti
    if 'ponte' in sb:                                               # il ponte di volo segue le misure nuove (in gioco: y alto, z = -avanti)
        q = sb['ponte']
        s['ponte'] = {'quota': round(q['quota'] * kz, 3), 'prua_z': round(q['prua_z'] * ky, 2), 'poppa_z': round(q['poppa_z'] * ky, 2),
                      'corsia_x': q['corsia_x'] * kx, 'cavi_z': [round(z * ky) for z in q['cavi_z']], 'cavi_mezza': round(q['cavi_mezza'] * kx, 2),
                      'mezza_larghezza': [[round(z * ky, 1), round(w * kx, 2)] for z, w in q['mezza_larghezza']],
                      'ascensori': [{'nome': a['nome'], 'centro': B.gioco(misura(B.da_gioco(a['centro']))),
                                     'misure': [round(a['misure'][0] * kx, 2), round(a['misure'][1] * ky, 2)], 'corsa': round(a['corsa'] * kz, 3)} for a in q['ascensori']]}
    s['da_rifare'] = r.get('da_rifare', [])
    s['fonti'] = {'misure': r['fonte'], 'forma': f'ricavata dal modello «{da}» del gioco (strumenti/modelli/parente.py, ricette/parenti.json)'}
    if 'servizio' in prima.get('fonti', {}):                      # le date corrette a mano non si perdono rifacendo la nave
        s['fonti']['servizio'] = prima['fonti']['servizio']
    B.scrivi_json(f'{fuori}/scheda.json', s)

    risorse = json.load(open(f'{d_base}/RISORSE.json', encoding='utf-8'))['risorse']
    for x in risorse:
        x['modifiche'] = f'Forma ricavata dalla nave «{da}» con strumenti/modelli/parente.py: ' + r['cambia']
        x['origine'] = f'Ricavato da «{da}»: ' + x['origine']
        if x['file'] == '*.webp':
            x['modifiche'] = f'Colore da lontano preso dalle immagini di «{da}».'
    consegna(fuori, {'id': i, 'categoria': 'nave', 'risorse': risorse})
    B.di(f'{i}: vicino {vicino}, lontano {B.triangoli(lont)} triangoli, misure {s["misure"]}')


def main():
    tutte = json.load(open(f'{QUI}/ricette/parenti.json', encoding='utf-8'))
    for i in sys.argv[1:] or tutte:
        parente(i, tutte[i])


if __name__ == '__main__':
    main()
