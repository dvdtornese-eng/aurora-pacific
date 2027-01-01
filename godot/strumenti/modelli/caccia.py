"""Navi senza ponte di volo (cacciatorpediniere): la chiama prepara_nave.py quando la ricetta non ha «ponte».

La forma è dell'originale di Meshy, o ridisegnata da uno script di rifatti/ (ricetta «rifatto»). Le torri si staccano con un taglio booleano (risolutore MANIFOLD: l'originale è
chiuso), col perno al centro della barbetta: sotto resta il piano di taglio, chiuso, che si vede solo quando la torre gira.
Una torre con «copia» («da», «perno» x y z, «scala») è presa da un'altra e posata sul suo «perno» alla quota z[0]: le vecchie si tolgono
con «sposta» senza «a».
Un solo materiale, «vernice».
"""
import importlib
import json
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw
from scipy import ndimage, stats

import base as B
import lontano as L
from consegna import consegna
from prepara_nave import MEZZI, _scatola, dentro_scatole, grandi_pezzi, raddrizza, spoglio


def saldato(o, soglia=1e-4):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=soglia)
    bm.to_mesh(o.data)
    bm.free()
    return o


def cubo(q):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    a = Vector((q['x'][0], q['y'][0], q['z'][0]))
    b = Vector((q['x'][1], q['y'][1], q['z'][1]))
    for v in bm.verts:
        v.co = Vector([a[i] if v.co[i] < 0 else b[i] for i in range(3)])
    m = bpy.data.meshes.new('cubo')
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new('cubo', m)
    bpy.context.scene.collection.objects.link(o)
    return o


def separate(scatole):
    """le scatole che non si toccano fanno un taglio solo: su due milioni di triangoli ogni taglio costa sette secondi"""
    gruppi = []
    for q in scatole:
        for g in gruppi:
            if all(any(q[k][1] < p[k][0] or q[k][0] > p[k][1] for k in 'xyz') for p in g):
                g.append(q)
                break
        else:
            gruppi.append([q])
    return gruppi


def booleano(o, altro, cosa, come='MANIFOLD'):
    """se l'originale non è chiuso MANIFOLD lascia tutto com'era, senza dirlo: allora la ricetta chiede «taglio»: «EXACT»"""
    prima = len(o.data.polygons)
    B.applica(o, 'BOOLEAN', operation=cosa, solver=come, object=altro)
    if len(o.data.polygons) == prima:
        raise SystemExit(f'{o.name}: il taglio non ha tolto niente (scatola vuota, o originale non chiuso: «taglio»: «EXACT»)')


def pulito(o, soglia):
    """via le briciole staccate"""
    B.applica(o, 'TRIANGULATE')
    q = B.leggi(o)
    t = grandi_pezzi(q, soglia)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    if len(bm.faces) == len(t):
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.flatnonzero(~t)], context='FACES')
        bm.to_mesh(o.data)
    bm.free()
    B.di(o.name, (~t).sum(), 'triangoli di briciole tolti')


def spiana(m, scatole):
    """via i cordoni che Meshy ha messo sui fianchi al posto dell'onda di prua dipinta nella foto: la murata torna la sua curva
    liscia. Si abbassa solo ciò che sporge di pochi centimetri: gli oblò, che rientrano, restano"""
    for q in scatole:
        ys, zs = np.arange(q['y'][0], q['y'][1] + .4, .4), np.arange(q['z'][0], q['z'][1] + .12, .12)
        for lato in (-1, 1):
            k = np.flatnonzero((m.v[:, 0] * lato > 0) & (m.v[:, 1] > ys[0]) & (m.v[:, 1] < ys[-1]) & (m.v[:, 2] > zs[0]) & (m.v[:, 2] < zs[-1]))
            v = m.v[k]
            g = stats.binned_statistic_2d(v[:, 1], v[:, 2], abs(v[:, 0]), 'median', bins=[ys, zs])[0]
            g = g[tuple(ndimage.distance_transform_edt(np.isnan(g), return_distances=False, return_indices=True))]
            g = ndimage.gaussian_filter(ndimage.median_filter(g, (5, 21)), (2, 3))
            dove = [(v[:, 1] - ys[0]) / .4 - .5, (v[:, 2] - zs[0]) / .12 - .5]
            liscia = ndimage.map_coordinates(g, dove, order=1, mode='nearest')
            sporge = abs(v[:, 0]) - liscia
            su = (sporge > .008) & (sporge < q.get('fino', .3))
            m.v[k[su], 0] = lato * liscia[su]
            B.di('murata spianata', int(su.sum()), 'vertici')


def piega(m, pezzi):
    """cambia la sagoma di ciò che sta in una scatola, senza strappi: da z[0] a z[1] si passa piano dalla forma vecchia alla nuova.
    «inclina»: metri in avanti per ogni metro salito (un fumaiolo che pende); «alza»: più alto; «scala»: più stretto attorno a «centro» x y"""
    for q in pezzi:
        k = dentro_scatole(m.v, [{n: q['dove'][n] for n in q['dove']}]) & (m.v[:, 2] > q['z'][0])
        v = m.v[k]
        su = v[:, 2] - q['z'][0]
        g = np.clip(su / (q['z'][1] - q['z'][0]), 0, 1)[:, None]
        if 'scala' in q:
            c = np.array(q['centro'])
            v[:, :2] = c + (v[:, :2] - c) * (1 + (np.array(q['scala']) - 1) * g)
        v[:, 1] += su * q.get('inclina', 0)
        v[:, 2] = q['z'][0] + su * (1 + (q.get('alza', 1) - 1) * g[:, 0])
        m.v[k] = v


def sposta(scafo, q, come):
    """un pezzo della nave messo altrove: si ritaglia con la scatola «da» (senza «a» si toglie e basta, con «tieni» l'originale resta),
    e si posa in «a» col suo «perno», anche in un'altra misura («scala») o ripetuto («volte», ogni «passo»)"""
    c = cubo(q['da'])
    pezzo = scafo.copy()
    pezzo.data = scafo.data.copy()
    bpy.context.scene.collection.objects.link(pezzo)
    if 'a' in q:
        booleano(pezzo, c, 'INTERSECT', come)
    if not q.get('tieni'):
        booleano(scafo, c, 'DIFFERENCE', come)
    bpy.data.objects.remove(c)
    copie = []
    if 'a' in q:
        for i in range(q.get('volte', 1)):
            o = pezzo.copy()
            o.data = pezzo.data.copy()
            bpy.context.scene.collection.objects.link(o)
            dove = Vector(q['a']) + i * Vector(q.get('passo', (0, 0, 0)))
            o.data.transform(Matrix.Translation(dove) @ Matrix.Diagonal((*q.get('scala', (1, 1, 1)), 1)) @ Matrix.Translation(-Vector(q['perno'])))
            copie.append(o)
    bpy.data.objects.remove(pezzo)
    return copie


def a_pezzi(r, file):
    """un originale fatto di pezzi separati, con tanti materiali (i modelli disegnati a mano, non quelli di Meshy): le tinte dei
    materiali vanno in una tavolozza sola, e le torri sono i pezzi coi materiali di «a_pezzi» dentro la loro scatola: niente tagli"""
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    nuovi = [o for o in bpy.data.objects if o not in prima]
    tinte, maglie = [], []
    via = tuple(r.get('via_pezzi', []))                          # dettagli minuti che da lontano sono briciole
    for o in nuovi:
        if o.type != 'MESH' or (via and o.name.startswith(via)):
            continue
        if 'sfoltisci' in r and len(o.data.polygons) > 300:      # pezzo per pezzo: ridotta tutta insieme la nave si accartoccia
            B.solo(o)
            if o.data.users > 1:
                o.data = o.data.copy()
            B.applica(o, 'WELD', merge_threshold=1e-3)
            B.applica(o, 'DECIMATE', ratio=max(r['sfoltisci'], 300 / len(o.data.polygons)), use_collapse_triangulate=True)
        nomi = [m.name if m else '' for m in o.data.materials] or ['']
        dove = []
        for m in list(o.data.materials) or [None]:
            col = np.array([.5, .5, .5])
            nodo = m and m.node_tree and next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
            if nodo:
                entra = nodo.inputs['Base Color']
                img = getattr(entra.links[0].from_node, 'image', None) if entra.links else None
                if img:
                    px = np.empty(len(img.pixels), np.float32)
                    img.pixels.foreach_get(px)
                    col = px.reshape(-1, img.channels)[:, :3].mean(0)
                else:
                    col = np.array(entra.default_value[:3]) ** (1 / 2.2)
            dove.append(len(tinte))
            tinte.append(col)
        o.data.calc_loop_triangles()
        q = B.leggi(o)
        di = np.array([dove[min(t.material_index, len(dove) - 1)] for t in o.data.loop_triangles])
        maglie.append((q, di, any(n.startswith(tuple(r['a_pezzi'])) for n in [o.name, *nomi])))
    for o in nuovi:
        bpy.data.objects.remove(o)
    n = len(tinte)
    img = bpy.data.images.new('tavolozza', n * 4, 4, alpha=True)
    px = np.ones((4, n * 4, 4), np.float32)
    for k, c in enumerate(tinte):
        px[:, k * 4:k * 4 + 4, :3] = c
    img.pixels.foreach_set(px.ravel())
    img.pack()
    v, t, uv, base = [], [], [], 0
    for q, di, _ in maglie:
        v.append(q.v), t.append(q.t + base)
        uv.append(np.repeat(np.stack([(di * 4 + 2) / (n * 4), np.full(len(di), .5)], 1)[:, None, :], 3, 1))
        base += len(q.v)
    m = raddrizza(B.Maglia(np.concatenate(v), np.concatenate(t), np.concatenate(uv)), r)
    B.di('originale', len(m.t), 'triangoli,', len(maglie), 'pezzi')
    B.di('misure', np.ptp(m.v, axis=0).round(2), 'min', m.v.min(0).round(2))
    di_chi, da, dat = np.zeros(len(m.t), np.int32), 0, 0
    for q, _, mobile in maglie:
        centro = (m.v[da:da + len(q.v)].min(0) + m.v[da:da + len(q.v)].max(0)) / 2
        if mobile:
            for i, torre in enumerate(r['torri']):
                if all(torre[k][0] <= centro[j] <= torre[k][1] for j, k in enumerate('xyz')):
                    di_chi[dat:dat + len(q.t)] = i + 1
        da, dat = da + len(q.v), dat + len(q.t)
    em = B.materiale_emette('originale', img=img)
    sotto = m.v[m.t][..., 2].max(1) < r.get('taglia_sopra', 1e9)   # punte d'antenna sottili: da lontano sparirebbero
    pezzi = []
    for k in range(len(r['torri']) + 1):
        if not (di_chi == k).any():
            raise SystemExit(f'torre {k}: nessun pezzo nella scatola')
        pezzi.append(saldato(m.prendi((di_chi == k) & sotto).crea('Scafo_alto' if k == 0 else f'Torre_{k}_alto', em)))
    return pezzi[0], pezzi[1:]


def forma(r, a, lav):
    B.vuota()
    come = r.get('taglio', 'MANIFOLD')
    if 'rifatto' in r:                                           # nave ridisegnata: lo script in rifatti/ dà scafo e torri già netti
        scafo, torri = importlib.import_module('rifatti.' + r['rifatto']).costruisci(a.originale)
        em = B.materiale_emette('originale')
        for k, o in enumerate([scafo, *torri]):
            o.data.materials.clear()
            o.data.materials.append(em)
            o.data.polygons.foreach_set('material_index', np.zeros(len(o.data.polygons), np.int32))
            o.name = 'Scafo_alto' if k == 0 else f'Torre_{k}_alto'
        bpy.context.view_layer.update()
        return riduci_e_salva(r, a, lav, scafo, torri)
    if 'a_pezzi' in r:
        scafo, alti = a_pezzi(r, a.originale)
        return riduci_e_salva(r, a, lav, scafo, alti)
    grezzo, mat = B.importa(a.originale)
    B.di('originale', len(grezzo.t), 'triangoli')
    m = raddrizza(grezzo, r)
    B.di('misure', np.ptp(m.v, axis=0).round(2), 'min', m.v.min(0).round(2))
    spiana(m, r.get('spiana', []))
    piega(m, r.get('piega', []))
    colorato = mat and any(n.type == 'TEX_IMAGE' for n in mat.node_tree.nodes)
    img = B.immagine_colore(mat) if colorato else None           # un originale senza texture dà solo la forma: bianco, le tinte le mette la livrea
    em = B.materiale_emette('originale', img=img)
    scafo = saldato(m.crea('Scafo_alto', em))
    if r.get('chiudi'):                                          # pochi spigoli aperti nell'originale: senza, MANIFOLD non taglia
        from prepara_aereo import chiudi_buchi
        B.di('spigoli ancora aperti', chiudi_buchi(scafo, .02))
    if 'togli' in r:                                             # per esempio la bandiera con scritte inventate
        for gruppo in separate(r['togli']):
            c = B.fondi([cubo(q) for q in gruppo], 'cubo')
            booleano(scafo, c, 'DIFFERENCE', come)
            bpy.data.objects.remove(c)
    pronte = {}                                                  # torri copiate da un'altra, anche più piccole: si prendono prima di toccare lo scafo
    for i, t in enumerate(r['torri']):
        if 'copia' in t:
            pronte[i] = sposta(scafo, {**t['copia'], 'a': [*t['perno'], t['z'][0]], 'tieni': True}, come)[0]
    mossi = []
    for q in r.get('sposta', []):
        mossi += sposta(scafo, q, come)
    alti = []
    for i, t in enumerate(r['torri']):
        if i in pronte:
            o = pronte[i]
        else:
            o = scafo.copy()
            o.data = scafo.data.copy()
            bpy.context.scene.collection.objects.link(o)
            c = cubo(t)
            booleano(o, c, 'INTERSECT', come)
            booleano(scafo, c, 'DIFFERENCE', come)
            bpy.data.objects.remove(c)
        o.name = f'Torre_{i + 1}_alto'
        for q in t.get('taglia', []):                            # canne doppie inventate dall'originale
            c = cubo(q)
            booleano(o, c, 'DIFFERENCE', come)
            bpy.data.objects.remove(c)
        for q in t.get('canne', []):                             # una canna in più, presa da una delle sue: «da» e di quanto si sposta
            x = o.copy()
            x.data = o.data.copy()
            bpy.context.scene.collection.objects.link(x)
            c = cubo(q['da'])
            booleano(x, c, 'INTERSECT', come)
            bpy.data.objects.remove(c)
            x.data.transform(Matrix.Translation(Vector(q['sposta'])))
            nome = o.name
            o = B.fondi([o, x], nome)
        pulito(o, 1.0)
        alti.append(o)
        q = B.leggi(o)
        B.di(o.name, len(q.t), 'triangoli', q.v.min(0).round(1), q.v.max(0).round(1))
    if mossi:
        scafo = B.fondi([scafo] + mossi, 'Scafo_alto')
    riduci_e_salva(r, a, lav, scafo, alti)


def riduci_e_salva(r, a, lav, scafo, alti):
    """dalle maglie piene (scafo e torri) alla nave leggera con una sola immagine da cuocere"""
    pulito(scafo, r.get('briciole', 1.0))
    f = .35 if a.prova else 1
    basso = []
    for k, (o, quanti) in enumerate([(scafo, r['triangoli']['scafo'])] + [(o, r['triangoli']['torre']) for o in alti]):
        q = B.leggi(o)
        x = B.Maglia(q.v, q.t).crea('Nave' if k == 0 else f'Torre_{k}')
        B.di(x.name, B.riduci(x, int(quanti * f)), 'triangoli')
        n = x.data.attributes.new('parte', 'INT', 'FACE')
        n.data.foreach_set('value', np.full(len(x.data.polygons), k, np.int32))
        basso.append(x)
    nave = B.fondi(basso, 'Nave')
    if 'spigolo_vivo' in r:                                      # lamiere: oltre questi gradi lo spigolo resta netto
        nave.data.set_sharp_from_angle(angle=math.radians(r['spigolo_vivo']))
    nave.data.materials.clear()
    nave.data.materials.append(B.materiale('Nave'))
    B.srotola(nave, a.lato)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=f'{lav}/forma.blend')
    B.di('forma: vicino', B.triangoli(nave), 'triangoli')


def spigoli(nave, lato, soglia=40.0, largo=2):
    """maschere nella texture degli spigoli veri della maglia: (sporgenti, rientranti). Disegnati sulle facce che li toccano"""
    me = nave.data
    uv = me.uv_layers.active.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    fuori, dentro = Image.new('L', (lato, lato)), Image.new('L', (lato, lato))
    penne = ImageDraw.Draw(fuori), ImageDraw.Draw(dentro)
    for e in bm.edges:
        if len(e.link_faces) != 2 or e.calc_length() < .25:
            continue
        ang = np.degrees(e.calc_face_angle(0.0))
        if ang < soglia or min(f.calc_area() for f in e.link_faces) * 2 / e.calc_length() < .3:
            continue                                             # sartie, ringhiere e schegge sottili: schiarite diventerebbero fili bianchi
        penna = penne[0 if e.is_convex else 1]
        forza = int(np.clip((ang - soglia) / 40 * 155 + 100, 0, 255))
        for f in e.link_faces:
            punti = []
            for giro in me.polygons[f.index].loop_indices:
                if me.loops[giro].vertex_index in (e.verts[0].index, e.verts[1].index):
                    u = uv[giro].uv
                    punti.append((u.x * lato, (1 - u.y) * lato))
            if len(punti) == 2:
                penna.line(punti, fill=forza, width=largo)
    bm.free()
    return tuple(ndimage.gaussian_filter(np.asarray(i, np.float32) / 255, .7) for i in (fuori, dentro))


def particolari(r, col, p, su, spig, ponte):
    """ciò che fa leggere la nave da vicino: spigoli chiari, pieghe scure, oblò, finestre di plancia, giunti o strisce del ponte.
    Ogni voce è facoltativa nella livrea (o nella ricetta per le finestre): senza, la tinta resta quella di prima"""
    L = r['livrea']
    x, y, z = p[..., 0], p[..., 1], p[..., 2]

    def tinta(k, colore):
        col[...] += (B.srgb(colore) - col) * k[..., None]
    d = L.get('doghe')                                           # sul ponte: strisce di traverso ogni «passo» metri
    if d:
        k = ((y / d['passo']) % 1.0 < d['largo'] / d['passo']) & ponte & (su > .9)
        tinta(k.astype(np.float32) * d.get('forza', .8), d['colore'])
    for o in L.get('oblo', []):                                  # le file di oblò sulle murate
        passo, raggio = o['passo'], o['raggio']
        meta = np.zeros_like(y)
        piena = (np.abs(su) < .6) & (z > .45) & (z < 1.1)          # lo scafo a fior d'acqua: piazzole e lance più in alto non contano
        passi = np.arange(y[piena].min(), y[piena].max() + 4, 4.0) if piena.any() else np.zeros(2)
        larghe = [np.abs(x[piena & (np.abs(y - q) < 2.0)]).max(initial=0.0) for q in passi]
        meta = np.interp(y, passi, larghe)                       # mezza larghezza dello scafo a quella quota: gli oblò stanno sulla murata
        dy = ((y + passo / 2) % passo) - passo / 2
        dist = np.sqrt(dy * dy + (z - o['z']) ** 2)
        murata = (np.abs(su) < .6) & (np.abs(x) > meta * .82) & (meta > 1.0) & (y > o['da']) & (y < o['a'])
        tinta(np.clip((raggio + .07 - dist) / .05, 0, 1) * murata * (z > o['z']) * .9, '#B9C0C6')   # il labbro in luce
        tinta(np.clip((raggio - dist) / .05, 0, 1) * murata, '#0E1216')
    for q in r.get('finestre', []):                              # vetri di plancia: rettangoli scuri in fila sulle pareti della scatola
        parete = dentro_scatole(p.reshape(-1, 3), [q]).reshape(z.shape) & (np.abs(su) < .5)
        t = np.where(np.abs(x) > np.abs(y - sum(q['y']) / 2) * .9, y, x)
        k = parete & (np.abs(z - q['quota']) < q['alte'] / 2) & ((t / q['passo']) % 1.0 < .68)
        cornice = parete & (np.abs(z - q['quota']) < q['alte'] / 2 + .1)
        tinta(cornice.astype(np.float32) * .7, '#C4CBD0')
        tinta(k.astype(np.float32), '#10161C')
    if spig:
        su_fuori, su_dentro = spig
        forza = L.get('bordi', 0.0)
        col *= (1 + su_fuori * forza * 1.6)[..., None]
        col += (su_fuori * forza * .045)[..., None]
        col *= (1 - su_dentro * forza * .9)[..., None]


def dipingi(r, a, lav):
    c = np.load(f'{lav}/colore.npy').astype(np.float32)
    p = np.load(f'{lav}/posto.npy')
    ao = np.load(f'{lav}/ombra.npy').astype(np.float32)
    pieno = np.load(f'{lav}/pieno.npy')
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    nave = bpy.data.objects['Nave']
    nave.data.shade_flat()                                       # con le facce smussate la coperta accanto alle pareti risultava inclinata: chiazze
    su = B.cuoci(nave, 'NORMAL', a.lato, spazio='OBJECT')[..., 2] * 2 - 1
    L = r['livrea']
    if 'ombra_minima' in L:                                      # pezzi sovrapposti e ringhiere: senza un fondo vengono neri
        ao = np.maximum(ao, L['ombra_minima'])
    z = p[..., 2]
    lum = c @ np.array([.2126, .7152, .0722], np.float32)
    medio = B.sfoca(lum, 24) + 1e-3
    dett = np.clip(lum / medio, .6, 1.5) ** L.get('dettaglio', .6)
    grana = B.rumore(p, [5, 8, 3], 3) * .6 + B.rumore(p, [1.2, 1.8, 1], 4) * .4
    col = np.broadcast_to(B.srgb(L['sotto_acqua']), c.shape).copy()

    def tinta(col, k, colore):
        return col + (B.srgb(colore) - col) * k[..., None]
    for fa in L['fasce']:
        col = tinta(col, np.clip((z - fa['da']) / .04 + .5, 0, 1), fa['colore'])
    # la coperta: o dove Meshy l'ha dipinta di legno/linoleum, o tutto ciò che guarda in su
    q = L['coperta']
    if q['dove'] == 'bruno':
        k = (c[..., 0] > c[..., 2] * 1.7) & (c[..., 0] > c[..., 1] * 1.15) & (z > q['sopra'])
    else:
        k = (su > .9) & (z > q['sopra']) & (z < q['sotto'])
        for t in r['torri']:                                     # il tetto di una torre bassa non è coperta
            k &= ~dentro_scatole(p.reshape(-1, 3), [{'x': t['x'], 'y': t['y'], 'z': [t['z'][0] + .3, t['z'][1]]}]).reshape(z.shape)
    col = tinta(col, k.astype(np.float32), q['colore'])
    ponte = k
    for t in r['torri']:                                         # il piano scoperto dal taglio, sotto ogni torre
        k = dentro_scatole(p.reshape(-1, 3), [{'x': t['x'], 'y': t['y'], 'z': [t['z'][0] - .03, t['z'][0] + .03]}]).reshape(z.shape)
        col[k & (su > .9)] = B.srgb(q['colore'])
    for n in r.get('chiari', []):                                # numeri sullo scafo, già nell'originale
        k = dentro_scatole(p.reshape(-1, 3), [n]).reshape(z.shape) & (lum > n['soglia'])
        col[k] = B.srgb(n['colore'])
        dett[k] = 1.0                                             # se il colore è quello dello scafo, il numero sparisce del tutto
    for n in r.get('tinte', []):
        k = dentro_scatole(p.reshape(-1, 3), [n]).reshape(z.shape)
        col[k] = B.srgb(n['colore'])
    particolari(r, col, p, su, ponte=ponte, spig=spigoli(nave, a.lato, L.get('spigoli_da', 40.0), max(2, a.lato // 1024)) if L.get('bordi') else None)
    sale = np.clip(1 - abs(z - .8) / 1.4, 0, 1) * B.rumore(p, [2, 4, .8], 7) ** 2
    col += (B.srgb('#A9B0B2') - col) * (sale * .3)[..., None]
    cola = B.rumore(p, [.3, .3, 4.0], 11) * B.rumore(p, [3, 4, 5], 12)
    rug = np.clip((cola - .55) * 6, 0, 1) * np.clip((z + .3) / .6, 0, 1) * np.clip(1.1 - ao, 0, .8)
    rug *= 1 - .7 * np.clip(su, 0, 1)                            # la ruggine cola sulle pareti, non si allarga sui ponti
    col += (B.srgb('#5A3A26') - col) * (rug * .5)[..., None]
    col *= (dett * (.90 + grana * .20) * ((1 - L.get('ombra', .28)) + L.get('ombra', .28) * ao))[..., None]
    B.salva(col, f'{lav}/tex/colore.webp')
    ruv = np.clip(.62 + (grana - .5) * .16 + rug * .2, .3, .95)
    B.salva(np.stack([ao, ruv, np.zeros_like(ruv)], -1), f'{lav}/tex/orm.webp', True, 88)
    nn = np.load(f'{lav}/normali.npy').astype(np.float32)
    nn[~pieno] = (.5, .5, 1)
    B.salva(nn, f'{lav}/tex/normali.webp', True, 92)


def parte(nave, k, nome):
    """copia di «nave» con le sole facce della parte k"""
    o = nave.copy()
    o.data = nave.data.copy()
    o.name = o.data.name = nome
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    strato = bm.faces.layers.int['parte']
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[strato] != k], context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    o.data.attributes.remove(o.data.attributes['parte'])
    o.data.validate(clean_customdata=False)
    return o


def esporta(r, a, lav):
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    nave = bpy.data.objects['Nave']
    for o in list(bpy.data.objects):
        if o != nave:
            bpy.data.objects.remove(o)
    nave.data.materials[0] = spoglio('vernice')
    pezzi = [parte(nave, 0, 'Scafo')]
    torri = []
    for i, t in enumerate(r['torri']):
        o = parte(nave, i + 1, f'Torre_{i + 1}')
        k = Vector((t['perno'][0], t['perno'][1], t['z'][0]))
        o.data.transform(Matrix.Translation(-k))
        if t.get('gira'):                                        # a riposo le torri di poppa guardano indietro
            o.data.transform(Matrix.Rotation(np.radians(t['gira']), 4, 'Z'))
        o.location = k
        pezzi.append(o)
        torri.append({'nome': o.name, 'centro': B.gioco(k), 'guarda': t['guarda']})
    bpy.data.objects.remove(nave)
    bpy.context.view_layer.update()
    T = f'{lav}/tex/'
    fuori = os.path.join(MEZZI, r['id']) if not a.prova else f'{lav}/uscita'
    os.makedirs(fuori, exist_ok=True)
    B.esporta(pezzi, f'{fuori}/{r["id"]}.glb')
    vicino = sum(B.triangoli(o) for o in pezzi)
    scatola = _scatola(pezzi)

    copie = []
    for o in pezzi:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        B.solo(c)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        copie.append(c)
    lont = L.forma(copie, r['triangoli']['lontano'], r.get('lontano_grana', .3), r['lontano_togli_sotto'], gonfia=r.get('lontano_gonfia'))
    c = L.tinta(lont, pezzi, {'vernice': T + 'colore.webp'}, {'vernice': T + 'orm.webp'}, r['texture']['lontano'])
    B.salva(c, T + 'lontano_colore.webp')
    lont.data.validate(clean_customdata=False)
    B.esporta([lont], f'{fuori}/{r["id"]}_lontano.glb')
    lontano = B.triangoli(lont)
    for f in ('colore', 'orm', 'normali', 'lontano_colore'):
        i = Image.open(f'{T}{f}.webp')
        q = 90 if f != 'orm' else 84
        i.save(f'{fuori}/{r["id"]}_{f}.webp', quality=q, method=5)
        if f != 'lontano_colore':
            i.resize((i.width // 2, i.height // 2), Image.LANCZOS).save(f'{fuori}/{r["id"]}_{f}_telefono.webp', quality=q, method=5)

    s = {k: r[k] for k in ('id', 'categoria', 'nome', 'versione')}
    s['misure'] = [round(scatola[1][k] - scatola[0][k], 2) for k in range(3)]
    s['scatola'] = scatola
    s.update(scena=f'res://mezzi/navi/{r["id"]}/{r["id"]}.tscn', dal=r['dal'], al=r['al'], licenza=r['licenza'],
             triangoli={'vicino': vicino, 'lontano': lontano}, texture_px=a.lato, uso=r['uso'])
    s['materiali'] = ['vernice']
    s['lontano_da'] = r['lontano_da']
    s['pescaggio'] = r['misure']['pescaggio']
    s['torri'] = torri
    s['punti'] = {k: [B.gioco(q) for q in v] for k, v in r['punti'].items()}
    s['da_rifare'] = r.get('da_rifare', [])
    s['fonti'] = r['fonti']
    B.scrivi_json(f'{fuori}/scheda.json', s)
    consegna(fuori, r)
    B.di(f'vicino {vicino}, lontano {lontano} triangoli')
