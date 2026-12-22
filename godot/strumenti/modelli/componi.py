"""Un originale fatto di tanti pezzi staccati e aperti (Sketchfab) → un solido chiuso solo, come lo vuole il resto della catena.

È la voce "componi" di ricetta["rifinisci"], la prima che si esegue. Non inventa la forma: raddrizza, chiude ogni pezzo, lo sposta dove
serve in volo (un'ala ripiegata, un tettuccio aperto) e unisce. I vetri veri restano a parte, sono lastre e non solidi.

  fotogramma  se il file è animato: quello con il carrello dentro e l'aereo dritto
  fermi       {"da": [nomi], "fotogramma", "rispetto": nome}: pezzi che si prendono da un altro fotogramma (timoni dritti), riportati al loro posto sulla fusoliera
  posa        {"muso", "apertura": m, "beccheggio", "guida": [nomi]}: come in risana.posa (senza «apertura» il file è già in metri); «guida» = gli oggetti che danno l'apertura,
              "scala": [x, y, z] facoltativa per rimettere le proporzioni
  rotondi     {"da": [nomi], "livelli": 3, "fino": 0.04}: pezzi di pochi triangoli che tornano rotondi (vedi rotondo.py). I bordi aperti
              diventano «livelli» volte tanti: attenzione alle regole con "aperti"
  regole      elenco di regole, vale la prima che prende il pezzo (metri, sistema del gioco dopo «posa»: x a destra, y in alto, muso a -z):
      "da"        inizio del nome dell'oggetto, o elenco; col dollaro in fondo («Object_4$») è il nome intero, se no prenderebbe anche Object_47
      "scatola"   [[x0, x1], [y0, y1], [z0, z1]]: il pezzo ci sta dentro tutto. Con "specchio": true vale anche a sinistra
      "tocca"     true = basta che il centro del pezzo stia nella scatola
      "sotto"     metri: il lato più lungo del pezzo è più corto di così (viti, rubinetti, dadi)
      "grande"    metri: il lato più lungo del pezzo è almeno questo (la fusoliera, non ciò che ha attorno)
      "poche"     il pezzo ha meno triangoli di così (le alette dei cilindri)
      "uno_su"    dei pezzi presi ne resta uno ogni tanti, gli altri via
      "aperti"    il pezzo ha almeno tanti spigoli aperti: così si riconoscono i vetri, che sono lastre
      "fai"       "corpo" (di serie) | "vetro" | "via"
      "cresci"    [x, y, z] metri in più per parte: il pezzo entra di poco nei vicini e la fessura sparisce (poi la rifà il taglio, al posto giusto)
      "gira"      {"perno": [x, y, z], "asse": [x, y, z], "gradi"}; poi "scala": [x, y, z] attorno all'origine; poi "sposta": [x, y, z]
      "fodera"    true = una lamiera disegnata due volte, dentro e fuori alla stessa quota: resta la faccia di fuori (lo spessore lo dà «spesso»)
      "spesso"    metri: una lamiera senza spessore diventa un solido
      "sciolta"   true, con «spesso»: dove tre lamiere si toccano sullo stesso spigolo (longheroni su una parete, bordo della cabina) ognuna prende
                  il suo spessore da sola. Se no l'orlo resta aperto e chiudendolo nasce una vela: un coperchio sulla cabina, uno strappo nel raccordo
      "guscio"    true = via le pareti interne: resta solo ciò che si vede da fuori, poi i buchi si chiudono. Con «spesso» prima si dà lo spessore:
                  una fusoliera perde le pareti della coda; le stanze da tenere (cabina, motore) si danno al posto di true: [[[x0, x1], [y0, y1], [z0, z1]], …]
      "facce"     tetto di triangoli (il motore vero ne ha centomila, e si vede appena)
      "colma"     nome di un altro oggetto: lo spazio fra il pezzo e la pelle di quello, sopra di lui, diventa pieno (il vano sopra un flap)
      "insieme"   nome: i pezzi con lo stesso nome diventano uno solo prima di tutto il resto, e vale la regola del più grande (un flap nel suo
                  vano: visti insieme il vano è chiuso, e «guscio» toglie le sue pareti)
      "giri"      suddivisioni morbide, "spigolo": gradi oltre i quali lo spigolo resta vivo
"""
import heapq
import json
import math
import os
import struct
import tempfile

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import base as B
import prepara_aereo as P
import risana
from rotondo import arrotonda

GIOCO = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))      # gioco → Blender


def componi(d, morbido, file, nuovi=None):
    """torna (corpo, vetro o None). «nuovi» = gli oggetti appena aperti, se nella scena c'è già altro"""
    import rifinisci                                              # che a sua volta importa questo
    _lucidi(file)
    maglie = _apri(d, nuovi or list(bpy.context.scene.objects))
    _posa(maglie, d['posa'])
    if 'rotondi' in d:
        t = d['rotondi']
        for o in maglie:
            if any(_si_chiama(o.name, n) for n in t['da']):
                B.di(f"{o.name}: arrotondato, si sposta al massimo di {arrotonda(o, t.get('livelli', 3), t.get('fino', .04)) * 1000:.0f} mm")
    materiali = _materiali(maglie)
    corpo, vetro, tolti, pezzi, gruppi = [], [], 0, [], {}
    for o in maglie:
        for k in _isole(o):
            lati = _scatola(k)
            g = next((g for g in d.get('regole', []) if _prende(g, o.name, lati, k)), {})
            g['presi'] = g.get('presi', 0) + 1
            if g.get('fai') == 'via' or (g['presi'] - 1) % g.get('uno_su', 1):
                bpy.data.objects.remove(k)
                tolti += 1
            elif 'insieme' in g:
                gruppi.setdefault(g['insieme'], []).append((o.name, k, g, lati))
            else:
                pezzi.append((o.name, k, g, lati))
    for gruppo in gruppi.values():
        nome, k, g, lati = max(gruppo, key=lambda q: len(q[1].data.polygons))
        B.solo(k)
        for q in gruppo:
            q[1].select_set(True)
        bpy.ops.object.join()
        pezzi.append((nome, k, g, lati))
    corpo += [(nome, _colma(k, [o for o in maglie if _si_chiama(o.name, g['colma'])])) for nome, k, g, _ in pezzi if 'colma' in g]
    for o in maglie:
        bpy.data.objects.remove(o)
    for nome, k, g, lati in pezzi:
        _muovi(k, g, lati)
        if g.get('fai') == 'vetro':
            vetro.append(k)
            continue
        if g.get('fodera'):
            _sfodera(k)
        if g.get('sciolta'):
            _scioglie(k)
        if 'spesso' in g:
            B.applica(k, 'SOLIDIFY', thickness=g['spesso'], offset=0)
        if g.get('guscio'):
            _guscio(k, g['guscio'])
        if P.chiudi_buchi(k, 9):
            raise SystemExit(f'{nome}: il pezzo {lati.round(2).tolist()} non si chiude')
        if not len(k.data.polygons):
            bpy.data.objects.remove(k)
            continue
        _dritto(k)
        if g.get('giri'):
            rifinisci.ammorbidisci(k, {**morbido, **g})
        if 'facce' in g:
            B.riduci(k, g['facce'], 1e-6)
            if P.chiudi_buchi(k, 9):
                raise SystemExit(f'{nome}: ridotto a {g["facce"]} triangoli non si chiude più')
        corpo.append((nome, k))
    B.di(f'pezzi: {len(corpo)} da unire, {len(vetro)} di vetro, {tolti} tolti')
    tutto = _unisci(corpo)
    _pieno(tutto)
    if vetro:
        B.solo(vetro[0])
        for k in vetro[1:]:
            k.select_set(True)
        bpy.ops.object.join()
        vetro[0].name = vetro[0].data.name = 'Vetro'
        vetro[0].data.materials.clear()
        B.riduci(vetro[0], d.get('facce_vetro', 900), 1e-5)
    # un materiale che non serve a nessuna faccia farebbe solo perdere tempo alla copia delle texture
    usati = np.empty(len(tutto.data.polygons), np.int32)
    tutto.data.polygons.foreach_get('material_index', usati)
    B.di('materiali in uso:', [materiali[i].name for i in np.unique(usati)])
    return tutto, (vetro[0] if vetro else None)


def _apri(d, nuovi):
    maglie = [o for o in nuovi if o.type == 'MESH' and o.data.uv_layers]
    dove = _dove(maglie, d.get('fotogramma'))
    if 'fermi' in d:
        f = d['fermi']
        altri, perno = _dove(maglie, f['fotogramma']), next(o for o in maglie if o.name.startswith(f['rispetto']))
        for o in maglie:
            if o.name.startswith(tuple(f['da'])):
                dove[o] = dove[perno] @ altri[perno].inverted() @ altri[o]
    for o in maglie:
        if o.data.users > 1:
            o.data = o.data.copy()
        o.animation_data_clear()
        o.parent = None
        o.data.transform(dove[o])
        if dove[o].determinant() < 0:
            o.data.flip_normals()
        o.matrix_world = Matrix.Identity(4)
        o.data.uv_layers.active.name = 'UVMap'
        for u in [u.name for u in o.data.uv_layers if u.name != 'UVMap']:
            o.data.uv_layers.remove(o.data.uv_layers[u])
    for o in nuovi:
        if o not in dove:
            bpy.data.objects.remove(o)
    return maglie


def _lucidi(file):
    """i modelli convertiti da Sketchfab hanno a volte i materiali «specular-glossiness», che Blender non legge più: il colore si ricollega a mano"""
    dati = open(file, 'rb').read()
    lungo = struct.unpack('<I', dati[12:16])[0]
    g, bin_ = json.loads(dati[20:20 + lungo]), 20 + lungo + 8
    for m in g.get('materials', []):
        e = m.get('extensions', {}).get('KHR_materials_pbrSpecularGlossiness')
        mat = bpy.data.materials.get(m.get('name', ''))
        if not e or not mat:
            continue
        nt = mat.node_tree
        p = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        p.inputs['Roughness'].default_value = 1 - e.get('glossinessFactor', 1) * .5
        p.inputs['Metallic'].default_value = 0
        if 'diffuseTexture' not in e:
            p.inputs['Base Color'].default_value = e.get('diffuseFactor', (1, 1, 1, 1))
            continue
        im = g['images'][g['textures'][e['diffuseTexture']['index']]['source']]
        v = g['bufferViews'][im['bufferView']]
        via = os.path.join(tempfile.mkdtemp(), 'colore.' + im['mimeType'].split('/')[1])
        with open(via, 'wb') as f:
            f.write(dati[bin_ + v.get('byteOffset', 0):][:v['byteLength']])
        t = nt.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(via)
        t.image.pack()
        nt.links.new(t.outputs[0], p.inputs['Base Color'])


def _dove(maglie, fotogramma):
    if fotogramma is not None:
        bpy.context.scene.frame_set(fotogramma)
    bpy.context.view_layer.update()
    return {o: o.matrix_world.copy() for o in maglie}


def _posa(maglie, r):
    verso = {'-x': (-1, 0, 0), '+x': (1, 0, 0), '-y': (0, -1, 0), '+y': (0, 1, 0)}[r['muso']]
    g = Matrix.Rotation(math.pi, 4, 'Z') if r['muso'] == '-y' else Vector(verso).rotation_difference(Vector((0, 1, 0))).to_matrix().to_4x4()
    g = Matrix.Rotation(-math.radians(r.get('beccheggio', 0)), 4, 'X') @ g
    for o in maglie:
        o.data.transform(g)
    if 'apertura' not in r:                                       # il file è già in metri
        B.di(f'posa: {len(maglie)} oggetti, in metri')
        return
    guida = [o for o in maglie if o.name.startswith(tuple(r['guida']))] if 'guida' in r else maglie
    x = np.concatenate([[v.co.x for v in o.data.vertices] for o in guida])
    s = r['apertura'] / np.ptp(x)
    for o in maglie:
        o.data.transform(Matrix.Translation((-(x.min() + x.max()) / 2 * s, 0, 0)) @ GIOCO @ Matrix.Diagonal((*(s * k for k in r.get('scala', (1, 1, 1))), 1)) @ GIOCO.inverted())
    B.di(f'posa: scala {s:.4f}, {len(maglie)} oggetti')


def _materiali(maglie):
    """un elenco solo per tutti: dopo le unioni ogni faccia sa ancora di chi è"""
    tutti = list(dict.fromkeys(m for o in maglie for m in o.data.materials if m))
    for o in maglie:
        suoi = [tutti.index(m) if m else 0 for m in o.data.materials] or [0]
        q = np.empty(len(o.data.polygons), np.int32)
        o.data.polygons.foreach_get('material_index', q)
        o.data.materials.clear()
        for m in tutti:
            o.data.materials.append(m)
        o.data.polygons.foreach_set('material_index', np.array(suoi, np.int32)[np.minimum(q, len(suoi) - 1)])
    return tutti


def _isole(o):
    """i pezzi staccati, ognuno un oggetto suo. Il .glb spezza i vertici sugli spigoli vivi: prima si riuniscono"""
    if o.data.has_custom_normals:
        o.data.attributes.remove(o.data.attributes['custom_normal'])
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.is_boundary], dist=2e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    gruppi = list(risana.isole(bm))
    for i, g in enumerate(gruppi):
        for v in g:
            v.tag = False
            v.index = i
    pezzi = []
    for i in range(len(gruppi)):
        q = bm.copy() if len(gruppi) == 1 else _solo_isola(bm, gruppi[i])
        me = o.data.copy()
        q.to_mesh(me)
        q.free()
        k = bpy.data.objects.new(o.name + '.pezzo', me)
        bpy.context.scene.collection.objects.link(k)
        if len(me.polygons):
            pezzi.append(k)
        else:
            bpy.data.objects.remove(k)
    bm.free()
    return pezzi


def _solo_isola(bm, g):
    uv = bm.loops.layers.uv.active
    q = bmesh.new()
    quv = q.loops.layers.uv.new(uv.name)
    nuovo = {v: q.verts.new(v.co) for v in g}
    for f in {f for v in g for f in v.link_faces}:
        try:
            h = q.faces.new([nuovo[v] for v in f.verts])
        except ValueError:
            continue                                              # faccia doppia
        h.material_index, h.smooth = f.material_index, True
        for a, b in zip(h.loops, f.loops):
            a[quv].uv = b[uv].uv
    return q


def _scatola(k):
    p = np.array([(v.co.x, v.co.z, -v.co.y) for v in k.data.vertices])
    return np.stack([p.min(0), p.max(0)], 1)


def _si_chiama(nome, n):
    return nome == n[:-1] if n.endswith('$') else nome.startswith(n)


def _prende(g, nome, lati, k):
    nomi = [g['da']] if isinstance(g.get('da', []), str) else g.get('da', [])
    if nomi and not any(_si_chiama(nome, n) for n in nomi):
        return False
    if 'aperti' in g:
        usi = np.zeros(len(k.data.edges), int)
        np.add.at(usi, [l.edge_index for l in k.data.loops], 1)
        if (usi == 1).sum() < g['aperti']:
            return False
    if 'sotto' in g and np.ptp(lati, axis=1).max() >= g['sotto']:
        return False
    if 'grande' in g and np.ptp(lati, axis=1).max() < g['grande']:
        return False
    if 'poche' in g and len(k.data.polygons) >= g['poche']:
        return False
    if 'scatola' not in g:
        return True
    s = np.array(g['scatola'], float)
    if g.get('tocca'):
        lati = np.repeat(lati.mean(1)[:, None], 2, 1)
    dentro = lambda q: bool(np.all(q[:, 0] >= s[:, 0]) and np.all(q[:, 1] <= s[:, 1]))
    return dentro(lati) or bool(g.get('specchio')) and dentro(np.array([-lati[0][::-1], lati[1], lati[2]]))


def _muovi(k, g, lati):
    if 'cresci' in g:
        c = lati.mean(1)
        s = 1 + 2 * np.array(g['cresci'], float) / np.maximum(lati[:, 1] - lati[:, 0], 1e-6)
        k.data.transform(GIOCO @ Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)) @ Matrix.Translation(-Vector(c)) @ GIOCO.inverted())
    if 'gira' in g:
        v = 1 if lati[0].mean() > 0 or not g.get('specchio') else -1
        perno, asse = Vector(g['gira']['perno']), Vector(g['gira']['asse'])
        perno.x *= v
        asse.y *= v
        asse.z *= v
        k.data.transform(GIOCO @ Matrix.Translation(perno) @ Matrix.Rotation(math.radians(g['gira']['gradi']), 4, asse) @ Matrix.Translation(-perno) @ GIOCO.inverted())
    if 'scala' in g:                                              # attorno all'origine, prima di «sposta»
        k.data.transform(GIOCO @ Matrix.Diagonal((*g['scala'], 1)) @ GIOCO.inverted())
    if 'sposta' in g:
        k.data.transform(Matrix.Translation(GIOCO.to_3x3() @ Vector(g['sposta'])))


def _colma(k, pelle, passo=.05, davanti=.35):
    """il solido fra il pezzo (e un po' più avanti, dove il vano finisce) e la pelle che ha sopra: un vano chiuso resta vuoto, e il taglio lo aprirebbe"""
    giu, dg = Vector((0, 0, -1)), bpy.context.evaluated_depsgraph_get()
    suo, alberi = BVHTree.FromObject(k, dg), [BVHTree.FromObject(o, dg) for o in pelle]
    (x0, x1), (_, z1), (y1, y0) = _scatola(k)
    y0, y1 = -y0, -y1                                             # la scatola è negli assi del gioco
    # a file da dietro in avanti: davanti al pezzo il fondo resta all'altezza dell'ultima fila
    nx, ny = math.ceil((x1 - x0) / passo) + 1, int((y1 - y0 + davanti) / passo) + 1
    fondo, bm, nodi = {}, bmesh.new(), {}
    for i in range(nx):
        for j in range(ny):
            q = Vector((x0 + min(max(i * passo, .004), x1 - x0 - .004), y0 + max(j * passo, .004), z1 + .5))
            sotto = suo.ray_cast(q, giu)[0]
            if sotto:                                             # dentro il pezzo, ma mai più giù della sua metà: al bordo d'uscita è una lama
                z = max(sotto.z - .015, (sotto.z + suo.ray_cast(q - Vector((0, 0, 2)), -giu)[0].z) / 2)
            else:
                z = fondo.get((i, j - 1))
            if z is None:
                continue
            fondo[i, j] = z
            fuori = [c.z for t in alberi if (c := t.ray_cast(q - Vector((0, 0, 2)), -giu)[0])]
            if not sotto and fuori:
                z = max(z, min(fuori) + .01)
            sopra = [c.z for t in alberi if (c := t.ray_cast(q, giu)[0])]
            if sopra and max(sopra) > z + .004:
                nodi[i, j] = [bm.verts.new((q.x, q.y, h)) for h in (z, max(sopra) - 1e-3)]
    lati = {}
    for i, j in nodi:
        giro = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        if all(n in nodi for n in giro):
            bm.faces.new([nodi[n][1] for n in giro])
            bm.faces.new([nodi[n][0] for n in reversed(giro)])
            for n, m in zip(giro, giro[1:] + giro[:1]):
                if lati.pop((m, n), None) is None:
                    lati[n, m] = True
    for n, m in lati:
        bm.faces.new((nodi[n][0], nodi[m][0], nodi[m][1], nodi[n][1]))
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new('colma')
    bm.to_mesh(me)
    B.di(f'colmato sopra {k.name}: {bm.calc_volume(signed=True):.3f} m³')
    bm.free()
    for m in k.data.materials:
        me.materials.append(m)
    o = bpy.data.objects.new('colma', me)
    bpy.context.scene.collection.objects.link(o)
    return o


def _sfodera(k, vicine=4e-3):
    """due facce di spalle nello stesso posto, triangolate in diagonale diversa, si bucano a denti di sega: via quella che guarda verso l'interno"""
    bm = bmesh.new()
    bm.from_mesh(k.data)
    bm.normal_update()
    bvh = BVHTree.FromBMesh(bm)
    bm.faces.ensure_lookup_table()
    via = []
    for f in bm.faces:
        c, n = f.calc_center_median(), f.normal
        if any(bm.faces[i].normal.dot(n) < -.9 for _, _, i, _ in bvh.find_nearest_range(c, vicine) if i != f.index) and bvh.ray_cast(c + n * vicine * 4, n)[0]:
            via.append(f)
    B.di(f'fodera: via {len(via)} facce di {len(bm.faces)}')
    bmesh.ops.delete(bm, geom=via, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.to_mesh(k.data)
    bm.free()


def _scioglie(k):
    """le lamiere che si toccano in tre o quattro sullo stesso spigolo, o girate una contro l'altra, tornano fogli staccati nello stesso posto"""
    bm = bmesh.new()
    bm.from_mesh(k.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    storto = lambda e: len(e.link_loops) == 2 and e.link_loops[0].vert == e.link_loops[1].vert
    male = [e for e in bm.edges if len(e.link_faces) > 2 or storto(e)]
    bmesh.ops.split_edges(bm, edges=male)
    # due fogli che si toccano in un punto solo: l'orlo passerebbe due volte da lì
    for v in [v for v in bm.verts if not v.is_manifold]:
        bmesh.utils.vert_separate(v, [e for e in v.link_edges if e.is_boundary])
    bm.to_mesh(k.data)
    bm.free()
    B.di(f'{k.name}: sciolti {len(male)} spigoli di troppe lamiere')


def _guscio(k, tieni=(), raggi=64, poco=.1):
    """un pezzo con pareti interne ha spigoli di tre o quattro facce, e chiuso così si riempie di vele: via le facce che da fuori non si vedono"""
    bm = bmesh.new()
    bm.from_mesh(k.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.normal_update()
    bvh = BVHTree.FromBMesh(bm)
    d = np.random.default_rng(1).normal(size=(raggi, 3))
    d = [Vector(q) for q in d / np.linalg.norm(d, axis=1)[:, None]]
    dentro = []
    stanze = [] if tieni is True else [np.array(q, float) for q in tieni]
    for f in bm.faces:
        c, n = f.calc_center_median(), f.normal
        g = np.array(GIOCO.transposed() @ c)
        if any(np.all((g >= q[:, 0]) & (g <= q[:, 1])) for q in stanze):
            continue
        liberi = sum(bvh.ray_cast(c + (n if q.dot(n) > 0 else -n) * 2e-5, q)[0] is None for q in d)
        if liberi < raggi * poco:                                 # una parete dietro una fessura si vede, ma solo da lì
            dentro.append(f)
    bmesh.ops.delete(bm, geom=dentro, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    n = cuci(bm)
    bm.to_mesh(k.data)
    bm.free()
    B.di(f'guscio: via {len(dentro)} facce interne, cuciti {n} buchi')


def cuci(bm):
    """chiude ogni buco con i triangoli di area più piccola: una fessura lunga si cuce da un labbro all'altro, non si riempie di vele"""
    while sole := [f for f in bm.faces if all(e.is_boundary for e in f.edges)]:
        bmesh.ops.delete(bm, geom=sole, context='FACES')
    uv = bm.loops.layers.uv.active
    dopo, colore = {}, {}
    for e in bm.edges:
        if e.is_boundary:
            q = e.link_loops[0]
            a, b = q.link_loop_next.vert, q.vert                  # il buco gira al contrario della sua faccia
            dopo.setdefault(a, []).append(b)
            colore[a], colore[b] = q.link_loop_next[uv].uv.copy(), q[uv].uv.copy()
    giri = []
    while dopo:
        v = next(iter(dopo))
        via, posto = [v], {v: 0}
        while via[-1] in dopo:
            n = dopo[via[-1]].pop()
            if not dopo[via[-1]]:
                del dopo[via[-1]]
            if n not in posto:
                posto[n] = len(via)
                via.append(n)
                continue
            giri.append(via[posto[n]:])
            via = via[:posto[n] + 1]
            posto = {x: i for i, x in enumerate(via)}
    for g in giri:
        n, p = len(g), np.array([v.co for v in g])
        if n < 3:
            continue
        nuovo = np.ones((n, n), bool)                             # uno spigolo che c'è già, con altre due facce ne avrebbe quattro
        for i in range(n):
            for j in range(i + 2, n):
                nuovo[i, j] = (i, j) == (0, n - 1) or bm.edges.get((g[i], g[j])) is None
        costo, scelta = np.zeros((n, n)), np.zeros((n, n), int)
        for largo in range(2, n):
            for i in range(n - largo):
                k = i + largo
                j = np.arange(i + 1, k)
                area = np.linalg.norm(np.cross(p[j] - p[i], p[k] - p[i]), axis=1) / 2
                c = costo[i, j] + costo[j, k] + area + (0 if nuovo[i, k] else 1e3)
                costo[i, k], scelta[i, k] = c.min(), j[c.argmin()]
        pila = [(0, n - 1)]
        while pila:
            i, k = pila.pop()
            if k - i < 2:
                continue
            j = scelta[i, k]
            pila += [(i, j), (j, k)]
            if bm.faces.get((g[i], g[j], g[k])):
                continue
            f = bm.faces.new((g[i], g[j], g[k]))
            f.smooth = True
            for q in f.loops:
                q[uv].uv = colore[q.vert]
    return len(giri)


def _pieno(o):
    """via i vuoti chiusi dentro un solido (l'altra faccia di una lamiera): non si vedono mai, e si mangiano metà dei triangoli"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    visti, via, quanti = set(), [], 0
    for prima in bm.faces:
        if prima in visti:
            continue
        pila, isola = [prima], []
        visti.add(prima)
        while pila:
            f = pila.pop()
            isola.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g not in visti:
                        visti.add(g)
                        pila.append(g)
        volume = 0
        for f in isola:
            v = [x.vert.co for x in f.loops]
            volume += sum(v[0].dot(v[i].cross(v[i + 1])) for i in range(1, len(v) - 1))
        if volume < 0:
            via += isola
            quanti += 1
    if via:
        bmesh.ops.delete(bm, geom=via, context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bm.to_mesh(o.data)
        B.di(f'riempiti {quanti} vuoti, {len(via)} facce in meno')
    bm.free()


def _dritto(k):
    """tutte le facce guardano fuori"""
    bm = bmesh.new()
    bm.from_mesh(k.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(k.data)
    bm.free()


def _unisci(pezzi):
    """un solido solo. Si uniscono sempre i due pezzi più leggeri: con centinaia di pezzi (un motore) il grande si tocca poche volte"""
    coda = [(len(k.data.polygons), n, nome, k) for n, (nome, k) in enumerate(pezzi)]
    heapq.heapify(coda)
    while len(coda) > 1:
        piccolo, grande = heapq.heappop(coda), heapq.heappop(coda)
        tutto, k = grande[3], piccolo[3]
        m = tutto.modifiers.new('u', 'BOOLEAN')
        m.solver, m.operation, m.object = 'MANIFOLD', 'UNION', k
        dg = bpy.context.evaluated_depsgraph_get()
        nuova = bpy.data.meshes.new_from_object(tutto.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        tutto.modifiers.clear()
        if len(nuova.polygons) < len(tutto.data.polygons) * .3:
            raise SystemExit(f'non si unisce: {piccolo[2]} {_scatola(k).round(2).tolist()} con {grande[2]}')
        tutto.data = nuova
        bpy.data.objects.remove(k)
        heapq.heappush(coda, (len(nuova.polygons), grande[1], grande[2], tutto))
    tutto = coda[0][3]
    B.di('unito:', len(tutto.data.polygons), 'facce')
    tutto.name = 'Composto'
    return tutto
