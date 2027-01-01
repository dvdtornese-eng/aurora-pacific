"""Da un originale Meshy a un aereo del gioco: parti mobili, vani, vetri, riduzione, texture trasferite. Tutto ripetibile.

  python prepara_aereo.py ricette/f6f.json --originale /percorso/f6f-hellcat.glb --uscita ../../mezzi/aerei/f6f [--veloce] [--fino tagli]

Serve il modulo bpy di Blender 5.3 (pip install bpy). Qui NON si costruisce nessun modello: la forma è quella dell'originale. Lo
script taglia lungo le linee disegnate da Meshy, chiude i tagli, svuota i vani del carrello, riduce e trasferisce il dettaglio.

Ricetta: misure in metri nel sistema del GIOCO (x destra, y alto, -z davanti), con lo zero già nel baricentro.
  origine      muso (asse del file dopo l'importazione: -x, +y…), apertura vera, beccheggio (gradi: muso alto del file), centro (dove
               cade il baricentro nel modello raddrizzato e in scala, prima dello spostamento)
  togli        elenco di solidi {nome, punti} da cancellare (fili d'antenna, pezzi rotti)
  elica        z del taglio dietro al mozzo, raggio, centro («taglio» = raggio del cilindro che la stacca, se no il 10% in più; «da_x» = non più vicino di così alla mezzeria). "specchio": true = una anche a sinistra: «Elica» a destra, «Elica_2» a sinistra
  superfici    nome → tratti: a, b estremi della cerniera, a_dietro, b_dietro il bordo d'uscita («schegge» 1.2: si controlla solo fin lì che non resti
               niente, quando dietro l'ala c'è davvero qualcosa, come le mitragliatrici laterali del G4M). asse "x" (ali, piani di coda) o "y"
               (timone). specchio: true = lo stesso taglio anche a sinistra, nello stesso pezzo; oppure nomi _dx con copia _sx.
               "gemello": true = il pezzo di sinistra è a parte, col suo perno: «Timone» a destra, «Timone_2» a sinistra (due derive)
               "freno": {"colore", "quota" (y dell'ala)} divide il flap a metà spessore: «Flap_*» sotto, «Freno_*» sopra (freni in picchiata)
  carrello     nome → scatola attorno alla gamba, perno, chiuso (gradi attorno a x e torsione), vano, portello
  vetro        scatola e linea del davanzale: il vetro è la superficie tesa sul telaio del tettuccio
  vetro_via    scatole: i vetrini staccati che ci stanno dentro se ne vanno (quelli dei vecchi strumenti, che non cadono sui quadranti nuovi)
  stazioni     proporzioni vere: dove deve stare ogni punto dell'originale (vedi forma.py). Facoltativo, prima dei tagli
  livrea       tinte e insegne nuove sull'originale (vedi livrea.py). Facoltativo
  livree       nome → livrea in più sulle stesse UV: escono <id>_<nome>_colore.webp e <id>_lontano_<nome>_colore.webp
  risorse      righe di RISORSE.json: origine, autore, licenza
  triangoli    quanti per pezzo, e quanti per il modello lontano
  nascosti     false = tiene anche la pelle che non si vede da nessuna parte (vedi nascosti.py)
  ruvido       quanto è opaca la vernice (0..1): sotto questo valore la mappa si alza, tranne vetri e metallo nudo
  normali_esatte  true = mappa delle normali senza perdita (6 MB in più): per l'aereo del giocatore, che si guarda da vicino
  misure_vere  apertura e lunghezza storiche in metri: oltre l'1,5% di scarto lo script si ferma. «sporge»: metri di canne o antenne
               fuori dal muso e dalla coda, che la lunghezza storica non conta
  scheda       ciò che va in scheda.json e non si misura: date, licenza, punti, uso, lontano_da
"""
import argparse, json, math, sys, time
from pathlib import Path

import bpy, bmesh
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree
from mathutils import Matrix, Vector, Quaternion
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cruscotto, forma, torrette, vano, livrea as pittura  # noqa: E402
from consegna import consegna  # noqa: E402
from nascosti import togli_nascosti  # noqa: E402

T0 = time.time()
SORMONTO = 0.004       # la sede di una superficie mobile entra di tanto sotto la sua pelle, m: con una fessura, da dietro si vede una riga nera tratteggiata
SOLO_FORMA = False
MOBILI = ('Alettone', 'Flap', 'Freno', 'Equilibratore', 'Timone')
TAGLIO, VANO, SOTTO, DENTRO = 1, 2, 3, 4    # materiali aggiunti: faccia tagliata, interno dei vani, portelli, interno dei freni in picchiata


def dico(*a):
    print(f'[{time.time() - T0:6.1f}s]', *a, flush=True)


def B(p):
    """dal sistema del gioco a quello di Blender"""
    return Vector((p[0], -p[2], p[1]))


def G(v):
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


# ------------------------------------------------------------------------------------------------ oggetti
def oggetto(nome, mesh):
    o = bpy.data.objects.new(nome, mesh)
    bpy.context.scene.collection.objects.link(o)
    return o


def butta(o):
    m = o.data
    bpy.data.objects.remove(o)
    if m and m.users == 0:
        bpy.data.meshes.remove(m)


def solido(gruppi, materiale=TAGLIO):
    """uno o più involucri convessi, uniti. gruppi: elenchi di punti Blender"""
    tutto = None
    for punti in gruppi:
        bm = bmesh.new()
        for p in punti:
            bm.verts.new(p)
        r = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({*[v for v in r['geom_interior'] if isinstance(v, bmesh.types.BMVert)], *[v for v in r['geom_unused'] if isinstance(v, bmesh.types.BMVert)]}), context='VERTS')
        bmesh.ops.triangulate(bm, faces=bm.faces)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bm.calc_volume(signed=True) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        for f in bm.faces:
            f.material_index = materiale
        me = bpy.data.meshes.new('solido')
        bm.to_mesh(me); bm.free()
        for m in MATERIALI:
            me.materials.append(m)
        o = oggetto('solido', me)
        if tutto is None:
            tutto = o
        else:
            opera(tutto, o, 'UNION'); butta(o)
    return tutto


def opera(a, b, che):
    """boolean esatto fra solidi chiusi: a diventa a∪b, a∩b, a−b"""
    m = a.modifiers.new('b', 'BOOLEAN')
    m.solver = 'MANIFOLD'; m.operation = che; m.object = b
    dg = bpy.context.evaluated_depsgraph_get()
    nuova = bpy.data.meshes.new_from_object(a.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    a.modifiers.clear()
    vecchia = a.data; a.data = nuova
    if vecchia.users == 0:
        bpy.data.meshes.remove(vecchia)
    if len(nuova.polygons) == 0 and che != 'INTERSECT':
        raise SystemExit('taglio fallito: il pezzo è vuoto')


def copia(o, nome):
    n = oggetto(nome, o.data.copy())
    return n


def stacca(corpo, nome, solido_pezzo, solido_sede=None):
    """toglie dal corpo ciò che sta nel solido e ne fa un pezzo nuovo. La sede può essere un filo più grande"""
    pezzo = copia(corpo, nome)
    opera(pezzo, solido_pezzo, 'INTERSECT')
    if len(pezzo.data.polygons) < 20:
        raise SystemExit(f'{nome}: nel taglio non c\'è niente')
    opera(corpo, solido_sede or solido_pezzo, 'DIFFERENCE')
    butta(solido_pezzo)
    if solido_sede:
        butta(solido_sede)
    dico(f'{nome}: {len(pezzo.data.polygons)} facce')
    return pezzo


def albero(o):
    return BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())


# ------------------------------------------------------------------------------------------------ cerniere
def spessore(bvh, p, asse):
    """dove sono le due facce della superficie nel punto p: (alto, basso) lungo l'asse dello spessore (Blender).
    Se sulla stessa linea c'è anche altro (il cono di coda sotto l'equilibratore, il piano di coda accanto al timone) vale la pelle più vicina
    alla quota scritta nella ricetta; senza una quota ci si ferma: la media delle due cose metterebbe la cerniera nel vuoto"""
    alto, facce = 4.0, []
    base = p - asse * p.dot(asse)
    while len(facce) < 40:
        c = bvh.ray_cast(base + asse * alto, -asse)[0]
        if c is None:
            break
        alto = c.dot(asse) - 1e-4; facce.append(c.dot(asse))
    if len(facce) < 2:
        raise SystemExit(f'la cerniera passa fuori dal modello in {G(p)}')
    strati = [[facce[0], facce[0]]]
    for i, q in enumerate(facce[1:], 1):
        if i % 2 == 0 and strati[-1][1] - q > 0.05:                                    # dopo un numero pari di facce si è all'aperto
            strati.append([q, q])
        strati[-1][1] = q
    if len(strati) > 1 and asse.z > 0.5 and abs(p.z) < 1e-6:
        raise SystemExit(f'cerniera in {G(p)}: sulla stessa linea ci sono più superfici {[[round(v, 3) for v in s] for s in strati]}: scrivere nella ricetta la quota di quella giusta')
    return tuple(min(strati, key=lambda s: abs((s[0] + s[1]) / 2 - p.dot(asse))))


def cerniera(bvh, tratto, asse, lato):
    """un tratto di superficie mobile: i punti veri dell'asse (a metà spessore) e i solidi che la tagliano"""
    s = Vector((lato, 1, 1))
    pt = {k: B(tratto[k]) * s for k in ('a', 'b', 'a_dietro', 'b_dietro')}
    n = Vector((0, 0, 1)) if asse == 'x' else Vector((1, 0, 0))
    lungo = pt['b'] - pt['a']
    raggi = []
    for k in ('a', 'b'):
        # si misura un poco dentro, per non cadere fuori dal bordo
        m = pt[k] + lungo * (0.03 if k == 'a' else -0.03)
        alto, basso = spessore(bvh, m, n) if 'raggio' not in tratto else (0, 0)
        if 'raggio' in tratto:
            raggi.append(tratto['raggio'][0 if k == 'a' else 1])
        else:
            pt[k] += n * ((alto + basso) / 2 - pt[k].dot(n))
            raggi.append((alto - basso) / 2 * 0.93)
        pt[k + '_dietro'] += n * (pt[k].dot(n) - pt[k + '_dietro'].dot(n))

    def forma(piu):
        """dietro la cerniera una scatola, davanti un naso tondo attorno all'asse. piu = quanto più grande"""
        l = lungo.normalized() * piu
        a, b = pt['a'] - l, pt['b'] + l
        ad, bd = pt['a_dietro'] - l, pt['b_dietro'] + l
        va, vb = (pt['a_dietro'] - pt['a']).normalized() * piu, (pt['b_dietro'] - pt['b']).normalized() * piu
        h = n * tratto.get('mezza_altezza', 0.4)
        scatola = [a - va + h, a - va - h, b - vb + h, b - vb - h, ad + h, ad - h, bd + h, bd - h]
        ass = (b - a).normalized()
        u = ass.cross(n).normalized()
        naso = [c + (n * math.sin(t) + u * math.cos(t)) * (r + piu) for c, r in ((a, raggi[0]), (b, raggi[1])) for t in np.linspace(0, 2 * math.pi, 24, endpoint=False)]
        return solido([scatola, naso])

    CERNIERE.append((pt['a'].copy(), pt['b'].copy(), n, max(raggi)))
    DIETRO.append((pt['a'].copy(), pt['b'].copy(), pt['a_dietro'].copy(), pt['b_dietro'].copy(), n, tratto.get('mezza_altezza', 0.4), tratto.get('schegge', 2)))
    return pt['a'], pt['b'], forma


CERNIERE = []           # (a, b, verso della pelle, raggio) di ogni tratto, nello spazio dell'aereo
DIETRO = []             # (a, b, a_dietro, b_dietro, verso della pelle, mezza altezza, fin dove si cercano schegge in parti della corda del pezzo)


def niente_dietro(corpo):
    """dietro una superficie mobile non deve restare niente del corpo: se «a_dietro» o «b_dietro» cadono prima del bordo dell'ala, lì resta
    una scheggia sospesa in aria (è successo all'alettone dell'SBD)"""
    n = len(corpo.data.vertices); co = np.empty(n * 3, np.float32); corpo.data.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    for a, b, ad, bd, su, alto, fin in DIETRO:
        a, b, ad, bd, su = (np.array(x) for x in (a, b, ad, bd, su))
        l = b - a; m = 0.05 / np.linalg.norm(l)
        u = ((co - a) @ np.linalg.pinv(np.stack([l, (ad - a + bd - b) / 2])))[:, 0]    # quanto avanti lungo la cerniera: i fianchi del taglio vanno da a ad a_dietro
        h = a + u[:, None] * l; d = ad + u[:, None] * (bd - ad) - h
        w = ((co - h) * d).sum(1) / np.maximum((d * d).sum(1), 1e-9)
        k = (u > m) & (u < 1 - m) & (w > .4) & (w < fin) & (np.abs((co - h) @ su) < alto)
        if k.any():
            q = co[k][:, [0, 2, 1]] * (1, 1, -1)
            raise SystemExit(f'restano {k.sum()} punti del corpo dietro la cerniera, da {q.min(0).round(2)} a {q.max(0).round(2)}: allungare a_dietro e b_dietro')


def vesti_cerniere(o, intero):
    """le pareti tagliate lungo le cerniere guardano avanti o indietro: in ombra, quando l'alettone si muove, da lontano sono una riga di
    puntini neri. Ogni parete prende un punto di texture e la luce della pelle accanto: di sopra se si vede da sopra, di sotto se si vede da
    sotto. Si fa sul modello ridotto, a texture finite; `intero` è lo stesso pezzo prima della riduzione, che sa quali facce sono tagliate"""
    alto = BVHTree.FromPolygons([v.co for v in intero.data.vertices], [p.vertices for p in intero.data.polygons]); tagliata = [p.material_index == TAGLIO for p in intero.data.polygons]
    me = o.data; m = o.matrix_world; dritto = m.to_3x3(); torna = dritto.inverted(); uv = me.uv_layers.active.data
    pareti = []; pelle = []
    for p in me.polygons:
        if not tagliata[alto.find_nearest(p.center)[2]]:
            pelle.append(p); continue
        c = m @ p.center; verso = dritto @ p.normal
        for a, b, n, r in CERNIERE:
            asse = (b - a).normalized(); d = c - a
            if -0.02 < d.dot(asse) < (b - a).length + 0.02 and abs(d.dot(asse.cross(n))) < r * 1.25 + 0.01 and abs(d.dot(n)) < 0.4 and abs(verso.dot(asse)) < 0.7:
                pareti.append((p, verso.dot(n), torna @ n)); break
    if not pareti:
        return
    punti = [v.co for v in me.vertices]; lati = {}
    for n in {tuple(round(x, 3) for x in n) for _, _, n in pareti}:                       # la pelle di sopra e quella di sotto, per ogni verso di cerniera
        for segno in (1, -1):
            facce = [p for p in pelle if p.normal.dot(Vector(n)) * segno > 0.3]
            lati[n, segno] = facce, BVHTree.FromPolygons(punti, [p.vertices for p in facce])
    luci = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get('vector', luci); luci = luci.reshape(-1, 3); nuovi = []
    for p, su, n in pareti:
        n = tuple(round(x, 3) for x in n); dentro = p.center - p.normal * 0.02                # due centimetri dentro la pelle: sul bordo la texture è già mista
        trovati = {segno: lati[n, segno][1].find_nearest(dentro) for segno in (1, -1)}
        segno = (1 if su > 0 else -1) if abs(su) > 0.15 else min(trovati, key=lambda k: trovati[k][3] if trovati[k][3] is not None else 9)
        q, _, k, _ = trovati[segno]
        if q is None:
            continue
        f = lati[n, segno][0][k]; giro = list(f.loop_indices)[:3]; mezzo = sum((uv[l].uv for l in p.loop_indices), Vector((0, 0))) / len(p.loop_indices)
        t = barycentric_transform(q, *[me.vertices[me.loops[j].vertex_index].co for j in giro], *[Vector((*uv[j].uv, 0)) for j in giro])
        # un punto solo per tutta la parete (gli angoli possono stare su isole diverse), ma non proprio un punto: senza area non ci sono tangenti e viene nero
        nuovi += [(l, t.xy + (uv[l].uv - mezzo) * 0.02, f.normal.copy()) for l in p.loop_indices]
    for l, t, n in nuovi:
        uv[l].uv = t; luci[l] = n
    me.normals_split_custom_set(luci.tolist()); dico(f'{o.name}: {len(pareti)} facce delle cerniere vestite come la pelle')


def niente_listelli(ricetta):
    """due superfici mobili una accanto all'altra (flap e alettone): ogni sede entra di SORMONTO sotto la pelle, quindi se i due tratti non si
    sovrappongono di almeno il doppio, in mezzo resta attaccata all'ala una lama di pochi millimetri (F4U e P-38, 22/12)"""
    tratti = [(nome, t) for nome, s in ricetta.items() if s.get('asse', 'x') == 'x' and not s.get('specchio') for t in s['tratti']]
    for nome, t in tratti:
        for altro, q in tratti:
            lama = q['a'][0] - t['b'][0] + 2 * SORMONTO
            if q is not t and 0 < lama < 0.06 and abs(q['a'][2] - t['b'][2]) < 0.5:
                raise SystemExit(f"{nome} e {altro}: a x {t['b'][0]} resta una lama di {lama * 1000:.0f} mm, sovrapporre i due tratti di un centimetro")


def fai_superfici(corpo, ricetta):
    pezzi = {}
    for nome, s in ricetta.items():
        asse = s.get('asse', 'x')
        lati = [(nome, (1, -1))] if s.get('specchio') else [(nome, (1,)), (nome + '_2', (-1,))] if s.get('gemello') else ([(nome.replace('_dx', '_sx'), (-1,)), (nome, (1,))] if nome.endswith('_dx') else [(nome, (1,))])
        for nome_pezzo, versi in lati:
            interi, perni = [], []
            for lato in versi:
                for tratto in s['tratti']:
                    a, b, forma = cerniera(albero(corpo), tratto, asse, lato)
                    interi.append(stacca(corpo, nome_pezzo, forma(0.0), forma(-SORMONTO)))
                    perni += [a, b]
            pezzo = interi[0]
            for altro in interi[1:]:
                opera(pezzo, altro, 'UNION') if s.get('unisci') else fondi(pezzo, altro)
                butta(altro)
            # il perno sta a metà della cerniera, con x lungo l'asse verso destra (timone: y lungo l'asse verso l'alto)
            if s.get('specchio'):
                centro = sum(perni, Vector()) / len(perni); dir_asse = Vector((1, 0, 0))
            else:
                # con più tratti i capi della cerniera sono i due punti più lontani, in qualunque ordine li scriva la ricetta
                capi = max(((p, q) for p in perni for q in perni), key=lambda c: (c[1] - c[0]).length)
                centro = (capi[0] + capi[1]) / 2; dir_asse = (capi[1] - capi[0]).normalized()
            if asse == 'x':
                x = dir_asse if dir_asse.x > 0 else -dir_asse
                z = (Vector((0, 0, 1)) - x * x.z).normalized(); y = z.cross(x)
            else:
                z = dir_asse if dir_asse.z > 0 else -dir_asse
                y = (Vector((0, 1, 0)) - z * z.y).normalized(); x = y.cross(z)
            perno = Matrix.Translation(centro) @ Matrix((x, y, z)).transposed().to_4x4()
            if 'freno' in s:
                freno = apri_in_due(pezzo, s['tratti'][0], versi[0]); pezzi[freno.name] = (freno, perno)
            pezzi[nome_pezzo] = (pezzo, perno)
    return pezzi


def apri_in_due(pezzo, tratto, lato):
    """freni in picchiata: la superficie mobile si divide a metà spessore. Quella di sotto resta il flap, quella di sopra è il pezzo nuovo"""
    s = Vector((lato, 1, 1)); a, b, ad, bd = (B(tratto[k]) * s for k in ('a', 'b', 'a_dietro', 'b_dietro')); bvh = albero(pezzo); su = Vector((0, 0, 1))
    punto = lambda u, t: a.lerp(b, u).lerp(ad.lerp(bd, u), t)
    prove = []
    for u in np.linspace(.04, .96, 24):
        for t in np.linspace(0, 1, 20):
            p = punto(u, t); p.z = 0; alto = bvh.ray_cast(p + su * 6, -su)[0]; basso = bvh.ray_cast(p - su * 6, su)[0]
            if alto and basso:
                prove.append((u, t, (alto.z + basso.z) / 2, alto.z - basso.z))
    u, t, mezzo, _ = np.array(prove).T
    c, *_ = np.linalg.lstsq(np.stack([np.ones_like(u), u, t, u * t], 1), mezzo, rcond=None)
    dico(f'{pezzo.name}: il piano di mezzo scarta al massimo {np.abs(np.stack([np.ones_like(u), u, t, u * t], 1) @ c - mezzo).max() * 1000:.0f} mm')
    bm = bmesh.new(); us, ts = np.linspace(-.05, 1.05, 23), np.linspace(-.4, 1.2, 9)
    def foglio(alza):
        righe = []
        for u in us:
            righe.append([])
            for t in ts:
                p = punto(u, t); p.z = c[0] + c[1] * u + c[2] * t + c[3] * u * t + alza; righe[-1].append(bm.verts.new(p))
        return righe
    giu, sopra = foglio(0), foglio(.5); n, m = len(us) - 1, len(ts) - 1
    for i in range(n):
        for j in range(m):
            for r in (giu, sopra):
                bm.faces.new((r[i][j], r[i + 1][j], r[i + 1][j + 1], r[i][j + 1])).material_index = DENTRO if r is giu else TAGLIO
    giro = [(i, 0) for i in range(n)] + [(n, j) for j in range(m)] + [(i, m) for i in range(n, 0, -1)] + [(0, j) for j in range(m, 0, -1)]
    for (i, j), (k, l) in zip(giro, giro[1:] + giro[:1]):
        bm.faces.new((giu[i][j], giu[k][l], sopra[k][l], sopra[i][j])).material_index = TAGLIO
    bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new('mezzo'); bm.to_mesh(me); bm.free()
    for x in MATERIALI:
        me.materials.append(x)
    s = oggetto('mezzo', me); freno = stacca(pezzo, pezzo.name.replace('Flap', 'Freno'), s)
    for o in (pezzo, freno):                                                  # l'interno prende i fori dal disegno visto in pianta: x e z in metri
        me = o.data; uv = me.uv_layers.active.data; q = MATERIALI[DENTRO]['pianta']
        for f in me.polygons:
            if f.material_index == DENTRO:
                f.use_smooth = False
                for l in f.loop_indices:
                    v = me.vertices[me.loops[l].vertex_index].co; uv[l].uv = (abs(v.x) - q[0]) / (q[1] - q[0]), (-v.y - q[2]) / (q[3] - q[2])
    return freno


def interno_freni(livrea, dati, tratti):
    """la faccia interna dei freni in picchiata: tinta unita con gli stessi fori disegnati fuori, visti in pianta"""
    punti = np.array([t[k] for t in tratti for k in ('a', 'b', 'a_dietro', 'b_dietro')]); x0, x1 = punti[:, 0].min() - .1, punti[:, 0].max() + .1; z0, z1 = punti[:, 2].min() - .2, punti[:, 2].max() + .1
    px = .002; x, z = np.meshgrid(np.arange(x0, x1, px), np.arange(z0, z1, px)); p = np.stack([x, np.full_like(x, dati.get('quota', -.3)), z], -1).astype(np.float32)
    corda = livrea['corda'][0] if isinstance(livrea['corda'], list) else livrea['corda']
    _, _, fori, _ = pittura.giunti(p, np.broadcast_to(np.float32((0, 1, 0)), p.shape), px, [g for g in livrea['linee'] if g['asse'] == 'fori'], corda)
    if fori.max() < .5:
        raise SystemExit('interno dei freni: nessun foro, controllare «dove» e «quota»')
    c = pittura.B.srgb(dati['colore']) * (1 - fori[..., None]) + pittura.B.srgb(livrea.get('dentro_i_fori', '#15181b')) * fori[..., None]
    im = bpy.data.images.new('interno_freni', x.shape[1], x.shape[0], float_buffer=True, is_data=True)
    im.pixels.foreach_set(np.dstack([c, np.ones_like(fori)]).astype(np.float32).ravel()); im.update(); im.pack()
    m = MATERIALI[DENTRO]; m['pianta'] = [float(x0), float(x1), float(z0), float(z1)]
    m.use_nodes = True; nodo = m.node_tree.nodes.new('ShaderNodeTexImage'); nodo.name = 'Interno'; nodo.image = im


def fondi(a, b):
    """mette b dentro a senza toccare la forma"""
    bm = bmesh.new(); bm.from_mesh(a.data); bm.from_mesh(b.data); bm.to_mesh(a.data); bm.free()


def niente_resti(corpo, c, largo, y, lato):
    """la punta di una pala svergolata può stare dietro al piano del taglio: resterebbe ferma in aria davanti all'ala (visto sul G4M)"""
    bm = bmesh.new(); bm.from_mesh(corpo.data); bm.verts.index_update()
    visti = np.zeros(len(bm.verts), bool); isole = []
    for v in bm.verts:
        if visti[v.index]:
            continue
        isola = [v]; visti[v.index] = True
        for w in isola:
            for e in w.link_edges:
                u = e.other_vert(w)
                if not visti[u.index]:
                    visti[u.index] = True; isola.append(u)
        isole.append(isola)
    isole.sort(key=len, reverse=True)
    via = [v for i in isole[1:] if all(math.hypot(v.co.x - c.x, v.co.z - c.z) < largo * 1.15 and y - .8 < v.co.y < y + .3 for v in i) for v in i]
    if via:
        bmesh.ops.delete(bm, geom=via, context='VERTS'); bm.to_mesh(corpo.data); dico(f'resti di pala tolti, lato {lato:+d}: {len(via)} vertici')
    bm.free()


def allunga_pale(o, c, mozzo, vero):
    """porta la punta delle pale al raggio vero; l'ogiva, dentro `mozzo`, non si tocca"""
    n = len(o.data.vertices); co = np.empty(n * 3, np.float32); o.data.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    d = co[:, [0, 2]] - (c.x, c.z); r = np.maximum(np.hypot(*d.T), 1e-6); k = (vero - mozzo) / (r.max() - mozzo)
    co[:, [0, 2]] += d * ((np.where(r > mozzo, mozzo + (r - mozzo) * k, r) / r) - 1)[:, None]
    dico(f'pale: da {r.max():.2f} a {vero:.2f} m'); o.data.vertices.foreach_set('co', co.ravel()); o.data.update()


def togli_isole(o, scatole):
    """toglie i pezzi staccati che stanno per intero in una delle scatole [[x0, x1], [y0, y1], [z0, z1]] (fili d'antenna)"""
    bm = bmesh.new(); bm.from_mesh(o.data); visti, via = set(), []
    for v in bm.verts:
        if v in visti:
            continue
        pila, isola = [v], []; visti.add(v)
        while pila:
            a = pila.pop(); isola.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in visti:
                    visti.add(b); pila.append(b)
        if len(isola) > 20000:
            continue
        g = [(a.co.x, a.co.z, -a.co.y) for a in isola]
        if any(all(s[k][0] <= min(p[k] for p in g) and max(p[k] for p in g) <= s[k][1] for k in range(3)) for s in scatole):
            via += isola
    bmesh.ops.delete(bm, geom=via, context='VERTS'); bm.to_mesh(o.data); bm.free(); dico(f'isole tolte: {len(via)} vertici')


# ------------------------------------------------------------------------------------------------ carrello
def quote_pelle(bvh, x, y, fuori=0.04):
    """le quote della pelle ai due lati della scatola, senza buchi"""
    ys, riga = pelle_sotto(bvh, (x, y))
    q = np.stack([riga(x[0] - fuori), riga(x[1] + fuori)], 1)
    for i in (0, 1):
        bene = ~np.isnan(q[:, i]); q[:, i] = np.interp(ys, ys[bene], q[bene, i])
    return ys, q


def liscia(corpo, x, y, riempi, quote=None, pancia=None):
    """via tutto ciò che pende sotto la pancia; con `riempi` (m) si chiudono anche gli incavi disegnati nell'originale"""
    ys, q = quote or quote_pelle(albero(corpo), x, y, 0.012 if pancia else 0.04)
    s = campo(ys, q, *x, -6.0, SOTTO, pancia); opera(corpo, s, 'DIFFERENCE'); butta(s)
    if riempi:
        s = campo(ys, q + riempi, *x, lambda h: h - riempi, SOTTO); opera(corpo, s, 'UNION'); butta(s)


def pelle_sotto(bvh, sc, passo=0.05):
    """la pancia dell'ala sopra la gamba, letta ai due lati della scatola dove la gamba non c'è, e tesa in mezzo"""
    (x0, x1), (y0, y1) = sc
    ys = np.arange(y0, y1 + passo / 2, passo)
    def riga(x):
        h = []
        for y in ys:
            c = bvh.ray_cast(Vector((x, y, -6)), Vector((0, 0, 1)))[0]
            h.append(c.z if c else np.nan)
        return np.array(h)
    return ys, riga


def campo(ys, quote, x0, x1, giu, materiale, pancia=None):
    """un solido chiuso: sopra segue le quote (una coppia per ogni y), sotto è piatto. pancia = quanto si gonfia in giù nel
    mezzo: [davanti, dietro]"""
    bm = bmesh.new(); n = 12 if pancia else 1; t = np.linspace(0, 1, n + 1)
    gonfia = np.linspace(pancia[1], pancia[0], len(ys)) if pancia else np.zeros(len(ys))
    alto = [[q[0] + (q[1] - q[0]) * a - g * (1 - (2 * a - 1) ** 2) for a in t] for q, g in zip(quote, gonfia)]
    su = [[bm.verts.new((x0 + (x1 - x0) * a, y, h)) for a, h in zip(t, r)] for y, r in zip(ys, alto)]
    gi = [[bm.verts.new((x0 + (x1 - x0) * a, y, giu if not callable(giu) else giu(h))) for a, h in zip(t, r)] for y, r in zip(ys, alto)]
    for k in range(len(ys) - 1):
        for i in range(n):
            bm.faces.new((su[k][i], su[k][i + 1], su[k + 1][i + 1], su[k + 1][i])); bm.faces.new((gi[k][i], gi[k + 1][i], gi[k + 1][i + 1], gi[k][i + 1]))
        bm.faces.new((su[k][0], su[k + 1][0], gi[k + 1][0], gi[k][0])); bm.faces.new((su[k][-1], gi[k][-1], gi[k + 1][-1], su[k + 1][-1]))
    for i in range(n):
        bm.faces.new((su[0][i], gi[0][i], gi[0][i + 1], su[0][i + 1])); bm.faces.new((su[-1][i], su[-1][i + 1], gi[-1][i + 1], gi[-1][i]))
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    for f in bm.faces:
        f.material_index = materiale
    me = bpy.data.meshes.new('campo'); bm.to_mesh(me); bm.free()
    for m in MATERIALI:
        me.materials.append(m)
    return oggetto('campo', me)


def fai_carrello(corpo, ricetta):
    pezzi = {}
    for nome, c in ricetta.items():
        lati = [(nome.replace('_dx', '_sx'), -1), (nome, 1)] if nome.endswith('_dx') else [(nome, 1)]
        for nome_pezzo, lato in lati:
            bvh = albero(corpo)
            x = sorted(v * lato for v in c['x']); y = sorted(-v for v in c['z'])
            if 'liscia' in c:
                # la pancia attorno alla gamba ha portelli e incavi suoi: si legge la pelle più in là e la si rifà liscia
                l = c['liscia']; lx = sorted(v * lato for v in l['x']); ly = sorted(-v for v in l['z'])
                lys, lq = quote_pelle(bvh, lx, ly)
                yy = np.arange(y[0], y[1] + 0.025, 0.05)
                g = np.stack([[np.interp(yy, lys, lq[:, 0] + (lq[:, 1] - lq[:, 0]) * (v - lx[0]) / (lx[1] - lx[0]))] for v in x], 0)[:, 0].T
                gamba = stacca(corpo, nome_pezzo, campo(yy, g - 0.006, *x, -6.0, TAGLIO))
                liscia(corpo, lx, ly, l['riempi'], (lys, lq)); bvh = albero(corpo)
            else:
                # si legge la pelle appena fuori dalla scatola, da una parte e dall'altra
                ys, q = quote_pelle(bvh, x, y)
                if 'sopra_max' in c:
                    q = np.minimum(q, c['sopra_max'])
                giu = c.get('scende', 0.006)
                gamba = stacca(corpo, nome_pezzo, campo(ys, q - giu, *x, -6.0, TAGLIO))
                if giu > 0.006:
                    # si taglia più in basso, dove c'è solo la gamba e nessun lembo dell'ala; poi la cima si allunga fin dentro l'ala
                    cima = {v for f in gamba.data.polygons if f.material_index == TAGLIO for v in f.vertices}
                    for v in cima:
                        gamba.data.vertices[v].co.z += giu + 0.01
            if 'piastra' in c:
                gira_piastra(gamba, c['piastra'], lato)
            perno = B(c['perno']) * Vector((lato, 1, 1))
            pezzi[nome_pezzo] = (gamba, Matrix.Translation(perno))
            if 'vano' in c:
                v = c['vano']; vx = sorted(a * lato for a in v['x']); vy = sorted(-a for a in v['z'])
                ys2, riga2 = pelle_sotto(bvh, (vx, vy))
                q2 = np.stack([riga2(vx[0] - 0.03), riga2(vx[1] + 0.03)], 1)
                for i in (0, 1):
                    bene = ~np.isnan(q2[:, i]); q2[:, i] = np.interp(ys2, ys2[bene], q2[bene, i])
                tetto = campo(ys2, np.full_like(q2, v['tetto']), *vx, -6.0, VANO)
                # la scatola del vano toglie solo ciò che sta fra la pelle e il tetto; sotto la pelle non c'è più niente
                opera(corpo, tetto, 'DIFFERENCE'); butta(tetto)
                port = portello(ys2, q2, vx, vy, 0.006)
                lato_fermo = vx[0] if (v.get('cerniera', 'dentro') == 'dentro') == (lato > 0) else vx[1]
                h0, h1 = [np.interp([vy[0], vy[1]], ys2, q2[:, 0 if lato_fermo == vx[0] else 1])][0]
                a, b = Vector((lato_fermo, vy[0], h0)), Vector((lato_fermo, vy[1], h1))
                yb = (b - a).normalized(); xb = yb.cross(Vector((0, 0, 1))).normalized(); zb = xb.cross(yb)
                pezzi[nome_pezzo.replace('Carrello', 'Portello')] = (port, Matrix.Translation((a + b) / 2) @ Matrix((xb, yb, zb)).transposed().to_4x4())
    return pezzi


def gira_piastra(gamba, p, lato):
    """la piastra attaccata alla gamba: se il file la mette di fianco, la si gira attorno alla gamba finché sta davanti"""
    v = Vector((lato, 1, 1)); (x0, x1), (y0, y1), (z0, z1) = (p[k] for k in 'xyz')
    scatola = solido([[B((x, y, z)) * v for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]], TAGLIO)
    piastra = stacca(gamba, 'Piastra', scatola)
    a, b = (B(q) * v for q in p['asse'])
    piastra.data.transform(Matrix.Translation(a) @ Matrix.Rotation(math.radians(p['gradi'] * lato), 4, (b - a).normalized()) @ Matrix.Translation(-a))
    fondi(gamba, piastra); butta(piastra)


def portello(ys, q, vx, vy, m, spesso=0.012):
    """il pannello che chiude il vano: segue la pancia dell'ala, spesso un centimetro"""
    ny = np.linspace(vy[0] + m, vy[1] - m, 12)
    qq = np.stack([np.interp(ny, ys, q[:, i]) for i in (0, 1)], 1)
    return campo(ny, qq + spesso, vx[0] + m, vx[1] - m, lambda h: h - spesso, SOTTO)


# ------------------------------------------------------------------------------------------------ vetro
def monta(corpo, cabina):
    """la cabina presa da un altro aereo entra nel vuoto del tettuccio, col suo materiale: la livrea non la tocca"""
    if chiudi_buchi(cabina, 0.3):                                             # dove due pezzi si toccano su uno spigolo ne resta un triangolo lungo e stretto
        raise SystemExit('la cabina non è un solido chiuso')
    suo = cabina.data.materials[0]; suo['chiaro'] = .56; MATERIALI.append(suo); corpo.data.materials.append(suo)
    i = len(corpo.data.materials) - 1
    cabina.data.materials.clear()
    for m in corpo.data.materials:
        cabina.data.materials.append(m)
    cabina.data.polygons.foreach_set('material_index', np.full(len(cabina.data.polygons), i, np.int32))
    cabina.data.uv_layers[0].name = corpo.data.uv_layers.active.name
    opera(corpo, cabina, 'UNION'); dico(f'cabina montata: {len(cabina.data.polygons)} facce'); butta(cabina)


def fai_vetro(corpo, r):
    """la superficie tesa sul telaio del tettuccio, un centimetro più dentro: dove il telaio è aperto si vede il vetro"""
    n = len(corpo.data.vertices); co = np.empty(n * 3, np.float64); corpo.data.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    dav = np.array(sorted([(-z, y) for z, y in r['davanzale']]))
    bordo = np.interp(co[:, 1], dav[:, 0], dav[:, 1])
    dentro = (co[:, 1] > dav[0, 0]) & (co[:, 1] < dav[-1, 0]) & (np.abs(co[:, 0]) < r['mezza_larghezza']) & (co[:, 2] > bordo) & (co[:, 2] < r['alto_max'])
    p = co[dentro]
    bm = bmesh.new()
    for v in p[:: max(1, len(p) // 20000)]:
        bm.verts.new(v)
    h = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({v for v in h['geom_interior'] + h['geom_unused'] if isinstance(v, bmesh.types.BMVert)}), context='VERTS')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(4), verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.normal_update()
    for v in bm.verts:
        v.co -= v.normal * r.get('dentro', 0.010)
    bm.normal_update()
    via = [f for f in bm.faces if f.normal.z < -0.25 or f.normal.y < -0.93 and r.get('dietro_chiuso', True)]
    bmesh.ops.delete(bm, geom=via, context='FACES')
    me = bpy.data.meshes.new('Vetro'); bm.to_mesh(me); bm.free()
    o = oggetto('Vetro', me)
    dico(f'Vetro: {len(me.polygons)} facce')
    return o


# ------------------------------------------------------------------------------------------------ materiali dell'originale
MATERIALI = []


def chiudi_buchi(o, massimo=0.05):
    """l'originale deve essere un solido chiuso, con tutte le facce girate allo stesso modo. Le poche facce girate male si tolgono e
    i forellini si chiudono con un ventaglio di triangoli. Torna quanti spigoli restano aperti"""
    bm = bmesh.new(); bm.from_mesh(o.data); uv = bm.loops.layers.uv.active
    storto = lambda e: len(e.link_loops) == 2 and e.link_loops[0].vert == e.link_loops[1].vert
    rotto = lambda e: not e.is_manifold or storto(e)
    chiusi = tolte = 0
    # il file .glb spezza i vertici sugli spigoli vivi: quelli nello stesso punto si riuniscono, se no il taglio sembra un buco lungo metri
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.is_boundary], dist=1e-6 * max(o.dimensions))
    bm.verts.ensure_lookup_table(); saldati = len(o.data.vertices) - len(bm.verts)
    for _ in range(8):
        male = {f for e in bm.edges if storto(e) or len(e.link_faces) > 2 for f in e.link_faces}
        tolte += len(male)
        bmesh.ops.delete(bm, geom=list(male), context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        dopo, colore = {}, {}
        for e in bm.edges:
            if e.is_boundary:
                l = e.link_loops[0]; a, b = l.link_loop_next.vert, l.vert    # il buco gira al contrario della sua faccia
                dopo.setdefault(a, []).append(b)
                colore[a, b] = l.link_loop_next[uv].uv.copy(), l[uv].uv.copy(), l.face.material_index
        if not dopo:
            break
        while dopo:
            v = next(iter(dopo)); via, posto = [v], {v: 0}
            while via[-1] in dopo:
                n = dopo[via[-1]].pop()
                if not dopo[via[-1]]:
                    del dopo[via[-1]]
                if n not in posto:
                    posto[n] = len(via); via.append(n); continue
                g = via[posto[n]:]; via = via[:posto[n] + 1]; posto = {x: i for i, x in enumerate(via)}    # un giro semplice
                largo = max(max(v.co[k] for v in g) - min(v.co[k] for v in g) for k in range(3)) / max(o.dimensions)
                if largo > massimo:
                    raise SystemExit(f'{o.name}: un buco largo il {largo:.0%} del modello non è un forellino: l\'originale va sistemato prima')
                c = bm.verts.new(sum((v.co for v in g), Vector()) / len(g))
                chiusi += 1
                if massimo > 1 and largo * max(o.dimensions) > .3:            # una vela così si vede: dove sta (x, y in alto, z indietro)
                    dico(f'{o.name}: VELA larga {largo * max(o.dimensions):.2f} m a {[round(q, 2) for q in (c.co.x, c.co.z, -c.co.y)]}, {len(g)} spigoli')
                for i, v in enumerate(g):
                    w = g[(i + 1) % len(g)]; f = bm.faces.new((v, w, c)); f.smooth = True
                    # sulla texture il triangolo nuovo è una riga lungo il bordo del buco: non copre le isole dei vicini
                    t = colore[v, w]; f.material_index = t[2]           # del materiale del vicino, o resta una toppa del colore del primo della lista
                    for l, q in zip(f.loops, (t[0], t[1], (t[0] + t[1]) / 2)):
                        l[uv].uv = q
    if chiusi or tolte or saldati:
        bm.to_mesh(o.data); dico(f'riuniti {saldati} vertici, chiusi {chiusi} forellini, tolte {tolte} facce girate male')
    aperti = sum(1 for e in bm.edges if rotto(e)); bm.free()
    return aperti


def materiali_origine(o, colori):
    base = o.data.materials[0]
    MATERIALI.append(base)
    for nome, dati in (('taglio', colori['taglio']), ('vano', colori['vano']), ('sotto', colori['sotto']), ('interno', colori.get('interno', colori['vano']))):
        m = bpy.data.materials.new(nome); m['colore'] = dati['colore']; m['orm'] = [1.0, dati['ruvido'], dati.get('metallo', 0.0)]
        MATERIALI.append(m)
    for m in MATERIALI[1:]:
        o.data.materials.append(m)


def prepara_livree(corpo, r, a):
    """le livree si dipingono sull'originale intero, prima dei tagli. Torna nome → (immagine, tinte dei pezzi tagliati); '' = quella di serie"""
    fatte = {}
    for nome, dati in {**r.get('livree', {}), **({'': r['livrea']} if 'livrea' in r else {})}.items():
        nodo = pittura.dipingi(MATERIALI[0], dati, corpo, 2048 if a.veloce else None, a.lavoro)
        fatte[nome] = (nodo.image, {k: [float(v) for v in pittura.B.srgb(t)] for k, t in dati.get('tagli', {}).items()})
        dico('livrea dipinta:', nome or r['livrea'].get('nome', 'di serie'))
    if fatte and '' not in fatte:
        MATERIALI[0].node_tree.nodes.remove(MATERIALI[0].node_tree.nodes['Livrea'])
    elif fatte:
        metti_livrea(*fatte[''])
    return fatte


def guarda_livrea(corpo, livree, a, via):
    """salva l'originale con la livrea addosso, per guardarla prima dei tagli"""
    metti_livrea(*livree[a.livrea or next(iter(livree))]); nt = MATERIALI[0].node_tree
    nt.links.new(nt.nodes['Livrea'].outputs[0], next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED').inputs['Base Color'])
    for im in (n.image for n in nt.nodes if n.type == 'TEX_IMAGE' and n.image and n.image.is_dirty):
        im.pack()                                                           # se no nel .blend restano le normali non ritoccate
    bpy.ops.wm.save_as_mainfile(filepath=str(via))


def metti_livrea(immagine, tagli):
    nt = MATERIALI[0].node_tree; nodo = nt.nodes.get('Livrea') or nt.nodes.new('ShaderNodeTexImage'); nodo.name = 'Livrea'; nodo.image = immagine
    for m in MATERIALI[1:]:
        if m.name in tagli:
            m['colore'] = tagli[m.name]


def per_trasferire(quale):
    """prepara i materiali dell'originale perché emettano il canale richiesto (colore, orm) o mostrino le normali"""
    for m in MATERIALI:
        if not m.node_tree:
            m.use_nodes = True
        nt = m.node_tree
        esce = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
        bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        emette = nt.nodes.get('Trasferisci') or nt.nodes.new('ShaderNodeEmission'); emette.name = 'Trasferisci'
        if quale == 'normali':
            nt.links.new(bsdf.outputs[0], esce.inputs[0]); continue
        for l in list(emette.inputs[0].links):
            nt.links.remove(l)
        if quale == 'tagli':                                                  # bianco dove si è tagliato: serve a schiarire l'occlusione
            q = 1 if m.name == 'taglio' else m.get('chiaro', 0)               # negli abitacoli meno, ma mai neri: il sole vero rimbalza sulle pareti
            emette.inputs[0].default_value = (q, q, q, 1)
        elif quale == 'colore' and 'Interno' in nt.nodes:
            nt.links.new(nt.nodes['Interno'].outputs[0], emette.inputs[0])
        elif 'colore' in m:
            c = m['colore'] if quale == 'colore' else m['orm']
            emette.inputs[0].default_value = (*c, 1.0)
        else:
            tex = nt.nodes.get('Livrea') if quale == 'colore' else None
            tex = tex or next(n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.name != 'Livrea' and any(uso(l) == quale for u in n.outputs for l in u.links) or n.name == quale)
            if tex.name != 'Livrea':
                tex.name = quale
            nt.links.new(tex.outputs[0], emette.inputs[0])
        nt.links.new(emette.outputs[0], esce.inputs[0])


def uso(l):
    """a che serve un collegamento della texture: la base va nel colore, il resto passa da un separatore o da una normal map"""
    if l.to_node.type == 'BSDF_PRINCIPLED' and l.to_socket.name == 'Base Color':
        return 'colore'
    if l.to_node.type in ('SEPARATE_COLOR', 'SEPRGB'):
        return 'orm'
    return ''


# ------------------------------------------------------------------------------------------------ riduzione e texture
def pulisci(o):
    """saldature e avanzi dei tagli: triangoli quasi nulli e vertici doppi"""
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    bm.to_mesh(o.data); bm.free()


def togli_briciole(o, quanto=0.3):
    """i tagli lasciano qualche scheggia sciolta: via tutto ciò che è staccato e più piccolo di `quanto` metri (il pezzo più grande resta)"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
    visti = np.zeros(len(bm.verts), bool); isole = []
    for v in bm.verts:
        if visti[v.index]:
            continue
        pila, isola = [v], []; visti[v.index] = True
        while pila:
            a = pila.pop(); isola.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if not visti[b.index]:
                    visti[b.index] = True; pila.append(b)
        isole.append(isola)
    isole.sort(key=len, reverse=True); via = []
    for i in isole[1:]:
        lati = [max(v.co[k] for v in i) - min(v.co[k] for v in i) for k in range(3)]
        if max(lati) < quanto or (len(i) < 40 and quanto > 0.1):
            via += i
    if via:
        dico(f'{o.name}: tolte schegge per {len(via)} vertici, isole {len(isole)}')
        bmesh.ops.delete(bm, geom=via, context='VERTS'); bm.to_mesh(o.data)
    bm.free()


def riduci(o, nome, triangoli):
    b = copia(o, nome)
    pulisci(b)
    quanti = lambda: sum(len(p.vertices) - 2 for p in b.data.polygons)
    for salda in (0, 0.01, 0.02, 0.04, 0.08):                                       # se le schegge fermano la riduzione, si saldano e si riprova
        ora = quanti()
        if ora <= triangoli * (1.05 if salda else 1):
            break
        if salda:
            bm = bmesh.new(); bm.from_mesh(b.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=salda); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=salda / 4)
            bm.to_mesh(b.data); bm.free(); ora = quanti()
        m = b.modifiers.new('r', 'DECIMATE'); m.ratio = min(1, triangoli / ora); m.use_collapse_triangulate = True
        dg = bpy.context.evaluated_depsgraph_get()
        nuova = bpy.data.meshes.new_from_object(b.evaluated_get(dg)); b.modifiers.clear()
        vecchia = b.data; b.data = nuova; bpy.data.meshes.remove(vecchia)
    while b.data.uv_layers:
        b.data.uv_layers.remove(b.data.uv_layers[0])
    b.data.materials.clear()
    return b


def scegli(oggetti, attivo=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in oggetti:
        o.select_set(True)
    bpy.context.view_layer.objects.active = attivo or oggetti[0]


def sovrapposte(uv):
    """coppie di triangoli stesi uno sull'altro. Ogni triangolo sta a una quota sua: da sopra e da sotto un raggio nei suoi punti interni deve trovare lui"""
    n = len(uv)
    q = np.concatenate([uv, np.repeat(np.arange(n) * 1e-3, 3).reshape(n, 3, 1)], 2).reshape(-1, 3)
    t = BVHTree.FromPolygons(q.tolist(), np.arange(n * 3).reshape(n, 3).tolist(), all_triangles=True)
    coppie = set()
    for pesi in ((1 / 3, 1 / 3, 1 / 3), (.6, .2, .2), (.2, .6, .2), (.2, .2, .6), (.86, .07, .07), (.07, .86, .07), (.07, .07, .86)):
        for i, c in enumerate((uv * np.array(pesi)[None, :, None]).sum(1).tolist()):
            for da, verso in ((n * 1e-3 + 1, -1), (-1, 1)):
                j = t.ray_cast(Vector((*c, da)), Vector((0, 0, verso)))[2]
                if j is not None and j != i:
                    coppie.add((min(i, j), max(i, j)))
    return coppie


def separa(o):
    """smart_project mette in un'isola sola le facce che guardano dalla stessa parte: se una sta sotto l'altra (la cappottatura e la fusoliera che ci
    entra) finiscono sugli stessi punti della texture, e la pelle prende i colori di quella nascosta. Ogni foglio diventa un'isola sua"""
    if any(len(f.vertices) != 3 for f in o.data.polygons):
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    me = o.data
    strato = me.uv_layers.active.data
    uv = np.empty(len(me.loops) * 2, np.float32); strato.foreach_get('uv', uv); uv = uv.reshape(-1, 3, 2).astype(float)
    lati = {}
    for f in me.polygons:
        for a, b in f.edge_keys:
            lati.setdefault((a, b), []).append(f.index)
    vicini = [[] for _ in me.polygons]
    for v in lati.values():
        for i in v:
            vicini[i] += [j for j in v if j != i]
    attaccati = [[j for j in v if np.abs(uv[i][:, None] - uv[j][None]).sum(2).min() < 1e-5] for i, v in enumerate(vicini)]

    def fogli(semi, contro):
        """facce attaccate fra loro nella texture; chi ne ha una sotto già nel foglio resta fuori e ne comincia un altro"""
        foglio, k = np.full(len(uv), -1), 0
        for seme in semi:
            if foglio[seme] >= 0:
                continue
            pila, foglio[seme] = [seme], k
            while pila:
                for j in attaccati[pila.pop()]:
                    if foglio[j] < 0 and not any(foglio[c] == k for c in contro.get(j, ())):
                        foglio[j] = k; pila.append(j)
            k += 1
        return foglio

    grandi = np.argsort(-np.abs(np.linalg.det(np.stack([uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]], 1))))
    contro, prima, posto = {}, 0, uv
    for giro in range(100):                                                      # quasi sempre bastano tre giri, l'ultimo solo per controllo
        coppie = sovrapposte(posto)
        prima = prima or len(coppie)
        if not coppie:
            break
        for i, j in coppie:
            contro.setdefault(i, set()).add(j); contro.setdefault(j, set()).add(i)
        foglio = fogli(grandi, contro)                                           # ogni foglio in un riquadro suo: poi li impacca «stendi»
        largo = math.ceil(math.sqrt(foglio.max() + 1))
        posto = uv + 1.1 * np.stack([foglio % largo, foglio // largo], 1)[:, None]
    else:
        raise SystemExit(f'{o.name}: {len(coppie)} triangoli restano stesi uno sull\'altro')
    uv = posto
    strato.foreach_set('uv', uv.astype(np.float32).ravel()); me.update()
    if prima:
        dico(f'{o.name}: {prima} triangoli erano stesi su un altro, separati in {giro} giri')


def _aree_uv(o):
    o.data.calc_loop_triangles(); t = np.empty(len(o.data.loop_triangles) * 3, np.int32); o.data.loop_triangles.foreach_get('loops', t)
    uv = np.empty(len(o.data.loops) * 2, np.float32); o.data.uv_layers.active.data.foreach_get('uv', uv); a, b, c = np.moveaxis(uv.reshape(-1, 2)[t.reshape(-1, 3)], 1, 0)
    return ((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])) / 2


def isole_a_misura(oggetti, massimo=2.5):
    """una scheggia senza area, pareggiata per area, diventa una riga lunga quanto la texture e rimpicciolisce tutto il resto (timone del TBF,
    22/12: pannelli da 5 a 10 mm per punto). Le isole con i lati troppo lunghi per la loro misura vera tornano nella scala delle altre"""
    isole = []
    for o in oggetti:
        me = o.data; uv = me.uv_layers.active.data; padre = {}
        def capo(k):
            while padre.setdefault(k, k) != k:
                padre[k] = padre[padre[k]]; k = padre[k]
            return k
        chi = lambda l: (me.loops[l].vertex_index, round(uv[l].uv.x, 6), round(uv[l].uv.y, 6))
        for f in me.polygons:
            k = [chi(l) for l in f.loop_indices]
            for x in k[1:]:
                padre[capo(x)] = capo(k[0])
        gruppi = {}
        for f in me.polygons:
            q = list(f.loop_indices); g = gruppi.setdefault(capo(chi(q[0])), [[], 0.0, 0.0]); g[0] += q
            for a, b in zip(q, q[1:] + q[:1]):
                g[1] += (uv[a].uv - uv[b].uv).length; g[2] += (me.vertices[me.loops[a].vertex_index].co - me.vertices[me.loops[b].vertex_index].co).length
        isole += [(uv, *g) for g in gruppi.values() if g[2] > 1e-6]
    r = np.array([u / v for _, _, u, v in isole]); lunghe = np.array([v for *_, v in isole]); ordine = np.argsort(r); somma = np.cumsum(lunghe[ordine])
    mezzo = r[ordine[np.searchsorted(somma, somma[-1] / 2)]]; storte = np.flatnonzero(r > massimo * mezzo)
    for i in storte:
        uv, anelli, _, _ = isole[i]; c = sum((uv[l].uv for l in anelli), Vector((0, 0))) / len(anelli); k = mezzo / r[i]
        for l in anelli:
            uv[l].uv = c + (uv[l].uv - c) * k
    return len(storte)


def stendi(oggetti, margine, densita=None):
    """densita: per ogni oggetto, quanta texture prende rispetto agli altri (1 = come tutti)"""
    scegli(oggetti)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.0, area_weight=0.6, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in oggetti:
        separa(o)
    scegli(oggetti)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode='OBJECT')
    rimpicciolite = isole_a_misura(oggetti)
    for o, k in zip(oggetti, densita or []):
        uv = np.empty(len(o.data.loops) * 2, np.float32); o.data.uv_layers.active.data.foreach_get('uv', uv); o.data.uv_layers.active.data.foreach_set('uv', uv * k)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.uv.pack_islands(margin_method='FRACTION', margin=margine, rotate=True, shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')
    piena = sum(np.abs(_aree_uv(o)).sum() for o in oggetti)
    dico(f'texture piena al {piena:.0%}' + (f', {rimpicciolite} isole storte riportate a misura' if rimpicciolite else ''))
    if piena < .3:
        raise SystemExit(f'la texture è piena solo al {piena:.0%}: un\'isola storta rimpicciolisce tutte le altre')
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))


def porta_luce(alto, basso, largo=.03):
    """la luce della pelle vera sui vertici del modello ridotto. La riduzione lascia triangoli lunghi, e le normali medie dei loro vertici fanno
    pieghe che la mappa deve raddrizzare: a 4096 ci riesce, a 1024 (telefono e browser) la fusoliera sembra di stoffa. Così la mappa porta solo
    pannelli e chiodi. Ogni angolo guarda la pelle un poco dentro la sua faccia, dal lato giusto degli spigoli vivi, e ne fa la media in un cerchio di
    raggio «largo» in metri (ricetta, «luce_larga»): guardando un punto solo, sulla lamiera ondulata del TBD un angolo su quattro prendeva la luce
    del fianco di un'onda, storta di 40 gradi, e l'ala aveva bande scure"""
    a, b = alto.data, basso.data
    a.calc_loop_triangles()
    lista = lambda dove, che, n, tipo=np.float32: (lambda v: (dove.foreach_get(che, v), v.reshape(-1, n))[1])(np.empty(len(dove) * n, tipo))
    punti, luci = lista(a.vertices, 'co', 3), lista(a.corner_normals, 'vector', 3)
    tv, tl = lista(a.loop_triangles, 'vertices', 3, np.int32), lista(a.loop_triangles, 'loops', 3, np.int32)
    bvh = BVHTree.FromPolygons(punti.tolist(), tv.tolist())
    prima = lista(b.corner_normals, 'vector', 3).copy(); nuove = prima.copy()
    giri = np.arange(7) * 2.399963; raggi = np.sqrt(np.arange(7) / 6)
    dove, versi, cerchio = np.empty((len(b.loops), 3)), np.empty((len(b.loops), 3)), np.empty(len(b.loops))
    for p in b.polygons:
        c, n = p.center, p.normal
        u = n.orthogonal().normalized(); w = n.cross(u); faccia = 0.5 * math.sqrt(2 * p.area)      # una faccia piccola (un montante, l'elica) guarda solo attorno a sé
        for l in p.loop_indices:
            v = b.vertices[b.loops[l].vertex_index].co; raggio = min(.03, faccia)
            dove[l] = v.lerp(c, min(0.5, max(0.06, min(largo, faccia) / max((c - v).length, 1e-6)))); versi[l] = n; cerchio[l] = min(largo, faccia)
            qui, m = v.lerp(c, min(0.5, max(0.06, raggio / max((c - v).length, 1e-6)))), np.zeros(3)      # il cerchio sta dentro la faccia, non a cavallo del bordo
            for a, r in zip(giri, raggi * raggio):
                q, _, t, d = bvh.find_nearest(qui + u * (r * math.cos(a)) + w * (r * math.sin(a)))
                if q is None or r and d > .02 + r * .1:
                    continue
                v = punti[tv[t]]; peso = np.abs(np.linalg.norm(np.cross(v[[1, 2, 0]] - np.array(q), v[[2, 0, 1]] - np.array(q)), axis=1)) + 1e-12
                k = peso @ luci[tl[t]]; k /= np.linalg.norm(k) + 1e-12
                if k @ np.array(n) > 0.6:                                          # l'altra faccia di una lamiera sottile guarda dall'altra parte
                    m += k
            if m.any():
                nuove[l] = m / np.linalg.norm(m)
            elif prima[l] @ np.array(n) < 0.3:                                     # né la pelle né la riduzione danno una luce buona: quella della faccia,
                nuove[l] = n                                                       # se no sotto un flap resta una lama nera (TBD, 22/12)
    if largo > .03:                                                                # onde più larghe del cerchio piccolo: la media di molti punti sparsi sulla pelle
        area = np.linalg.norm(np.cross(punti[tv[:, 1]] - punti[tv[:, 0]], punti[tv[:, 2]] - punti[tv[:, 0]]), axis=1); caso = np.random.default_rng(3)
        t = caso.choice(len(tv), int(area.sum() / 2 * 110 / (math.pi * largo ** 2)), p=area / area.sum()); k = caso.dirichlet((1, 1, 1), len(t)).astype(np.float32)
        sparsi = np.einsum('ij,ijk->ik', k, punti[tv[t]]); luce = np.einsum('ij,ijk->ik', k, luci[tl[t]]); albero = cKDTree(sparsi)
        for l in np.array_split(np.flatnonzero(cerchio > .04), 40):
            if len(l):
                d, i = albero.query(dove[l], 160); entro = d < cerchio[l, None]; i[~entro] = 0
                buoni = entro & (np.einsum('ijk,ik->ij', luce[i], versi[l]) > .6) & (np.abs(np.einsum('ijk,ik->ij', sparsi[i] - dove[l, None], versi[l])) < .03)
                m = (luce[i] * buoni[..., None]).sum(1); bene = buoni.sum(1) > 15
                nuove[l[bene]] = m[bene] / np.linalg.norm(m[bene], axis=1, keepdims=True)
    attorno = {}
    for l in b.loops:
        attorno.setdefault(l.vertex_index, []).append(l.index)
    lisce = nuove.copy()
    for giro in attorno.values():                                                  # gli angoli dello stesso vertice vanno d'accordo, salvo sugli spigoli
        n = nuove[giro]; insieme = (n @ n.T > 0.8).astype(np.float32) @ n
        lisce[giro] = insieme / (np.linalg.norm(insieme, axis=1, keepdims=True) + 1e-12)
    b.normals_split_custom_set(lisce.tolist())
    scarto = np.degrees(np.arccos(np.clip((prima * lisce).sum(1), -1, 1)))
    dico(f'{basso.name}: luce della pelle vera, in media corretta di {scarto.mean():.1f} gradi, uno su dieci di {np.percentile(scarto, 90):.0f}')


def importa_compressa(via):
    """Godot la importa per la scheda grafica, non come immagine da menu: i valori che mancano li mette lui. La ruvidità
    vuole la compressione migliore: con l'altra i riflessi si vedono a quadretti"""
    if Path(f'{via}.import').exists():                                    # già in git, con il suo uid: resta quello
        return
    normale = '_normali' in via.name
    Path(f'{via}.import').write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\n'
        + f'compress/normal_map={1 if normale else 0}\ncompress/high_quality={"true" if "_orm" in via.name else "false"}\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')


def altra_livrea(coppie, lato, cartella, nome, distanza):
    """solo il colore, sulle stesse UV: un file per la livrea in più"""
    sc = bpy.context.scene; sc.cycles.samples = 4
    im = bpy.data.images.new('altra', lato, lato, alpha=True, float_buffer=False); im.generated_color = (0.5, 0.5, 0.5, 0.0)
    for m in {b.data.materials[0] for _, b in coppie}:
        m.node_tree.nodes.active.image = im
    per_trasferire('colore')
    for alto, basso in coppie:
        scegli([alto, basso], basso)
        bpy.ops.object.bake(type='EMIT', use_clear=False, use_selected_to_active=True, cage_extrusion=distanza, max_ray_distance=distanza * 3)
    px = np.empty(lato * lato * 4, np.float32); im.pixels.foreach_get(px)
    salva(riempi(px.reshape(lato, lato, 4)), cartella / f'{nome}_colore', lato >= 2048); dico('livrea in più:', nome)


def salva(px, via, anche_telefono, esatta=False):
    from PIL import Image
    img = Image.fromarray((np.clip(px[::-1, :, :3], 0, 1) * 255 + 0.5).astype(np.uint8))
    q = 95 if via.name.endswith('normali') else 92
    img.save(f'{via}.webp', **({'lossless': True, 'quality': 40, 'method': 3} if esatta else {'quality': q, 'method': 4}))
    importa_compressa(Path(f'{via}.webp'))
    if anche_telefono:
        img.resize((img.width // 2, img.height // 2), Image.LANCZOS).save(f'{via}_telefono.webp', quality=q, method=4)
        importa_compressa(Path(f'{via}_telefono.webp'))


def riempi(px):
    """fuori dalle isole (alfa zero) si copia il punto coperto più vicino: niente bordi scuri quando la texture rimpicciolisce"""
    vuoto = px[:, :, 3] < 0.5
    dove = ndimage.distance_transform_edt(vuoto, return_distances=False, return_indices=True)
    return px[dove[0], dove[1]]


def opaca(orm, ruvido):
    """vernice di guerra: sotto `ruvido` si alza (vetri e metallo nudo no). Sul lucido i gradini della mappa delle normali si vedono a quadretti"""
    g = ndimage.gaussian_filter(orm[:, :, 1], 1.0)
    tiene = np.clip((g - 0.16) / 0.06, 0, 1) * np.clip((0.6 - orm[:, :, 2]) / 0.2, 0, 1)
    orm[:, :, 1] = g + (np.maximum(g, ruvido) - g) * tiene


def trasferisci(coppie, lato, cartella, nome, distanza, solo_colore=False, ruvido=0.0, esatte=False):
    """dalle parti intere alle parti ridotte: colore, orm (occlusione, ruvidità, metallo), normali"""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    sc.render.bake.margin = 0    # il margine di Blender, pezzo dopo pezzo, finisce sopra le isole dei vicini: ci pensa riempi()
    mat = bpy.data.materials.new('lontano' if solo_colore else 'vernice'); mat.use_nodes = True
    nodo = mat.node_tree.nodes.new('ShaderNodeTexImage'); mat.node_tree.nodes.active = nodo
    for _, b in coppie:
        b.data.materials.clear(); b.data.materials.append(mat)
    if SOLO_FORMA:
        return mat
    fatte = {}
    for quale, l in (('colore', lato), ('orm', lato // 2), ('normali', lato), ('tagli', lato // 4), ('occlusione', lato // 4))[:1 if solo_colore else 5]:
        im = bpy.data.images.new(quale, l, l, float_buffer=False, is_data=quale != 'colore'); nodo.image = im
        im.generated_color = (0.5, 0.5, 1.0, 0.0) if quale == 'normali' else (0.5, 0.5, 0.5, 0.0)
        if quale == 'occlusione':
            sc.cycles.samples = 24; sc.world = sc.world or bpy.data.worlds.new('w'); sc.world.light_settings.distance = 1.2
        else:
            sc.cycles.samples = 1 if quale != 'colore' else 4
            per_trasferire(quale)
        if quale == 'occlusione':    # si guardano solo i pezzi finiti: gli originali, sovrapposti, li metterebbero al buio
            bassi = {b for _, b in coppie}; visti = [o for o in bpy.data.objects if o not in bassi and not o.hide_render]
            for o in visti:
                o.hide_render = True
        for alto, basso in coppie:
            if quale == 'occlusione':
                # la gamba abbassata passa attraverso il portello chiuso: la sua ombra, in volo, sarebbe una macchia nera sotto l'ala.
                # Le superfici mobili e il corpo si toccano: cotti insieme, lungo la cerniera resta una riga scura
                via = 'Carrello' if basso.name.startswith('Portello') else MOBILI if basso.name.startswith('Corpo') else ('Corpo', 'Freno') if basso.name.startswith('Flap') else ('Corpo', 'Flap') if basso.name.startswith('Freno') else 'Corpo' if basso.name.startswith(MOBILI) else ()
                nascosti = [b for b in bassi if via and b.name.startswith(via)]
                for o in nascosti:
                    o.hide_render = True
                scegli([basso], basso)
                bpy.ops.object.bake(type='AO', use_clear=False, use_selected_to_active=False)
                for o in nascosti:
                    o.hide_render = False
                continue
            scegli([alto, basso], basso)
            bpy.ops.object.bake(type='NORMAL' if quale == 'normali' else 'EMIT', use_clear=False, use_selected_to_active=True, cage_extrusion=distanza, max_ray_distance=distanza * 3)
        if quale == 'occlusione':
            for o in visti:
                o.hide_render = False
        fatte[quale] = im
        dico(f'texture {quale} {l}')
    px = {k: np.empty(im.size[0] * im.size[1] * 4, np.float32) for k, im in fatte.items()}
    for k, im in fatte.items():
        im.pixels.foreach_get(px[k]); px[k] = riempi(px[k].reshape(im.size[1], im.size[0], 4))
    if solo_colore:
        salva(px['colore'], cartella / f'{nome}_colore', False)
        return mat
    # dentro le fessure delle superfici mobili l'occlusione è nera, e da lontano il nero sbava sui bordi: lì non scende sotto 0,8
    ao = np.maximum(px['occlusione'][:, :, 0], 0.8 * px['tagli'][:, :, 0]); ripeti = px['orm'].shape[0] // ao.shape[0]
    ao = np.kron(ao, np.ones((ripeti, ripeti), np.float32))
    for _ in range(2):    # l'occlusione è a un quarto: si ammorbidisce
        ao = (ao + np.roll(ao, 1, 0) + np.roll(ao, -1, 0) + np.roll(ao, 1, 1) + np.roll(ao, -1, 1)) / 5
    px['orm'][:, :, 0] = ao
    if ruvido:
        opaca(px['orm'], ruvido)
    for k in ('colore', 'orm', 'normali'):
        if k == 'normali' and esatte:
            px[k][:, :, 2] = 1.0                                              # Godot usa solo rosso e verde: il blu fermo costa zero
        salva(px[k], cartella / f'{nome}_{k}', lato >= 2048, k == 'normali' and esatte)
    return mat


# ------------------------------------------------------------------------------------------------ uscita
def esporta(via, oggetti, animazioni=False):
    for o in oggetti:
        if o.data.validate(clean_customdata=False):
            dico('raddrizzata la maglia', o.name)
    scegli(oggetti)
    bpy.ops.export_scene.gltf(filepath=str(via), export_format='GLB', use_selection=True, export_image_format='NONE', export_materials='EXPORT',
        export_animations=animazioni, export_animation_mode='ACTIONS', export_yup=True, export_apply=False, export_tangents=False, export_force_sampling=True, export_optimize_animation_size=False)


def anima_carrello(pezzi, ricetta, secondi=2.0, fps=30):
    """«carrello»: da tutto su (0) a tutto giù (fine). Prima si apre il portello, poi scende la gamba; con «richiude» nel vano, quando
    la gamba è fuori il portello torna al suo posto e sotto l'ala non pende niente"""
    sc = bpy.context.scene; sc.render.fps = fps; ultimo = int(secondi * fps); sc.frame_start = 0; sc.frame_end = ultimo
    az = bpy.data.actions.new('carrello')
    for nome, c in ricetta.items():
        for n, lato in ((nome.replace('_dx', '_sx'), -1), (nome, 1)) if nome.endswith('_dx') else ((nome, 1),):
            torna = c.get('vano', {}).get('richiude', False)
            for quale, giri, tempi in ((n, c['chiuso'], (0.18, 0.8 if torna else 1.0)), (n.replace('Carrello', 'Portello'), {'y': c.get('vano', {}).get('apre', 0)}, (0.0, 0.3))):
                if quale not in pezzi:
                    continue
                o = pezzi[quale]; o.rotation_mode = 'QUATERNION'; giu = o.matrix_basis.to_quaternion()
                if quale.startswith('Portello'):
                    aperto = giu @ Quaternion((0, 1, 0), math.radians(giri['y'] * lato)); su, giu = giu, aperto
                    passo = lambda k: su.slerp(giu, k)
                else:
                    # la piega attorno a x (la gamba va indietro) o di lato, verso la fusoliera; insieme la torsione attorno alla gamba
                    passo = lambda k, g=giu: Quaternion((0, 1, 0), math.radians(giri.get('lato', 0) * lato) * (1 - k)) @ Quaternion((1, 0, 0), math.radians(giri.get('piega', 0)) * (1 - k)) @ Quaternion((0, 0, 1), math.radians(giri.get('torsione', 0) * lato) * (1 - k)) @ g
                o.animation_data_create(); o.animation_data.action = az
                if o.animation_data.action_slot is None:
                    o.animation_data.action_slot = az.slots.new('OBJECT', quale)
                scala = o.matrix_basis.to_scale()
                for f in range(ultimo + 1):
                    t = f / ultimo; k = min(1, max(0, (t - tempi[0]) / (tempi[1] - tempi[0]))); k = k * k * (3 - 2 * k)
                    if torna and quale.startswith('Portello') and t > 0.75:
                        k = (1 - t) / 0.25; k = k * k * (3 - 2 * k)
                    o.rotation_quaternion = passo(k); o.keyframe_insert('rotation_quaternion', frame=f)
                    if c.get('sparisce') and not quale.startswith('Portello'):
                        o.scale = scala * (0.001 if k < 0.02 else 1.0); o.keyframe_insert('scale', frame=f)
    sc.frame_set(ultimo)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('ricetta'); ap.add_argument('--originale', required=True); ap.add_argument('--uscita', required=True)
    ap.add_argument('--veloce', action='store_true', help='texture piccole, per provare i tagli'); ap.add_argument('--fino', default='', help='posa = solo raddrizzato e in scala, per misurare; livrea = dipinta ma intera; tagli = si ferma dopo i tagli. Salva un .blend')
    ap.add_argument('--lavoro', default='/tmp/modelli', help='cartella per le immagini di passaggio')
    ap.add_argument('--solo-forma', action='store_true', help='rifà i .glb e la scheda, non le texture (che devono venire dalla stessa ricetta)')
    ap.add_argument('--livrea', default='', help='con --fino livrea: quale guardare')
    a = ap.parse_args(); global SOLO_FORMA; SOLO_FORMA = a.solo_forma; Path(a.lavoro).mkdir(parents=True, exist_ok=True)
    r = json.loads(Path(a.ricetta).read_text()); niente_listelli(r['superfici']); fuori = Path(a.uscita); fuori.mkdir(parents=True, exist_ok=True); nome = r['id']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=a.originale, merge_vertices=True)
    maglie = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    pezzi = {o.name: o for o in maglie if o.name in ('Vetro', 'Cabina')}      # rifinisci.py li tiene a parte quando apre un tettuccio
    corpo = next(o for o in maglie if o.name not in pezzi)
    # posa: muso a +y (Blender), scala vera, fusoliera in piano, zero nel baricentro
    og = r['origine']; verso = {'-x': (-1, 0, 0), '+x': (1, 0, 0), '-y': (0, -1, 0), '+y': (0, 1, 0)}[og['muso']]
    giro = Vector(verso).rotation_difference(Vector((0, 1, 0))).to_matrix().to_4x4() if og['muso'] != '-y' else Matrix.Rotation(math.pi, 4, 'Z')
    for o in (corpo, *pezzi.values()):
        o.data.transform(giro @ o.matrix_world); o.parent = None; o.matrix_world = Matrix.Identity(4)
    xs = [v.co.x for v in corpo.data.vertices]; scala = og['apertura'] / (max(xs) - min(xs)); mezzo = (max(xs) + min(xs)) / 2 * scala
    for o in (corpo, *pezzi.values()):
        o.data.transform(Matrix.Translation(-B(og['centro'])) @ Matrix.Rotation(-math.radians(og.get('beccheggio', 0)), 4, 'X') @ Matrix.Translation((-mezzo, 0, 0)) @ Matrix.Scale(scala, 4))
    corpo.name = 'Corpo'; materiali_origine(corpo, r['colori'])
    if 'stazioni' in r:
        forma.stazioni(corpo, r['stazioni'])
    aperti = chiudi_buchi(corpo)
    dico(f'originale: {len(corpo.data.polygons)} facce, scala {scala:.4f}, spigoli aperti {aperti}')
    if 'ombra' in r['origine']:                                             # le normali del file si rifanno: spigolo vivo oltre questi gradi
        if corpo.data.has_custom_normals:
            corpo.data.attributes.remove(corpo.data.attributes['custom_normal'])
        scegli([corpo]); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(r['origine']['ombra']))
    if aperti:
        raise SystemExit('l\'originale non è un solido chiuso: i tagli esatti non si possono fare')

    livree = prepara_livree(corpo, r, a) if a.fino in ('', 'livrea') and not a.solo_forma else {}
    if a.fino == 'livrea':
        guarda_livrea(corpo, livree, a, fuori / f'{nome}-livrea.blend'); return
    if a.fino == 'posa':
        bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=str(fuori / f'{nome}-posa.blend')); return
    if 'Cabina' in pezzi:
        monta(corpo, pezzi['Cabina'])
    for t in r.get('togli', []):
        if 'isole' in t:
            togli_isole(corpo, t['isole'])
        elif 'sotto_la_pelle' in t:
            liscia(corpo, sorted(t['sotto_la_pelle']['x']), sorted(-z for z in t['sotto_la_pelle']['z']), t.get('riempi', 0), pancia=t.get('pancia'))
        else:
            s = solido([[B(p) for p in g] for g in t['gruppi']], TAGLIO); opera(corpo, s, 'DIFFERENCE'); butta(s)
        dico('tolto:', t['nome'])
    parti = {}
    e = r['elica']; y = -e['z']
    for lato, nome_elica in ((1, 'Elica'), (-1, 'Elica_2')) if e.get('specchio') else ((1, 'Elica'),):
        c = B(e['centro']) * Vector((lato, 1, 1))
        largo = e.get('taglio', e['raggio'] * 1.1)
        da_x = e.get('da_x', -9)                # bimotori: quanto il cilindro può avvicinarsi alla fusoliera
        disco = lambda y0: solido([[Vector((lato * max(abs(c.x) + math.cos(t) * largo, da_x) if 'da_x' in e else c.x + math.cos(t) * largo, yy, c.z + math.sin(t) * largo)) for yy in (y0, y0 + 3) for t in np.linspace(0, 2 * math.pi, 48, endpoint=False)]])
        parti[nome_elica] = (stacca(corpo, nome_elica, disco(y), disco(y - 0.006)), Matrix.Translation((c.x, y, c.z)))
        fuori_giri = max(math.hypot(v.co.x - c.x, v.co.z - c.z) for v in parti[nome_elica][0].data.vertices)
        if fuori_giri > largo * .99 or min(v.co.x * lato for v in parti[nome_elica][0].data.vertices) < da_x + .002:      # nel P-38 il cilindro mordeva i fianchi del muso, che sta in mezzo alle due eliche
            raise SystemExit(f'{nome_elica}: il taglio (raggio {largo:.2f} m) porta via anche un pezzo di fusoliera, stringerlo con «taglio» o «da_x»')
        niente_resti(corpo, c, largo, y, lato)
        if 'raggio_vero' in e:
            allunga_pale(parti[nome_elica][0], c, e['mozzo'], e['raggio_vero'])
    parti.update(fai_carrello(corpo, r.get('carrello', {})))
    intero = copia(corpo, 'l')                                                # per il modello lontano: senza i tagli delle superfici si riduce meglio
    for s in r['superfici'].values():
        if 'freno' in s:
            interno_freni(r['livrea'], s['freno'], s['tratti'])
    parti.update(fai_superfici(corpo, r['superfici']))
    niente_dietro(corpo)
    vetro = pezzi.get('Vetro') or (fai_vetro(corpo, r['vetro']) if 'vetro' in r else None)
    if vetro and 'vetro_via' in r:
        togli_isole(vetro, r['vetro_via'])
    for o in [corpo] + [o for o, _ in parti.values()]:
        togli_briciole(o, 0.04 if o.name.startswith('Elica') else 0.3)                  # il mozzo può essere fatto di pezzi piccoli e staccati: restano
    if a.fino == 'tagli':
        for n, (o, m) in parti.items():
            o['perno'] = [v for riga in m for v in riga]
        bpy.ops.wm.save_as_mainfile(filepath=str(fuori / f'{nome}-tagli.blend')); return

    # il pezzo nasce col suo perno: la mesh si sposta nel riferimento del perno, il nodo la rimette al suo posto
    # la pelle che non si vede da nessuna parte se ne va: triangoli e texture servono a quella che si guarda
    occhi = [B(p) for p in r['scheda'].get('punti', {}).get('occhi', [])] if r['scheda'].get('tettuccio') != 'opaco' else []
    if r.get('nascosti', True):
        dico('pelle nascosta tolta:', {o.name: '%d di %d' % togli_nascosti(o, occhi if o is corpo else ()) for o in [corpo, intero] + [o for o, _ in parti.values()]})
    parti = {'Corpo': (corpo, Matrix.Identity(4)), **parti}
    for n, (o, m) in parti.items():
        o.data.transform(m.inverted()); o.matrix_world = m
    tri = r['triangoli']
    bassi = {n: riduci(o, n + '_b', tri.get(n, tri.get(n.replace('_sx', '_dx').removesuffix('_2'), 1500))) for n, (o, m) in parti.items()}
    for n, b in bassi.items():
        b.matrix_world = parti[n][1]
    stendi(list(bassi.values()), 0.0012)
    # modello lontano: tutto in una mesh sola, senza elica e senza carrello, con i portelli chiusi. Prima delle texture, che sono lunghe: se non riesce ci si ferma qui
    fermo = [intero]
    for n in parti:
        if n.startswith('Portello'):
            p = copia(parti[n][0], 'l'); p.data.transform(parti[n][1]); fondi(intero, p); butta(p)
    togli_briciole(intero)
    lontano = riduci(fermo[0], 'Lontano', tri['lontano']); stendi([lontano], 0.004); porta_luce(fermo[0], lontano, r.get('luce_larga', .03))
    lato = 1024 if a.veloce else r.get('texture', 4096)
    dico('ridotto e steso:', {n: len(b.data.polygons) for n, b in bassi.items()})
    for n, b in bassi.items():
        porta_luce(parti[n][0], b, r.get('luce_larga', .03))
    trasferisci([(parti[n][0], b) for n, b in bassi.items()], lato, fuori, nome, r.get('distanza_trasferimento', 0.02), ruvido=r.get('ruvido', 0), esatte=r.get('normali_esatte', False))

    trasferisci([(fermo[0], lontano)], 512 if a.veloce else 1024, fuori, nome + '_lontano', 0.06, solo_colore=True)
    for n in r.get('livree', {}) if not SOLO_FORMA else ():
        metti_livrea(*livree[n])
        altra_livrea([(parti[q][0], b) for q, b in bassi.items()], lato, fuori, f'{nome}_{n}', r.get('distanza_trasferimento', 0.02))
        altra_livrea([(fermo[0], lontano)], 512 if a.veloce else 1024, fuori, f'{nome}_lontano_{n}', 0.06)

    for n, (o, _) in parti.items():
        vesti_cerniere(bassi[n], o)
        butta(o)
    butta(fermo[0])
    for n, b in bassi.items():
        b.name = n; b.data.name = n
    vm = bpy.data.materials.new('vetro')
    finali = list(bassi.values())
    if vetro:
        vetro.data.materials.clear(); vetro.data.materials.append(vm); finali.append(vetro)
    anima_carrello(bassi, r.get('carrello', {}))
    esporta(fuori / f'{nome}.glb', finali, animazioni=bool(r.get('carrello')))
    esporta(fuori / f'{nome}_lontano.glb', [lontano])
    if 'risorse' in r:
        consegna(fuori, r)
    angoli = lambda via: [b.matrix_world @ Vector(v) for b in finali if not b.name.startswith(via) for v in b.bound_box]
    pt = angoli(('Elica', 'Carrello', 'Portello'))
    minimo = [min(p[i] for p in pt) for i in range(3)]; massimo = [max(p[i] for p in pt) for i in range(3)]
    massimo[1] = max(p[1] for p in angoli(('Carrello', 'Portello')))    # la lunghezza vera va dalla punta dell'ogiva alla coda
    scatola = [[round(v, 3) for v in G(Vector((minimo[0], massimo[1], minimo[2])))], [round(v, 3) for v in G(Vector((massimo[0], minimo[1], massimo[2])))]]
    scheda = {'id': nome, 'categoria': 'aereo', 'nome': r['nome'], 'versione': r['scheda'].get('versione', 1),
        'misure': [round(scatola[1][i] - scatola[0][i], 2) for i in range(3)], 'scatola': scatola, 'scena': f'res://mezzi/aerei/{nome}/{nome}.tscn', **{k: v for k, v in r['scheda'].items() if k != 'versione'},
        'materiali': ['vernice', 'vetro'] if vetro else ['vernice'], 'triangoli': {'vicino': sum(len(p.vertices) - 2 for b in finali for p in b.data.polygons), 'lontano': sum(len(p.vertices) - 2 for p in lontano.data.polygons)}, 'texture_px': lato, 'elica_verso': e.get('verso', 1), **({'eliche_opposte': True} if e.get('opposte') else {})}
    scheda['punti'] = {**r['scheda'].get('punti', {}), 'eliche': [e['centro']] + ([[-e['centro'][0], *e['centro'][1:]]] if e.get('specchio') else [])}
    testi = [t for t in r.get('livrea', {}).get('insegne', []) if t['forma'] == 'testo']
    if testi:                                                                 # la prova controlla che si leggano dritte da tutte e due le parti
        scheda['scritte'] = [{'testo': t['testo'], 'centro': t['centro'], 'misura': t['misura']} for t in testi]
    if r.get('livree'):
        scheda['livree'] = [{'id': k, 'nome': v['nome']} for k, v in r['livree'].items()]
    (fuori / 'scheda.json').write_text(json.dumps(scheda, ensure_ascii=False, indent=1) + '\n')
    (fuori / f'{nome}.tscn').write_text(f"""[gd_scene load_steps=3 format=3]

[ext_resource type="PackedScene" path="res://mezzi/aerei/{nome}/{nome}.glb" id="1"]
[ext_resource type="PackedScene" path="res://mezzi/aerei/{nome}/{nome}_lontano.glb" id="2"]

[node name="{nome}" type="Node3D"]

[node name="Vicino" parent="." instance=ExtResource("1")]

[node name="Lontano" parent="." instance=ExtResource("2")]
""")
    veri = r.get('misure_vere', {})
    for i, asse in ((0, 'apertura'), (2, 'lunghezza')):
        misura = scheda['misure'][i] - (veri.get('sporge', 0) if i == 2 else 0)
        if asse in veri and abs(misura / veri[asse] - 1) > 0.015:
            raise SystemExit(f"{asse}: {misura:.2f} m invece di {veri[asse]}")
    cruscotto.applica(fuori, r)
    torrette.applica(fuori / f'{nome}.glb', nome)   # le postazioni di torrette.json girano nel gioco
    vano.applica(fuori / f'{nome}.glb', nome)       # e il vano bombe di vano.json si apre
    dico('fatto', scheda['triangoli'], scheda['misure'], scatola)


if __name__ == '__main__':
    main()
