"""Dall'originale Meshy alla nave del gioco: misure vere, ponte di volo piatto, ascensori, isola al suo posto, livrea, copia lontana.

  python prepara_nave.py ricette/yorktown.json --originale file.glb [--lavoro cartella] [--passo forma|cuoci|dipingi|esporta]

Quando arriva un originale migliore si cambia solo --originale (e, se la forma è diversa, i numeri della ricetta).
Blender non inventa la nave: la forma è quella di Meshy, qui si raddrizza, si stringe, si sposta e si ritaglia. Il ponte di volo
diventa un piano vero dentro lo stesso contorno (ci si atterra), i pozzi degli ascensori sono il bordo del taglio tirato in giù.
"""
import argparse
import json
import os
import sys

import bpy
import bmesh  # dopo bpy: è lui che lo porta
import numpy as np
from mathutils.geometry import tessellate_polygon
from mathutils import Vector
from scipy import ndimage
from scipy.spatial import ConvexHull

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as B  # noqa: E402
import dettagli_nave as D  # noqa: E402
import lontano as L  # noqa: E402
from consegna import consegna  # noqa: E402
from prepara_edificio import tappa  # noqa: E402

QUI = os.path.dirname(os.path.abspath(__file__))
MEZZI = os.path.normpath(os.path.join(QUI, '..', '..', 'mezzi', 'navi'))


def argomenti():
    a = argparse.ArgumentParser()
    a.add_argument('ricetta')
    a.add_argument('--originale', required=True)
    a.add_argument('--lavoro', default='/tmp/modelli')
    a.add_argument('--passo', default='forma')
    a.add_argument('--fino', default='esporta')
    a.add_argument('--prova', action='store_true', help='texture piccole e pochi triangoli, per guardare in fretta')
    return a.parse_args()


# ------------------------------------------------------------------ 1. forma

def raddrizza(m, r):
    """dal file di Meshy ai metri veri: x destra, y avanti, z alto, zero sulla linea di galleggiamento"""
    o = r['origine']
    assi = {'x': 0, 'y': 1, 'z': 2}

    def asse(nome):
        return m.v[:, assi[nome[-1]]] * (-1 if nome[0] == '-' else 1)
    avanti, destra, alto = asse(o['avanti']), asse(o['destra']), asse(o['alto'])
    k = r['misure']['lunghezza'] / np.ptp(avanti)
    kl = k * o['stringi']
    v = np.stack([(destra - (destra.max() + destra.min()) / 2) * kl, (avanti - (avanti.max() + avanti.min()) / 2) * k, alto * k], 1)
    if 'quote' in o:
        # pescaggio e altezza del ponte veri, ciascuno col suo passo: chiglia, linea d'acqua e ponte dell'originale vanno al loro posto
        q, pesc, su = o['quote'], r['misure']['pescaggio'], r['misure']['quota_ponte']
        g, c, t = q['galleggiamento'], q['chiglia'], q['ponte']
        v[:, 2] = np.where(alto < g, (alto - g) * pesc / (g - c),
                           np.where(alto < t, (alto - g) * su / (t - g), su + (alto - t) * k * q.get('sopra', 1.0)))
    else:
        v[:, 2] -= v[:, 2].min() + r['misure']['pescaggio']
    if 'carena' in o:                                            # lo scafo sotto il ponte più stretto (o più largo) del resto
        v[:, 0] *= np.interp(v[:, 2], o['carena']['z'], [o['carena']['stringi'], 1.0])
    if 'bordo' in o:                                             # ciò che sporge oltre «x» (piazzole dei cannoni) più corto; «salta»: y da non toccare a dritta
        b = o['bordo']
        oltre = np.maximum(abs(v[:, 0]) - b['x'], 0)
        oltre[(v[:, 0] > 0) & (v[:, 1] > b['salta'][0]) & (v[:, 1] < b['salta'][1])] = 0
        v[:, 0] -= np.sign(v[:, 0]) * oltre * (1 - b['stringi'])
    v[:, 0] += o.get('x', 0.0)                                   # il ponte dell'originale non sta per forza nel mezzo
    base = np.zeros((3, 3))
    for riga, nome in enumerate((o['destra'], o['avanti'], o['alto'])):
        base[riga, assi[nome[-1]]] = -1 if nome[0] == '-' else 1
    t = m.t if np.linalg.det(base) > 0 else m.t[:, ::-1]       # specchiata: si girano le facce
    uv = m.uv if np.linalg.det(base) > 0 else m.uv[:, ::-1]
    return B.Maglia(v, t.copy(), uv.copy())


def dentro_scatole(c, scatole):
    s = np.zeros(len(c), bool)
    for q in scatole:
        k = np.ones(len(c), bool)
        for i, n in enumerate('xyz'):
            if n in q:
                k &= (c[:, i] > q[n][0]) & (c[:, i] < q[n][1])
        s |= k
    return s


def ritaglia(m, scatola):
    """la parte di maglia dentro la scatola, tagliata di netto sui suoi piani e chiusa a ogni taglio: gli orli combaciano senza denti"""
    for i, n in enumerate('xyz'):
        for verso, q in zip((-1, 1), scatola.get(n, ())):
            if (m.v[m.t][..., i] * verso <= q * verso).all():
                continue
            o = m.crea('ritaglia')
            B.applica(o, 'WELD', merge_threshold=1e-6)
            bm = bmesh.new()
            bm.from_mesh(o.data)
            no, co = [0, 0, 0], [0, 0, 0]
            no[i], co[i] = verso, q
            bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=co, plane_no=no, clear_outer=True)
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            bm.to_mesh(o.data)
            bm.free()
            m = B.leggi(o)
            bpy.data.objects.remove(o)
            m = tappa(m)
    return m


def svuota(m, scatola):
    """via ciò che sta nella scatola, tagliato di netto sulle sue pareti e chiuso dove il taglio lascia un orlo intero"""
    pareti = [(i, q) for i, n in enumerate('xyz') for q in scatola.get(n, ())]
    basso = np.array([scatola.get(n, (-1e9, 1e9))[0] for n in 'xyz'])
    alto = np.array([scatola.get(n, (-1e9, 1e9))[1] for n in 'xyz'])
    p = m.v[m.t]
    tocca = ((p.max(1) > basso - .01) & (p.min(1) < alto + .01)).all(1)
    o = m.prendi(tocca).crea('svuota')
    B.applica(o, 'WELD', merge_threshold=1e-6)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for i, q in pareti:
        no, co = [0, 0, 0], [0, 0, 0]
        no[i], co[i] = 1, q
        bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], dist=1e-5, plane_co=co, plane_no=no)

    def dentro(x):
        return all(basso[i] - 1e-3 < x[i] < alto[i] + 1e-3 for i in range(3))
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if dentro(f.calc_center_median())], context='FACES')
    uv = bm.loops.layers.uv.active
    for n, giro in enumerate([*[[p] for p in pareti], pareti, pareti]):    # una parete per volta, poi gli orli che girano uno spigolo
        def orli():
            return [e for e in bm.edges if e.is_boundary and all(dentro(v.co) and any(abs(v.co[i] - q) < 1e-3 for i, q in giro) for v in e.verts)]
        orlo = orli()
        if n > len(pareti):                                      # quelli rimasti aperti hanno un vertice doppio: si salda e si riprova
            bmesh.ops.remove_doubles(bm, verts=list({v for e in orlo for v in e.verts}), dist=.006)
            orlo = orli()
        nuove = set(bmesh.ops.holes_fill(bm, edges=orlo, sides=0)['faces'])
        for f in nuove:
            k = next((k for k in f.loops if k.link_loop_radial_next.face not in nuove), None)
            if k and k.vert == k.link_loop_radial_next.vert:     # stesso verso della faccia accanto: il tappo guarda in dentro
                f.normal_flip()
            for k in f.loops:                                    # la tinta è quella dell'orlo
                accanto = [j for j in k.vert.link_loops if j.face not in nuove]
                k[uv].uv = accanto[0][uv].uv if accanto else (0, 0)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(o.data)
    bm.free()
    q = B.leggi(o)
    bpy.data.objects.remove(o)
    return m.prendi(~tocca).piu(q)


def monta(m, pezzi, z):
    """la stessa isola in un'altra disposizione: ogni voce prende i pezzi dentro le sue scatole («da») e li mette altrove, anche allungati
    («scala», dal perno), girati prua-poppa («specchia») o ripetuti in fila («volte», ogni «passo» metri). Coordinate di prima di «sposta»;
    «perno» e «a» senza terzo numero stanno alla quota del ponte"""
    tutto = None
    for q in pezzi:
        x = None
        for d in q['da']:                                        # una scatola per volta
            k = ritaglia(m, d)                                  # chiuso dove è tagliato: fra due pezzi vicini si vede lamiera, non il cielo
            x = k if x is None else x.piu(k)
        perno = np.array([*q['perno'], z][:3])
        s = np.array(q.get('scala', [1, 1, 1]), float)
        if q.get('specchia'):
            s[1] = -s[1]
            x.t, x.uv = x.t[:, ::-1].copy(), x.uv[:, ::-1].copy()
        v = (x.v - perno) * s + [*q['a'], z][:3]
        for i in range(q.get('volte', 1)):
            k = B.Maglia(v + [0, i * q.get('passo', 0), 0], x.t, x.uv)
            tutto = k if tutto is None else tutto.piu(k)
    return tutto


def coperchio(m, quali):
    """la lastra piana che chiude i vertici dati (tutti alla stessa quota): il contorno è il loro, il colore è quello che hanno accanto"""
    p = m.v[quali]
    giro = ConvexHull(p[:, :2]).vertices
    v = np.concatenate([p[giro], [p[giro].mean(0)]]) + [0, 0, .03]
    n = len(giro)
    t = np.array([[i, (i + 1) % n, n] for i in range(n)])
    vicino = np.argmax((m.t == quali[giro[0]]).any(1))
    return B.Maglia(v, t, np.broadcast_to(m.uv[vicino][:1], (n, 3, 2)).copy())


def grandi_pezzi(m, soglia):
    """quali triangoli stanno in un pezzo connesso più grande di «soglia» metri"""
    p = m.pezzi()
    i = np.repeat(p, 3)
    lati = []
    for k in range(3):
        q = m.v[m.t].reshape(-1, 3)[:, k]
        alto, basso = np.full(p.max() + 1, -1e9), np.full(p.max() + 1, 1e9)
        np.maximum.at(alto, i, q)
        np.minimum.at(basso, i, q)
        lati.append(alto - basso)
    return np.max(lati, axis=0)[p] > soglia


def quota_ponte(m, isola):
    n, area = m.normali()
    c = m.centri()
    su = (n[:, 2] > .97) & ((c[:, 0] < isola['x'][0] - 1) | (c[:, 1] < isola['y'][0] - 1) | (c[:, 1] > isola['y'][1] + 1))
    h, b = np.histogram(c[su, 2], bins=np.arange(5, 40, .05), weights=area[su])
    return float(np.average(b[np.argmax(h) + np.arange(-3, 4)] + .025, weights=h[np.argmax(h) + np.arange(-3, 4)] + 1e-9))


def contorno_ponte(m, z, passo=4.0):
    """mezza larghezza del ponte stazione per stazione, uguale sui due lati"""
    n, _ = m.normali()
    c = m.centri()
    s = (n[:, 2] > .97) & (abs(c[:, 2] - z) < .25)
    y0, y1 = np.percentile(c[s, 1], [.02, 99.98])
    ys = np.linspace(y0, y1, int((y1 - y0) / passo) + 1)
    w = []
    for y in ys:
        q = s & (abs(c[:, 1] - y) < passo * .6)
        x = np.sort(abs(c[q, 0]))
        w.append(np.percentile(x, 99.0) if len(x) else 0)
    w = np.array(w)
    w = np.minimum(w, ndimage.median_filter(w, 5, mode='nearest') + .05)
    w = ndimage.gaussian_filter1d(w, 1.0, mode='nearest')
    return ys, w


def ponte(ys, w, z, ascensori, spessore):
    """il piano di volo e gli ascensori: v, t e il tipo di ogni pezzo"""
    w = w + .12                                                  # sormonta il bordo dello scafo: niente fessura
    est = [Vector((x, y, 0)) for x, y in zip(w, ys)] + [Vector((-x, y, 0)) for x, y in zip(w[::-1], ys[::-1])]
    buchi = []
    for a in ascensori:
        x0, x1 = a['x'] - a['largo'] / 2, a['x'] + a['largo'] / 2
        y0, y1 = a['y'] - a['lungo'] / 2, a['y'] + a['lungo'] / 2
        buchi.append([Vector((x0, y0, 0)), Vector((x0, y1, 0)), Vector((x1, y1, 0)), Vector((x1, y0, 0))])
    tri = tessellate_polygon([est] + buchi)
    v = np.array([[p.x, p.y, z] for q in [est] + buchi for p in q])
    t = np.array(tri)
    piano = B.Maglia(v, t)
    n, _ = piano.normali()
    piano.t[n[:, 2] < 0] = piano.t[n[:, 2] < 0][:, ::-1]
    # il fianco del ponte, mezzo metro in giù: di taglio non si vede sotto
    k = len(est)
    giro = np.array([[i, (i + 1) % k] for i in range(k)])
    v = np.concatenate([v, v[:k] - [0, 0, .5]])
    m = len(v) - k
    piano = B.Maglia(v, np.concatenate([piano.t] + [np.array([[i, m + j, j], [i, m + i, m + j]]) for i, j in giro]))

    def scatola_aperta(q, su, giu, dentro):
        p = np.array([[a.x, a.y, su] for a in q] + [[a.x, a.y, giu] for a in q])
        f = []
        for i in range(4):
            j = (i + 1) % 4
            f += [[i, j, 4 + j], [i, 4 + j, 4 + i]]
        f = np.array(f)
        return p, (f[:, ::-1] if dentro else f)
    pozzi = []
    for q in buchi:
        p, f = scatola_aperta(q, z, z - spessore['pozzo'], True)
        fondo = np.array([[4, 5, 6], [4, 6, 7]])
        pozzi.append(B.Maglia(p, np.concatenate([f, fondo[:, ::-1]])))
    piatti = []
    for a, q in zip(ascensori, buchi):
        g = spessore['gioco']
        r = [Vector((p.x + (g if p.x < a['x'] else -g), p.y + (g if p.y < a['y'] else -g), 0)) for p in q]
        p, f = scatola_aperta(r, z, z - spessore['piatto'], False)
        sopra = np.array([[0, 3, 2], [0, 2, 1]])
        piatti.append(B.Maglia(p, np.concatenate([f, sopra])))
    return piano, pozzi, piatti


def orienta(m, fuori):
    """gira le facce perché guardino verso «fuori»(centri) → vettori"""
    n, _ = m.normali()
    s = (n * fuori(m.centri())).sum(1) < 0
    m.t[s] = m.t[s][:, ::-1]
    return m


def posa_isola(isola, iso, z):
    """l'isola dell'originale messa dove stava davvero: girata, rimontata, rimpicciolita, piantata nel ponte"""
    if iso.get('specchia'):
        isola.v[:, 0] = -isola.v[:, 0]
        isola.t = isola.t[:, ::-1].copy()
        isola.uv = isola.uv[:, ::-1].copy()
    if 'monta' in iso:
        isola = monta(isola, iso['monta'], z)
    if 'scala' in iso:                                           # più piccola o più grande, ferma sul ponte e sul suo centro
        k = np.array([(isola.v[:, 0].min() + isola.v[:, 0].max()) / 2, (isola.v[:, 1].min() + isola.v[:, 1].max()) / 2, z])
        isola.v = k + (isola.v - k) * np.array(iso['scala'])
    isola.v += np.array([iso['sposta'][0], iso['sposta'][1], -.12])
    # la base dell'isola scende mezzo metro dentro il bordo del ponte: senza, si vede una fessura
    isola.v[:, 2] -= .55 * np.clip(1 - (isola.v[:, 2] - z) / .3, 0, 1)
    if 'base_dritta' in iso:                                     # il taglio dell'originale è frastagliato: l'orlo scende tutto alla stessa quota
        isola.v[isola.v[:, 2] < z + iso['base_dritta'], 2] = z - .6
    return isola


def forma(r, a, lav):
    B.vuota()
    grezzo, mat = B.importa(a.originale)
    B.di('originale', len(grezzo.t), 'triangoli')
    m = raddrizza(grezzo, r)
    B.di('misure', np.ptp(m.v, axis=0).round(2), 'min', m.v.min(0).round(2))
    iso = r['isola']
    z = quota_ponte(m, iso)
    ys, w = contorno_ponte(m, z)
    if 'ponte_mezza_max' in r:                                   # piattaforme alla stessa quota non allargano il ponte
        w = np.minimum(w, r['ponte_mezza_max'])
    if 'tratto' in r['ponte']:                                   # un ponte più corto dello scafo: la prua resta scoperta
        k = (ys > r['ponte']['tratto'][0]) & (ys < r['ponte']['tratto'][1])
        dove = np.clip([r['ponte']['tratto'][0], *ys[k], r['ponte']['tratto'][1]], ys[0], ys[-1])
        ys, w = dove, np.interp(dove, ys, w)
    B.di(f'ponte a {z:.2f} m, largo {2 * w.max():.1f} m, lungo {ys[-1] - ys[0]:.1f} m')
    for q in r.get('svuota', []):                                # tagli netti sull'originale ancora chiuso
        m = svuota(m, q)
    n, _ = m.normali()
    c = m.centri()
    # l'isola: tutto ciò che sta sopra il ponte dentro il suo riquadro; si porta dove stava davvero
    e_isola = (c[:, 2] > z + .12) & (c[:, 0] > iso['x'][0]) & (c[:, 0] < iso['x'][1]) & (c[:, 1] > iso['y'][0]) & (c[:, 1] < iso['y'][1])
    # il vecchio piano del ponte se ne va, il bordo resta
    dentro = np.interp(c[:, 1], ys, w, left=0, right=0)
    piano = (abs(c[:, 2] - z) < .45) & (abs(c[:, 0]) < dentro - .02) & (abs(n[:, 2]) > .35) & ~e_isola
    resti = (c[:, 2] > z - .2) & (abs(c[:, 0]) < dentro - .35) & ~e_isola
    scafo = m.prendi(~e_isola & ~piano & ~resti)
    isola = None if iso.get('assente') else posa_isola(m.prendi(e_isola), iso, z)     # «assente»: ponte tutto libero, l'isola dell'originale se ne va
    for q in r.get('schiaccia', []):                             # ciò che sale sopra una quota diventa un coperchio (la canna di un fumaiolo)
        k = np.unique(scafo.t[dentro_scatole(scafo.centri(), [q])])
        k = k[scafo.v[k, 2] > q['z'][0]]
        scafo.v[k, 2] = q['z'][0]
        scafo = scafo.piu(coperchio(scafo, k))
    if 'togli' in r:
        scafo = scafo.prendi(~dentro_scatole(scafo.centri(), r['togli']))
    for q in r.get('copia', []):                                 # un pezzo dello scafo ripetuto più avanti o più indietro (il secondo fumaiolo)
        x = scafo.prendi(dentro_scatole(scafo.centri(), q['da']))
        x.v = x.v + np.array(q['sposta'])
        scafo = scafo.piu(x)
    # briciole staccate: via tutto ciò che è più piccolo di mezzo metro (o di quanto dice «isola.briciole»: resti dei pezzi rimontati)
    pezzi = {'scafo': scafo.prendi(grandi_pezzi(scafo, .5))}
    if isola is not None:
        pezzi['isola'] = isola.prendi(grandi_pezzi(isola, iso.get('briciole', .5)))
    B.di('triangoli:', {k: len(x.t) for k, x in pezzi.items()})
    piano, pozzi, piatti = ponte(ys, w, z, r['ascensori'], r['spessori'])
    dati = {'ponte_z': z, 'contorno': [[round(float(y), 2), round(float(x), 2)] for y, x in zip(ys, w)],
            'misure': np.ptp(np.concatenate([x.v for x in pezzi.values()]), axis=0).round(2).tolist()}
    json.dump(dati, open(f'{lav}/dati.json', 'w'))

    img = B.immagine_colore(mat)
    em = B.materiale_emette('originale', img=img, normali=B.immagine_normali(mat) if 'dettagli' in r else None)
    for nome, x in pezzi.items():
        x.crea(f'{nome.capitalize()}_alto', em)
    f = .35 if a.prova else 1
    basso = []
    for nome, x in pezzi.items():
        o = B.Maglia(x.v, x.t).crea(nome.capitalize())
        B.di(nome, B.riduci(o, int(r['triangoli'][nome] * f)), 'triangoli')
        if 'dettagli' in r:
            D.leviga(o, **r['dettagli'].get('leviga', {}).get(nome, {}))
        basso.append(o)
    basso += [p.crea(f'Pozzo_{i + 1}', liscia=False) for i, p in enumerate(pozzi)]
    nave = B.fondi(basso, 'Nave')
    nave.data.materials.clear()
    nave.data.materials.append(B.materiale('Nave'))
    for p in nave.data.polygons:
        p.material_index = 0
    if 'spigoli' in r:                                           # gradi: oltre questi lo spigolo resta netto, non arrotondato dalla luce
        nave.data.set_sharp_from_angle(angle=np.radians(r['spigoli']))
    B.srotola(nave, a.lato)
    piano.crea('Ponte', B.materiale('Ponte'), liscia=False)
    for i, p in enumerate(piatti):
        o = p.crea(f'Ascensore_{i + 1}', bpy.data.materials['Ponte'], liscia=False)
        k = Vector((r['ascensori'][i]['x'], r['ascensori'][i]['y'], z))
        o.data.transform(__import__('mathutils').Matrix.Translation(-k))
        o.location = k
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=f'{lav}/forma.blend')
    B.di('forma: vicino', B.triangoli(nave) + 400, 'triangoli')


# ------------------------------------------------------------------ 2. cottura

def cuoci(r, a, lav):
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    ob = bpy.data.objects
    nave = ob['Nave']
    alti = [o for o in ob if o.name.endswith('_alto')]
    gabbia = r.get('dettagli', {}).get('gabbia', .12)             # chi è levigato sta più lontano dall'originale
    raggio = .5 if gabbia == .12 else gabbia + .4
    np.save(f'{lav}/colore.npy', B.cuoci(nave, 'EMIT', a.lato, alti, gabbia, raggio)[..., :3].astype(np.float16))
    np.save(f'{lav}/normali.npy', B.cuoci(nave, 'NORMAL', a.lato, alti, gabbia, raggio)[..., :3].astype(np.float16))
    p = B.cuoci(nave, 'POSITION', a.lato)
    np.save(f'{lav}/posto.npy', p[..., :3].astype(np.float32))
    np.save(f'{lav}/pieno.npy', p[..., 3] > .5)
    if 'dettagli' in r:
        np.save(f'{lav}/mondo.npy', B.cuoci(nave, 'NORMAL', a.lato, spazio='OBJECT')[..., :3].astype(np.float16))
    # l'occlusione la fa la nave intera, ponte compreso
    alti_ao = [o for o in ob if o.name in ('Ponte',) or o.name.startswith('Ascensore')]
    for o in ob:
        o.hide_render = o.name.endswith('_alto')
    s = bpy.context.scene
    s.world = s.world or bpy.data.worlds.new('w')
    s.world.light_settings.distance = 6.0
    np.save(f'{lav}/ombra.npy', _ombra(nave, alti_ao, a))


def _ombra(nave, insieme, a):
    lato = a.lato // 2
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = 8 if a.prova else 24
    img = bpy.data.images.new('ao', lato, lato, float_buffer=True)
    img.colorspace_settings.name = 'Non-Color'
    B._nodo_cottura(nave.material_slots[0].material, img)
    for o in s.objects:
        o.select_set(False)
        o.hide_render = not (o == nave or o in insieme)
    nave.select_set(True)
    bpy.context.view_layer.objects.active = nave
    bpy.ops.object.bake(type='AO', margin=8, use_clear=True)
    px = np.empty(lato * lato * 4, np.float32)
    img.pixels.foreach_get(px)
    B.di('cotta AO', lato)
    q = px.reshape(lato, lato, 4)[::-1, :, 0]
    q = ndimage.gaussian_filter(q, .8)
    return ndimage.zoom(q, 2, order=1).astype(np.float16)


# ------------------------------------------------------------------ 3. pittura

def dipingi_scafo(r, a, lav):
    c = np.load(f'{lav}/colore.npy').astype(np.float32)
    p = np.load(f'{lav}/posto.npy')
    ao = np.load(f'{lav}/ombra.npy').astype(np.float32)
    L = r['livrea']
    z, y, x = p[..., 2], p[..., 1], p[..., 0]
    # il dettaglio dipinto da Meshy resta (giunti, sporco, spigoli); la tinta la decide la livrea
    lum = c @ np.array([.2126, .7152, .0722], np.float32)
    medio = B.sfoca(lum, 40) + 1e-3
    chiaro = r.get('dettagli', {}).get('chiaro_max', 1.6)         # sopra, le lumeggiature dell'originale sembrano neve
    dett = np.clip(lum / medio, .55, chiaro) ** L.get('dettaglio', .75)
    col = np.empty_like(c)
    grana = B.rumore(p, [9, 14, 5], 3) * .6 + B.rumore(p, [2.2, 3.0, 1.5], 4) * .4
    zona = [(-1e9, L['sotto_acqua'])] + [(f['da'], f['colore']) for f in L['fasce']]
    for quota, tinta in zona:
        k = np.clip((z - quota) / .05, 0, 1)[..., None] if quota > -1e8 else 1.0
        col = col * (1 - k) + B.srgb(tinta) * k if quota > -1e8 else np.broadcast_to(B.srgb(tinta), c.shape).copy()
    # lamiere: corsi alti 2,1 m e lunghi 7,3 m, ognuno di una tinta appena diversa
    corso = np.floor(z / 2.1)
    lam = np.floor(y / 7.3 + (corso % 2) * .5)
    tono = (np.sin(corso * 127.1 + lam * 311.7) * 43758.5453) % 1.0
    scafo = z < r['lamiere_sotto'] if 'lamiere_sotto' in r else z < r['ponte']['quota_circa'] - 3
    D_ = r.get('dettagli', {})
    dett *= np.where(scafo, 1 + (tono - .5) * D_.get('lamiere', .10), 1)
    dett *= .90 + grana * .20
    # sale: chiaro vicino all'acqua; ruggine: colature strette sotto i bordi, dove l'acqua ristagna
    sale = np.clip(1 - abs(z - 1.6) / 2.6, 0, 1) * B.rumore(p, [3, 5, 1.2], 7) ** 2
    col += (B.srgb('#A9B0B2') - col) * (sale * .35)[..., None]
    cola = B.rumore(p, [.35, .35, 7.0], 11) * B.rumore(p, [5, 6, 9], 12)
    rug = np.clip((cola - .52) * 6, 0, 1) * np.clip((z + .5) / 1.0, 0, 1) * np.clip(1.15 - ao, 0, .8)
    col += (B.srgb('#5A3A26') - col) * (rug * .55)[..., None]
    for q in r.get('tinte', []):
        if 'raggi' in q:                                          # una macchia ovale
            k = (((p - np.array(q['centro'])) / np.array(q['raggi'])) ** 2).sum(-1) < 1
        else:
            k = dentro_scatole(p.reshape(-1, 3), [q]).reshape(z.shape)
        col[k] = B.srgb(q['colore'])
    pieno = np.load(f'{lav}/pieno.npy')
    if D_:                                                       # oblò, porte, finestre, comenti: solo per chi ha «dettagli»
        nm = np.load(f'{lav}/mondo.npy').astype(np.float32) * 2 - 1
        col, ruv_d, rilievo = D.scafo(r, p, nm, pieno, col, r['ponte']['quota_circa'])
        dett = 1 + (dett - 1) * D_.get('macchie', 1.0)
    col *= (dett * ((.52 + .48 * ao ** 1.3) if D_ else (.72 + .28 * ao)))[..., None]
    B.salva(col, f'{lav}/tex/colore.webp')
    ruv = np.clip(D_.get('ruvido', .62) + (grana - .5) * .16 + rug * .2 - np.clip(1 - abs(z - .3) / .9, 0, 1) * .22, .3, .95)
    if D_:
        ruv = np.clip(ruv + ruv_d, .2, .95)
    B.salva(np.stack([ao, ruv, np.zeros_like(ruv)], -1), f'{lav}/tex/orm.webp', True, 88)
    nn = np.load(f'{lav}/normali.npy').astype(np.float32)
    nn[~pieno] = (.5, .5, 1)
    if D_:
        muri = np.abs(nm[..., 2]) < .5                            # anche l'isola: le sue gobbe non sono rilievo vero
        nn = D.normali(nn, rilievo, p, pieno, muri, D_.get('spiana', 0))
    B.salva(nn, f'{lav}/tex/normali.webp', True, 92)


def dipingi_ponte(r, a, lav):
    """il ponte di volo: tavole di traverso, ferri d'ancoraggio, ascensori, cavi, gomma. Una striscia di 2048 px per metà nave"""
    d = json.load(open(f'{lav}/dati.json'))
    ys = np.array([q[0] for q in d['contorno']])
    w = np.array([q[1] for q in d['contorno']])
    P, L = r['ponte'], r['livrea']
    alto, largo = (4096, 512) if not a.prova else (2048, 256)
    lung, lat = ys[-1] - ys[0], 2 * w.max() + .4
    yy = (ys[-1] - (np.arange(alto) + .5) / alto * lung)[:, None].astype(np.float32)      # riga 0 = prua
    xx = (((np.arange(largo) + .5) / largo - .5) * lat)[None].astype(np.float32)
    p = np.stack(np.broadcast_arrays(xx, yy, np.float32(0)), -1)
    col = np.broadcast_to(B.srgb(L['ponte']), (alto, largo, 3)).copy()
    # tavole larghe 15 cm, di traverso (o per il lungo, se la ricetta dice «lungo»); ogni tavola ha la sua tinta
    lungo = P.get('tavole') == 'lungo'
    verso, altro = (np.broadcast_to(xx, (alto, largo)), np.broadcast_to(yy, (alto, largo))) if lungo else (yy, xx)
    tav = np.floor(verso / .152)
    pezzo = np.floor((altro + (400 if lungo else 40)) / (6.3 if lungo else 4.9) + ((tav * 7.13) % 1.0))
    tono = (np.sin(tav * 12.9898 + pezzo * 78.233) * 43758.5453) % 1.0
    dett = 1 + (tono - .5) * .22
    dett = dett * (.86 + .28 * B.rumore(p, [4, 11, 1], 21)) * (.93 + .14 * B.rumore(p, [.8, 1.5, 1], 22))
    ruv = .82 + (tono - .5) * .1
    met = np.zeros((alto, largo), np.float32)
    pm = lung / alto

    def fascia(v, centro, mezza):
        return np.clip((mezza - abs(v - centro)) / pm + .5, 0, 1)
    # legno consumato dove corrono le ruote
    ruote = np.exp(-((abs(xx - P['corsia_x']) - 1.9) / 1.6) ** 2) * np.clip((40 - yy) / 40, .25, 1)
    col = col + (B.srgb(L['legno']) - col) * (np.clip(ruote * (B.rumore(p, [1.2, 6, 1], 23) - .25), 0, 1) * .38)[..., None]
    # gomma nera dove si tocca
    tocco = np.exp(-((yy + 62) / 30) ** 2) * np.exp(-((abs(xx - P['corsia_x']) - 1.7) / .8) ** 2) * B.rumore(p, [.5, 9, 1], 24)
    dett = dett * (1 - .42 * tocco)
    # ferri di traverso ogni 1,22 m (un'ordinata) e cannoni di giunzione ogni 6 ordinate
    ferro = fascia((yy + 400) % 1.219, .6, .035)
    giunto = fascia((yy + 400) % 14.63, 7.3, .06)
    k = np.maximum(ferro * .5, giunto * .8) * P.get('ferri', 1.0)
    col = col + (B.srgb('#3A4047') - col) * np.broadcast_to(k, (alto, largo))[..., None]
    # righe chiare consumate
    if L.get('righe'):
        for q in P['righe']:
            tr = fascia(xx, q['x'], q['mezza']) * (((yy + 400) % q['passo']) < q['tratto'])
            tr = tr * (yy < q['da']) * (yy > q['a']) * (.25 + .6 * B.rumore(p, [.6, 1.6, 1], 25))
            col = col + (B.srgb(L['righe']) - col) * (tr * .7)[..., None]
    col, dett = _insegne(r, col, dett, p, xx, yy, pm)
    # cavi d'arresto: solchi scuri con il cavo lucido in mezzo
    for yc in P['cavi']:
        f = fascia(yy, yc, .16) * (abs(xx - P['corsia_x']) < P['cavi_mezza'])
        dett = dett * (1 - .35 * f)
        q = fascia(yy, yc, .03) * (abs(xx - P['corsia_x']) < P['cavi_mezza'])
        col = col + (B.srgb('#7B7F80') - col) * (q * .8)[..., None]
        met = np.maximum(met, q * .6)
    # bordo d'acciaio degli ascensori
    for s in r['ascensori']:
        dx, dy = abs(xx - s['x']) - s['largo'] / 2, abs(yy - s['y']) - s['lungo'] / 2
        dist = np.maximum(dx, dy)
        q = np.clip((.22 - abs(dist)) / pm + .5, 0, 1)
        col = col + (B.srgb('#454C54') - col) * (q * .85)[..., None]
        dett = dett * (1 - .5 * np.clip((.05 - abs(dist)) / pm + .5, 0, 1))
    # bordo del ponte
    m = np.interp(yy[:, 0], ys, w)[:, None]
    q = np.clip((abs(xx) - (m - .45)) / .1, 0, 1)
    col = col + (B.srgb(L['fasce'][-1]['colore']) - col) * (q * .8)[..., None]
    # macchie d'olio
    grana = .5 * B.rumore(p, [.9, 1.1, 1], 26) + .3 * B.rumore(p, [.37, .41, 1], 28) + .2 * B.rumore(p, [.17, .19, 1], 29)
    olio = np.clip((grana * B.rumore(p, [7, 16, 1], 27) - .42) * 4, 0, 1)
    dett = dett * (1 - .2 * olio)
    ruv = np.clip(ruv - olio * .3 - np.broadcast_to(k, ruv.shape) * .2, .35, .95)
    extra = np.zeros(ruv.shape, np.float32)
    if 'dettagli' in r:
        col, ruv, met, extra = D.ponte(r, col, ruv, met, extra, p, xx, yy, pm, m)
    col = col * dett[..., None]
    B.salva(col, f'{lav}/tex/ponte_colore.webp', qualita=94)
    B.salva(np.stack([np.ones_like(ruv), ruv, met], -1), f'{lav}/tex/ponte_orm.webp', True, 88)
    # rilievo delle tavole, dalla quota di ognuna
    h = (tono * .5 + np.minimum(abs((verso / .152) % 1 - .5), .42)).astype(np.float32) * .004 + np.broadcast_to(k, (alto, largo)) * .003
    gy, gx = np.gradient(h + extra / 3, lung / alto, lat / largo)
    nn = np.stack([-gx * 6, gy * 6, np.ones_like(gx)], -1)
    nn /= np.linalg.norm(nn, axis=-1, keepdims=True)
    B.salva(nn * .5 + .5, f'{lav}/tex/ponte_normali.webp', True, 92)
    json.dump({'y1': float(ys[-1]), 'lung': float(lung), 'lat': float(lat)}, open(f'{lav}/ponte_uv.json', 'w'))


def _insegne(r, col, dett, p, xx, yy, pm):
    """ciò che la ricetta dipinge sopra il legno: coperta d'acciaio a poppa, piatti degli ascensori, disco rosso,
    strisce, zebratura di poppa e segno della nave. Tutto facoltativo"""
    P, L = r['ponte'], r['livrea']
    forma = dett.shape if dett.ndim == 2 else (yy.shape[0], xx.shape[1])
    X, Y = np.broadcast_to(xx, forma), np.broadcast_to(yy, forma)
    consumo = .80 + .2 * B.rumore(p, [.7, 1.9, 1], 31)

    def dentro(d):
        """d: distanza con segno in metri (negativa = dentro) → copertura 0..1"""
        return np.clip(.5 - d / pm, 0, 1)

    def dipinto(col, k, tinta, forza=1.0):
        return col + (B.srgb(tinta) - col) * (k * forza * consumo)[..., None]

    def liscio(dett, k, quanto=.6):
        """sotto una vernice le tavole si vedono meno"""
        return dett + (1 - dett) * k * quanto

    def riquadro(x, y, largo, lungo):
        return dentro(np.maximum(abs(X - x) - largo / 2, abs(Y - y) - lungo / 2))

    def strisce(col, dett, sopra):
        for q in P.get('strisce', []):
            if q.get('sopra', True) == sopra:
                k = riquadro(q['x'], (q['da'] + q['a']) / 2, 2 * q['mezza'], q['da'] - q['a'])
                col, dett = dipinto(col, k, q['colore'], .92), liscio(dett, k)
        return col, dett
    if 'ascensori' in L:
        for s in r['ascensori']:
            k = riquadro(s['x'], s['y'], s['largo'] - .5, s['lungo'] - .5)
            col = col + (B.srgb(L['ascensori']) - col) * (k * .9)[..., None]
            dett = liscio(dett, k, .7)
    if 'acciaio' in P:
        k = dentro(Y - P['acciaio'])
        col = col + (B.srgb(L['acciaio']) - col) * (k * .9)[..., None]
        dett = liscio(dett, k, .75)
    if 'zebra' in P:
        q = P['zebra']
        for i, tinta in enumerate(q['colori']):
            k = dentro(Y - q['a']) * (np.floor((X + 100 * q['passo']) / q['passo']) % len(q['colori']) == i)
            col, dett = dipinto(col, k, tinta, .9), liscio(dett, k)
    col, dett = strisce(col, dett, False)
    h = P.get('hinomaru')
    if h:
        d = np.hypot(X, Y - h['y'])
        if 'quadrato' in h:
            k = riquadro(0, h['y'], *h['quadrato'])
            col, dett = dipinto(col, k, L['bianco'], .95), liscio(dett, k)
        if h.get('bordo'):
            k = dentro(d - h['raggio'] - h['bordo'])
            col, dett = dipinto(col, k, L['bianco'], .95), liscio(dett, k)
        k = dentro(d - h['raggio'])
        col, dett = dipinto(col, k, L['rosso'], 1.0), liscio(dett, k)
    col, dett = strisce(col, dett, True)
    g = P.get('segno')
    if g:
        d = np.full(forma, 1e9, np.float32)
        for tratto in g['tratti']:
            q = [(g['x'] + (u - .5) * g['largo'], g['y'] + (v - .5) * g['alto']) for u, v in tratto]
            for (ax, ay), (bx, by) in zip(q, q[1:]):
                dx, dy = bx - ax, by - ay
                t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
                d = np.minimum(d, np.hypot(X - ax - t * dx, Y - ay - t * dy))
        k = dentro(d - g['spessore'] / 2)
        col, dett = dipinto(col, k, g['colore'], .95), liscio(dett, k)
    return col, dett


def dipingi(r, a, lav):
    dipingi_scafo(r, a, lav)
    dipingi_ponte(r, a, lav)


# ------------------------------------------------------------------ 4. uscita

def spoglio(nome):
    """materiale senza immagini: le texture le mette il gioco (mezzi/viste/vestito.gd), a misura di dispositivo"""
    m = bpy.data.materials.get(nome) or B.materiale(nome)
    m.use_backface_culling = True
    return m


def vesti(r, lav, fuori):
    """le texture accanto al modello: piena misura e metà per il telefono"""
    from PIL import Image
    for f in ('colore', 'orm', 'normali', 'ponte_colore', 'ponte_orm', 'ponte_normali', 'lontano_colore'):
        i = Image.open(f'{lav}/tex/{f}.webp')
        q = 90 if 'orm' not in f else 84
        i.save(f'{fuori}/{r["id"]}_{f}.webp', quality=q, method=5)
        if not f.startswith('lontano'):
            i.resize((i.width // 2, i.height // 2), Image.LANCZOS).save(f'{fuori}/{r["id"]}_{f}_telefono.webp', quality=q, method=5)


def esporta(r, a, lav):
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    ob = bpy.data.objects
    u = json.load(open(f'{lav}/ponte_uv.json'))
    d = json.load(open(f'{lav}/dati.json'))
    T = f'{lav}/tex/'
    nave = ob['Nave']
    nave.data.materials[0] = spoglio('vernice')
    pezzi = [nave, ob['Ponte']] + [o for o in ob if o.name.startswith('Ascensore')]
    for o in pezzi[1:]:
        o.data.materials[0] = spoglio('ponte')
        uv = o.data.uv_layers.new(name='UVMap')
        for l in o.data.loops:
            q = o.matrix_world @ o.data.vertices[l.vertex_index].co
            uv.data[l.index].uv = (q.x / u['lat'] + .5, 1 - (u['y1'] - q.y) / u['lung'])
    for o in list(ob):
        if o.name.endswith('_alto'):
            bpy.data.objects.remove(o)
    fuori = os.path.join(MEZZI, r['id']) if not a.prova else f'{lav}/uscita'
    os.makedirs(fuori, exist_ok=True)
    B.esporta(pezzi, f'{fuori}/{r["id"]}.glb')
    vicino = sum(B.triangoli(o) for o in pezzi)

    # la copia lontana: una maglia, un materiale, i colori presi dalla nave appena finita
    copie = []
    for o in pezzi:
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        copie.append(c)
    for o in copie:
        B.solo(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    lont = L.forma(copie, r['triangoli']['lontano'], r.get('lontano_grana', .3), r.get('lontano_togli_sotto', 8))
    nomi = {'vernice': '', 'ponte': 'ponte_'}
    c = L.tinta(lont, pezzi, {k: f'{T}{v}colore.webp' for k, v in nomi.items()}, {k: f'{T}{v}orm.webp' for k, v in nomi.items()}, r['texture']['lontano'])
    B.salva(c, f'{lav}/tex/lontano_colore.webp')
    lont.data.validate(clean_customdata=False)
    B.esporta([lont], f'{fuori}/{r["id"]}_lontano.glb')
    lontano = B.triangoli(lont)
    vesti(r, lav, fuori)
    scheda(r, a, d, vicino, lontano, fuori, _scatola(pezzi))
    consegna(fuori, r)
    B.di(f'vicino {vicino}, lontano {lontano} triangoli')


def _scatola(pezzi):
    p = np.array([o.matrix_world @ Vector(v) for o in pezzi for v in o.bound_box])
    a, b = p.min(0), p.max(0)
    return [B.gioco((a[0], b[1], a[2])), B.gioco((b[0], a[1], b[2]))]


def scheda(r, a, d, vicino, lontano, fuori, scatola):
    z = d['ponte_z']
    P = r['ponte']
    ys = [q[0] for q in d['contorno']]
    s = {k: r[k] for k in ('id', 'categoria', 'nome', 'versione')}
    s['misure'] = [round(scatola[1][k] - scatola[0][k], 2) for k in range(3)]
    s['scatola'] = scatola
    s.update(scena=f'res://mezzi/navi/{r["id"]}/{r["id"]}.tscn', dal=r['dal'], al=r['al'], licenza=r['licenza'],
             triangoli={'vicino': vicino, 'lontano': lontano}, texture_px=a.lato, uso=r['uso'])
    s['materiali'] = ['vernice', 'ponte']
    s['lontano_da'] = r['lontano_da']
    s['pescaggio'] = r['misure']['pescaggio']
    s['ponte'] = {
        'quota': round(z, 3), 'prua_z': round(-ys[-1], 2), 'poppa_z': round(-ys[0], 2), 'corsia_x': P['corsia_x'],
        'cavi_z': [round(-y, 2) for y in P['cavi']], 'cavi_mezza': P['cavi_mezza'],
        'mezza_larghezza': [[round(-y, 1), x] for y, x in d['contorno'][::3]],
        'ascensori': [{'nome': f'Ascensore_{i + 1}', 'centro': B.gioco((q['x'], q['y'], z)), 'misure': [q['largo'], q['lungo']],
                       'corsa': r['spessori']['pozzo'] - r['spessori']['piatto'] - .1} for i, q in enumerate(r['ascensori'])],
    }
    s['punti'] = {k: [B.gioco((q[0], q[1], q[2] + z)) for q in v] for k, v in r['punti'].items()}
    s['da_rifare'] = r.get('da_rifare', [])
    s['fonti'] = r['fonti']
    B.scrivi_json(f'{fuori}/scheda.json', s)


def main():
    a = argomenti()
    r = json.load(open(a.ricetta, encoding='utf-8'))
    a.lato = 1024 if a.prova else r['texture']['vicino']
    lav = f'{a.lavoro}/{r["id"]}{"-prova" if a.prova else ""}'
    os.makedirs(lav, exist_ok=True)
    passi = ['forma', 'cuoci', 'dipingi', 'esporta']
    for p in passi[passi.index(a.passo):passi.index(a.fino) + 1]:
        B.di('==', p)
        fa = {'forma': forma, 'cuoci': cuoci, 'dipingi': dipingi, 'esporta': esporta}
        if 'ponte' not in r:                                     # nave senza ponte di volo: un solo materiale e le torri che girano
            import caccia
            fa.update(forma=caccia.forma, dipingi=caccia.dipingi, esporta=caccia.esporta)
        fa[p](r, a, lav)
    if 'rivesti' in r and a.fino == 'esporta' and not a.prova:   # la seconda pelle va rifatta dopo ogni esportazione
        import rivesti_nave
        rivesti_nave.rivesti(r['id'])


if __name__ == '__main__':
    sys.modules['prepara_nave'] = sys.modules[__name__]
    main()
