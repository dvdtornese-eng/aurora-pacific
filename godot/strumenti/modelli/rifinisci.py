"""Un originale buono ma sproporzionato o con pezzi rotti → l'originale sistemato, da passare a prepara_aereo.py.

  python rifinisci.py ricette/sbd.json --originale giocatore-sbd.glb --uscita /tmp/lavoro/sbd-rifinito.glb [--innesti cartella] [--fino forma]

Come risana.py non inventa la forma. A differenza di quello tiene il dettaglio e i colori del file: li ricopia su texture nuove, insieme a
quelli dei pezzi presi da altri originali nostri. Quando arriva un modello migliore questo passo si salta.

ricetta["rifinisci"]  (metri, sistema del gioco dopo «posa»: muso a -z, x al centro, y e z del file)
  posa      {"muso": "+y", "apertura": m, "beccheggio": gradi di muso alto, se il file è seduto sul ruotino}: l'apertura che dà la misura giusta alla FUSOLIERA; le ali si sistemano con «pianta»
  via       [{"cilindro": [x, y, raggio], "z": [a, b], "verso": "dentro"} | {"scatola": [[x0, x1], [y0, y1], [z0, z1]]}]: facce rotte da cancellare; il buco
            si chiude piano. Con "tocca": true vanno via anche le facce che nella scatola hanno un vertice solo (spine). «dentro»: dal bordo del cilindro («orlo», m) solo le facce che guardano l'asse, cioè la fodera di una cappottatura
  specchio  "sx" | "dx": la metà buona dell'aereo si copia dall'altra parte (un'ala staccata, scritte alla rovescia): si taglia a x = 0
  svuota    [{"cilindro": [x, y, raggio], "z": [a, b]} | {"scatola": …}]: dopo aver chiuso, la presa d'aria si riapre pulita e i mozziconi spariscono
            {"davanti": [x, y], "raggio": [r0, r1], "z": [a, b]}: tutto ciò che sta davanti al labbro della cappottatura (pale vecchie), labbro intatto
            «tranne»: [x, y, raggio] che resta (via le pale vecchie, non la cappottatura); «entro»: [[x0, x1], …] dove il taglio vale
  tappa     [{"dischi": [[x, z, raggio], …], "spesso": m}]: vani aperti sotto l'ala (carrello), richiusi con pelle nuova tirata fra i bordi.
            Con "raccorda": true tiene buoni tutti i punti del bordo: per spianare uno scalino fra due pelli a quote diverse. Con "punti":
            [[x, z, y], …] la pelle passa di lì invece che per il bordo (vano del ruotino: i portelli aperti nascondono il fianco)
            Con "prima": true si fa prima di «tesa», che poi liscia anche i bordi della toppa (nervature in rilievo da togliere)
  bordo     [{"x": [a, b], "centro": [[y, z], [y, z]], "angoli": [-60, 100]}]: bordo d'attacco bucato dal carrello, rifatto fra due sezioni buone
  spiana    [{"centro": [z, y], "raggio": m, "x|y|z": [a, b] facoltativi}]: insegne in rilievo sui fianchi, la pelle torna tesa.
            Con "sotto": true centro = [x, z] e vale per la pelle che guarda in giù (vani del carrello richiusi); "sopra": true per quella in su
  morbido   {"giri": 1, "spigolo": 40}: suddivisioni, e angolo oltre il quale uno spigolo resta vivo. Con "fermo": true il disegno
            non scivola sulla pelle (pannelli dritti): da usare quando la texture dell'originale è buona
            «giri» 0 = la maglia dell'originale è già fitta, non si tocca. Allora di solito va anche "texture_sue": true accanto a «rifinisci»:
            si tengono le texture del file (8192) invece di ricopiarle; pezze e vetri prendono un punto di tinta e li ridipinge la livrea
  tesa      {"onda": 0.5}: via le ammaccature più corte di «onda» metri (vengono dai triangoli grandi e storti degli originali poveri).
            I punti si muovono al massimo di «fino» (0.02 m); spigoli, bordi d'attacco e dettagli stretti restano fermi,
            e anche tutto ciò che sta nelle scatole «fermi»: [[[x0, x1], [y0, y1], [z0, z1]], …]. Con "dove": [[x0, x1], [y0, y1], [z0, z1]]
            si muove solo quella parte (un tettuccio bitorzoluto: "curva" 200 e «fino» largo). Una lista = più passate, una dopo l'altra
  cabina    {"z": [a, b], "davanzale": [[z, y], …], "fondo": [[z, y], …], "vasca": mezza larghezza, "spesso": 0.015,
             "vetri": [{"lato": "lati|dx|sx|sopra|davanti", "punti": […], "y"|"z": [a, b] fin dove arriva il taglio}],
             "interno": tinta della vasca}
            tettuccio pieno che si apre: vetri tagliati nel telaio, vasca scavata e foderata; vuole anche «arredo». Escono «Vetro» e «Cabina» a parte
  scavo     {"sposta": [y, z], "sezioni": [[z, [[x, y], …]], …], "davanzale": y, "interno": tinta}: tettuccio che è già un telaio aperto ma con dentro
            sedile e cruscotto fusi e informi: si svuota lungo le sezioni (mezzo profilo dal fondo alla cima, stesso numero di punti in ognuna)
            e si fodera sotto il davanzale; vuole anche «arredo». «sposta» = di quanto il sistema delle sezioni sta sopra questo (origine.centro)
  componi   originale fatto di tanti pezzi aperti: vedi componi.py. Allora «posa» sta lì dentro
  arredo    {"file", "componi": {…}, "facce", "tinta" della vernice}: sedile, cruscotto e strumenti da un altro originale a pezzi, nella vasca
  stazioni, pianta   vedi forma.py
  innesti   [{"file", "origine": come in prepara_aereo, "pezzi": [{"cilindro": [x, y, raggio], "z": [a, b]}], "facce", "scala", "sposta": [x, y, z]}]
"""
import argparse
import json
import math
import os
import sys
import tempfile

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from scipy import sparse
from scipy.sparse.linalg import splu, spsolve
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as B  # noqa: E402
import componi  # noqa: E402
import forma  # noqa: E402
import livrea  # noqa: E402
import prepara_aereo as P  # noqa: E402
import risana  # noqa: E402

BL = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)      # gioco → Blender


def leggi_punti(m):
    c = np.empty(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get('co', c)
    return c.reshape(-1, 3).astype(float) @ BL


def scrivi_punti(m, v):
    m.vertices.foreach_set('co', (v @ BL.T).astype(np.float32).ravel())
    m.update()


def nel_gioco(x, y, z):
    """un punto del sistema del gioco in quello di Blender"""
    return Vector((x, -z, y))


def cilindro(posto, z, lati=96):
    """posto = [x, y, raggio] o, se la bocca è ovale, [x, y, raggio, raggio in altezza]: solido per tagliare, non finisce mai nel modello"""
    (x, y, r), h, (z0, z1) = posto[:3], posto[-1], z
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=lati, radius1=r, radius2=r, depth=z1 - z0)
    me = bpy.data.meshes.new('taglio')
    bm.transform(Matrix.Translation((x, -(z0 + z1) / 2, y)) @ Matrix.Diagonal((1, 1, h / r, 1)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('taglio', me)
    bpy.context.scene.collection.objects.link(o)
    return o


def scatola(lati):
    """[[x0, x1], [y0, y1], [z0, z1]] del gioco → solido per tagliare"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = BL @ np.array([min(a) + abs(a[1] - a[0]) * (c + .5) for a, c in zip(lati, v.co)])
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('scatola')
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('scatola', me)
    bpy.context.scene.collection.objects.link(o)
    return o


def davanti(o, d):
    """solido che sta tutto davanti alla bocca del motore e la segue da vicino: toglie le pale vecchie appoggiate alla cappottatura senza toccarne
    il labbro. Dove passa una pala (davanti al labbro libero di più di 2,5 cm) la forma è quella dei due lati liberi accanto"""
    (x, y), (r0, r1), (z0, z1) = d['davanti'], d['raggio'], d['z']
    na, nr = 144, 48
    pelle = BVHTree.FromPolygons([v.co for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons])
    ang, rag = np.arange(na) * 2 * np.pi / na, np.linspace(r0, r1, nr)
    colpo = lambda a, r: pelle.ray_cast(Vector((x + r * np.cos(a), -z0, y + r * np.sin(a))), Vector((0, -1, 0)), z1 - z0)[0]
    z = np.array([[(lambda h: z1 if h is None else -h.y)(colpo(a, r)) for a in ang] for r in rag])
    for i in range(nr):
        libero = np.median(z[i][z[i] > np.median(z[i]) - .05])
        pala = z[i] < libero - .025
        pala |= np.roll(pala, 1) | np.roll(pala, -1) | np.roll(pala, 2) | np.roll(pala, -2)
        if pala.all():
            raise SystemExit(f'svuota davanti: a {rag[i]:.2f} m dal centro la bocca non ha un pezzo libero dalle pale')
        z[i] = np.where(pala, np.interp(ang, ang[~pala], z[i][~pala], period=2 * np.pi), z[i] - .004)
    z = np.minimum(z, z1)
    bm = bmesh.new()
    fila = lambda i, zz: [bm.verts.new((x + rag[i] * np.cos(a), -c, y + rag[i] * np.sin(a))) for a, c in zip(ang, np.broadcast_to(zz, na))]
    sotto = [fila(i, z[i]) for i in range(nr)]
    sopra = [fila(i, z0) for i in (0, nr - 1)]
    for a, b in [(sotto[i], sotto[i + 1]) for i in range(nr - 1)] + [(sotto[-1], sopra[1]), (sopra[1], sopra[0]), (sopra[0], sotto[0])]:
        for k in range(na):
            q = (k + 1) % na
            bm.faces.new((a[k], a[q], b[q], b[k]))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('davanti')
    bm.to_mesh(me)
    bm.free()
    t = bpy.data.objects.new('davanti', me)
    bpy.context.scene.collection.objects.link(t)
    return t


def togli_rotti(o, r):
    """via le facce indicate, poi il solido si richiude con facce piane"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    via = set()
    for d in r.get('via', []):
        for f in bm.faces:
            p = [(v.co.x, v.co.z, -v.co.y) for v in f.verts]
            if 'cilindro' in d:
                x, y, raggio = d['cilindro']
                q = all(math.hypot(a[0] - x, a[1] - y) < raggio and d['z'][0] < a[2] < d['z'][1] for a in p)
                if q and d.get('verso') == 'dentro':
                    c, n = f.calc_center_median(), f.normal
                    dist = math.hypot(c.x - x, c.z - y)
                    q = dist < d['orlo'] or (c.x - x) * n.x + (c.z - y) * n.z < 0
            else:
                q = (any if d.get('tocca') else all)(all(s[0] <= k <= s[1] for k, s in zip(a, d['scatola'])) for a in p)
            if q:
                via.add(f)
    bmesh.ops.delete(bm, geom=list(via), context='FACES')
    if 'specchio' in r:
        bm.to_mesh(o.data)
        raddoppia(o, r['specchio'])
        bm.clear()
        bm.from_mesh(o.data)
    isole = sorted(risana.isole(bm), key=len)
    briciole = [v for g in isole[:-1] for v in g]
    bmesh.ops.delete(bm, geom=briciole, context='VERTS')
    bm.to_mesh(o.data)
    bm.free()
    bpy.context.view_layer.update()                               # misure nuove
    aperti = P.chiudi_buchi(o, 0.2)
    B.di(f'tolte {len(via)} facce rotte e {len(briciole)} vertici staccati; restano {len(o.data.polygons)} facce, spigoli aperti {aperti}')
    if aperti:
        raise SystemExit('il solido non si chiude')
    for d in r.get('svuota', []):
        t = scatola(d['scatola']) if 'scatola' in d else davanti(o, d) if 'davanti' in d else cilindro(d['cilindro'], d['z'])
        for che, x in (('DIFFERENCE', 'tranne' in d and cilindro(d['tranne'], [-99, 99])), ('INTERSECT', 'entro' in d and scatola(d['entro']))):
            if x:
                opera(t, x, che)
                bpy.data.objects.remove(x)
        opera(o, t, 'DIFFERENCE')
        bpy.data.objects.remove(t)


def raddoppia(o, buona):
    """tiene la metà «buona» (sx o dx) e la ripete allo specchio; le due metà si saldano sulla mezzeria"""
    v = 1 if buona == 'dx' else -1
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=(0, 0, 0), plane_no=(v, 0, 0), clear_inner=True)
    for e in bm.verts:
        if abs(e.co.x) < 2e-3:
            e.co.x = 0
    nuovi = bmesh.ops.duplicate(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:])['geom']
    for e in nuovi:
        if isinstance(e, bmesh.types.BMVert):
            e.co.x = -e.co.x
    bmesh.ops.reverse_faces(bm, faces=[f for f in nuovi if isinstance(f, bmesh.types.BMFace)])
    bmesh.ops.remove_doubles(bm, verts=[e for e in bm.verts if abs(e.co.x) < 1e-6], dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    bm.to_mesh(o.data)
    bm.free()


def arrotonda(o, m):
    """ogni triangolo diviso in giri², e i punti nuovi portati sulla curva suggerita dalle normali (tassellazione di Phong): si muovono solo
    in altezza, quindi la texture resta dov'è. Sugli spigoli vivi vale la media dei due lati, così la pelle non si apre"""
    B.solo(o)
    B.applica(o, 'TRIANGULATE')
    if o.data.has_custom_normals:
        o.data.attributes.remove(o.data.attributes['custom_normal'])
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(m['spigolo']))
    me, k = o.data, m['giri']
    nf = len(me.polygons)
    leggi = lambda da, nome, larga, tipo=np.float32: (lambda a: (da.foreach_get(nome, a), a.reshape(-1, larga))[1])(np.empty(len(da) * larga, tipo))
    v = leggi(me.vertices, 'co', 3).astype(float)
    angoli = leggi(me.loops, 'vertex_index', 1, np.int32).reshape(nf, 3)
    nor = leggi(me.corner_normals, 'vector', 3).astype(float).reshape(nf, 3, 3)
    uv = leggi(me.uv_layers.active.data, 'uv', 2).reshape(nf, 3, 2)
    mat = leggi(me.polygons, 'material_index', 1, np.int32).ravel()
    ij = [(i, j) for i in range(k + 1) for j in range(k + 1 - i)]
    posto = {q: n for n, q in enumerate(ij)}
    b = np.array([(k - i - j, i, j) for i, j in ij]) / k
    p = v[angoli]
    piatto = np.einsum('qc,fcx->fqx', b, p)
    alto = np.einsum('fqcx,fcx->fqc', piatto[:, :, None] - p[:, None], nor)                      # quanto ogni punto sta sopra il piano di ogni vertice
    curvo = piatto - .75 * np.einsum('qc,fqc,fcx->fqx', b, alto, nor)
    # lo stesso punto visto da due triangoli: chiave = spigolo (vertici in ordine) e passo
    chiavi = np.empty((nf, len(ij), 3), np.int64)
    for q, (i, j) in enumerate(ij):
        c = (k - i - j, i, j)
        vivi = [n for n in range(3) if c[n]]
        if len(vivi) == 1:
            x = angoli[:, vivi[0]]
            chiavi[:, q] = np.stack([x, x, 0 * x], 1)
        elif len(vivi) == 2:
            x, y = angoli[:, vivi[0]], angoli[:, vivi[1]]
            chiavi[:, q] = np.stack([np.minimum(x, y), np.maximum(x, y), np.where(x < y, c[vivi[0]], c[vivi[1]])], 1)
        else:
            chiavi[:, q] = np.stack([-1 - np.arange(nf), np.full(nf, q), np.zeros(nf, int)], 1)
    _, quale = np.unique(chiavi.reshape(-1, 3), axis=0, return_inverse=True)
    quale = quale.ravel()
    quanti = np.bincount(quale)
    punti = np.stack([np.bincount(quale, curvo[..., x].ravel()) / quanti for x in range(3)], 1)
    tri = [(posto[i, j], posto[i + 1, j], posto[i, j + 1]) for i, j in ij if i + j < k]
    tri += [(posto[i + 1, j], posto[i + 1, j + 1], posto[i, j + 1]) for i, j in ij if i + j < k - 1]
    tri = np.array(tri)
    facce = quale.reshape(nf, -1)[:, tri].reshape(-1, 3)
    uvn = np.einsum('qc,fcx->fqx', b, uv)[:, tri].reshape(-1, 2)
    nuova = bpy.data.meshes.new(me.name)
    nuova.from_pydata(punti, [], facce)
    nuova.uv_layers.new(name=me.uv_layers.active.name).data.foreach_set('uv', uvn.astype(np.float32).ravel())
    nuova.polygons.foreach_set('material_index', np.repeat(mat, len(tri)).astype(np.int32))
    for x in me.materials:
        nuova.materials.append(x)
    o.data = nuova
    if P.chiudi_buchi(o, 0.02):
        raise SystemExit('la maglia arrotondata non si chiude')


def ammorbidisci(o, m):
    if m.get('fermo'):
        return arrotonda(o, m)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.join_triangles(bm, faces=bm.faces, cmp_uvs=True, angle_face_threshold=math.radians(25), angle_shape_threshold=math.radians(50))
    piega = bm.edges.layers.float.get('crease_edge') or bm.edges.layers.float.new('crease_edge')
    limite = math.radians(m['spigolo'])
    for e in bm.edges:
        a = e.calc_face_angle(0)
        e[piega] = min(1.0, max(0.0, (a - limite) / (limite * .4)))
    bm.to_mesh(o.data)
    bm.free()
    if o.data.has_custom_normals:
        o.data.attributes.remove(o.data.attributes['custom_normal'])
    B.applica(o, 'SUBSURF', levels=m['giri'], render_levels=m['giri'], uv_smooth='PRESERVE_BOUNDARIES')
    B.applica(o, 'TRIANGULATE')
    a = o.data.attributes.get('crease_edge')
    if a:
        o.data.attributes.remove(a)
    if P.chiudi_buchi(o, 0.02):                                   # due facce unite possono lasciare un doppione
        raise SystemExit('la maglia ammorbidita non si chiude')


def spiana(o, dischi):
    """la pelle dentro ogni disco diventa quella più tesa possibile fra i bordi (equazione della lastra sottile): sparisce il rilievo, resta la curva"""
    v = leggi_punti(o.data)
    n = len(v)
    e = np.empty(len(o.data.edges) * 2, np.int32)
    o.data.edges.foreach_get('vertices', e)
    e = e.reshape(-1, 2)
    w = 1 / np.maximum(np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1), 1e-4)
    A = sparse.coo_matrix((np.r_[w, w], (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()
    L = sparse.diags(np.asarray(A.sum(1)).ravel()) - A
    LL = (sparse.diags(1 / np.asarray(A.sum(1)).ravel()) @ L)
    LL = (LL.T @ LL).tocsr()
    alto = np.array([x.normal.z for x in o.data.vertices])
    for d in dischi:
        if d.get('sotto') or d.get('sopra'):
            dentro = (np.hypot(np.abs(v[:, 0]) - d['centro'][0], v[:, 2] - d['centro'][1]) < d['raggio']) & (alto < .5 if d.get('sotto') else alto > -.5)
        else:
            dentro = np.hypot(v[:, 2] - d['centro'][0], v[:, 1] - d['centro'][1]) < d['raggio']
        for k, a in (('x', np.abs(v[:, 0])), ('y', v[:, 1]), ('z', v[:, 2])):
            if k in d:
                dentro &= (a > d[k][0]) & (a < d[k][1])
        i, f = np.nonzero(dentro)[0], np.nonzero(~dentro)[0]
        prima = v[i].copy()
        v[i] = spsolve(LL[i][:, i].tocsc(), -LL[i][:, f] @ v[f])
        B.di(f'spianati {len(i)} vertici, spostati al massimo {np.linalg.norm(v[i] - prima, axis=1).max() * 100:.1f} cm')
    scrivi_punti(o.data, v)


def tesa(o, m):
    """la pelle come lastra sottile appoggiata sull'originale: le onde corte spariscono, le curve larghe no"""
    v = leggi_punti(o.data)
    n = len(v)
    e = np.empty(len(o.data.edges) * 2, np.int32)
    o.data.edges.foreach_get('vertices', e)
    e = e.reshape(-1, 2)
    nor = np.empty(n * 3, np.float32)
    o.data.vertices.foreach_get('normal', nor)
    nor = nor.reshape(-1, 3).astype(float) @ BL
    lung = np.maximum(np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1), 1e-4)
    due = lambda w: sparse.coo_matrix((np.r_[w, w], (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr()
    A = due(1 / lung)
    grado = np.asarray(A.sum(1)).ravel()
    vicini = due(np.ones(len(e)))
    passo = np.asarray(due(lung).sum(1)).ravel() / np.maximum(np.asarray(vicini.sum(1)).ravel(), 1)
    # curvatura: di quanto gira la normale per metro. Oltre «curva» è un bordo o un dettaglio, e resta com'è (con due giri di vicini)
    # normali medie in «largo» metri, solo fra punti che guardano dalla stessa parte: contano le pieghe larghe, non le grinze da togliere
    area = passo ** 2
    p = cKDTree(v).query_pairs(m.get('largo', .08), output_type='ndarray')
    intorno = lambda p: sparse.coo_matrix((np.r_[area[p[:, 1]], area[p[:, 0]], area], (np.r_[p[:, 0], p[:, 1], np.arange(n)], np.r_[p[:, 1], p[:, 0], np.arange(n)])), shape=(n, n)).tocsr()
    liscia = intorno(p[(nor[p[:, 0]] * nor[p[:, 1]]).sum(1) > .2]) @ nor
    liscia /= np.maximum(np.linalg.norm(liscia, axis=1), 1e-9)[:, None]
    gira = np.arccos(np.clip((liscia[e[:, 0]] * liscia[e[:, 1]]).sum(1), -1, 1)) / np.maximum(lung, .012)
    k = np.zeros(n)
    np.maximum.at(k, e[:, 0], gira)
    np.maximum.at(k, e[:, 1], gira)
    M = intorno(p)                                                # una grinza è sottile: attorno la pelle è piatta. Un bordo no
    k = np.minimum(k, 60)
    k = (M @ k) / np.asarray(M.sum(1)).ravel()
    fermo = np.clip((k - m.get('curva', 9)) / m.get('curva', 9), 0, 1)
    for _ in range(2):
        g = fermo.copy()
        np.maximum.at(g, e[:, 0], fermo[e[:, 1]] * .8)
        np.maximum.at(g, e[:, 1], fermo[e[:, 0]] * .8)
        fermo = g
    for b in m.get('fermi', []):
        fermo[np.all([(v[:, i] >= min(l)) & (v[:, i] <= max(l)) for i, l in enumerate(b)], 0)] = 1
    if 'dove' in m:
        fermo[~np.all([(v[:, i] >= min(l)) & (v[:, i] <= max(l)) for i, l in enumerate(m['dove'])], 0)] = 1
    L = sparse.diags(4 / np.maximum(passo, .008) ** 2) @ (sparse.identity(n) - sparse.diags(1 / grado) @ A)
    mu = (2 * np.pi / m['onda']) ** 4 * area * (1 + 1e5 * fermo ** 2)
    f = splu((L.T @ sparse.diags(area) @ L + sparse.diags(mu)).tocsc())
    d = np.stack([f.solve(mu * v[:, i]) for i in range(3)], 1) - v
    lunga = np.linalg.norm(d, axis=1)
    fino = m.get('fino', .02)
    d *= (np.minimum(lunga, fino) / np.maximum(lunga, 1e-9))[:, None]
    scrivi_punti(o.data, v + d)
    d = np.linalg.norm(d, axis=1)
    B.di('curvatura', np.quantile(k, [.1, .25, .5, .75, .9, .97]).round(1).tolist(), 'passo', np.median(passo).round(3))
    B.di(f'pelle tesa: spostamento medio {np.abs(d).mean() * 1000:.1f} mm, 99% {np.quantile(np.abs(d), .99) * 1000:.1f} mm, fermi {(fermo > .5).mean() * 100:.0f}%')


def pelle_buona(o, bvh, punti):
    """il punto della texture con la tinta più comune fra quelli dati: la pelle nuova prende quella, non una riga o una macchia"""
    from mathutils.interpolate import poly_3d_calc
    uv = o.data.uv_layers.active.data
    img = livrea._texture_colore(o.data.materials[0])
    px = np.empty(img.size[0] * img.size[1] * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(img.size[1], img.size[0], 4)
    dove = []
    for p in punti:
        q, _, k, _ = bvh.find_nearest(p)
        f = o.data.polygons[k]
        w = poly_3d_calc([o.data.vertices[i].co for i in f.vertices], q)
        dove.append(sum((np.array(uv[l].uv) * x for l, x in zip(f.loop_indices, w)), np.zeros(2)))
    dove = np.array(dove)
    c = px[(dove[:, 1] % 1 * (img.size[1] - 1)).astype(int), (dove[:, 0] % 1 * (img.size[0] - 1)).astype(int), :3]
    return dove[np.abs(c - np.median(c, 0)).sum(1).argmin()]


def tappa(o, d):
    """vani aperti sotto l'ala: dentro la figura tesa attorno ai dischi (x, z, raggio) la pelle è quella nuova, tirata fra i bordi della vecchia.
    Ciò che pende sotto si taglia, l'incavo si riempie per uno spessore «spesso»: la maglia è pulita, non quella rotta del vano.
    Sotto una fusoliera o una gondola tonda («giro»: altezza dell'asse, raggio, x dell'asse) x è l'arco misurato dal basso e l'altezza è la distanza dall'asse:
    così la pelle nuova gira con la vecchia fin sui fianchi, dove vista dal basso sarebbe verticale.
    «sopra»: si guarda dall'alto. «liscia»: non c'è un vano ma una pelle gualcita, e la nuova la segue anche dentro, senza le grinze.
    «sporge»: la pelle nuova sta fuori di qualche millimetro e il suo bordo è una linea pulita, come un pannello. A filo le due pelli
    si attraversano di continuo e la giuntura viene a denti"""
    from scipy.interpolate import RBFInterpolator
    from scipy.spatial import ConvexHull
    giro = np.linspace(0, 2 * np.pi, 64, endpoint=False)
    punti = np.concatenate([np.stack([x + r * np.cos(giro), z + r * np.sin(giro)], 1) for x, z, r in d['dischi']])
    orlo = punti[ConvexHull(punti).vertices]
    if d.get('dritti'):                                          # lati dritti. Senza, fra due dischi lontani l'orlo si gonfia (TBF e B-25 sono tarati così)
        orlo = np.concatenate([np.linspace(p, q, 40, endpoint=False) for p, q in zip(orlo, np.roll(orlo, -1, 0))])
    c = orlo.mean(0)
    ang = np.arctan2(*(orlo - c).T[::-1])
    orlo = orlo[np.argsort(ang)]
    ang = np.sort(ang)
    lati, anelli = 96, 20
    a = np.linspace(-np.pi, np.pi, lati, endpoint=False)
    raggio = np.interp(a, ang, np.linalg.norm(orlo - c, axis=1), period=2 * np.pi)
    piu = np.stack([np.cos(a), np.sin(a)], 1)
    for lato in (1, -1) if (d['giro'][2:] if 'giro' in d else any(x for x, _, _ in d['dischi'])) else (1,):          # sulla mezzeria il vano è uno solo
        bvh = P.albero(o)
        if 'giro' in d:
            asse, r0, x0 = (*d['giro'], 0)[:3]
            dove = lambda q, h: Vector((lato * (x0 - h * math.sin(q[0] / r0)), -q[1], asse + h * math.cos(q[0] / r0)))
        else:
            su = -1 if d.get('sopra') else 1
            dove = lambda q, h: Vector((lato * q[0], -q[1], su * h))

        def sotto(q):
            da = dove(q, -4)
            h = bvh.ray_cast(da, dove(q, 0) - da)[0]
            return None if h is None else (h - da).length - 4
        prove = []
        for k in 1 + np.array([0, .14, .36, .64, 1]) * d.get('attorno', .14):
            for q in c + piu * (raggio * 1)[:, None] + piu * (k - 1) * 1.0:
                h = sotto(q)
                if h is not None and -h < d.get('entro', 9):
                    prove.append((*q, h))
        if 'liscia' in d:
            for q in np.concatenate([c + piu[::3] * (raggio * t)[::3, None] for t in np.linspace(.08, .95, 12)]):
                h = sotto(q)
                if h is not None:
                    prove.append((*q, h))
        if 'punti' in d:
            prove = [(k * x, z, y) for x, z, y in d['punti'] for k in ((1, -1) if x else (1,))]
        prove = np.array(prove)
        for _ in range(1 if d.get('raccorda') or 'punti' in d else 2):            # via i punti caduti in un graffio o su un bordo
            f = RBFInterpolator(prove[:, :2], prove[:, 2], smoothing=d.get('liscia', 2e-3), neighbors=None)
            if d.get('raccorda') or 'punti' in d:
                break
            e = np.abs(f(prove[:, :2]) - prove[:, 2])
            prove = prove[e < max(.004, 3 * np.median(e))]
        q = np.concatenate([[c]] + [c + piu * (raggio * t)[:, None] for t in np.linspace(0, 1, anelli + 1)[1:]])
        h = f(q)
        tinta = pelle_buona(o, bvh, [dove((x, z), y) for x, z, y in prove[::4]])

        def tappo(alto, basso):
            bm = bmesh.new()
            fogli = [[bm.verts.new(dove(p, y)) for p, y in zip(q, hh)] for hh in (alto, basso)]
            i = lambda r, k: 1 + (r - 1) * lati + k % lati if r else 0
            for v in fogli:
                for k in range(lati):
                    bm.faces.new((v[0], v[i(1, k)], v[i(1, k + 1)]))
                    for r in range(1, anelli):
                        bm.faces.new((v[i(r, k)], v[i(r + 1, k)], v[i(r + 1, k + 1)], v[i(r, k + 1)]))
            for k in range(lati):
                bm.faces.new((fogli[0][i(anelli, k)], fogli[0][i(anelli, k + 1)], fogli[1][i(anelli, k + 1)], fogli[1][i(anelli, k)]))
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            if bm.calc_volume(signed=True) < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            strato = bm.loops.layers.uv.new(o.data.uv_layers.active.name)
            for g in bm.faces:
                g.smooth = True
                for l in g.loops:
                    l[strato].uv = tinta
            me = bpy.data.meshes.new('tappo')
            bm.to_mesh(me)
            bm.free()
            for m in o.data.materials:
                me.materials.append(m)
            t = bpy.data.objects.new('tappo', me)
            bpy.context.scene.collection.objects.link(t)
            return t
        for che, t in (('DIFFERENCE', tappo(h, h * 0 - 3)), ('UNION', tappo(h + d.get('spesso', .06), h - d.get('sporge', 0)))):
            opera(o, t, che)
            bpy.data.objects.remove(t)
        senza_vuoti(o)
        B.di(f'vano chiuso, lato {lato:+d}: {len(prove)} punti di pelle buona, scarto {np.abs(f(prove[:, :2]) - prove[:, 2]).max() * 1000:.0f} mm')


def bordo(o, d):
    """bordo d'attacco bucato (la gamba del carrello che esce da lì): fra due sezioni buone, x[0] e x[1], la pelle si rifà passando dall'una all'altra.
    «centro»: [y, z] di un punto dentro l'ala a ognuna delle due sezioni; «angoli»: da dove a dove si rifà, 0 = in avanti, 90 = verso il basso.
    Tutto ciò che in quello spicchio sta fuori dalla pelle nuova (gamba, ruota, portello) si taglia"""
    ang = np.radians(np.linspace(*d['angoli'], 96))
    versi = np.stack([-np.sin(ang), -np.cos(ang)], 1)             # (y, z) di ogni raggio
    passi = np.linspace(0, 1, 25)
    for lato in (1, -1):
        bvh = P.albero(o)
        raggi, buoni = [], []
        for x, c in zip(d['x'], np.array(d['centro'], float)):
            r = []
            for v in versi:
                da, a = (nel_gioco(lato * x, *(c + v * k)) for k in (d.get('entro', .9), 0))
                h = bvh.ray_cast(da, a - da)[0]
                if h is None:
                    raise SystemExit(f'bordo: alla sezione x {x} un raggio non trova la pelle')
                r.append((h - a).length)
                buoni.append(h)
            raggi.append(np.array(r))
        tinta = pelle_buona(o, bvh, buoni[::4])

        def spicchio(dentro, fuori):
            """solido fra due distanze dalla pelle nuova (negativa = dentro l'ala)"""
            bm = bmesh.new()
            fogli = []
            for piu in (dentro, fuori):
                fogli.append([[bm.verts.new(nel_gioco(lato * (d['x'][0] * (1 - k) + d['x'][1] * k), *(np.array(d['centro'][0]) * (1 - k) + np.array(d['centro'][1]) * k
                                                                                                       + v * (raggi[0][i] * (1 - k) + raggi[1][i] * k + piu)))) for i, v in enumerate(versi)] for k in passi])
            n, m = len(passi), len(versi)
            for f in fogli:
                for i in range(n - 1):
                    for j in range(m - 1):
                        bm.faces.new((f[i][j], f[i + 1][j], f[i + 1][j + 1], f[i][j + 1]))
            a, b = fogli
            for i in range(n - 1):
                for j in (0, m - 1):
                    bm.faces.new((a[i][j], a[i + 1][j], b[i + 1][j], b[i][j]))
            for j in range(m - 1):
                for i in (0, n - 1):
                    bm.faces.new((a[i][j], a[i][j + 1], b[i][j + 1], b[i][j]))
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            if bm.calc_volume(signed=True) < 0:
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            strato = bm.loops.layers.uv.new(o.data.uv_layers.active.name)
            for g in bm.faces:
                g.smooth = True
                for l in g.loops:
                    l[strato].uv = tinta
            me = bpy.data.meshes.new('bordo')
            bm.to_mesh(me)
            bm.free()
            for q in o.data.materials:
                me.materials.append(q)
            s = bpy.data.objects.new('bordo', me)
            bpy.context.scene.collection.objects.link(s)
            return s
        su = d.get('sporge', .002)
        for che, s in (('DIFFERENCE', spicchio(0, d.get('entro', .9))), ('UNION', spicchio(-d.get('spesso', .1), su))):
            opera(o, s, che)
            bpy.data.objects.remove(s)
        senza_vuoti(o)
        B.di(f'bordo d\'attacco rifatto, lato {lato:+d}, da x {d["x"][0]} a {d["x"][1]}')


def riempi(o, d):
    """vetri che nell'originale mancano (telai vuoti): un solido scuro appena dentro i telai, che restano in rilievo. «sezioni»: [z, [[x, y]…]]
    dalla mezzeria in alto al fianco in basso, metà destra; «cupola»: centro e raggi. «tinta»: punti di vetro dell'originale, da cui si prende il colore"""
    bm = bmesh.new()
    if 'cupola' in d:
        (x, y, z), (a, b, c) = d['cupola']['centro'], d['cupola']['raggi']
        bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=24, radius=1)
        for v in bm.verts:
            v.co = (x + v.co.x * a, -z + v.co.y * c, y + v.co.z * b)
    else:
        giri = [[bm.verts.new((k * x, -z, y)) for k, fila in ((1, p), (-1, p[:0:-1])) for x, y in fila] for z, p in d['sezioni']]
        n = len(giri[0])
        for g, h in zip(giri, giri[1:]):
            for i in range(n):
                bm.faces.new((g[i], g[(i + 1) % n], h[(i + 1) % n], h[i]))
        bm.faces.new(giri[0])
        bm.faces.new(giri[-1])
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    tinta = pelle_buona(o, P.albero(o), [Vector((x, -z, y)) for x, y, z in d['tinta']])
    strato = bm.loops.layers.uv.new(o.data.uv_layers.active.name)
    for f in bm.faces:
        for l in f.loops:
            l[strato].uv = tinta
    me = bpy.data.meshes.new('vetro')
    bm.to_mesh(me)
    bm.free()
    for m in o.data.materials:
        me.materials.append(m)
    t = bpy.data.objects.new('vetro', me)
    bpy.context.scene.collection.objects.link(t)
    opera(o, t, 'UNION')
    bpy.data.objects.remove(t)
    senza_vuoti(o)


def senza_vuoti(o):
    """chiuso il vano, dentro resta una bolla che nessuno vedrà mai: via, sono triangoli e texture buttati"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    pezzi = sorted(risana.isole(bm), key=len)
    if len(pezzi) > 1:
        bmesh.ops.delete(bm, geom=[v for g in pezzi[:-1] for v in g], context='VERTS')
        bm.to_mesh(o.data)
    bm.free()


def solido_da_griglia(g, uv):
    """griglia (apertura, giro, 3) del gioco → solido chiuso: la pelle, il filo dietro, le due teste"""
    n, m = g.shape[:2]
    bm = bmesh.new()
    vv = [[bm.verts.new(BL @ g[i, j]) for j in range(m)] for i in range(n)]
    for i in range(n - 1):
        for j in range(m):
            k = (j + 1) % m                                       # l'ultima fascia chiude il bordo dietro
            bm.faces.new((vv[i][j], vv[i + 1][j], vv[i + 1][k], vv[i][k]))
    for riga in (vv[0], vv[-1]):
        c = m // 2
        for j in range(c):                                        # testa: strisce fra sotto e sopra
            q = [riga[c - j], riga[c + j], riga[c + j + 1], riga[c - j - 1]]
            bm.faces.new(q if j else (riga[c], riga[c + 1], riga[c - 1]))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    strato = bm.loops.layers.uv.new(uv)
    for f in bm.faces:
        for l in f.loops:
            l[strato].uv = (.5, .5)
    me = bpy.data.meshes.new('ala')
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('ala', me)
    bpy.context.scene.collection.objects.link(o)
    return o


def rimetti(corpo, g, e):
    """l'ala dell'originale esce e rientra la stessa, ricampionata su una maglia pulita"""
    x0 = e['ricampiona']['da']
    for s in (1, -1):
        t = scatola([(s * x0, s * 20), [g[..., 1].min() - .4, g[..., 1].max() + .4], [g[..., 2].min() - .6, g[..., 2].max() + .6]])
        opera(corpo, t, 'DIFFERENCE')
        bpy.data.objects.remove(t)
        a = solido_da_griglia(np.concatenate([g[:1] - [.004, 0, 0], g]) * [s, 1, 1], corpo.data.uv_layers.active.name)
        for m in corpo.data.materials:
            a.data.materials.append(m)
        opera(corpo, a, 'UNION')
        bpy.data.objects.remove(a)
    B.di('ala ricampionata da x', x0, '→', g.shape[0], '×', g.shape[1])


def raddrizza(o, og):
    """la stessa posa di prepara_aereo.py: muso, scala, beccheggio, centro"""
    risana.posa(o, {**og, 'beccheggio': 0})                       # il beccheggio si toglie qui sotto, una volta sola
    o.data.transform(Matrix.Translation(-Vector((og['centro'][0], -og['centro'][2], og['centro'][1]))) @ Matrix.Rotation(-math.radians(og.get('beccheggio', 0)), 4, 'X'))


def opera(a, b, che):
    m = a.modifiers.new('b', 'BOOLEAN')
    m.solver, m.operation, m.object = 'MANIFOLD', che, b
    d = bpy.context.evaluated_depsgraph_get()
    nuova = bpy.data.meshes.new_from_object(a.evaluated_get(d), preserve_all_data_layers=True, depsgraph=d)
    a.modifiers.clear()
    a.data = nuova
    if not len(nuova.polygons):
        raise SystemExit(f'{che}: non resta niente')


def innesta(corpo, g, cartella):
    """un pezzo preso da un altro originale nostro (elica, motore), alla misura di questo aereo"""
    altro = apri(cartella, g)
    presi = []
    for p in g['pezzi']:
        k = P.copia(altro, 'innesto')
        t = cilindro(p['cilindro'], p['z'])
        opera(k, t, 'INTERSECT')
        bpy.data.objects.remove(t)
        if 'pala' in p:                                           # di un'elica si prende una pala sola, la più dritta, ripetuta agli angoli voluti: l'ogiva resta quella di questo aereo
            x, y, raggio = p['cilindro']
            angolo, mezza, da = p['pala']
            gira = lambda a: Matrix.Translation((x, 0, y)) @ Matrix.Rotation(-math.radians(a), 4, 'Y') @ Matrix.Translation((-x, 0, -y))
            t = scatola([[x + da, x + raggio * 1.1], [y - mezza, y + mezza], p['z']])
            t.data.transform(gira(angolo))
            opera(k, t, 'INTERSECT')
            bpy.data.objects.remove(t)
            bm, una = bmesh.new(), k.data.copy()
            for a in p['angoli']:
                una.transform(gira(a - angolo))
                bm.from_mesh(una)
                una.transform(gira(angolo - a))
            bm.to_mesh(k.data)
            bm.free()
        presi.append(k)
    bpy.data.objects.remove(altro)
    for k in presi[1:]:
        opera(presi[0], k, 'UNION')
        bpy.data.objects.remove(k)
    k = presi[0]
    B.riduci(k, g['facce'], 1e-6)
    s = g.get('scala', 1)
    k.data.transform(Matrix.Translation((g['sposta'][0], -g['sposta'][2], g['sposta'][1])) @ Matrix.Scale(s, 4))
    if g.get('specchio'):                                         # elica che gira al contrario dell'altra
        k.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
        k.data.flip_normals()
    stesso_elenco(corpo, k)
    B.di(f'innesto da {g["file"]}: {len(k.data.polygons)} facce')
    return k


def apri(cartella, g):
    """un altro originale nostro, raddrizzato e chiuso, da cui prendere un pezzo"""
    prima = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(cartella, g['file']), merge_vertices=True)
    nuovi = [o for o in bpy.context.scene.objects if o not in prima]
    altro = next(o for o in nuovi if o.type == 'MESH')
    raddrizza(altro, g['origine'])
    for o in nuovi:
        if o != altro:
            bpy.data.objects.remove(o)
    if P.chiudi_buchi(altro):
        raise SystemExit(f'{g["file"]}: non è un solido chiuso')
    return altro


def in_scena(bm):
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new('cabina')
    bm.to_mesh(me)
    bm.free()
    s = bpy.data.objects.new('cabina', me)
    bpy.context.scene.collection.objects.link(s)
    return s


def tinteggia(s, uv, di):
    """facce di un attrezzo: un punto solo della texture di chi lo subisce"""
    for m in di.data.materials:
        s.data.materials.append(m)
    strato = s.data.uv_layers.new(name=di.data.uv_layers.active.name)
    for l in strato.data:
        l.uv = uv
    return s


def arredo(d, cartella, lato, vasca=None):
    """sedile, cruscotto e strumenti da un altro originale a pezzi, dentro una vasca che c'è già o dentro quella che ha appena scavato
    cabina(): allora «vasca» = (fodera, vuoto). Torna «Cabina», con texture sue"""
    prima = set(bpy.context.scene.objects)
    file = os.path.join(cartella, d['file'])
    bpy.ops.import_scene.gltf(filepath=file, merge_vertices=True)
    k, _ = componi.componi(d['componi'], {'spigolo': 30}, file, [o for o in bpy.context.scene.objects if o not in prima])
    if 'facce' in d:
        B.riduci(k, d['facce'], 1e-6)
    if P.chiudi_buchi(k, 9):
        raise SystemExit('arredo: i pezzi presi non sono chiusi')
    if vasca:
        fodera, vuoto = vasca
        opera(k, tinteggia(vuoto, (0, 0), k), 'INTERSECT')
        stesso_elenco(k, fodera)
        opera(k, fodera, 'UNION')
        for x in vasca:
            bpy.data.objects.remove(x)
    if lato:
        una_texture(k, lato, None, 'Arredo', d.get('tinta'))
    k.name = k.data.name = 'Cabina'
    B.di(f'arredo: {len(k.data.polygons)} facce da {d["file"]}')
    return k


def stesso_elenco(corpo, k):
    """tutti e due con lo stesso elenco di materiali: dopo l'unione ogni faccia sa ancora di chi è"""
    mio = k.data.materials[0]
    corpo.data.materials.append(mio)
    i = len(corpo.data.materials) - 1
    k.data.materials.clear()
    for m in corpo.data.materials:
        k.data.materials.append(m)
    k.data.polygons.foreach_set('material_index', np.full(len(k.data.polygons), i, np.int32))


def cabina(o, d):
    """apre un tettuccio pieno: dentro si svuota, i vetri si tagliano nel telaio e la vasca si fodera col verde degli interni.
    Torna (Vetro, (fodera, vuoto)): ci pensa arredo() a metterci sedile e cruscotto"""
    intero, bvh = P.copia(o, 'intero'), P.albero(o)
    zs = np.linspace(*d['z'], 90)
    soglia = np.interp(zs, *np.array(d['davanzale'], float).T)
    fondo = np.interp(zs, *np.array(d['fondo'], float).T)
    ang = np.radians(np.linspace(0, 180, 73))
    raggi = []
    for z, y in zip(zs, soglia):
        r = []
        for a in ang:
            v = Vector((math.cos(a), 0, math.sin(a)))
            c = nel_gioco(0, y, z)
            h = bvh.ray_cast(c + v * d.get('entro', .75), -v)[0]
            r.append((h - c).length if h else 0)
        raggi.append(np.array(r))
    raggi = np.array(raggi)

    def dentro(piu, sotto=None):
        """il vuoto del tettuccio, più la vasca sotto il davanzale; «piu» lo allarga"""
        bm = bmesh.new()
        file = []
        for i, z in enumerate(zs):
            r = np.maximum(raggi[i] - d.get('spesso', .015) + piu, .01)
            q = [(x * k, soglia[i] + max(y * k, 0)) for x, y, k in zip(np.cos(ang), np.sin(ang), r)]
            m, giu = min(d['vasca'] + piu, r[0], r[-1]), min(fondo[i], soglia[i] - .02) - piu
            q = [(m, giu), (m, soglia[i] - .015)] + q + [(-m, soglia[i] - .015), (-m, giu)]
            zz = z + (-piu if i == 0 else piu if i == len(zs) - 1 else 0)
            file.append([bm.verts.new(nel_gioco(x, y, zz)) for x, y in q])
        n = len(file[0])
        for a, b in zip(file, file[1:]):
            for j in range(n):
                bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        for f in (file[0], file[-1]):
            c = bm.verts.new(sum((v.co for v in f), Vector()) / n)
            for j in range(n):
                bm.faces.new((f[j], f[(j + 1) % n], c))
        return in_scena(bm)

    def vetro(g, piu=0.0):
        """il prisma di un vetro: di lato (z, y), dall'alto (x, z) o davanti (x, y)"""
        q = np.array(g['punti'], float)
        c = q.mean(0)
        q = c + (q - c) * (1 + piu / np.abs(q - c).max(0))
        s = -1 if g['lato'] == 'sx' else 1
        if g['lato'] == 'sopra':
            a, b = ([nel_gioco(x, y, z) for x, z in q] for y in g['y'])
        elif g['lato'] == 'davanti':
            a, b = ([nel_gioco(x, y, z) for x, y in q] for z in g['z'])
        else:
            a, b = ([nel_gioco(s * x, y, z) for z, y in q] for x in g.get('x', [.02, 1.0]))
        bm = bmesh.new()
        a, b = [bm.verts.new(v) for v in a], [bm.verts.new(v) for v in b]
        bm.faces.new(a)
        bm.faces.new(b)
        for j in range(len(a)):
            k = (j + 1) % len(a)
            bm.faces.new((a[j], a[k], b[k], b[j]))
        return in_scena(bm)

    mio = pelle_buona(o, bvh, [nel_gioco(s * .3, y, z) for s in (1, -1) for z, y in d['davanzale']])
    vuoto = tinteggia(dentro(0), mio, o)
    opera(o, vuoto, 'DIFFERENCE')
    lastre = []
    for g in [h for g in d['vetri'] for h in ([g] if g['lato'] != 'lati' else [{**g, 'lato': 'dx'}, {**g, 'lato': 'sx'}])]:
        k = P.copia(intero, 'lastra')
        t = tinteggia(vetro(g, .008), mio, o)
        opera(k, t, 'INTERSECT')
        bpy.data.objects.remove(t)
        bm = bmesh.new()
        bm.from_mesh(k.data)
        fuori = lambda p: (lambda h: h[0] is None or h[3] > 3e-4)(bvh.find_nearest(p))
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if fuori(f.calc_center_median()) or any(fuori(v.co) for v in f.verts)], context='FACES')
        bm.normal_update()
        for v in bm.verts:
            v.co -= v.normal * d.get('vetro_dentro', .006)
        bm.to_mesh(k.data)
        bm.free()
        if not len(k.data.polygons):
            raise SystemExit(f'cabina: il vetro {g} non trova la pelle')
        lastre.append(k)
        t = tinteggia(vetro(g), mio, o)
        opera(o, t, 'DIFFERENCE')
        bpy.data.objects.remove(t)
    B.solo(lastre[0])
    for k in lastre[1:]:
        k.select_set(True)
    bpy.ops.object.join()
    lastre[0].name = lastre[0].data.name = 'Vetro'
    lastre[0].data.materials.clear()
    B.riduci(lastre[0], d.get('facce_vetro', 900), 1e-6)
    pieno = dentro(.004)
    k = fodera(pieno, dentro(-.001), scatola([[-1, 1], [float(soglia.min()) - .01, 5], [d['z'][0] - .5, d['z'][1] + .5]]), d)
    for x in (vuoto, intero):
        bpy.data.objects.remove(x)
    B.di(f'cabina aperta: {len(lastre[0].data.polygons)} facce di vetro')
    return lastre[0], (k, pieno)


def scavo(o, d):
    """svuota un tettuccio che è già un telaio aperto: via sedile e cruscotto informi. Torna (fodera, vuoto) come cabina(), per arredo()"""
    su, dietro = d.get('sposta', [0, 0])

    def dentro(piu):
        bm, file = bmesh.new(), []
        for i, (z, mezzo) in enumerate(d['sezioni']):
            q = np.array(mezzo, float)
            c = np.array([0, (q[:, 1].min() + q[:, 1].max()) / 2])
            q = c + (q - c) * (1 + piu / np.maximum(np.abs(q - c).max(0), 1e-6))
            q = np.concatenate([q, (q * [-1, 1])[::-1]])
            zz = z + (-piu if i == 0 else piu if i == len(d['sezioni']) - 1 else 0)
            file.append([bm.verts.new(nel_gioco(x, y + su, zz + dietro)) for x, y in q])
        n = len(file[0])
        for a, b in zip(file, file[1:]):
            for j in range(n):
                bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        for f in (file[0], file[-1]):
            c = bm.verts.new(sum((v.co for v in f), Vector()) / n)
            for j in range(n):
                bm.faces.new((f[j], f[(j + 1) % n], c))
        return in_scena(bm)

    orlo = d['davanzale'] + su
    z0, z1 = d['sezioni'][0][0] + dietro, d['sezioni'][-1][0] + dietro
    mio = pelle_buona(o, P.albero(o), [nel_gioco(s * .3, orlo, z) for s in (1, -1) for z in np.linspace(z0, z1, 6)])
    vuoto = tinteggia(dentro(0), mio, o)
    prima = len(o.data.polygons)
    opera(o, vuoto, 'DIFFERENCE')
    bpy.data.objects.remove(vuoto)
    pieno = dentro(.004)
    B.di(f'scavo: facce {prima} → {len(o.data.polygons)}')
    return fodera(pieno, dentro(-.001), scatola([[-1, 1], [orlo, orlo + 5], [z0 - .5, z1 + .5]]), d), pieno


def fodera(pieno, posto, alto, d):
    """5 mm di vernice degli interni: sotto il davanzale copre la pelle appena tagliata. «posto» è un millimetro più stretto del vuoto:
    due facce nello stesso posto si contendono i punti"""
    verde = bpy.data.materials.new('fodera')
    verde.use_nodes = True
    p = next(n for n in verde.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    p.inputs['Base Color'].default_value = (*B.srgb(d.get('interno', '#4A523C')), 1)
    p.inputs['Roughness'].default_value = .7
    k = P.copia(pieno, 'Fodera')
    k.data.materials.append(verde)
    k.data.uv_layers.new(name='UVMap')
    for t in (posto, alto):
        t.data.materials.append(verde)
        t.data.uv_layers.new(name='UVMap')
        opera(k, t, 'DIFFERENCE')
        bpy.data.objects.remove(t)
    return k


def ricopia(o, lato):
    """texture nuove con dentro il dettaglio di tutte quelle di partenza"""
    for i in reversed(range(len(o.data.materials))):              # le facce dei tagli arrivano senza materiale: prendono il primo
        if o.data.materials[i] is None:
            o.data.materials.pop(index=i)
    vecchia = o.data.uv_layers.active.name
    for m in o.data.materials:
        nt = m.node_tree
        u = nt.nodes.new('ShaderNodeUVMap')
        u.uv_map = vecchia
        for n in nt.nodes:
            if n.type == 'TEX_IMAGE' and not n.inputs['Vector'].links:
                nt.links.new(u.outputs[0], n.inputs['Vector'])
            if n.type == 'NORMAL_MAP':
                n.uv_map = vecchia
    nuova = o.data.uv_layers.new(name='Nuova')
    o.data.uv_layers.active = nuova
    nuova.active_render = True
    B.solo(o)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=np.radians(60), island_margin=0.0, area_weight=0.25, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=8 / lato, shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')
    normali = B.cuoci(o, 'NORMAL', lato)[..., :3]
    # colore e ruvidità: si leggono come luce emessa, così non c'entrano le luci
    legami = []
    for m in o.data.materials:
        nt = m.node_tree
        p = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        e, c = nt.nodes.new('ShaderNodeEmission'), nt.nodes.new('ShaderNodeCombineColor')
        c.inputs[0].default_value = 1
        for k, nome in ((1, 'Roughness'), (2, 'Metallic')):
            if p.inputs[nome].links:
                nt.links.new(p.inputs[nome].links[0].from_socket, c.inputs[k])
            else:
                c.inputs[k].default_value = p.inputs[nome].default_value
        u = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
        nt.links.new(e.outputs[0], u.inputs[0])
        if not p.inputs['Base Color'].links:                      # un materiale di tinta unita
            t = nt.nodes.new('ShaderNodeRGB')
            t.outputs[0].default_value = p.inputs['Base Color'].default_value
            nt.links.new(t.outputs[0], p.inputs['Base Color'])
        legami.append((nt, e, p.inputs['Base Color'].links[0].from_socket, c.outputs[0]))
    fatte = []
    for i in (2, 3):
        for l in legami:
            l[0].links.new(l[i], l[1].inputs[0])
        fatte.append(B.cuoci(o, 'EMIT', lato)[..., :3])
    o.data.uv_layers.remove(o.data.uv_layers[vecchia])
    return fatte[0], fatte[1], normali


def una_texture(o, lato, base, nome, tinta=None):
    """tutte le texture dei suoi materiali in tre sole. Con «tinta» la vernice calda degli interni cambia colore, strumenti e gomme no"""
    col, orm, nor = ricopia(o, lato)
    if tinta:
        lum = col @ np.array([.2126, .7152, .0722], np.float32)
        w = np.clip((col[..., 0] - col[..., 2] - .06) / .06, 0, 1)
        col = col + (B.srgb(tinta) * (lum / np.median(lum[w > .5]))[..., None] - col) * w[..., None]
    base = base or os.path.join(tempfile.mkdtemp(), nome)
    f = [B.salva(col, base + '_colore.png'), B.salva(orm, base + '_orm.png', True), B.salva(nor, base + '_normali.png', True)]
    o.data.materials.clear()
    o.data.materials.append(B.materiale_gioco(nome, *f))
    o.data.polygons.foreach_set('material_index', np.zeros(len(o.data.polygons), np.int32))


def tutto_triangoli(o, corto=1e-4):
    """dopo tante unioni restano facce con decine di lati e spigoli di un millesimo di millimetro: chi le divide in triangoli usa due volte
    lo stesso spigolo e il solido si apre. Qui si dividono subito, e dove si pestano i piedi si toglie e si ricuce"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    if any(e.is_boundary for e in bm.edges):                      # un guscio aperto non è un solido da ricucire
        bm.free()
        return
    prima = bm.calc_volume()
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=corto)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for giro in range(12):
        uguali = {}
        for f in bm.faces:
            uguali.setdefault(frozenset(f.verts), []).append(f)
        male = {f for k in uguali.values() if len(k) > 1 for f in k} | {f for e in bm.edges if len(e.link_faces) > 2 for f in e.link_faces}
        aperti = [e for e in bm.edges if e.is_boundary]
        if not male and not aperti:
            break
        if not male and giro > 1:                                 # il giro non si chiude: si allarga di una fila e si riprova
            male = {f for e in aperti for v in e.verts for f in v.link_faces}
        elif giro > 3:
            male |= {f for q in male for v in q.verts for f in v.link_faces}
        bmesh.ops.delete(bm, geom=list(male), context='FACES')
        bmesh.ops.delete(bm, geom=[e for e in bm.edges if not e.link_faces], context='EDGES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_edges], context='VERTS')
        componi.cuci(bm)
    else:
        raise SystemExit(f'{o.name}: restano {len(aperti)} spigoli aperti e {len(male)} facce che si pestano')
    dopo = bm.calc_volume()
    if abs(dopo - prima) > .01 * prima:
        raise SystemExit(f'{o.name}: ricucendo il volume passa da {prima:.3f} a {dopo:.3f}')
    bm.to_mesh(o.data)
    bm.free()
    B.di('in triangoli:', len(o.data.polygons), f'giri {giro}, volume {prima:.4f} → {dopo:.4f}')


def scosta(o, passo=5e-5):
    """due solidi che si toccano su uno spigolo hanno vertici diversi nello stesso punto. Il .glb non sa distinguerli e chi lo riapre li
    unisce in uno: facce in quattro sullo stesso spigolo, e buchi a toglierle. Ognuno rientra di un soffio nel suo solido"""
    vicino = 1.5e-6 * max(o.dimensions)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    mossi, caso = 0, np.random.default_rng(1)
    for giro in range(12):
        bm.normal_update()
        bm.verts.ensure_lookup_table()
        muovi = {}
        for coppia in cKDTree(np.array([v.co for v in bm.verts])).query_pairs(vicino):
            for i, j in (coppia, coppia[::-1]):
                v, altro = bm.verts[i], bm.verts[j]
                lato = (v.co - altro.co) if any(e.other_vert(v) is altro for e in v.link_edges) else -v.normal
                if giro > 3:                                       # chi continua a inseguirsi prende una strada sua
                    lato = Vector(caso.normal(size=3))
                elif lato.length < 1e-9:
                    lato = sum((e.other_vert(v).co - v.co for e in v.link_edges), Vector())
                muovi[v] = lato.normalized() * passo * (1 + giro / 4)
        if not muovi:
            break
        for v, d in muovi.items():
            v.co += d
        mossi = max(mossi, len(muovi))
    else:
        raise SystemExit(f'{o.name}: {len(muovi)} vertici restano nello stesso punto')
    if mossi:
        bm.to_mesh(o.data)
        B.di('vertici nello stesso punto, scostati:', mossi)
    bm.free()


def main():
    a = argparse.ArgumentParser()
    a.add_argument('ricetta')
    a.add_argument('--originale', required=True)
    a.add_argument('--uscita', required=True)
    a.add_argument('--innesti', default='', help='cartella con gli originali da cui si prendono i pezzi')
    a.add_argument('--lato', type=int, default=4096)
    a.add_argument('--fino', default='', choices=['', 'forma'])
    a = a.parse_args()
    tutta = json.load(open(a.ricetta, encoding='utf-8'))
    r = tutta['rifinisci']
    B.vuota()
    bpy.ops.import_scene.gltf(filepath=a.originale, merge_vertices=True)
    veri = None
    if 'componi' in r:
        o, veri = componi.componi(r['componi'], r['morbido'], a.originale)
    else:
        o = next(x for x in bpy.context.scene.objects if x.type == 'MESH' and not x.name.startswith('lod'))
        risana.posa(o, r['posa'])
    for x in list(bpy.context.scene.objects):
        if x not in (o, veri):
            bpy.data.objects.remove(x)
    if 'componi' not in r or 'via' in r or 'svuota' in r:         # «componi» consegna già un solido chiuso, e può avere pezzi che non si toccano
        togli_rotti(o, r)
    if r['morbido']['giri']:
        ammorbidisci(o, r['morbido'])
    for d in r.get('tappa', []):
        if d.get('prima'):
            tappa(o, d)
    for d in r['tesa'] if isinstance(r.get('tesa'), list) else [r['tesa']] if r.get('tesa') else []:
        tesa(o, d)
    if r.get('spiana'):
        spiana(o, r['spiana'])
    for d in r.get('bordo', []):
        bordo(o, d)
    for d in r.get('tappa', []):
        if not d.get('prima'):
            tappa(o, d)
    for d in r.get('riempi', []):
        riempi(o, d)
    if r.get('stazioni'):
        forma.stazioni(o, r['stazioni'])
    v = leggi_punti(o.data)
    o.data.calc_loop_triangles()
    t = np.empty(len(o.data.loop_triangles) * 3, np.int32)
    o.data.loop_triangles.foreach_get('vertices', t)
    t = t.reshape(-1, 3)
    ali = [(forma.ricampiona(v, t, e), e) for e in r.get('pianta', []) if 'ricampiona' in e]
    for e in r.get('pianta', []):
        v = forma.pianta(v, t, e)
    scrivi_punti(o.data, v)
    for griglia, e in ali:
        rimetti(o, griglia, e)
    for g in r.get('innesti', []):
        k = innesta(o, g, a.innesti or os.path.dirname(a.originale))
        opera(o, k, 'UNION')
        bpy.data.objects.remove(k)
    cartella = a.innesti or os.path.dirname(a.originale)
    pezzi, vasca = (), None
    if 'cabina' in r:
        vetro, vasca = cabina(o, r['cabina'])
        pezzi = (vetro,)
    if 'scavo' in r:
        vasca = scavo(o, r['scavo'])
    if 'arredo' in r:
        pezzi = (*pezzi, arredo(r['arredo'], cartella, 0 if a.fino else 2048, vasca))
    if veri:
        pezzi = (*pezzi, veri)
    if 'componi' in r:
        tutto_triangoli(o)
    scosta(o)
    for x in (*pezzi, o):
        B.solo(x)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(r['morbido'].get('ombra', 40)))
    B.di('misure', (leggi_punti(o.data).max(0) - leggi_punti(o.data).min(0)).round(3).tolist(), len(o.data.polygons), 'facce')
    if a.fino == 'forma':
        bpy.ops.wm.save_as_mainfile(filepath=a.uscita[:-4] + '.blend')
        return
    if tutta.get('texture_sue'):
        B.esporta([o, *pezzi], a.uscita)
        return
    una_texture(o, a.lato, a.uscita[:-4], 'Rifinito')
    B.esporta([o, *pezzi], a.uscita)


if __name__ == '__main__':
    main()
