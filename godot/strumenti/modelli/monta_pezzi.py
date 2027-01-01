"""Da un originale già diviso in pezzi (alettoni, carrello, vetri, cabina) a un aereo del gioco. Tutto ripetibile.

  python monta_pezzi.py ricette/g3m.json --originale /percorso/g3m.glb --uscita ../../mezzi/aerei/g3m [--veloce] [--fino pezzi|forma]

prepara_aereo.py vuole un solido chiuso e taglia lui le parti mobili: va bene per Meshy. Gli originali fatti a mano in Blender (mgg8 su
Sketchfab) sono invece centinaia di gusci aperti, uno per pezzo. Qui NON si costruisce nessun modello: i pezzi sono quelli del file, si
riconoscono da dove stanno, si mettono sui loro perni, si riducono e si dipingono con le stesse livree degli altri aerei.

Ricetta: misure in metri nel sistema del GIOCO (x destra, y alto, -z davanti), con lo zero già nel baricentro.
  categoria   «nave» per un idrovolante che sta sull'acqua (os2u): lo zero è sul pelo dell'acqua e la cartella è mezzi/navi/
  origine     muso (asse del file), apertura vera, beccheggio (gradi: muso alto nel file, che sta fermo sulle ruote), centro (dove cade il baricentro nel modello raddrizzato e in scala), stazioni e pianta (vedi forma.py),
              stacca: true = dove cambia il materiale il pezzo si divide (cabina e vetri cuciti alla fusoliera)
  origine     muso (asse del file), apertura vera, beccheggio (gradi: muso alto nel file, che sta fermo sulle ruote), centro (dove cade il baricentro nel modello raddrizzato e in scala), stazioni e pianta (vedi forma.py),
              "orienta": true se i materiali del file sono a due facce (helijah): il davanti si sceglie qui; "trasparenti": parte del nome dei vetri;
              "stacca": true se pelle, vetri e cabina sono cuciti insieme: i pezzi si dividono anche dove cambia il materiale
  pezzi       elenco, vince la prima voce che contiene per intero l'isola: {"gruppo", "nodo", "scatola": [[x0,x1],[y0,y1],[z0,z1]], "materiale":
              parte del nome, "facce": [min, max], "lati"}. nodo = come si chiama nel .glb (se manca «Corpo»; «via» = si butta; «Vetro»).
              nodo «Segni» con "sopra": [gruppi] = insegne appoggiate sulla pelle: non diventano geometria, si cuociono nella texture di quei gruppi
              "colore", "ruvido", "metallo": il pezzo cambia tinta (i finestrini del P-40); con "vernice" la livrea ci dipinge sopra. "scala": [x, y, z]: una cabina che bucava la fusoliera.
              "sfoltisci": triangoli da tenere prima di tutto il resto (il motore dell'F6F ne ha 331.000 e la catena ci mette minuti a ogni passo)
              "affusola": {"z": [z0, z1], "k": [k0, k1]}: larghezza che si stringe lungo la fusoliera (il ripiano dietro il sedile del P-51)
              "sposta": [x, y, z] in metri: le ruote del PBY, su nei loro vani
              "chiudi": un guscio aperto davanti o sotto si tappa (il poggiatesta dell'A5M)
              "gira": {"a", "b", "gradi"}: ruota attorno alla linea ab (a sinistra allo specchio): i flap che l'originale ha aperti
              "ribalta": x del piano a specchio: le pale di un'elica svergolate per girare al contrario
              "sfoltisci": n facce al massimo, subito: un motore da 250.000 triangoli dentro una cappottatura rallenta tutto e non si vede
              "raddrizza": le facce che l'originale ha al rovescio tornano dritte
              "rovescia": le facce si girano tutte: la vasca della cabina è una scatola chiusa che guarda fuori, e chi ci sta dentro non la vedrebbe
              "rotondo": giri (con "fino": metri, "vivo": gradi): un originale di pochi triangoli torna rotondo, vedi rotondo.py
              "specchio": "dx"|"sx": la metà buona si copia dall'altra parte (il pannello del motore aperto a sinistra dell'F4U)
              lati: la scatola vale per |x| e il nodo diventa due: "dx" → Nome_dx e Nome_sx, "2" → Nome e Nome_2, "" → un nodo solo
  innesti     [{"file", "origine" come sopra, "scatola", "facce", "gira", "sposta", "nota"}]: pezzi presi da un altro originale nostro, prima di riconoscere i
              pezzi: poi si nominano in «pezzi» dove sono finiti. Il file sta in --innesti. Autore e licenza vanno in «risorse»
  dividi      [{"nodo", "in": {"nodo nuovo": [x0, x1], …}}]: un pezzo lungo che nella realtà sono due (flap e alettone), tagliato lungo x
  taglia      [{"gruppo", "asse": "x|y|z", "da": m}]: via ciò che sta oltre quel piano (il tettuccio del Ki-27, che senza la parte dietro è il parabrezza dell'A5M)
  densita     {gruppo: quanta texture prende rispetto agli altri}: 0.5 per gli interni, di più dove ci sono scritte
  prestiti    [{"file" accanto all'originale, già nel sistema del gioco, "centro", "arriva", "scala"}]: un pezzo di un altro modello (il motore dell'F4U,
              lo stesso R-2800, al posto di uno da 330.000 triangoli che ridotto era un mucchio di schegge)
  superfici   tagli veri dentro un'ala chiusa, come in prepara_aereo.py, con in più "da": il gruppo da tagliare e "oltre": z, se si taglia solo la coda di una
              fusoliera (dietro quella quota il pezzo si chiude, si taglia e si ricuce);
              "gemello": "copia" = due derive: si taglia la destra e la sinistra è la sua copia allo specchio
  distacca    nome → {"da": gruppo, "pianta": [[x, z], …] convesso}: un flap già disegnato ma cucito all'ala; diventa Nome_dx e Nome_sx
  estrai      [{"da", "gruppo", "scatola"}]: la parte di un pezzo dentro la scatola diventa un gruppo a sé (la deriva cucita alla fusoliera)
  tramezzi    [gruppi]: prima dei tagli si buttano le pareti interne cucite alla pelle (costole, cassoni), che da fuori non si vedono
  superfici   tagli veri dentro un'ala chiusa, come in prepara_aereo.py, con in più "da": il gruppo da tagliare; "buchi": fino a che
              larghezza (m) si chiudono da soli i buchi del pezzo prima del taglio (0,5)
  cerniere    nodo → {"asse": "x"|"y", "a", "b"} se la misura automatica (naso tondo del pezzo) non va
  carrello    nodo → {"perno", "chiuso": {"piega", "lato", "torsione"} in gradi, "gamba": direzione, "sposta": metri quando è chiuso, "tempi", "sparisce",
              "figlio_di": nodo da cui pende e con cui si muove, stesso perno (la gamba della ruota, che chiusa sparisce)}
  elica       centro, raggio, pale, verso, specchio; «opposte»: quella di sinistra gira al contrario (P-38); «gruppo» di partenza si chiama Elica
  fodera      [{"gruppo", "scatola", "colore", "dentro": m, "triangoli", "fino_a": [gruppi], "liscia": giri, "salto": m}]: il guscio visto da dentro (cabina, cofani, vani):
              nel gioco le facce hanno un lato solo. «fino_a»: il bordo dell'apertura si liscia e sale a toccare il primo di quei gruppi che trova entro «salto» (rotaia del tettuccio)
              "asse": [x, y] = la mezzeria del guscio: si sposta verso di lei, senza i risvolti che la guardano già
  nascoste    [{"gruppo", "scatola"}]: lì dentro si buttano le facce che guardano solo l'interno del pezzo (manicotti doppi che bucano la pelle di nero) e non si calcola l'ombra.
              Con "tutte": true si taglia lungo la scatola e si butta tutto quello che c'è dentro: l'ala che passava in mezzo alla vasca del pilota.
              "pianta": [[x, z], …] convesso, al posto dei fianchi della scatola: il vano tondo della ruota. Con "asse": "x" il contorno è [y, z], visto
              di lato, con "z" è [x, y], visto di fronte. "vetro": true = la pelle tagliata diventa vetro: i finestrini che l'originale ha solo dipinti
  ritocchi    [{"gruppo", "scatola", "rientra": m}]: la pelle nella scatola scende di tanto sotto quella che la copre. Due lamiere a un millimetro (il labbro
              del cofano sulla cappottatura) nel gioco si bucano a vicenda: trattini neri. La catena le elenca da sola, riga «LAMIERE A CONTATTO»
              Con "guarda": "giu" si muovono solo le facce che guardano in basso (il soffitto di un vano che buca l'ala: rientra negativo)
              [{"gruppo", "scatola", "orlo": giri}]: il bordo aperto a scalini torna una curva
  triangoli   gruppo → quanti ne restano; "lontano"
  nascosti    false = tiene anche la pelle che non si vede da nessuna parte (vedi nascosti.py)
  lontano     gruppi che si vedono anche da lontano
  livrea, livree   vedi livrea.py. Si dipinge solo dove l'originale è vernice («vernici»: parte del nome dei materiali); il resto tiene il suo colore
  usura       {"consumo": […], "fumo": […], "metallo", "scaglie", "metallico"}: vernice scrostata e nero degli scarichi, come in risana.py
  tinte       materiale dell'originale → {"colore", "ruvido", "metallo"}: per correggere un colore dell'originale che non è vernice;
              {"per": colore} invece lo moltiplica e tiene il disegno (la cabina bianca dell'F6F torna verde)
  misure_vere, scheda, risorse, texture, ruvido, normali_esatte   come in prepara_aereo.py
  normali_piane  soglia (su 255) sotto cui la mappa delle normali si spiana: con normali_esatte il file pesa molto meno
"""
import argparse
import json
import math
import re
import sys
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

sys.path.insert(0, str(Path(__file__).resolve().parent))
import base as B  # noqa: E402
import cruscotto  # noqa: E402
import torrette  # noqa: E402
import vano  # noqa: E402
import forma  # noqa: E402
import livrea as L  # noqa: E402
import prepara_aereo as P  # noqa: E402
from consegna import consegna  # noqa: E402
import rotondo  # noqa: E402
from nascosti import togli_nascosti  # noqa: E402

FINTI = ('taglio', 'vano', 'sotto', 'interno')          # materiali aggiunti, agli stessi posti che usa prepara_aereo.py (1-4)
MOBILI = P.MOBILI
STACCO = 60.0                                           # m fra un gruppo e l'altro mentre si cuociono: nessuno sporca il vicino


# ------------------------------------------------------------------ dal file ai pezzi

def orienta(o, trasparenti, raggi=24):
    """un originale coi materiali a due facce non dice qual è il davanti dei triangoli, e nel gioco se ne vede uno solo: i pezzi chiusi si girano
    in fuori, quelli aperti (pelle, vasca della cabina) dalla parte da cui si vede il cielo, vetri a parte"""
    vetro = np.array([bool(re.search(trasparenti, m.name)) for m in o.data.materials])
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=5e-5); bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update(); com_era = [f.normal.copy() for f in bm.faces]; bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.faces.ensure_lookup_table(); bm.faces.index_update()
    coppie = np.array([[f.index for f in e.link_faces] for e in bm.edges if len(e.link_faces) == 2]).reshape(-1, 2); n = len(bm.faces)
    k, gruppo = connected_components(coo_matrix((np.ones(len(coppie), np.int8), coppie.T), shape=(n, n)), directed=False)
    aperto = np.zeros(k, bool)
    for e in bm.edges:
        if len(e.link_faces) != 2:
            aperto[[gruppo[f.index] for f in e.link_faces]] = True
    q = np.array([[v.co[:] for v in f.verts] for f in bm.faces]); norma = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); area = np.linalg.norm(norma, axis=1)
    volume = np.bincount(gruppo, np.einsum('ij,ij->i', q[:, 0] - q.reshape(-1, 3).mean(0), norma), k)
    opache = [f.verts[:] for f in bm.faces if not vetro[f.material_index]]; bm.verts.index_update()
    aria = BVHTree.FromPolygons([v.co[:] for v in bm.verts], [[v.index for v in f] for f in opache])
    caso = np.random.default_rng(7); gira = np.zeros(k, bool); ordine = np.argsort(gruppo, kind='stable'); inizi = np.searchsorted(gruppo[ordine], np.arange(k + 1))
    for g in range(k):
        if not aperto[g]:
            gira[g] = volume[g] < 0; continue
        ff = ordine[inizi[g]:inizi[g + 1]]; a = area[ff]
        if a.sum() < 1e-9:
            continue
        voto = peso = 0
        for i in caso.choice(ff, min(len(ff) * 2, 90), p=a / a.sum()):
            c = Vector(q[i].mean(0)); w = Vector(norma[i] / max(area[i], 1e-12))
            for d in caso.normal(size=(raggi, 3)):
                d = Vector(d).normalized(); s = 1 if d.dot(w) > 0 else -1
                libero = (aria.ray_cast(c + w * s * 1e-3, d)[0] is None) * abs(d.dot(w)); voto += s * libero; peso += libero
        # le alette del motore il cielo non lo vedono da nessuna parte: restano come le ha fatte l'autore
        gira[g] = voto < 0 if abs(voto) > .25 * peso and peso > 3 else sum(area[i] * (1 if Vector(norma[i]).dot(com_era[i]) > 0 else -1) for i in ff) < 0
    bmesh.ops.reverse_faces(bm, faces=[f for f in bm.faces if gira[gruppo[f.index]]])
    bm.normal_update(); girate = sum(f.normal.dot(w) < 0 for f, w in zip(bm.faces, com_era))
    bm.to_mesh(o.data); bm.free(); B.di(f'orienta: {k} gusci, {int(aperto.sum())} aperti; girate {girate} facce su {n}')


def innesta(o, cartella, e):
    """un pezzo da un altro originale nostro (la mitragliatrice nella torretta vuota): si apre come il primo e ne resta ciò che sta nella scatola
    (o, con «pezzi», in una delle scatole, anche per materiale). «volte» posa una copia per voce, scalata e spostata (assi del gioco)"""
    if not (cartella / e['file']).exists():
        raise SystemExit(f"innesti: manca {cartella / e['file']} ({e.get('nota', '')})")
    n = apri(cartella / e['file'], e, False); z = Grezzo(n); buone = np.zeros(len(z.quante), bool)
    nomi = [m.name for m in n.data.materials]; mat = [set() for _ in z.quante]
    for i, m in set(zip(z.isola.tolist(), z.mat.tolist())):
        mat[i].add(nomi[m])
    for q in e.get('pezzi', [e]):
        s = np.array(q['scatola'], float); f = q.get('facce', [0, 1e9])
        quali = (z.giu >= s[:, 0]).all(1) & (z.su <= s[:, 1]).all(1) & (z.quante >= f[0]) & (z.quante <= f[-1] if len(f) > 1 else True)
        if 'materiale' in q and 'pezzi' in e:
            quali &= np.array([all(re.search(q['materiale'], x) for x in k) for k in mat])
        if not quali.any():
            raise SystemExit(f"innesti: in {e['file']} la scatola {q['scatola']} è vuota")
        buone |= quali
    presi = np.flatnonzero(buone)
    if 'pezzi' in e and 'nome' in e:                                              # i pezzi innestati si riconoscono dal materiale: «cabina…»
        for m in n.data.materials:
            m.name = e['nome']
    bm = bmesh.new(); bm.from_mesh(n.data); via = ~np.isin(z.isola, presi); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if via[f.index]], context='FACES'); bm.to_mesh(n.data); bm.free()
    B.di(f"innesto da {e['file']}: {len(presi)} isole, {len(n.data.polygons)} facce")
    copie = []
    for v in e.get('volte', [e]):
        c = n.copy(); c.data = n.data.copy(); bpy.context.scene.collection.objects.link(c)
        m = Matrix.Translation(P.B(v.get('sposta', [0, 0, 0])))
        if 'gira' in v:
            a, b = P.B(v['gira']['a']), P.B(v['gira']['b']); m = m @ Matrix.Translation(a) @ Matrix.Rotation(math.radians(v['gira']['gradi']), 4, b - a) @ Matrix.Translation(-a)
        if 'scala' in v:
            x, y, k = v['scala']; m = m @ Matrix.Diagonal((x, k, y, 1.0))
        c.data.transform(m); copie.append(c)
    bpy.data.objects.remove(n)
    return B.fondi([o, *copie], 'Originale')


def apri(file, r, primo=True):
    """tutto il file in una maglia sola, saldata, in posa e in metri"""
    if primo:
        B.vuota()
    prima = set(bpy.context.scene.objects); bpy.ops.import_scene.gltf(filepath=str(file)); nuovi = set(bpy.context.scene.objects) - prima
    maglie = [o for o in bpy.context.scene.objects if o in nuovi and o.type == 'MESH']
    for o in maglie:
        m = o.matrix_world.copy(); o.parent = None; o.data.transform(m); o.matrix_world = Matrix.Identity(4)
        if o.data.has_custom_normals:
            o.data.attributes.remove(o.data.attributes['custom_normal'])
    o = B.fondi(maglie, 'Originale')
    for x in list(bpy.context.scene.objects):
        if x != o and x not in prima:
            bpy.data.objects.remove(x)
    og = r['origine']
    v = {'-x': (-1, 0, 0), '+x': (1, 0, 0), '-y': (0, -1, 0), '+y': (0, 1, 0)}[og['muso']]
    giro = Matrix.Rotation(math.pi, 4, 'Z') if og['muso'] == '-y' else Vector(v).rotation_difference(Vector((0, 1, 0))).to_matrix().to_4x4()
    o.data.transform(giro)
    x = np.array([q.co.x for q in o.data.vertices])
    scala = og['apertura'] / np.ptp(x); mezzo = (x.min() + x.max()) / 2 * scala
    o.data.transform(Matrix.Translation(-P.B(og['centro'])) @ Matrix.Rotation(math.radians(-og.get('beccheggio', 0)), 4, 'X') @ Matrix.Translation((-mezzo, 0, 0)) @ Matrix.Scale(scala, 4))
    if 'stazioni' in og:
        forma.stazioni(o, og['stazioni'])
    if 'pianta' in og:                                          # la punta dell'ala vera, dove l'originale ce l'ha tagliata
        o.data.calc_loop_triangles(); t = np.array([q.vertices[:] for q in o.data.loop_triangles])
        v = np.array([q.co[:] for q in o.data.vertices]) @ np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]])
        for e in og['pianta']:
            v = forma.pianta(v, t, e)
        o.data.vertices.foreach_set('co', (v @ np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]])).ravel()); o.data.update()
    for q in r.get('prestiti', []):
        prima = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=str(Path(file).parent / q['file'])); nuovi = [x for x in bpy.data.objects if x not in prima]
        for x in nuovi:
            if x.type == 'MESH':
                m = x.matrix_world.copy(); x.parent = None; x.matrix_world = Matrix.Identity(4)
                x.data.transform(Matrix.Translation(P.B(q['arriva'])) @ Matrix.Scale(q.get('scala', 1), 4) @ Matrix.Translation(-P.B(q['centro'])) @ m)
                if x.data.has_custom_normals:
                    x.data.attributes.remove(x.data.attributes['custom_normal'])
                x.data.uv_layers.active.name = o.data.uv_layers.active.name
        o = B.fondi([o, *(x for x in nuovi if x.type == 'MESH')], 'Originale'); B.di(f"in prestito {q['file']}")
        for x in list(bpy.context.scene.objects):
            if x != o:
                bpy.data.objects.remove(x)
    if og.get('orienta'):
        orienta(o, og.get('trasparenti', 'transparent'))
    bm = bmesh.new(); bm.from_mesh(o.data)
    prima = len(bm.verts); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=5e-5); bmesh.ops.triangulate(bm, faces=bm.faces)
    visti = set(); doppie = []                                  # facce disegnate due volte, davanti e dietro: ne resta una (poi «raddrizza»)
    for f in bm.faces:
        k = tuple(sorted(v.index for v in f.verts)); doppie.append(f) if k in visti else visti.add(k)
    if doppie:
        bmesh.ops.delete(bm, geom=doppie, context='FACES_ONLY'); B.di(f'{len(doppie)} facce erano disegnate due volte')
    if og.get('stacca'):                                        # la cabina e i vetri cuciti alla pelle diventano isole loro
        bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len({f.material_index for f in e.link_faces}) > 1])
    bm.to_mesh(o.data); bm.free()
    B.di(f'originale: {len(o.data.polygons)} triangoli, scala {scala:.4f}, saldati {prima - len(o.data.vertices)} vertici')
    return o


def prepara_materiali(o, r):
    """i materiali aggiunti vanno ai posti 1-4 di ogni pezzo: i tagli di prepara_aereo.py scrivono lì"""
    suoi = list(o.data.materials); nuovi = []
    colori = r.get('colori', {})
    for n in FINTI:
        m = bpy.data.materials.new(n); d = colori.get(n, {'colore': [.1, .12, .1], 'ruvido': .6}); m['tinta'] = [*d['colore'], d['ruvido'], d.get('metallo', 0.0), 1.0 if n == 'taglio' else 0.0]; nuovi.append(m)
    ordine = [suoi[0], *nuovi, *suoi[1:]]
    k = np.empty(len(o.data.polygons), np.int32); o.data.polygons.foreach_get('material_index', k)
    k = np.where(k > 0, k + len(FINTI), 0)
    o.data.materials.clear()
    for m in ordine:
        o.data.materials.append(m)
    o.data.polygons.foreach_set('material_index', k)
    P.MATERIALI[:] = ordine
    # ogni materiale emette quello che si cuoce: colore, oppure (vernice sì o no, ruvidità, metallo)
    for m in ordine:
        m.use_nodes = True; nt = m.node_tree
        esce = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'); b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        em = nt.nodes.new('ShaderNodeEmission'); em.name = 'emette'
        due = nt.nodes.new('ShaderNodeCombineColor'); due.name = 'orm'
        vernice = any(re.search(v, m.name) for v in r['vernici'])
        t = m.get('tinta') or next(([*B.srgb(d['colore']), d.get('ruvido', .5), d.get('metallo', 0), 0] for k_, d in r.get('tinte', {}).items() if 'per' not in d and k_ in m.name), None)
        rgb = nt.nodes.new('ShaderNodeRGB'); rgb.name = 'fermo'
        per = next((d['per'] for k_, d in r.get('tinte', {}).items() if 'per' in d and re.search(k_, m.name)), None)
        if per and b.inputs['Base Color'].links:                # il disegno dell'originale resta, moltiplicato per una tinta
            x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*B.srgb(per), 1)
            nt.links.new(b.inputs['Base Color'].links[0].from_socket, x.inputs[6]); nt.links.new(x.outputs[2], b.inputs['Base Color'])
        colore = b.inputs['Base Color']
        rgb.outputs[0].default_value = (*(t[:3] if t else colore.default_value[:3]), 1)
        m['da'] = 'fermo' if t or not colore.links else 'tex'
        due.inputs[0].default_value = float(t[5]) if t else float(vernice)
        for i, nome, dove in ((1, 'Roughness', 3), (2, 'Metallic', 4)):
            if t or not b.inputs[nome].links:
                due.inputs[i].default_value = float(t[dove]) if t else float(b.inputs[nome].default_value)
            else:
                nt.links.new(b.inputs[nome].links[0].from_socket, due.inputs[i])
        m['esce'] = esce.name; m['bsdf'] = b.name


def mostra(quale):
    """colore, orm o normali: che cosa emettono gli originali"""
    for m in P.MATERIALI:
        nt = m.node_tree; esce = nt.nodes[m['esce']]; b = nt.nodes[m['bsdf']]
        if quale == 'normali':
            nt.links.new(b.outputs[0], esce.inputs[0]); continue
        da = nt.nodes['orm'].outputs[0] if quale == 'orm' else nt.nodes['fermo'].outputs[0] if m['da'] == 'fermo' else b.inputs['Base Color'].links[0].from_socket
        nt.links.new(da, nt.nodes['emette'].inputs[0]); nt.links.new(nt.nodes['emette'].outputs[0], esce.inputs[0])


class Grezzo:
    """la maglia dell'originale in matrici, con le isole"""

    def __init__(self, o, stacca=()):
        m = o.data; n = len(m.polygons)
        c = np.empty(len(m.vertices) * 3, np.float32); m.vertices.foreach_get('co', c); self.v = c.reshape(-1, 3)
        t = np.empty(n * 3, np.int32); m.loops.foreach_get('vertex_index', t); self.t = t.reshape(-1, 3)
        u = np.empty(n * 6, np.float32); m.uv_layers.active.data.foreach_get('uv', u); self.uv = u.reshape(-1, 3, 2)
        self.mat = np.empty(n, np.int32); m.polygons.foreach_get('material_index', self.mat)
        e = np.concatenate([self.t[:, [0, 1]], self.t[:, [1, 2]]])
        _, lab = connected_components(coo_matrix((np.ones(len(e), np.int8), (e[:, 0], e[:, 1])), shape=(len(self.v),) * 2), directed=False)
        _, self.isola = np.unique(lab[self.t[:, 0]], return_inverse=True)
        for m in stacca:                                                             # le facce di quel materiale fanno isola a parte
            k = self.mat == m; self.isola[k] += self.isola.max() + 1; _, self.isola = np.unique(self.isola, return_inverse=True)
        self.g = np.stack([self.v[:, 0], self.v[:, 2], -self.v[:, 1]], 1)            # nel sistema del gioco
        k = self.isola.max() + 1; q = self.g[self.t]
        self.giu = np.full((k, 3), np.inf); self.su = np.full((k, 3), -np.inf)
        for i in range(3):
            np.minimum.at(self.giu, self.isola, q[:, i]); np.maximum.at(self.su, self.isola, q[:, i])
        self.quante = np.bincount(self.isola)

    def oggetto(self, nome, quali):
        t = self.t[quali]; usati, nuovi = np.unique(t, return_inverse=True)
        return crea(nome, self.v[usati], nuovi.reshape(-1, 3), self.uv[quali], self.mat[quali])


def crea(nome, v, t, uv, mat):
    m = bpy.data.meshes.new(nome); n = len(t)
    m.vertices.add(len(v)); m.vertices.foreach_set('co', np.asarray(v, np.float32).ravel())
    m.loops.add(n * 3); m.loops.foreach_set('vertex_index', np.asarray(t, np.int32).ravel())
    m.polygons.add(n); m.polygons.foreach_set('loop_start', np.arange(n, dtype=np.int32) * 3)
    for x in P.MATERIALI:
        m.materials.append(x)
    m.polygons.foreach_set('material_index', np.asarray(mat, np.int32))
    m.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(uv, np.float32).ravel())
    m.update(calc_edges=True); m.validate()
    o = P.oggetto(nome, m); P.scegli([o]); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    return o


def nodo_di(voce, lato):
    n = voce.get('nodo', 'Corpo')
    if n == 'via':
        return n
    if voce.get('lati') == 'dx':
        return f"{n}_{'dx' if lato > 0 else 'sx'}"
    if voce.get('lati') == '2':
        return n if lato > 0 else n[:-1] + '4' if n.endswith('_3') else n + '_2'
    return n


def riconosci(z, r, nomi):
    """a ogni isola la sua voce: elenco di (gruppo, nodo, triangoli)"""
    voci = r['pezzi']; preso = [None] * len(z.quante); usate = [0] * len(voci)
    mat = [set() for _ in z.quante]
    for i, m in set(zip(z.isola.tolist(), z.mat.tolist())):
        mat[i].add(nomi[m])
    for i in range(len(z.quante)):
        a, b = z.giu[i], z.su[i]; lato = 1 if a[0] + b[0] > 0 else -1
        for k, q in enumerate(voci):
            s = np.array(q['scatola'], float)
            x0, x1 = (a[0], b[0]) if 'lati' not in q else (min(a[0] * lato, b[0] * lato), max(a[0] * lato, b[0] * lato))
            dentro = x0 >= s[0, 0] and x1 <= s[0, 1] and a[1] >= s[1, 0] and b[1] <= s[1, 1] and a[2] >= s[2, 0] and b[2] <= s[2, 1]
            if not dentro or 'materiale' in q and not all(re.search(q['materiale'], n) for n in mat[i]) or 'facce' in q and not q['facce'][0] <= z.quante[i] <= q['facce'][1]:
                continue
            preso[i] = (q['gruppo'] if q.get('nodo') != 'via' else 'via', nodo_di(q, lato)); usate[k] += 1; break
        else:
            preso[i] = ('?', 'via')
    for k, q in enumerate(voci):
        if not usate[k]:
            raise SystemExit(f"la voce {q.get('gruppo', 'via')} {q['scatola']} non prende nessun pezzo: la scatola è sbagliata")
    ignote = [i for i, p in enumerate(preso) if p[0] == '?']
    if ignote:
        for i in sorted(ignote, key=lambda i: -z.quante[i])[:60]:
            print(f"  ? {z.quante[i]:6d} facce  x[{z.giu[i][0]:.2f} {z.su[i][0]:.2f}] y[{z.giu[i][1]:.2f} {z.su[i][1]:.2f}] z[{z.giu[i][2]:.2f} {z.su[i][2]:.2f}] {sorted(mat[i])}")
        raise SystemExit(f'{len(ignote)} pezzi non sono in nessuna scatola: ognuno va messo in un gruppo o buttato')
    return preso


def specchia(maglia, lato):
    """la metà buona vale per tutte e due: di qua c'è un pannello aperto, una scritta. I vertici a cavallo della mezzeria ci vanno sopra"""
    bm = bmesh.new(); bm.from_mesh(maglia)
    for v in bm.verts:
        if abs(v.co.x) < 1.5e-3:
            v.co.x = 0
    bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=(0, 0, 0), plane_no=(-lato, 0, 0), clear_outer=True)
    piatte = [f for f in bm.faces if all(abs(v.co.x) < 1e-5 for v in f.verts)]          # stanno tutte sulla mezzeria: dopo sarebbero doppie
    bmesh.ops.delete(bm, geom=piatte, context='FACES')
    altra = [x for x in bmesh.ops.duplicate(bm, geom=[*bm.verts, *bm.edges, *bm.faces])['geom']]
    for v in (x for x in altra if isinstance(x, bmesh.types.BMVert)):
        v.co.x = -v.co.x
    bmesh.ops.reverse_faces(bm, faces=[x for x in altra if isinstance(x, bmesh.types.BMFace)])
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if abs(v.co.x) < 1e-5], dist=2e-5)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3]); bm.to_mesh(maglia); bm.free()


def meta(maglia):
    """resta la metà destra"""
    bm = bmesh.new(); bm.from_mesh(maglia); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x < 0], context='VERTS'); bm.to_mesh(maglia); bm.free()


def fetta(o, x0, x1):
    """la parte di un pezzo fra due piani |x| = x0 e x1, richiusa"""
    n = P.copia(o, o.name); bm = bmesh.new(); bm.from_mesh(n.data)
    s = 1 if sum(v.co.x for v in bm.verts) > 0 else -1
    for x, verso in ((x0, -1), (x1, 1)):
        q = bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=(x * s, 0, 0), plane_no=(verso * s, 0, 0), clear_outer=True)
        lati = [e for e in q['geom_cut'] if isinstance(e, bmesh.types.BMEdge)]
        if lati:
            for f in bmesh.ops.holes_fill(bm, edges=[e for e in lati if e.is_boundary], sides=0)['faces']:
                f.material_index = P.TAGLIO
    bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(n.data); bm.free()
    if len(n.data.polygons) < 20:
        raise SystemExit(f'{o.name}: fra x {x0} e {x1} non c\'è niente')
    return n


# ------------------------------------------------------------------ perni

def cerniera_da_sola(punti, asse):
    """l'asse di una superficie mobile: il centro del suo naso tondo a due stazioni. punti nel sistema del gioco"""
    i = 0 if asse == 'x' else 1; spesso = 1 if asse == 'x' else 0
    u = np.abs(punti[:, 0]) if asse == 'x' else punti[:, 1]
    s = 1 if punti[:, 0].mean() > 0 else -1
    a, b = u.min(), u.max(); fuori = []
    for k in (.18, .82):
        c = a + (b - a) * k; q = punti[np.abs(u - c) < (b - a) * .06]
        davanti = q[:, 2].min(); corda = np.ptp(q[:, 2]); naso = q[q[:, 2] < davanti + corda * .22]
        r = np.ptp(naso[:, spesso]) / 2; p = np.zeros(3); p[i] = c; p[spesso] = (naso[:, spesso].max() + naso[:, spesso].min()) / 2; p[2] = davanti + min(r, corda * .22)
        if asse == 'x':
            p[0] *= s
        fuori.append(p)
    return fuori


def perno(a, b, asse):
    """la matrice del nodo: x lungo la cerniera verso destra (timone: y lungo la cerniera verso l'alto). a e b nel sistema del gioco"""
    a, b = P.B(a), P.B(b); d = (b - a).normalized(); c = (a + b) / 2
    if asse == 'x':
        x = d if d.x > 0 else -d; z = (Vector((0, 0, 1)) - x * x.z).normalized(); y = z.cross(x)
    else:
        z = d if d.z > 0 else -d; y = (Vector((0, 1, 0)) - z * z.y).normalized(); x = y.cross(z)
    return Matrix.Translation(c) @ Matrix((x, y, z)).transposed().to_4x4()


def verso_elica(o, centro):
    """1 = oraria vista dalla cabina: lo dice lo svergolamento delle pale (la faccia davanti guarda dalla parte opposta a dove la pala va)"""
    m = o.data; n = len(m.polygons); c, w, a = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32), np.empty(n, np.float32)
    m.polygons.foreach_get('center', c); m.polygons.foreach_get('normal', w); m.polygons.foreach_get('area', a); c, w = c.reshape(-1, 3), w.reshape(-1, 3)
    x, y = c[:, 0] - centro[0], c[:, 2] - centro[1]; r = np.hypot(x, y); k = (r > r.max() * .5) & (r < r.max() * .85) & (w[:, 1] > .3)
    return -int(np.sign((a * (w[:, 0] * y - w[:, 2] * x) / np.maximum(r, 1e-6))[k].sum()))


def punti_gioco(oggetti):
    v = []
    for o in oggetti:
        c = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', c); c = c.reshape(-1, 3); v.append(np.stack([c[:, 0], c[:, 2], -c[:, 1]], 1))
    return np.concatenate(v)


def perni(pezzi, r):
    fuori = {'Corpo': Matrix.Identity(4)}
    for nodo, gruppi in pezzi.items():
        if nodo in ('Corpo', 'Vetro') or nodo in fuori:
            continue
        base = nodo.replace('_sx', '_dx')
        if nodo.startswith('Elica'):
            c = Vector(r['elica']['fuori' if nodo.endswith(('_3', '_4')) else 'centro']); c.x *= -1 if nodo.endswith(('_2', '_4')) else 1; fuori[nodo] = Matrix.Translation(P.B(c))
            q = punti_gioco(gruppi.values()); B.di(f'{nodo}: raggio {np.hypot(q[:, 0] - c.x, q[:, 1] - c.y).max():.2f}, z da {q[:, 2].min():.2f} a {q[:, 2].max():.2f}')
            for g, o in gruppi.items():
                if np.ptp(punti_gioco([o])[:, 1]) < r['elica']['raggio']:           # solo le pale: un mozzo a parte non ha verso
                    continue
                if verso_elica(o, c) != r['elica'].get('verso', 1) * (-1 if r['elica'].get('opposte') and nodo.endswith('_2') else 1):
                    raise SystemExit(f'{nodo}, {g}: le pale sono svergolate per girare dalla parte opposta a «verso»')
            continue
        if nodo.startswith(('Carrello', 'Portello')):
            c = r['carrello'][base]['perno']; fuori[nodo] = Matrix.Translation(P.B((c[0] * (-1 if nodo.endswith('_sx') else 1), *c[1:]))); continue
        if not nodo.startswith(MOBILI):
            fuori[nodo] = Matrix.Identity(4); continue
        asse = 'y' if nodo.startswith('Timone') else 'x'; d = r.get('cerniere', {}).get(base.removesuffix('_2'))
        p = punti_gioco(gruppi.values())
        if d:
            s = -1 if nodo.endswith(('_sx', '_2')) else 1; a, b = (np.array(d[k], float) * (s, 1, 1) for k in 'ab')
        elif nodo == 'Equilibratore':                      # due metà, un nodo solo: la cerniera della destra, dritta di traverso
            a, b = cerniera_da_sola(p[p[:, 0] > 0], 'x'); m = (a + b) / 2; a, b = m * (-1, 1, 1), m
        else:
            a, b = cerniera_da_sola(p, asse)
        B.di(f'{nodo}: cerniera da {np.round(a, 3).tolist()} a {np.round(b, 3).tolist()}')
        fuori[nodo] = perno(a, b, asse)
    return fuori


# ------------------------------------------------------------------ riduzione, fodere

def tinta_unita(maglia, colore, ruvido, vernice=False, metallo=0.0):
    """un colore solo su tutta la maglia, al posto dei materiali dell'originale; vernice: la livrea ci può dipingere sopra"""
    nome = f'tinta {colore} {ruvido} {vernice}' + (f' {metallo}' if metallo else ''); mat = bpy.data.materials.get(nome)
    if not mat:
        mat = bpy.data.materials['vano'].copy(); mat.name = nome; nt = mat.node_tree
        nt.nodes['fermo'].outputs[0].default_value = (*B.srgb(colore), 1); nt.nodes['orm'].inputs[1].default_value = ruvido; nt.nodes['orm'].inputs[0].default_value = float(vernice); nt.nodes['orm'].inputs[2].default_value = metallo if metallo else nt.nodes['orm'].inputs[2].default_value; P.MATERIALI.append(mat)
    maglia.materials.clear(); maglia.materials.append(mat)
    for f in maglia.polygons:
        f.material_index = 0


def fodera(basso, d, gruppi):
    """la pelle di un guscio dentro la scatola, girata e spostata appena dentro: quello che si vede della cabina e dei cofani da dentro.
    La scatola taglia di netto. Con «fino_a» il bordo dell'apertura, che negli originali è a denti di sega, si liscia e sale fino a toccare quei
    gruppi (la rotaia del tettuccio): se no fra la fiancata e la rotaia si vede il cielo"""
    s = np.array(d['scatola'], float); specchio = s[0, 0] >= 0
    bm = bmesh.new(); bm.from_mesh(basso.data); segno = bm.edges.layers.int.new('apertura')
    for e in bm.edges:
        e[segno] = int(e.is_boundary)
    for i in range(3):
        for q in ((-s[0, 1], s[0, 1]) if i == 0 and specchio else s[i]):
            bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=P.B(np.where(np.arange(3) == i, q, 0).tolist()), plane_no=P.B(np.eye(3)[i].tolist()))

    def dentro(c):
        c = np.array([abs(c.x) if specchio else c.x, c.z, -c.y]); return ((c >= s[:, 0]) & (c <= s[:, 1])).all()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not dentro(f.calc_center_median())], context='FACES')
    if not bm.faces:
        raise SystemExit(f"fodera di {d['gruppo']}: nella scatola non c'è niente")
    bm.normal_update()
    if 'asse' in d:                                              # i risvolti che guardano già dentro, spostati, uscirebbero dalla pelle
        ax, ay = d['asse']
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if (f.calc_center_median().x - ax) * f.normal.x + (f.calc_center_median().z - ay) * f.normal.z <= 0], context='FACES')
        sposta = [(v, Vector((v.co.x - ax, 0, v.co.z - ay)).normalized()) for v in bm.verts]      # verso la mezzeria: su una pelle ridotta qualche normale mente
    else:
        sposta = [(v, v.normal.copy()) for v in bm.verts]
    for v, n in sposta:
        v.co -= n * d.get('dentro', .01)
    if 'fino_a' in d:
        orlo = [e for e in bm.edges if e[segno] and e.is_boundary]; vicini = {}
        for e in orlo:
            for v in e.verts:
                vicini.setdefault(v, []).append(e.other_vert(v))
        for _ in range(d.get('liscia', 25)):
            for v, c in [(v, v.co * .5 + (w[0].co + w[1].co) * .25) for v, w in vicini.items() if len(w) == 2]:
                v.co = c
        alberi = [BVHTree.FromObject(gruppi[g], bpy.context.evaluated_depsgraph_get()) for g in d['fino_a']]
        su = [v for v in bmesh.ops.extrude_edge_only(bm, edges=orlo)['geom'] if isinstance(v, bmesh.types.BMVert)]; passi = {}; accanto = {}; tutti = set(su)
        for v in su:
            c = next((c for c in (a.find_nearest(v.co, d.get('salto', .12))[0] for a in alberi) if c is not None), None)
            if c is not None:
                passi[v] = c - v.co
            accanto[v] = [w for w in (e.other_vert(v) for e in v.link_edges) if w in tutti]
        presi = set(passi)
        for _ in range(12):                                                       # chi non trova la rotaia sfuma verso i vicini: niente denti
            passi = {v: passi[v] if v in presi else sum((passi.get(w, Vector()) for w in w2), Vector()) / 2.2 for v, w2 in accanto.items()}
        for v, q in passi.items():
            v.co += q
        B.di(f"fodera di {d['gruppo']}: bordo portato fino a {d['fino_a']}, {len(presi)} punti su {len(su)}")
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-4)
    bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.reverse_faces(bm, faces=bm.faces)
    nuova = bpy.data.meshes.new('fodera'); bm.to_mesh(nuova); bm.free()
    tinta_unita(nuova, d['colore'], d.get('ruvido', .7))
    if not nuova.uv_layers:
        nuova.uv_layers.new(name='UVMap')
    for f in nuova.polygons:
        f.use_smooth = True
    return P.oggetto('fodera', nuova)


def togli_nascoste(o, scatola):
    """via le facce che guardano dentro il pezzo (manicotti, centine, la punta d'ala infilata sull'ala): a un millimetro dalla pelle, la riduzione
    le intreccia e la bucano di nero. Una faccia guarda dentro se la sua normale incontra il pezzo stesso: vale dove il pezzo è convesso"""
    m = o.data; s = np.array(scatola, float); bm = bmesh.new(); bm.from_mesh(m); bm.normal_update(); albero = BVHTree.FromBMesh(bm); via = []
    for f in bm.faces:
        c = f.calc_center_median(); g = np.array([abs(c.x) if s[0, 0] >= 0 else c.x, c.z, -c.y]); n = f.normal
        if n.length < .5 or not ((g >= s[:, 0]) & (g <= s[:, 1])).all():
            continue
        sopra = albero.ray_cast(c + n * 2e-4, n, 1.5)[3]                          # a pochi millimetri: un altro strato, che deve coprirla tutta
        if sopra is not None and (sopra > .015 or all(albero.ray_cast(v.co.lerp(c, .08) + n * 2e-4, n, .015)[0] is not None for v in f.verts)):
            via.append(f)
    bmesh.ops.delete(bm, geom=via, context='FACES'); bm.to_mesh(m); bm.free(); B.di(f'{o.name}: via {len(via)} facce nascoste')


def svuota(o, scatola, pianta=None, asse='y', vetro=''):
    """taglia il pezzo lungo la scatola (che vale per |x| se parte da zero o più) e butta quello che resta dentro. «pianta»: contorno convesso
    al posto dei fianchi della scatola, visto lungo «asse»: [x, z] dall'alto (y), [y, z] di lato (x), [x, y] di fronte (z). Con «vetro» le facce
    tagliate non si buttano: diventano un pezzo con quel nome, che combacia col foro (i finestrini che l'originale aveva solo dipinti)"""
    m = o.data; s = np.array(scatola, float); bm = bmesh.new(); bm.from_mesh(m); prima = len(bm.faces); lastre = []
    altri = [i for i in range(3) if i != 'xyz'.index(asse)]                 # gli assi del contorno, nel sistema del gioco
    lati = [(1, s[0])] if s[0, 0] < 0 else [(1, np.array([-s[0, 1], s[0, 1]]))] if s[0, 0] == 0 else [(1, s[0]), (-1, -s[0][::-1])]
    for verso, sx in lati:
        q = np.array([sx, s[1], s[2]]); c = q.mean(1); tagli = []
        if pianta:
            giri = []
            for d in pianta:
                p = c.copy(); p[altri] = d; p[0] = d[0] * verso if altri[0] == 0 else p[0]; giri.append(p)
            c = np.mean(giri, 0); lungo = np.eye(3)['xyz'.index(asse)]
            tagli = [(p, np.cross(lungo, k - p)) for p, k in zip(giri, giri[1:] + giri[:1])]
        for i in range(3):
            if not pianta or i not in altri:
                tagli += [(np.where(np.arange(3) == i, x, 0), np.eye(3)[i]) for x in q[i]]
        tagli = [(P.B(p.tolist()), P.B((n if n @ (c - p) > 0 else -n).tolist())) for p, n in tagli]

        def dentro(p, agio=0):
            return all((p - a).dot(n) >= -agio * n.length for a, n in tagli)
        for a, n in tagli:
            vicine = [f for f in bm.faces if any(dentro(v.co, .15) for v in f.verts) or dentro(f.calc_center_median(), .3)]
            tutto = list({*vicine, *(e for f in vicine for e in f.edges), *(v for f in vicine for v in f.verts)})
            bmesh.ops.bisect_plane(bm, geom=tutto, plane_co=a, plane_no=n)
        via = [f for f in bm.faces if dentro(f.calc_center_median())]
        lastre += [[v.co.copy() for v in f.verts] for f in via]
        bmesh.ops.delete(bm, geom=via, context='FACES')
    B.di(f'{o.name}: svuotata la scatola, facce {prima} -> {len(bm.faces)}'); bm.to_mesh(m); bm.free()
    if not vetro:
        return None
    g = bpy.data.meshes.new(vetro); punti = [v for f in lastre for v in f]; k = 0; facce = []
    for f in lastre:
        facce.append(range(k, k + len(f))); k += len(f)
    g.from_pydata(punti, [], [list(f) for f in facce]); v = bpy.data.objects.new(vetro, g); bpy.context.scene.collection.objects.link(v)
    g.materials.append(bpy.data.materials.new('lastra'))
    bm = bmesh.new(); bm.from_mesh(g); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(g); bm.free()
    for f in g.polygons:
        f.use_smooth = True
    return v


def giunte(oggetti, elenco, raggio=.03):
    """i montanti che l'originale lascia a mezz'aria: il capo (i vertici del suo stesso tubo entro `raggio` da «da») si trasla fino ad «a».
    Si stirano i triangoli che ci sono, non se ne fanno di nuovi. Un capo con x diversa da zero vale anche allo specchio.
    Il terzo punto di ogni voce (dietro il capo, sul tubo) serve solo a prove/modelli/prova_telai.gd"""
    for da, a, *_ in elenco:
        for s in (1, -1) if da[0] else (1,):
            p, q = (P.B((s * v[0], v[1], v[2])) for v in (da, a))
            ob, i = min(((o, v.index) for o in oggetti for v in o.data.vertices if (v.co - p).length < raggio), key=lambda c: (c[0].data.vertices[c[1]].co - p).length, default=(None, 0))
            if ob is None:
                raise SystemExit(f'giunte: nessun capo vicino a {[s * da[0], *da[1:]]}')
            bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
            capo = {bm.verts[i]}; coda = [bm.verts[i]]
            while coda:
                for e in coda.pop().link_edges:
                    for v in e.verts:
                        if v not in capo and (v.co - p).length < raggio:
                            capo.add(v); coda.append(v)
            for v in capo:
                v.co += q - p
            bm.to_mesh(ob.data); bm.free()


def spezza(o, z):
    """taglia il pezzo alla quota z: `o` tiene la parte davanti, torna un oggetto con quella dietro (aperta sul taglio)"""
    dietro = P.copia(o, o.name + '_dietro')
    for ob, tiene in ((o, 1), (dietro, -1)):
        bm = bmesh.new(); bm.from_mesh(ob.data)
        bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=(0, -z, 0), plane_no=(0, tiene, 0), clear_inner=True)
        bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(ob.data); bm.free()
    return dietro


def spezza_ali(o, x):
    """come `spezza`, ma di lato: `o` tiene il centro dell'aereo, torna un oggetto con le due ali oltre ±x (aperte sul taglio)"""
    ali = P.copia(o, o.name + '_ali')
    for ob, centro in ((o, True), (ali, False)):
        bm = bmesh.new(); bm.from_mesh(ob.data)
        for l in (1, -1):
            bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=(l * x, 0, 0), plane_no=(1, 0, 0))
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if (abs(f.calc_center_median().x) > x) == centro], context='FACES')
        bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(ob.data); bm.free()
    return ali


def ricuci(davanti, dietro, z, sul_taglio=None):
    """il contrario di `spezza`: via il tappo nato per tagliare i timoni, e i due bordi tornano uno"""
    sul_taglio = sul_taglio or (lambda v: abs(v.co.y + z) < 1e-4)
    bm = bmesh.new(); bm.from_mesh(dietro.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(sul_taglio(v) for v in f.verts)], context='FACES'); bm.to_mesh(dietro.data); bm.free()
    nome = davanti.name; o = B.fondi([davanti, dietro], nome)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if sul_taglio(v)], dist=2e-4); bm.to_mesh(o.data); bm.free()
    return o


def distacca(o, pianta, lato, nome):
    """un flap già disegnato sotto l'ala ma cucito a lei: dentro il contorno (visto dall'alto) si stacca tutto ciò che ha altra pelle sopra"""
    bm = bmesh.new(); bm.from_mesh(o.data)
    giri = [np.array([x * lato, 0, z]) for x, z in pianta]; c = np.mean(giri, 0); tagli = []
    for p, k in zip(giri, giri[1:] + giri[:1]):
        n = np.cross([0, 1, 0], k - p); tagli.append((P.B(p.tolist()), P.B((n if n @ (c - p) > 0 else -n).tolist()).normalized()))

    def dentro(p, agio=0):
        return all((p - a).dot(n) >= -agio for a, n in tagli)
    for a, n in tagli:
        vicine = [f for f in bm.faces if any(dentro(v.co, .15) for v in f.verts) or dentro(f.calc_center_median(), .3)]
        bmesh.ops.bisect_plane(bm, geom=list({*vicine, *(e for f in vicine for e in f.edges), *(v for f in vicine for v in f.verts)}), plane_co=a, plane_no=n)
    bmesh.ops.triangulate(bm, faces=bm.faces); bm.faces.ensure_lookup_table(); albero = BVHTree.FromBMesh(bm)

    def coperta(c):                                             # la pelle dell'ala guarda in su: il soffitto di un vano che la buca di un pelo non conta
        for _ in range(8):                                      # sopra la pelle di sotto ci può essere un secondo foglio: si passa oltre
            p, n, _, _ = albero.ray_cast(c + Vector((0, 0, .0015)), Vector((0, 0, 1)))
            if p is None or n.z > 0:
                return p is not None
            c = p
        return False
    suo = {f.index for f in bm.faces if dentro(f.calc_center_median()) and coperta(f.calc_center_median())}
    bm.to_mesh(o.data); bm.free(); flap = P.copia(o, nome)
    for ob, tiene in ((o, False), (flap, True)):
        bm = bmesh.new(); bm.from_mesh(ob.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if (f.index in suo) != tiene], context='FACES'); bm.to_mesh(ob.data); bm.free()
    B.di(nome, 'staccato,', len(suo), 'facce')
    return flap


def estrai(o, scatola, nome):
    """la parte di un pezzo che sta in una scatola diventa un pezzo a sé: la deriva cucita alla fusoliera, che da sola si chiude e si taglia"""
    s = np.array(scatola, float); bm = bmesh.new(); bm.from_mesh(o.data)
    dentro = lambda p, agio=0: all(s[i, 0] - agio <= v <= s[i, 1] + agio for i, v in enumerate((p.x, p.z, -p.y)))
    for i in range(3):
        for x in s[i]:
            vicine = [f for f in bm.faces if any(dentro(v.co, .3) for v in f.verts) or dentro(f.calc_center_median(), .5)]
            tutto = list({*vicine, *(e for f in vicine for e in f.edges), *(v for f in vicine for v in f.verts)})
            bmesh.ops.bisect_plane(bm, geom=tutto, plane_co=P.B(np.where(np.arange(3) == i, x, 0).tolist()), plane_no=P.B(np.eye(3)[i].tolist()))
    bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); n = P.copia(o, nome)
    for ob, tieni in ((o, False), (n, True)):
        bm = bmesh.new(); bm.from_mesh(ob.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if dentro(f.calc_center_median()) != tieni], context='FACES'); bm.to_mesh(ob.data); bm.free()
    B.di(f'{nome}: {len(n.data.polygons)} facce da {o.name}'); return n


def ritocca(o, d):
    """abbassa una pelle sotto quella che la copre («rientra»), o arrotonda un bordo aperto a scalini («orlo»)"""
    m = o.data; s = np.array(d['scatola'], float); bm = bmesh.new(); bm.from_mesh(m); bm.normal_update()

    def dentro(v):
        q = (abs(v.co.x) if s[0, 0] >= 0 else v.co.x, v.co.z, -v.co.y)
        return all(a <= x <= b for x, (a, b) in zip(q, s))
    if 'rientra' in d:
        presi = [(v, v.normal.copy()) for v in bm.verts if dentro(v) and (d.get('guarda') != 'giu' or v.normal.z < -.5)]
        for v, n in presi:
            v.co -= n * d['rientra']
    else:
        orlo = {v: [e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bm.verts if v.is_boundary and dentro(v)}
        presi = [v for v, w in orlo.items() if len(w) == 2]
        for _ in range(d['orlo']):
            nuovi = [(v, v.co * .5 + (orlo[v][0].co + orlo[v][1].co) * .25) for v in presi]
            for v, c in nuovi:
                v.co = c
    if not presi:
        raise SystemExit(f"ritocchi di {d['gruppo']}: nella scatola non c'è niente")
    bm.to_mesh(m); bm.free(); m.update(); B.di('ritocco', d['gruppo'], len(presi), 'vertici')


def a_contatto(gruppi, quanto=.0025):
    """dove la pelle di un gruppo sta appena sotto quella di un altro: a quella distanza, ridotte e viste da lontano, si bucano a vicenda"""
    alberi = {}
    for k, o in gruppi.items():
        bm = bmesh.new(); bm.from_mesh(o.data); alberi[k] = BVHTree.FromBMesh(bm); bm.free()
    for k, o in gruppi.items():
        for altro, albero in alberi.items():
            if altro == k:
                continue
            sotto = []
            for v in o.data.vertices:
                p, n, _, dist = albero.find_nearest(v.co, quanto)
                if p is not None and n.dot(v.normal) > .8 and -quanto < (v.co - p).dot(n) < -1e-5:
                    sotto.append((v.co.x, v.co.z, -v.co.y))
            if len(sotto) > 20:
                q = np.array(sotto); B.di(f'LAMIERE A CONTATTO: {k} sotto {altro}, {len(q)} vertici,', [[round(float(a), 2), round(float(b), 2)] for a, b in zip(q.min(0), q.max(0))])


def riduci(alto, quanti):
    b = P.copia(alto, alto.name + '_b'); n = len(b.data.polygons)
    if quanti < n:
        P.scegli([b]); m = b.modifiers.new('r', 'DECIMATE'); m.ratio = quanti / n; m.use_collapse_triangulate = True; bpy.ops.object.modifier_apply(modifier='r')
    return b


def briciole(o, nodo):
    """un'ala ridotta lascia in punta scaglie staccate: con flap, alettoni e timoni girerebbero nel vuoto (prova_cerniere_dentro_la_pelle)"""
    lungo = 2 if nodo == 'Timone' else 0; bm = bmesh.new(); bm.from_mesh(o.data); viste, isole = set(), []
    for v in bm.verts:
        if v in viste: continue
        giro, isola = [v], []
        while giro:
            q = giro.pop()
            if q in viste: continue
            viste.add(q); isola.append(q); giro += [e.other_vert(q) for e in q.link_edges]
        isole.append(isola)
    misura = lambda vv, asse: max(v.co[asse] for v in vv) - min(v.co[asse] for v in vv)
    tutta = [v for v in bm.verts]; intera = {a: misura(tutta, a) for a in (lungo, 1)}
    via = [v for i in isole for v in i if misura(i, lungo) < intera[lungo] * .12 and misura(i, 1) < intera[1] * .5]
    if via and len(via) < len(tutta) / 2: bmesh.ops.delete(bm, geom=via, context='VERTS'); bm.to_mesh(o.data)
    bm.free()


def luci(alto, basso):
    """le normali del pezzo intero sul pezzo ridotto: la luce scorre come sull'originale, non sui triangoli lunghi della riduzione.
    Sui bordi sottili (bordo d'uscita di un alettone) la più vicina è quella dell'altra faccia e verrebbe una lama nera: lì resta la sua"""
    sue = np.empty(len(basso.data.loops) * 3, np.float32); basso.data.corner_normals.foreach_get('vector', sue); sue = sue.reshape(-1, 3)
    P.scegli([basso]); m = basso.modifiers.new('luci', 'DATA_TRANSFER'); m.object = alto; m.use_loop_data = True
    m.data_types_loops = {'CUSTOM_NORMAL'}; m.loop_mapping = 'NEAREST_POLYNOR'; bpy.ops.object.modifier_apply(modifier='luci')
    d = basso.data; q = np.empty(len(d.loops) * 3, np.float32); d.corner_normals.foreach_get('vector', q); q = q.reshape(-1, 3)
    f = np.empty(len(d.polygons) * 3, np.float32); d.polygons.foreach_get('normal', f); lati = np.empty(len(d.polygons), np.int32); d.polygons.foreach_get('loop_total', lati)
    f = np.repeat(f.reshape(-1, 3), lati, 0)        # un pezzo non ridotto ha ancora facce di quattro o più lati
    storte = (q * f).sum(1) < .5; q[storte] = sue[storte]
    storte = (q * f).sum(1) < .3; q[storte] = f[storte]
    d.normals_split_custom_set(q)


# ------------------------------------------------------------------ texture

def unisci(oggetti, nome, stacco=0.0, posa=None):
    """copie unite in un oggetto solo; con lo stacco ogni gruppo sta per conto suo. posa: nodo → matrice da applicare"""
    copie = []
    for i, o in enumerate(oggetti):
        c = P.copia(o, nome); c.data.transform(Matrix.Translation((stacco * i, 0, 0))); copie.append(c)
    return B.fondi(copie, nome)


def cuoci_tutto(gruppi, lato, r):
    """gruppi: [(alto, basso)]. Torna le mappe cotte (riga 0 in alto) e l'oggetto basso intero al suo posto vero"""
    alto = unisci([a for a, _ in gruppi], 'alto', STACCO); basso = unisci([b for _, b in gruppi], 'basso', STACCO)
    m = B.materiale('cotto'); basso.data.materials.clear(); basso.data.materials.append(m)
    for p in basso.data.polygons:
        p.material_index = 0
    sporge = r.get('distanza_trasferimento', .02); px = {}
    for quale, l, campioni in (('colore', lato, 4), ('orm', lato, 1), ('normali', lato, 1)):
        mostra(quale)
        q = B.cuoci(basso, 'NORMAL' if quale == 'normali' else 'EMIT', l, [alto], sporge, sporge * 3, campioni, 0)
        px[quale] = riempi(q)
    P.butta(alto); P.butta(basso)
    return px


def riempi(q):
    return P.riempi(q)[..., :3]


def occlusione(pezzi_bassi, lato):
    """ogni nodo si guarda senza quelli che gli si muovono accanto: in volo il carrello non fa ombra e la cerniera non è una riga nera"""
    sc = bpy.context.scene; sc.world = sc.world or bpy.data.worlds.new('w'); sc.world.light_settings.distance = 1.2; sc.cycles.samples = 24
    sc.render.engine = 'CYCLES'; sc.render.bake.margin = 0
    im = bpy.data.images.new('ao', lato, lato, float_buffer=True, is_data=True); im.generated_color = (1, 1, 1, 0)
    m = B.materiale('ao'); B._nodo_cottura(m, im); tutti = [(n, o) for n, g in pezzi_bassi.items() for o in g]
    for o in bpy.context.scene.objects:
        o.hide_render = True
    for _, o in tutti:
        o.data.materials.clear(); o.data.materials.append(m)
        for p in o.data.polygons:
            p.material_index = 0
    for nodo, gruppi in pezzi_bassi.items():
        for n, o in tutti:
            o.hide_render = n != nodo
        for o in gruppi:
            P.scegli([o]); bpy.ops.object.bake(type='AO', use_clear=False, use_selected_to_active=False)
    px = np.empty(lato * lato * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(lato, lato, 4)[::-1].copy()
    B.di('occlusione', lato)
    return riempi(px)[..., 0]


def usura(col, orm, alto, p, n, u):
    """vernice scrostata fino al metallo e nero degli scarichi: gli stessi numeri di risana.py"""
    corre = B.rumore(p, [.05, .05, .9], 3) * .6 + B.rumore(p, [.018, .018, .4], 4) * .4
    for f in u.get('fumo', []):
        for s in ((1, -1) if f['da'][0] else (1,)):
            z = p[..., 2] - f['da'][2]; t = np.clip(z / f['lungo'], 0, 1); largo = f['largo'] * (.35 + .65 * t)
            dist = np.hypot(p[..., 0] - f['da'][0] * s, p[..., 1] - f['da'][1] - f.get('scende', 0) * t)
            k = np.exp(-(dist / largo) ** 2) * np.clip((z + .15) / .45, 0, 1) ** 1.5 * (1 - t) ** .8 * (.55 + .45 * corre)
            if 'su' in f:
                k = k * L._dove({'su': f['su']}, p, n)
            col *= (1 - f.get('forza', .75) * np.clip(k * 1.3, 0, 1))[..., None]; orm[..., 1] += .25 * k
    if u.get('consumo'):
        c = u.get('scaglie', 1.0); m = u.get('metallico', .8)                  # scaglie: quanto sono grandi rispetto a quelle di risana.py
        s = .5 * B.rumore(p, [.10 * c, .10 * c, .16 * c], 7) + .3 * B.rumore(p, [.03 * c, .03 * c, .05 * c], 8) + .2 * B.rumore(p, [.011 * c, .011 * c, .016 * c], 9)
        k = np.zeros(p.shape[:2], np.float32)
        for g in u['consumo']:
            k = np.maximum(k, np.clip((s - (1 - g['quanto'])) * 22, 0, 1) * L._dove(g['dove'], p, n))
        col += (B.srgb(u.get('metallo', '#B6B8B6')) - col) * k[..., None]
        orm[..., 2] = np.maximum(orm[..., 2], k * m); orm[..., 1] += (.38 - orm[..., 1]) * k
        alto -= k * .0003


def dipingi(px, basso, dati, r, lavoro, nome):
    """la livrea sulle mappe cotte: solo dove l'originale è vernice. Torna colore, orm, normali lineari 0..1, riga 0 in alto"""
    lato = px['colore'].shape[0]; vern = np.clip(px['orm'][..., 0], 0, 1)[..., None]
    f = [B.salva(px['colore'], f'{lavoro}/{nome}-colore.png'), B.salva(px['orm'], f'{lavoro}/{nome}-orm.png', True), B.salva(px['normali'], f'{lavoro}/{nome}-normali.png', True)]
    for im in list(bpy.data.images):
        if im.filepath and lavoro in im.filepath:
            bpy.data.images.remove(im)
    m = B.materiale_gioco('Cotto', *f); basso.data.materials.clear(); basso.data.materials.append(m)
    nodo = L.dipingi(m, dati, basso, lato, lavoro)
    col = L._leggi_immagine(nodo.image, lato)
    nm = next(n for n in m.node_tree.nodes if n.type == 'NORMAL_MAP').inputs['Color'].links[0].from_node.image
    q = np.empty(lato * lato * 4, np.float32); nm.pixels.foreach_get(q); nor = q.reshape(lato, lato, 4)[::-1, :, :3].copy()
    orm = px['orm'].copy(); alto = np.zeros((lato, lato), np.float32)
    if 'nudo' in dati:                                           # aereo in metallo: la livrea ha riscritto anche ruvidità e metallo
        k = next(n for n in m.node_tree.nodes if n.type == 'SEPARATE_COLOR').inputs[0].links[0].from_node.image
        k.pixels.foreach_get(q); orm[..., 1:3] = q.reshape(lato, lato, 4)[::-1, :, 1:3]
    if 'usura' in r:
        p = B.cuoci(basso, 'POSITION', lato, margine=4); p = np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1); n = L._normali(basso, lato)
        usura(col, orm, alto, p, n, r['usura'])
    col = px['colore'] + (col - px['colore']) * vern
    nor = px['normali'] + (nor - px['normali']) * vern
    orm = px['orm'] + (orm - px['orm']) * vern
    return col, orm, nor


def scrivi(col, orm, nor, cartella, nome, r, lato):
    """le immagini come le vuole vestito.gd"""
    P.salva(np.dstack([B.a_srgb(col), np.ones(col.shape[:2], np.float32)])[::-1], cartella / f'{nome}_colore', lato >= 2048)
    if orm is None:
        return
    if r.get('ruvido'):
        P.opaca(orm, r['ruvido'])
    mezza = (orm[::2, ::2] + orm[1::2, ::2] + orm[::2, 1::2] + orm[1::2, 1::2]) / 4
    P.salva(mezza[::-1], cartella / f'{nome}_orm', lato >= 2048)
    esatte = r.get('normali_esatte', False)
    if esatte:
        nor = nor.copy(); nor[..., 2] = 1.0
    if r.get('normali_piane'):          # il rumore della cottura sulle parti lisce: piatto pesa un megabyte in meno e non si vede
        nor = nor.copy(); piano = np.abs(nor[..., :2] - .5).max(-1) <= r['normali_piane'] / 255; nor[piano, :2] = 128 / 255
    P.salva(nor[::-1], cartella / f'{nome}_normali', lato >= 2048, esatte)


def lontano(alti, vetro, basso, colori, quanti, cartella, nome, lato=1024):
    """una maglia sola per la distanza. colori: livrea → immagine finita; '' = di serie"""
    pezzi = [P.copia(o, 'l') for o in alti]
    v = [P.copia(o, 'l') for o in vetro]
    intero = B.fondi(pezzi + v, 'intero'); b = P.riduci(intero, 'Lontano', quanti); P.butta(intero); P.stendi([b], .004)
    sorgente = P.copia(basso, 'sorgente'); scuro = B.materiale_emette('vetro_lontano'); scuro.node_tree.nodes['Emission'].inputs[0].default_value = (*B.srgb('#1f2a31'), 1)
    vetri = [P.copia(o, 'v') for o in vetro]
    for x in vetri:
        x.data.materials.clear(); x.data.materials.append(scuro)
        for p in x.data.polygons:
            p.material_index = 0
    m = B.materiale('lontano'); b.data.materials.append(m)
    for livrea, via in colori.items():
        im = B.immagine(via); e = B.materiale_emette('dipinto', im); sorgente.data.materials.clear(); sorgente.data.materials.append(e)
        q = riempi(B.cuoci(b, 'EMIT', lato, [sorgente, *vetri], .06, .18, 4, 0))
        P.salva(np.dstack([B.a_srgb(q), np.ones(q.shape[:2], np.float32)])[::-1], cartella / f"{nome}_lontano{'_' + livrea if livrea else ''}_colore", False)
    for x in (sorgente, *vetri):
        P.butta(x)
    m.node_tree.nodes.remove(m.node_tree.nodes['cottura'])
    return b


def anima(nodi, ricetta, secondi=2.0, fps=30):
    """«carrello»: da tutto su (0) a tutto giù. Come in prepara_aereo.py, ma la torsione è attorno alla gamba vera («gamba»: la sua direzione,
    se non è dritta) e ogni nodo può partire e arrivare quando vuole («tempi»)"""
    sc = bpy.context.scene; sc.render.fps = fps; ultimo = int(secondi * fps); sc.frame_start = 0; sc.frame_end = ultimo; az = bpy.data.actions.new('carrello')
    for nome, c in ricetta.items():
        for n, lato in ((nome.replace('_dx', '_sx'), -1), (nome, 1)) if nome.endswith('_dx') else ((nome, 1),):
            o = nodi[n]; o.rotation_mode = 'QUATERNION'; giu = o.matrix_basis.to_quaternion(); q = c['chiuso']; a, b = c.get('tempi', (.18, 1.0)); scala = o.matrix_basis.to_scale(); posto = o.location.copy(); via = P.B([x * (lato if i == 0 else 1) for i, x in enumerate(c.get('sposta', (0, 0, 0)))])
            g = P.B(c.get('gamba', (0, -1, 0))); g.x *= lato; g.normalize()
            o.animation_data_create(); o.animation_data.action = az; o.animation_data.action_slot = az.slots.new('OBJECT', n)
            if 'figlio_di' in c:
                o.parent = nodi[c['figlio_di'] if lato > 0 else c['figlio_di'].replace('_dx', '_sx')]; o.location = (0, 0, 0)
            for f in range(ultimo + 1):
                k = min(1, max(0, (f / ultimo - a) / (b - a))); k = 1 - k * k * (3 - 2 * k)
                o.rotation_quaternion = (Quaternion((0, 1, 0), math.radians(q.get('lato', 0) * lato) * k) @ Quaternion((1, 0, 0), math.radians(q.get('piega', 0)) * k)
                                         @ Quaternion(g, math.radians(q.get('torsione', 0) * lato) * k) @ giu)
                o.keyframe_insert('rotation_quaternion', frame=f)
                if 'sposta' in c:                                                 # la gamba si accorcia e rientra: a carrello chiuso si trova qui
                    o.location = posto + Vector(via) * k; o.keyframe_insert('location', frame=f)
                if c.get('sparisce'):
                    o.scale = scala * (0.001 if k > 0.98 else 1.0); o.keyframe_insert('scale', frame=f)
    sc.frame_set(ultimo)


# ------------------------------------------------------------------ uscita

def scrivi_scheda(fuori, r, finali, lont, lato):
    e = r['elica']; nome = r['id']
    angoli = lambda via: [o.matrix_world @ v.co for o in finali if not o.name.startswith(via) for v in o.data.vertices]      # i punti veri: la scatola di un timone girato sul perno è più grande di lui
    pt = angoli(('Elica', 'Carrello', 'Portello', 'Ruotino')); giu = [min(p[i] for p in pt) for i in range(3)]; su = [max(p[i] for p in pt) for i in range(3)]
    su[1] = max(p[1] for p in angoli(('Carrello', 'Portello', 'Ruotino')))
    if e.get('spingente'):                        # elica dietro: la lunghezza vera arriva alla punta dell'ogiva, non alla coda della fusoliera
        giu[1] = min(p[1] for p in angoli(('Carrello', 'Portello', 'Ruotino')))
    scatola = [[round(v, 3) for v in P.G(Vector((giu[0], su[1], giu[2])))], [round(v, 3) for v in P.G(Vector((su[0], giu[1], su[2])))]]
    s = {'id': nome, 'categoria': r.get('categoria', 'aereo'), 'nome': r['nome'], 'versione': r['scheda'].get('versione', 1), 'misure': [round(scatola[1][i] - scatola[0][i], 2) for i in range(3)], 'scatola': scatola,
         'scena': f"res://mezzi/{'navi' if r.get('categoria') == 'nave' else 'aerei'}/{nome}/{nome}.tscn", **{k: v for k, v in r['scheda'].items() if k != 'versione'}, 'materiali': ['vernice', 'vetro'],
         'triangoli': {'vicino': sum(len(p.vertices) - 2 for o in finali for p in o.data.polygons), 'lontano': len(lont.data.polygons)}, 'texture_px': lato, 'elica_verso': e.get('verso', 1)}
    s['punti'] = {**r['scheda'].get('punti', {}), 'eliche': [p for c in (e['centro'], e.get('fuori')) if c for p in (c, [-c[0], *c[1:]])[:2 if e.get('specchio') else 1]]}
    testi = [t for t in r['livrea'].get('insegne', []) if t['forma'] == 'testo' and t['lato'] == 'fianchi']
    if testi:
        s['scritte'] = [{'testo': t['testo'], 'centro': t['centro'], 'misura': t['misura']} for t in testi]
    if r.get('livree'):
        s['livree'] = [{'id': k, 'nome': v['nome']} for k, v in r['livree'].items()]
    (fuori / 'scheda.json').write_text(json.dumps(s, ensure_ascii=False, indent=1) + '\n')
    veri = r['misure_vere']
    for i, asse in ((0, 'apertura'), (2, 'lunghezza')):
        misura = s['misure'][i] - (veri.get('sporge', 0) if i == 2 else 0)
        if abs(misura / veri[asse] - 1) > .015:
            raise SystemExit(f'{asse}: {misura:.2f} m invece di {veri[asse]}')
    return s


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('ricetta'); ap.add_argument('--originale', required=True); ap.add_argument('--uscita', required=True)
    ap.add_argument('--veloce', action='store_true', help='texture a 1024, per provare'); ap.add_argument('--fino', default='', choices=['', 'elenco', 'pezzi', 'forma'])
    ap.add_argument('--innesti', default='', help='cartella degli altri originali (se manca, quella del primo)'); ap.add_argument('--lavoro', default='/tmp/modelli'); a = ap.parse_args(); Path(a.lavoro).mkdir(parents=True, exist_ok=True)
    r = json.loads(Path(a.ricetta).read_text()); fuori = Path(a.uscita); fuori.mkdir(parents=True, exist_ok=True); nome = r['id']; lato = 1024 if a.veloce else r.get('texture', 4096)
    # i finestrini dipinti («vetri» della livrea) servono ai modelli pieni: sopra un tettuccio vero sono riquadri scuri sui montanti (Avenger, 22/12)
    if any('vetri' in d for d in [r['livrea'], *r.get('livree', {}).values()]) and any(q.get('nodo') == 'Vetro' or q.get('gruppo') == 'vetro' for q in r['pezzi']):
        raise SystemExit('la livrea ha «vetri» ma il modello ha i vetri veri: togliere la voce')
    o = apri(a.originale, r)
    for e in r.get('innesti', []):
        o = innesta(o, Path(a.innesti or Path(a.originale).parent), e)
    prepara_materiali(o, r); z = Grezzo(o); nomi = [m.name for m in P.MATERIALI]; P.butta(o)
    if a.fino == 'elenco':
        elenca(z, nomi); return
    preso = riconosci(z, r, nomi)

    # nodo → gruppo → oggetto intero
    pezzi = {}
    chiavi = {}
    for i, (g, n) in enumerate(preso):
        if n != 'via':
            chiavi.setdefault((n, g), []).append(i)
    for (n, g), isole in chiavi.items():
        pezzi.setdefault(n, {})[g] = z.oggetto(f'{n}|{g}', np.isin(z.isola, isole))
    for q in r['pezzi']:
        for n, g in [(n, g) for n, g in pezzi.items() if q.get('gruppo') in g and any(k in q for k in ('chiudi', 'specchio', 'affusola', 'colore', 'gira', 'raddrizza', 'ribalta', 'rotondo', 'rovescia', 'sfoltisci', 'scala', 'specchio', 'sposta'))]:
            m = g[q['gruppo']].data
            if 'colore' in q:
                tinta_unita(m, q['colore'], q.get('ruvido', .7), q.get('vernice', False), q.get('metallo', 0.0))
            if 'scala' in q:                                     # attorno al centro della sua scatola
                c = punti_gioco([g[q['gruppo']]]); c = P.B(Vector((c.min(0) + c.max(0)).tolist()) / 2); k = q['scala']
                m.transform(Matrix.Translation(c) @ Matrix.Diagonal((k[0], k[2], k[1], 1)) @ Matrix.Translation(-c))
            if 'sfoltisci' in q:
                P.scegli([g[q['gruppo']]]); w = g[q['gruppo']].modifiers.new('meno', 'DECIMATE'); w.ratio = min(1, q['sfoltisci'] / len(m.polygons))
                bpy.ops.object.modifier_apply(modifier=w.name); m = g[q['gruppo']].data
            if 'affusola' in q:                                  # la x si stringe da z0 (per k0) a z1 (per k1)
                (z0, z1), (k0, k1) = q['affusola']['z'], q['affusola']['k']
                for v in m.vertices:
                    v.co.x *= k0 + (k1 - k0) * min(max((-v.co.y - z0) / (z1 - z0), 0), 1)
            if 'sposta' in q:
                m.transform(Matrix.Translation(P.B(q['sposta'])))
            if 'chiudi' in q:
                P.chiudi_buchi(g[q['gruppo']], q['chiudi'])
            if 'specchio' in q:
                specchia(m, 1 if q['specchio'] == 'dx' else -1)
            if 'gira' in q:
                s = -1 if n.endswith('_sx') else 1; da, fino_a = (P.B((s * q['gira'][k][0], *q['gira'][k][1:])) for k in 'ab')
                m.transform(Matrix.Translation(da) @ Matrix.Rotation(math.radians(q['gira']['gradi']), 4, (fino_a - da) * s) @ Matrix.Translation(-da))
            if 'ribalta' in q:                                   # x del piano allo specchio: |x|, a sinistra col segno meno
                c = q['ribalta'] * (-1 if n.endswith(('_sx', '_2', '_4')) else 1)
                m.transform(Matrix.Translation((c, 0, 0)) @ Matrix.Diagonal((-1, 1, 1, 1)) @ Matrix.Translation((-c, 0, 0))); m.flip_normals()
            if 'raddrizza' in q:
                bm = bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(m); bm.free()
            if 'rovescia' in q:
                m.flip_normals()
            if 'rotondo' in q:                                   # pochi triangoli: ognuno diventa una pezza curva (rotondo.py)
                P.scegli([g[q['gruppo']]]); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(q.get('vivo', 40)))
                B.di(q['gruppo'], 'arrotondato di %.0f mm' % (1000 * rotondo.arrotonda(g[q['gruppo']], q['rotondo'], q.get('fino', .03))))
    for d in r.get('ritocchi', []):
        for g in pezzi.values():
            if d['gruppo'] in g:
                ritocca(g[d['gruppo']], d)
    giunte([ob for n, g in pezzi.items() if n != 'Vetro' for ob in g.values()], r.get('giunte', []))
    for d in r.get('taglia', []):
        n = {'x': (1, 0, 0), 'y': (0, 1, 0), 'z': (0, 0, 1)}[d['asse']]
        for ob in [g[d['gruppo']] for g in pezzi.values() if d['gruppo'] in g]:
            bm = bmesh.new(); bm.from_mesh(ob.data); prima = len(bm.faces)
            bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=P.B([d['da'] * k for k in n]), plane_no=P.B(n), clear_outer=True)
            if not 0 < len(bm.faces) < prima:
                raise SystemExit(f"taglia {d['gruppo']}: {prima} facce prima, {len(bm.faces)} dopo, il piano non passa di lì")
            bm.to_mesh(ob.data); bm.free()
    for d in r.get('dividi', []):
        for lato_, s in (('dx', 1), ('sx', -1)):
            (intero,) = pezzi.pop(f"{d['nodo']}_{lato_}").values()
            for n, (x0, x1) in d['in'].items():
                pezzi[f'{n}_{lato_}'] = {n: fetta(intero, x0, x1)}
            P.butta(intero)
    segni = pezzi.pop('Segni', {}); dai_tagli = {}
    for d in r.get('estrai', []):
        pezzi['Corpo'][d['gruppo']] = estrai(pezzi['Corpo'][d['da']], d['scatola'], d['gruppo'])
    for k in r.get('tramezzi', []):                              # pareti dentro l'ala, cucite alla pelle: col taglio farebbero buchi
        B.di(f'{k}: tramezzi tolti', '%d di %d' % togli_nascosti(list(pezzi['Corpo'].values()), raggi=200000, solo=pezzi['Corpo'][k], bordo=0))
    for n, s in r.get('superfici', {}).items():
        ala = pezzi['Corpo'][s['da']]; copia = s.get('gemello') == 'copia'
        if copia:                                                # si taglia la sola destra: la sinistra è la sua copia allo specchio
            meta(ala.data)
        if 'oltre' in s:                                         # solo la coda della fusoliera: davanti la cabina resta aperta
            davanti, ala = ala, spezza(ala, s['oltre'])
        if 'ali_oltre' in s:                                     # solo le ali: `chiudi_buchi` su tutto l'aereo ammacca il bordo del tettuccio
            davanti, ala = ala, spezza_ali(ala, s['ali_oltre'])
        aperti = P.chiudi_buchi(ala, s.get('buchi', 1.2 if 'oltre' in s else .5))
        if aperti:
            raise SystemExit(f"{s['da']}: {aperti} spigoli aperti, il taglio di {n} non si può fare")
        for q, (ob, m) in P.fai_superfici(ala, {n: {**s, 'gemello': False} if copia else s}).items():
            P.togli_briciole(ob, .3); pezzi.setdefault(q, {})[n.replace('_dx', '')] = ob; dai_tagli[q] = m
            if copia:
                S = Matrix.Diagonal((-1, 1, 1, 1)); g = P.copia(ob, f'{q}_2|{n}'); g.data.transform(S); g.data.flip_normals()
                pezzi.setdefault(q + '_2', {})[n] = g; dai_tagli[q + '_2'] = S @ m @ S
        P.togli_briciole(ala, .3)
        if copia:
            specchia(ala.data, 1)
        if 'oltre' in s:
            pezzi['Corpo'][s['da']] = ricuci(davanti, ala, s['oltre'])
        if 'ali_oltre' in s:
            pezzi['Corpo'][s['da']] = ricuci(davanti, ala, 0, lambda v, x=s['ali_oltre']: abs(abs(v.co.x) - x) < 1e-4)
    for n, d in r.get('distacca', {}).items():
        for lato_, s in (('dx', 1), ('sx', -1)):
            pezzi[f'{n}_{lato_}'] = {n: distacca(pezzi['Corpo'][d['da']], d['pianta'], s, f'{n}_{lato_}')}
    for i, d in enumerate(r.get('nascoste', [])):
        ob = pezzi['Corpo'][d['gruppo']]
        if not d.get('tutte'):
            togli_nascoste(ob, d['scatola']); continue
        v = svuota(ob, d['scatola'], d.get('pianta'), d.get('asse', 'y'), f'vetro_{i}' if d.get('vetro') else '')
        if v:
            pezzi.setdefault('Vetro', {})[v.name] = v
    vetro = [ob for ob in pezzi.pop('Vetro', {}).values()]
    for n, g in pezzi.items():
        B.di(n, {k: len(ob.data.polygons) for k, ob in g.items()})
    pose = {**perni(pezzi, r), **dai_tagli}
    a_contatto(pezzi['Corpo'])
    if a.fino == 'pezzi':
        bpy.ops.wm.save_as_mainfile(filepath=str(Path(a.lavoro) / f'{nome}-pezzi.blend')); return

    if r.get('nascosti', True):                                  # ali dentro la fusoliera, fondi del motore: niente triangoli né texture per ciò che non si vede
        occhi = [P.B(p) for p in r['scheda'].get('punti', {}).get('occhi', [])]
        for n, g in pezzi.items():
            B.di(f'{n}: pelle nascosta tolta', '%d di %d' % togli_nascosti(list(g.values()), occhi if n == 'Corpo' else ()))
    # riduzione, gruppo per gruppo: i particolari piccoli non pagano per la fusoliera
    tri = r['triangoli']; bassi = {}
    for n, g in pezzi.items():
        for k, ob in g.items():
            quanti = tri.get(k)
            if quanti is None:
                raise SystemExit(f'triangoli: manca il gruppo {k} ({len(ob.data.polygons)} facce)')
            bassi.setdefault(n, {})[k] = riduci(ob, quanti)
            if n.split('_')[0] in ('Alettone', 'Flap', 'Equilibratore', 'Timone'): briciole(bassi[n][k], n.split('_')[0])
    for g, ob in segni.items():                                 # solo sul modello che si copia, non su quello che si vede
        for k in next(v['sopra'] for v in r['pezzi'] if v.get('nodo') == 'Segni' and v['gruppo'] == g):
            for n in pezzi:
                if k in pezzi[n]:
                    pezzi[n][k] = B.fondi([pezzi[n][k], P.copia(ob, 'segni')], pezzi[n][k].name)
        P.butta(ob)
    for i, d in enumerate(r.get('fodera', [])):
        guscio = riduci(bassi['Corpo'][d['gruppo']], d['triangoli']) if 'triangoli' in d else bassi['Corpo'][d['gruppo']]
        f = fodera(guscio, d, bassi['Corpo']); pezzi['Corpo'][f'fodera{i}'] = f; bassi['Corpo'][f'fodera{i}'] = P.copia(f, 'fodera_b')
        if 'triangoli' in d:
            P.butta(guscio)
    vb = [riduci(v, tri.get('vetro', 99999)) for v in vetro]
    tutti = [(n, k) for n, g in bassi.items() for k in g]; ob_bassi = [bassi[n][k] for n, k in tutti]
    for ob in ob_bassi:
        while ob.data.uv_layers:
            ob.data.uv_layers.remove(ob.data.uv_layers[0])
        ob.data.materials.clear()
    B.di('triangoli:', sum(len(ob.data.polygons) for ob in ob_bassi + vb), {f'{n}|{k}': len(bassi[n][k].data.polygons) for n, k in tutti})
    if a.fino == 'forma':
        for x in list(bpy.context.scene.objects):
            if x not in ob_bassi + vb:
                P.butta(x)
        bpy.ops.wm.save_as_mainfile(filepath=str(Path(a.lavoro) / f'{nome}-forma.blend')); return
    P.stendi(ob_bassi, .0012, [r.get('densita', {}).get(k, 1) for _, k in tutti]); B.di('steso')
    for n, k in tutti:
        luci(pezzi[n][k], bassi[n][k])
    px = cuoci_tutto([(pezzi[n][k], bassi[n][k]) for n, k in tutti], lato, r)
    ao = occlusione({n: list(g.values()) for n, g in bassi.items()}, lato // 4)
    intero = unisci(ob_bassi, 'intero'); dipinti = {}
    if r.get('nascoste'):                                        # gli strati rimasti si fanno ombra da soli: fuori il pezzo è convesso, lì l'ombra non c'è
        q = B.cuoci(intero, 'POSITION', lato // 4, margine=4); q = np.stack([np.abs(q[..., 0]), q[..., 2], -q[..., 1]], -1)
        for d in (d for d in r['nascoste'] if not d.get('tutte')):
            s = np.array(d['scatola'], np.float32); ao[((q >= s[:, 0] - .02) & (q <= s[:, 1] + .02)).all(-1)] = 1
    ao = np.kron(ao, np.ones((4, 4), np.float32)); ao = L.ndimage.uniform_filter(ao, 5)
    for livrea, dati in [('', r['livrea']), *r.get('livree', {}).items()]:
        col, orm, nor = dipingi(px, intero, dati, r, a.lavoro, nome)
        orm[..., 0] = ao
        base = f'{nome}_{livrea}' if livrea else nome
        scrivi(col, None if livrea else orm, nor, fuori, base, r, lato)
        dipinti[livrea] = B.salva(col, f'{a.lavoro}/{base}-finito.png')
    da_lontano = [ob for n, g in pezzi.items() for k, ob in g.items() if k in r['lontano']]
    lont = lontano(da_lontano, vetro, intero, dipinti, tri['lontano'], fuori, nome)
    P.butta(intero)

    # i nodi finali, ognuno nel riferimento del suo perno
    vernice = bpy.data.materials.new('vernice'); finali = []
    for n, g in bassi.items():
        ob = B.fondi(list(g.values()), n); ob.data.materials.clear(); ob.data.materials.append(vernice)
        for p in ob.data.polygons:
            p.material_index = 0
        for q in list(pezzi[n].values()):
            P.butta(q)
        ob.data.transform(pose[n].inverted()); ob.matrix_world = pose[n]; ob.name = n; ob.data.name = n; finali.append(ob)
    per_nome = {ob.name: ob for ob in finali}
    if vb:
        v = B.fondi(vb, 'Vetro'); v.data.materials.clear(); v.data.materials.append(bpy.data.materials.new('vetro')); v.data.name = 'Vetro'
        for p in v.data.polygons:
            p.material_index = 0
        finali.append(v)
    if r.get('carrello'):
        anima(per_nome, r['carrello'])
    for ob in finali + [lont]:
        ob.hide_render = False
    P.esporta(fuori / f'{nome}.glb', finali, animazioni=bool(r.get('carrello')))
    P.esporta(fuori / f'{nome}_lontano.glb', [lont])
    consegna(fuori, r)
    s = scrivi_scheda(fuori, r, finali, lont, lato)
    cruscotto.applica(fuori, r)
    torrette.applica(fuori / f'{nome}.glb', nome)   # le postazioni di torrette.json girano nel gioco
    vano.applica(fuori / f'{nome}.glb', nome)       # e il vano bombe di vano.json si apre
    B.di('fatto', s['triangoli'], s['misure'], s['scatola'])


def elenca(z, nomi):
    """le isole nel sistema della ricetta, le più grandi per prime: da qui si scrivono le scatole"""
    mat = [set() for _ in z.quante]
    for i, m in set(zip(z.isola.tolist(), z.mat.tolist())):
        mat[i].add(nomi[m])
    visti = {}
    for i in range(len(z.quante)):
        a, b = z.giu[i], z.su[i]
        c = (int(z.quante[i]), *np.round([max(abs(a[0]), abs(b[0])), a[1], b[1], a[2], b[2]], 1), tuple(sorted(mat[i]))); visti.setdefault(c, []).append(i)
    for c, l in sorted(visti.items(), key=lambda q: -q[0][0]):
        i = max(l, key=lambda j: z.su[j][0]); a, b = z.giu[i], z.su[i]
        print(f"{c[0]:6d} x{len(l)} x[{a[0]:.2f} {b[0]:.2f}] y[{a[1]:.2f} {b[1]:.2f}] z[{a[2]:.2f} {b[2]:.2f}] {','.join(c[-1])}")


if __name__ == '__main__':
    main()
