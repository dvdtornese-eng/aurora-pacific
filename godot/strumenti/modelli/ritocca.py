"""Piccoli ritocchi alle texture di un aereo già cotto, senza rifare la cottura (sono i difetti che si vedono solo nelle foto).

  python ritocca.py ../../mezzi/aerei/d3a ricette/d3a.json

Voce «ritocchi_pelle» della ricetta (metri, sistema del gioco; valgono anche per il lato opposto se «specchio» è vero):
  scatola   [[x0, x1], [y0, y1], [z0, z1]]: i punti della pelle qui dentro
  verso     [x, y, z] facoltativo: solo le facce che guardano da quella parte
  fai       "spiana"   toglie dalla mappa delle normali l'ammaccatura larga e tiene righe e chiodi
            "copia"    ridipinge in tutte le livree col colore preso «da» [dx, dy, dz] più in là
            "vernicia" dà in tutte le livree un «colore» opaco («ruvido», 0,8) al metallo che da dentro la cabina non si deve vedere;
                       con «nodi» solo su quei pezzi, con «al_posto_di» solo dove c'era quel colore (e la mappa orm resta com'è),
                       con «rilievo» falso spiana anche la mappa delle normali (facce interne cotte male)
            "liscia"   rifà le normali dei «nodi» (senza scatola): curve morbide, spigoli vivi oltre «angolo» gradi (35). Dove un alettone è
                       stato tagliato dall'ala la luce faceva una conca finta
            "cuci"     nei «nodi» salda i bordi aperti che combaciano a meno di «presa» metri (0,0025), anche dove a un lato lungo ne
                       corrispondono tanti corti: da lontano Godot semplifica i due lati ognuno a modo suo e si apre una fessura
            "fondo"    chiude di nero un muso cavo che si vede dalla presa d'aria: tubo fra le due «sezioni» z della fusoliera, tappo dietro
            "schiarisci" toglie le chiazze nere dell'ombra cotta: nella mappa orm l'ombra non scende sotto «minimo» (0,85)
            "contorno" una deriva di pochi triangoli torna tonda: il bordo dei «nodi» nella «scatola», visto di fianco, segue la curva che passa per i
                       «punti» [z, y] in giro attorno al «centro» [z, y]; «salta» [da, a] gradi (0 verso la coda, 90 in alto) lascia fermo il
                       tratto dove entra la fusoliera. I lati lunghi del bordo si dividono, le texture restano dove sono
            "tondo"    un'ogiva a spicchi torna rotonda: ogni triangolo dei pezzi chiusi nella «scatola» diventa una pezza curva (rotondo.py),
                       ogni lato in «livelli» parti; la scatola è nel sistema del nodo
            "tappo"    mette un pezzo di pelle liscia dietro un buco tagliato male sotto l'ala («dentro» metri all'interno, colore preso lì intorno)
  affusola  {"z": […], "k": […]} facoltativo: stringe la scatola in x lungo z (k = 1 larga intera), come nei pezzi
  sfuma     metri di passaggio al bordo della scatola (0,03)
Si può rilanciare: «spiana» su una pelle già piana non cambia niente, «copia» rimette lo stesso colore."""
import json
import re
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

TIPI = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def triangoli(glb, nodi=None):
    """(posizioni, uv) di ogni triangolo del modello, nel sistema del gioco, pezzi mobili compresi"""
    grezzo = Path(glb).read_bytes()
    lungo = struct.unpack('<I', grezzo[12:16])[0]
    j, dati = json.loads(grezzo[20:20 + lungo]), grezzo[28 + lungo:]

    def leggi(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = QUANTI[a['type']]
        return np.frombuffer(dati, TIPI[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
    pos, uv = [], []
    for n in j['nodes']:
        for p in j['meshes'][n['mesh']]['primitives'] if 'mesh' in n and (not nodi or n['name'].split('_')[0] in nodi) else []:
            if 'TEXCOORD_0' not in p['attributes'] or j['materials'][p.get('material', 0)]['name'] != 'vernice': continue
            i = leggi(p['indices']).reshape(-1, 3).astype(int)
            pos.append((leggi(p['attributes']['POSITION']) + np.array(n.get('translation', [0, 0, 0]), np.float32))[i]); uv.append(leggi(p['attributes']['TEXCOORD_0'])[i])
    return np.concatenate(pos), np.concatenate(uv)


def punti(pos, uv, lato, scatola, verso=None, affusola=None):
    """i punti della texture che cadono nella scatola: righe, colonne, posizione nello spazio"""
    s = np.array(scatola, float)
    n = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
    buoni = ((pos.max(1) >= s[:, 0]) & (pos.min(1) <= s[:, 1])).all(1)
    if verso: buoni &= n @ (np.array(verso, float) / np.linalg.norm(verso)) > .5
    righe, colonne, dove = [], [], []
    for t in np.where(buoni)[0]:
        q = uv[t].astype(float) * lato
        x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int)
        x, y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); x, y = x.ravel(), y.ravel()
        m = np.array([q[1] - q[0], q[2] - q[0]]).T
        if abs(np.linalg.det(m)) < 1e-6: continue
        b = np.linalg.solve(m, np.stack([x + .5 - q[0, 0], y + .5 - q[0, 1]]))
        w = np.stack([1 - b[0] - b[1], b[0], b[1]], 1); d = (w > -.02).all(1)
        p = w[d] @ pos[t]; e = ((p >= s[:, 0]) & (p <= s[:, 1])).all(1)
        if affusola: e &= np.abs(p[:, 0]) <= np.abs(s[0]).max() * np.interp(p[:, 2], affusola['z'], affusola['k'])
        righe.append(y[d][e] % lato); colonne.append(x[d][e] % lato); dove.append(p[e])
    return (np.concatenate(righe), np.concatenate(colonne), np.concatenate(dove)) if righe else (np.zeros(0, int), np.zeros(0, int), np.zeros((0, 3)))


def peso(dove, scatola, sfuma):
    s = np.array(scatola, float)
    return np.clip(np.minimum(dove - s[:, 0], s[:, 1] - dove).min(1) / max(sfuma, 1e-6), 0, 1)


def spiana(img, pos, uv, voce):
    """porta a zero la parte larga della pendenza (sopra 3 cm circa), lascia i dettagli fini"""
    a = np.asarray(img).astype(np.float32).copy(); lato = img.width
    r, c, dove = punti(pos, uv, lato, voce['scatola'], voce.get('verso'))
    if not len(r): raise SystemExit(f'ritocca: nessun punto nella scatola {voce["scatola"]}')
    densi = np.sqrt(len(r) / max(1e-6, np.prod(np.sort(np.ptp(dove, axis=0))[1:])))     # punti per metro
    largo = np.asarray(img.filter(ImageFilter.GaussianBlur(float(densi * .008)))).astype(np.float32)
    p = peso(dove, voce['scatola'], voce.get('sfuma', .03))[:, None]
    a[r, c, :2] -= (largo[r, c, :2] - 128) * p
    xy = (a[r, c, :2] - 127.5) / 127.5; a[r, c, 2] = 127.5 + 127.5 * np.sqrt(np.clip(1 - (xy ** 2).sum(1), 0, 1))
    return Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8)), len(r)


def allarga(a, r, c, uv, passi=12):
    """il colore nuovo esce anche nei vuoti attorno alla pelle: da lontano la texture si rimpicciolisce e lì tornava il colore di prima"""
    from PIL import ImageDraw
    from scipy.ndimage import distance_transform_edt
    y0, y1, x0, x1 = max(r.min() - passi, 0), min(r.max() + passi + 1, len(a)), max(c.min() - passi, 0), min(c.max() + passi + 1, a.shape[1])
    pelle = Image.new('1', (x1 - x0, y1 - y0)); penna = ImageDraw.Draw(pelle)
    for t in uv.astype(float) * a.shape[1] - (x0, y0):
        if (t.max(0) >= 0).all() and (t.min(0) <= (x1 - x0, y1 - y0)).all(): penna.polygon([tuple(q) for q in t], fill=1, outline=1)
    nuovo = np.ones((y1 - y0, x1 - x0), bool); nuovo[r - y0, c - x0] = False; lontano, (i, j) = distance_transform_edt(nuovo, return_indices=True)
    vuoto = nuovo & ~np.array(pelle) & (lontano <= passi); a[y0:y1, x0:x1][vuoto] = a[y0:y1, x0:x1][i[vuoto], j[vuoto]]


def copia(img, pos, uv, voce):
    from scipy.spatial import cKDTree
    a = np.asarray(img).astype(np.float32).copy(); da = np.array(voce['da'], float); s = np.array(voce['scatola'], float)
    r, c, dove = punti(pos, uv, img.width, voce['scatola'], voce.get('verso'))
    fr, fc, fonte = punti(pos, uv, img.width, (s + da[:, None] + np.array([[-.03, .03]])).tolist(), voce.get('verso'))
    if not len(r) or not len(fr): raise SystemExit(f'ritocca: niente da copiare per {voce["scatola"]}')
    vicino = cKDTree(fonte).query(dove + da)[1]; p = peso(dove, voce['scatola'], voce.get('sfuma', .03))[:, None]
    a[r, c] = a[r, c] * (1 - p) + a[fr[vicino], fc[vicino]] * p; allarga(a, r, c, uv)
    return Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8)), len(r)


def vernicia(img, pos, uv, voce, tinta, glb):
    a = np.asarray(img).copy()
    r, c, _ = punti(*(triangoli(glb, voce['nodi']) if voce.get('nodi') else (pos, uv)), img.width, voce['scatola'], voce.get('verso'), voce.get('affusola'))
    if not len(r): raise SystemExit(f'ritocca: nessun punto nella scatola {voce["scatola"]}')
    if voce.get('al_posto_di'):
        k = np.abs(a[r, c].astype(int) - [int(voce['al_posto_di'][i:i + 2], 16) for i in (1, 3, 5)]).max(1) < 24; r, c = r[k], c[k]
        if not len(r): return img, 0          # già fatto
    a[r, c] = np.where(np.array(tinta) < 0, a[r, c], tinta)          # -1 = lascia com'è (l'ombra nella mappa orm)
    allarga(a, r, c, uv)
    return Image.fromarray(a.astype(np.uint8)), len(r)


def schiarisci(img, pos, uv, voce):
    """toglie le chiazze nere dell'ombra cotta (mappa orm, canale rosso): sotto «minimo» (0,85) non scende"""
    a = np.asarray(img).copy()
    r, c, _ = punti(pos, uv, img.width, voce['scatola'], voce.get('verso'), voce.get('affusola'))
    if not len(r): raise SystemExit(f'ritocca: nessun punto nella scatola {voce["scatola"]}')
    a[r, c, 0] = np.maximum(a[r, c, 0], round(voce.get('minimo', .85) * 255))
    allarga(a, r, c, uv)
    return Image.fromarray(a), len(r)


def tinta_di(voce, file):
    """il colore della voce nelle livree; nella mappa orm (ombra, ruvido, metallo) ruvido e niente metallo"""
    if file.stem.endswith('_normali'): return [128, 128, 255]
    if file.stem.endswith('_orm'): return [-1, round(voce.get('ruvido', .8) * 255), 0]
    return [int(voce['colore'][i:i + 2], 16) for i in (1, 3, 5)]


def liscia(via, nodi, angolo=35.0):
    """normali nuove per i nodi: ogni spigolo di faccia prende la media delle facce vicine che piegano meno di «angolo»"""
    from cruscotto import Glb
    g = Glb(via); fatti = 0
    for n in g.j['nodes']:
        if 'mesh' not in n or n['name'].split('_')[0] not in nodi: continue
        for p in g.j['meshes'][n['mesh']]['primitives']:
            a = p['attributes']; quali = g.dati[p['indices']].ravel().astype(int); P, U = g.dati[a['POSITION']][quali], g.dati[a['TEXCOORD_0']][quali]
            f = np.cross(P[1::3] - P[::3], P[2::3] - P[::3]); piena = np.linalg.norm(f, axis=1)[:, None]; verso = f / (piena + 1e-12)
            _, punto = np.unique(np.round(P, 4), axis=0, return_inverse=True); punto = punto.ravel(); ordine = np.argsort(punto, kind='stable')
            N = np.empty_like(P)
            for gruppo in np.split(ordine, np.flatnonzero(np.diff(punto[ordine])) + 1):
                t = gruppo // 3; vicine = verso[t] @ verso[t].T > np.cos(np.radians(angolo)); N[gruppo] = vicine @ f[t]
            storte = np.linalg.norm(N, axis=1) < 1e-12; N[storte] = verso[np.flatnonzero(storte) // 3]
            N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12
            tutto, indici = np.unique(np.concatenate([P, np.round(N, 4), U], 1).astype(np.float32), axis=0, return_inverse=True)
            a['POSITION'], a['NORMAL'], a['TEXCOORD_0'] = g.nuovo(tutto[:, :3], 'VEC3'), g.nuovo(tutto[:, 3:6], 'VEC3'), g.nuovo(tutto[:, 6:], 'VEC2')
            p['indices'] = g.nuovo(indici.ravel().astype(np.uint32 if len(tutto) > 65535 else np.uint16), 'SCALAR'); fatti += len(indici) // 3
    g.scrivi(via); return fatti


def _primitive(g, nodi):
    """(primitiva, spostamento del nodo) dei pezzi di vernice dei nodi"""
    for n in g.j['nodes']:
        if 'mesh' in n and n['name'].split('_')[0] in nodi:
            for p in g.j['meshes'][n['mesh']]['primitives']:
                if g.j['materials'][p.get('material', 0)]['name'] == 'vernice': yield p, np.array(n.get('translation', [0, 0, 0]), float)


def _rimetti(g, p, P, N, U, t):
    """scrive nella primitiva i vertici nuovi, una volta sola quelli uguali"""
    N = N / (np.linalg.norm(N, axis=1)[:, None] + 1e-12); q = np.concatenate([P, N, U], 1).astype(np.float32)[t.ravel()]
    q, i = np.unique(q, axis=0, return_inverse=True); a = p['attributes']
    a['POSITION'], a['NORMAL'], a['TEXCOORD_0'] = g.nuovo(q[:, :3], 'VEC3'), g.nuovo(q[:, 3:6], 'VEC3'), g.nuovo(q[:, 6:], 'VEC2')
    p['indices'] = g.nuovo(i.ravel().astype(np.uint32 if len(q) > 65535 else np.uint16), 'SCALAR')


def contorno(via, voce, passo=8.0, fascia=.3):
    """il bordo di una deriva sulla curva dei punti; torna di quanto si è spostato al massimo, in metri"""
    from cruscotto import Glb
    from scipy.interpolate import CubicSpline
    g = Glb(via); s = np.array(voce['scatola'], float); c = np.array(voce['centro'], float); da, a = voce['salta']; massimo = 0.0
    q = np.array(voce['punti'], float) - c; o = np.degrees(np.arctan2(q[:, 1], q[:, 0])) % 360; f = np.argsort(o); o, r = o[f], np.linalg.norm(q, axis=1)[f]
    curva = CubicSpline(np.append(o, o[0] + 360), np.append(r, r[0]), bc_type='periodic')
    gradi = lambda P: np.degrees(np.arctan2(P[:, 1] - c[1], P[:, 2] - c[0])) % 360
    raggio = lambda P: np.hypot(P[:, 1] - c[1], P[:, 2] - c[0])
    mio = lambda P, t: ((P[t] >= s[:, 0]) & (P[t] <= s[:, 1])).all((1, 2))
    pezzi = [(p, d, g.dati[p['attributes']['POSITION']].astype(float) + d, g.dati[p['indices']].reshape(-1, 3).astype(int)) for p, d in _primitive(g, voce['nodi'])]
    orli = np.zeros((len(pezzi), 720)); u = np.linspace(0, 1, 65)[:, None, None]
    for o, (_, _, P, t) in zip(orli, pezzi):
        k = t[mio(P, t)]; e = np.concatenate([k[:, [0, 1]], k[:, [1, 2]], k[:, [2, 0]]]); e = (P[e[:, 0]] * (1 - u) + P[e[:, 1]] * u).reshape(-1, 3)
        np.maximum.at(o, (gradi(e) * 2).astype(int) % 720, raggio(e))
    orli = np.where(orli > orli.max(0) * .93, orli, orli.max(0))        # la cerniera del timone sta molto più in dentro del bordo vero: non è un bordo
    fermo = lambda P: np.clip(np.minimum((da - gradi(P)) % 360, (gradi(P) - a) % 360) / 6, 0, 1) * (((gradi(P) - da) % 360) > (a - da) % 360)
    for ora, (p, d, P, t) in zip(orli, pezzi):
        if not mio(P, t).any(): continue
        pieni = np.flatnonzero(ora > curva(np.arange(720) / 2 + .25) * .85); com_e = lambda P: np.interp(gradi(P) * 2, pieni + .5, ora[pieni], period=720)      # dove c'è la fessura della cerniera il bordo si legge ai lati
        N, U = (g.dati[p['attributes'][k]].astype(float) for k in ('NORMAL', 'TEXCOORD_0'))
        while True:                                          # i lati lunghi del bordo in due, finché servono
            dentro = np.zeros(len(P), bool); dentro[t[mio(P, t)]] = True; orlo = dentro & (raggio(P) > com_e(P) * .93) & (fermo(P) > 0); g0 = gradi(P)
            lati = t[:, [[0, 1], [1, 2], [2, 0]]]; largo = np.abs((g0[lati[..., 0]] - g0[lati[..., 1]] + 180) % 360 - 180)
            tocca = orlo[lati].all(2) & (largo > passo)
            if not tocca.any(): break
            coppie, dove = np.unique(np.sort(lati[tocca], 1), axis=0, return_inverse=True); m = np.full(tocca.shape, -1); m[tocca] = len(P) + dove.ravel()
            P, N, U = (np.concatenate([x, (x[coppie[:, 0]] + x[coppie[:, 1]]) / 2]) for x in (P, N, U)); nuovi = [t[~tocca.any(1)]]
            for x, y in zip(t[tocca.any(1)], m[tocca.any(1)]):
                giro = [w for i in range(3) for w in ((x[i], y[i]) if y[i] >= 0 else (x[i],))]; i = next(i for i in range(3) if y[i] >= 0)
                j = giro.index(y[i]); giro = giro[j:] + giro[:j]; nuovi.append(np.array([[giro[0], giro[h], giro[h + 1]] for h in range(1, len(giro) - 1)]))
            t = np.concatenate(nuovi)
        r = raggio(P); ora_r = com_e(P); k = (curva(gradi(P)) / ora_r - 1) * np.clip((r / ora_r - 1 + fascia) / fascia, 0, 1) ** 2 * fermo(P) * dentro
        massimo = max(massimo, np.abs(k * r).max()); P[:, 1] += (P[:, 1] - c[1]) * k; P[:, 2] += (P[:, 2] - c[0]) * k
        _rimetti(g, p, P - d, N, U, t)
    g.scrivi(via); return massimo


def tondo(via, voce):
    """le pezze curve di rotondo.py sui pezzi chiusi nella scatola; torna di quanto sporgono al massimo, in metri"""
    import bpy
    from cruscotto import Glb
    from rotondo import arrotonda
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    g = Glb(via); s = np.array(voce['scatola'], float); massimo = 0.0
    for p, _ in list(_primitive(g, voce['nodi'])):
        at = p['attributes']; P, N, U = (g.dati[at[k]].astype(float) for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')); t = g.dati[p['indices']].reshape(-1, 3).astype(int)
        _, w = np.unique(np.round(P, 4), axis=0, return_inverse=True); w = w.ravel(); q = w[t]
        _, pezzo = connected_components(coo_matrix((np.ones(2 * len(q)), (q[:, :2].ravel(), q[:, 1:].ravel())), shape=(w.max() + 1,) * 2), False)
        fuori = np.unique(pezzo[w[((P < s[:, 0]) | (P > s[:, 1])).any(1)]]); suoi = ~np.isin(pezzo[q[:, 0]], fuori)
        if not suoi.any(): continue
        k = t[suoi]; m = bpy.data.meshes.new('t'); m.from_pydata(P[k.ravel()].tolist(), [], np.arange(k.size).reshape(-1, 3).tolist())
        m.uv_layers.new(name='uv').data.foreach_set('uv', U[k.ravel()].ravel()); m.normals_split_custom_set(N[k.ravel()].tolist()); o = bpy.data.objects.new('t', m)
        massimo = max(massimo, arrotonda(o, voce.get('livelli', 3), voce.get('fino', .03))); m = o.data
        n = len(m.loops); vi = np.empty(n, int); m.loops.foreach_get('vertex_index', vi); co = np.empty(len(m.vertices) * 3); m.vertices.foreach_get('co', co)
        no = np.empty(n * 3); m.corner_normals.foreach_get('vector', no); uv = np.empty(n * 2); m.uv_layers[0].data.foreach_get('uv', uv)
        base = len(P); P, N, U = np.concatenate([P, co.reshape(-1, 3)[vi]]), np.concatenate([N, no.reshape(-1, 3)]), np.concatenate([U, uv.reshape(-1, 2)])
        _rimetti(g, p, P, N, U, np.concatenate([t[~suoi], base + np.arange(n).reshape(-1, 3)]))
    g.scrivi(via); return massimo


def bordi(t):
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); u, quante = np.unique(e, axis=0, return_counts=True)
    return u[quante == 1]


def ventaglio(giro, q):
    """triangoli di un poligono quasi piatto con punti in fila sui lati: si taglia ogni volta l'orecchio meno sottile"""
    giro = list(giro); fuori = []
    n = sum(np.cross(q[giro[i]] - q[giro[0]], q[giro[(i + 1) % len(giro)]] - q[giro[0]]) for i in range(len(giro))); n = n / (np.linalg.norm(n) + 1e-15)

    def bonta(i):
        a, b, c = (q[giro[(i + k) % len(giro)]] for k in (-1, 0, 1)); area = np.cross(b - a, c - a) @ n
        return area / (max(np.linalg.norm(b - a), np.linalg.norm(c - b), np.linalg.norm(a - c)) ** 2 + 1e-15)
    while len(giro) > 3:
        i = max(range(len(giro)), key=bonta); fuori.append((giro[i - 1], giro[i], giro[(i + 1) % len(giro)])); giro.pop(i)
    return fuori + [tuple(giro)]


def cuci(via, nodi, presa=.0025):
    from cruscotto import Glb
    from scipy.spatial import cKDTree
    g = Glb(via); fatti = 0
    for nodo in g.j['nodes']:
        if 'mesh' not in nodo or nodo['name'].split('_')[0] not in nodi: continue
        p = g.j['meshes'][nodo['mesh']]['primitives'][0]; a = p['attributes']; quali = [a[k] for k in ('POSITION', 'NORMAL', 'TEXCOORD_0')]
        P, N, U = (g.dati[k].astype(float) for k in quali); I = g.dati[p['indices']].reshape(-1, 3).astype(int)
        _, primo, di = np.unique(np.round(P, 4), axis=0, return_index=True, return_inverse=True); di = di.ravel(); q = P[primo]; t = di[I]; b = bordi(t)
        # 1. i punti di bordo quasi uguali diventano lo stesso punto (non due punti della stessa faccia)
        orlo = np.unique(b); vicini = cKDTree(q[orlo]).query_pairs(presa, output_type='ndarray'); insieme = {tuple(sorted(x)) for f in t for x in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0]))}
        capo = np.arange(len(q))
        for x, y in vicini:
            x, y = orlo[x], orlo[y]
            if capo[x] == x and capo[y] == y and (min(x, y), max(x, y)) not in insieme: capo[max(x, y)] = min(x, y)
        t = capo[t]; di = capo[di]; P = q[di]; b = bordi(t); orlo = np.unique(b); albero = cKDTree(q[orlo])
        # 2. un punto che cade sul lato di un altro triangolo entra in quel lato
        su = {}
        for x, y in b:
            lungo = np.linalg.norm(q[y] - q[x])
            if lungo < .004: continue
            w = orlo[albero.query_ball_point((q[x] + q[y]) / 2, lungo / 2)]; d = (q[y] - q[x]) / lungo; s = (q[w] - q[x]) @ d
            ok = (np.linalg.norm(q[w] - q[x] - s[:, None] * d, axis=1) < presa) & (s > .0015) & (s < lungo - .0015); ordine = np.argsort(s[ok])
            if ok.any(): su[(x, y)] = [(w[ok][k], s[ok][k] / lungo) for k in ordine]
        nuovi, nI = [], []; base = len(P)
        for f in range(len(I)):
            giro, luogo = [], []
            for k in range(3):
                i, j = I[f, k], I[f, (k + 1) % 3]; x, y = di[i], di[j]; giro.append(i); luogo.append(q[x])
                dritto = (x, y) in su; lista = su.get((x, y)) or [(w, 1 - h) for w, h in reversed(su.get((y, x), []))]
                for w, h in lista:
                    if w in di[I[f]]: continue
                    giro.append(base + len(nuovi)); luogo.append(q[w]); nuovi.append((q[w], N[i] * (1 - h) + N[j] * h, U[i] * (1 - h) + U[j] * h))
            if len(giro) == 3: nI.append(giro); continue
            fatti += 1; nI += [[giro[x] for x in tri] for tri in ventaglio(range(len(giro)), np.array(luogo))]
        if nuovi: P, N, U = (np.concatenate([x, np.array([z[k] for z in nuovi])]) for k, x in enumerate((P, N, U)))
        N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12; nI = np.array(nI); w = np.concatenate([di, np.arange(len(P) - base) + len(q)])[nI]
        nI = nI[(w[:, 0] != w[:, 1]) & (w[:, 1] != w[:, 2]) & (w[:, 2] != w[:, 0])]
        a['POSITION'], a['NORMAL'], a['TEXCOORD_0'] = (g.nuovo(x.astype(np.float32), t_) for x, t_ in ((P, 'VEC3'), (N, 'VEC3'), (U, 'VEC2')))
        p['indices'] = g.nuovo(nI.ravel().astype(np.uint32 if len(P) > 65535 else np.uint16), 'SCALAR')
        print(f"  {nodo['name']}: bordi aperti {np.linalg.norm(q[b[:, 0]] - q[b[:, 1]], axis=1).sum():.1f} m, facce {len(I)} -> {len(nI)}")
    g.scrivi(via); return fatti


def fondo(via, voce, nero):
    """nero: il punto della texture (u, v) da cui prendere il colore"""
    from cruscotto import Glb
    g = Glb(via); nodo = next(n for n in g.j['nodes'] if n['name'] == 'Corpo'); p = g.j['meshes'][nodo['mesh']]['primitives'][0]; a = p['attributes']
    P = g.dati[a['POSITION']]; I = g.dati[p['indices']].reshape(-1, 3); quanti = voce.get('spicchi', 16); cx, cy = voce['centro']; giri = []
    for z in voce['sezioni']:
        lama = P[np.abs(P[:, 2] - z) < .12]; ang = np.arctan2(lama[:, 1] - cy, lama[:, 0] - cx); r = np.hypot(lama[:, 0] - cx, lama[:, 1] - cy); via_ = []
        for k in range(quanti):
            t = 2 * np.pi * k / quanti; d = np.abs((ang - t + np.pi) % (2 * np.pi) - np.pi) < np.pi / quanti; raggio = np.percentile(r[d], voce.get('quale', 80)) - voce.get('dentro', .015)
            via_.append((cx + raggio * np.cos(t), cy + raggio * np.sin(t), z))
        giri.append(via_)
    V = np.array(giri[0] + giri[1] + [(cx, cy, voce['sezioni'][1])], np.float32); F = []
    if (np.linalg.norm(P - V[-1], axis=1) < 1e-4).any(): return 0          # c'è già
    for k in range(quanti):
        l = (k + 1) % quanti; F += [(k, l, quanti + l), (k, quanti + l, quanti + k), (2 * quanti, quanti + k, quanti + l)]
    F = np.array(F); c = V[F].mean(1); n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); dentro = np.array([cx, cy, voce['sezioni'][0]]) - c
    F[(n * dentro).sum(1) < 0] = F[(n * dentro).sum(1) < 0][:, ::-1]; n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); n /= np.linalg.norm(n, axis=1)[:, None]
    aggiungi(g, p, V[F], np.repeat(n, 3, 0), nero); g.scrivi(via); return len(F)


def aggiungi(g, p, tri, n, dove):
    """facce nuove in fondo a un pezzo, tutte del colore che la texture ha nel punto «dove»"""
    a = p['attributes']; P = g.dati[a['POSITION']]; I = g.dati[p['indices']].ravel(); q = len(tri) * 3; angoli = np.tile([[0, 0], [2e-4, 0], [0, 2e-4]], (len(tri), 1))
    for nome, x, tipo in (('POSITION', tri.reshape(-1, 3), 'VEC3'), ('NORMAL', n, 'VEC3'), ('TEXCOORD_0', np.asarray(dove) + angoli, 'VEC2')):
        a[nome] = g.nuovo(np.concatenate([g.dati[a[nome]], x]).astype(np.float32), tipo)
    p['indices'] = g.nuovo(np.concatenate([I.astype(np.uint32), len(P) + np.arange(q)]).astype(np.uint32 if len(P) + q > 65535 else np.uint16), 'SCALAR')


def tappo(via, voce, img):
    """img: il colore della livrea di partenza, per prendere il punto della pelle più simile a quella intorno al buco"""
    from cruscotto import Glb
    g = Glb(via); nodo = next(n for n in g.j['nodes'] if n['name'] == 'Corpo'); p = g.j['meshes'][nodo['mesh']]['primitives'][0]; a = p['attributes']
    T = g.dati[p['indices']].reshape(-1, 3).astype(int); P = g.dati[a['POSITION']][T].astype(float); UV = g.dati[a['TEXCOORD_0']][T].mean(1); c = P.mean(1)
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); area = np.linalg.norm(n, axis=1); n /= area[:, None] + 1e-12
    (x0, x1), (y0, y1), (z0, z1) = voce['scatola']; m = voce.get('margine', .12)
    vicino = (c[:, 0] > x0 - m) & (c[:, 0] < x1 + m) & (c[:, 1] > y0) & (c[:, 1] < y1) & (c[:, 2] > z0 - m) & (c[:, 2] < z1 + m) & (n[:, 1] < -.7)
    q = P[vicino].reshape(-1, 3); base = lambda x, z: np.stack([np.ones_like(x), x, z, x * x, x * z, z * z], -1)
    for _ in range(4):
        k = np.linalg.lstsq(base(q[:, 0], q[:, 2]), q[:, 1], rcond=None)[0]; q = q[np.abs(base(q[:, 0], q[:, 2]) @ k - q[:, 1]) < .012]      # solo la pelle: via il fondo del vano
    X, Z = np.meshgrid(np.linspace(x0, x1, 7), np.linspace(z0, z1, 7)); V = np.stack([X.ravel(), base(X.ravel(), Z.ravel()) @ k + voce.get('dentro', .004), Z.ravel()], 1)
    if (np.abs(P.reshape(-1, 3) - V[24]) < (1e-4, .01, 1e-4)).all(1).any(): return 0          # c'è già
    N = -np.stack([-(k[1] + 2 * k[3] * V[:, 0] + k[4] * V[:, 2]), np.ones(len(V)), -(k[2] + k[4] * V[:, 0] + 2 * k[5] * V[:, 2])], 1); N /= np.linalg.norm(N, axis=1)[:, None]
    F = np.array([f for r in range(6) for s in range(6) for i in [r * 7 + s] for f in ((i, i + 1, i + 8), (i, i + 8, i + 7))])
    gira = (np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])[:, 1] > 0); F[gira] = F[gira][:, ::-1]
    s = np.flatnonzero(vicino & (np.abs(base(c[:, 0], c[:, 2]) @ k - c[:, 1]) < .012)); px = np.asarray(img)[(UV[s, 1] * img.height).astype(int) % img.height, (UV[s, 0] * img.width).astype(int) % img.width].astype(float)
    aggiungi(g, p, V[F], N[F].reshape(-1, 3), UV[s[np.abs(px - np.median(px, 0)).sum(1).argmin()]]); g.scrivi(via); return len(F)


def voci(ricetta, fai):
    for v in ricetta.get('ritocchi_pelle', []):
        if v['fai'] != fai: continue
        yield v
        if v.get('specchio'):
            (x0, x1), y, z = v['scatola']; dx, dy, dz = v.get('verso') or [0, 0, 0]
            yield {**v, 'scatola': [[-x1, -x0], y, z], 'verso': [-dx, dy, dz] if v.get('verso') else None}


def salva(img, file, esatta):
    """come prepara_aereo.salva: stessa compressione, copia da telefono compresa"""
    q = 95 if file.stem.endswith('normali') else 92
    img.save(file, **({'lossless': True, 'quality': 40, 'method': 3} if esatta else {'quality': q, 'method': 4}))
    piccola = file.with_name(file.stem + '_telefono.webp')
    if piccola.exists():
        lato = Image.open(piccola).width; img.resize((lato, lato), Image.LANCZOS).save(piccola, quality=q, method=4)


def conta(glb, scheda):
    """i triangoli da vicino scritti nella scheda seguono le facce aggiunte qui"""
    from cruscotto import Glb
    g = Glb(glb); n = sum(len(g.dati[p['indices']]) for nodo in g.j['nodes'] if 'mesh' in nodo for p in g.j['meshes'][nodo['mesh']]['primitives']) // 3
    t = scheda.read_text(); scheda.write_text(re.sub(r'("vicino": )\d+', rf'\g<1>{n}', t, count=1)); print(f'{scheda.name}: {n} triangoli')


if __name__ == '__main__':
    cartella, ricetta = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text())
    nome = ricetta['id']; pos, uv = triangoli(cartella / f'{nome}.glb')
    for v in ricetta.get('ritocchi_pelle', []):
        glb = cartella / f'{nome}.glb'
        if v['fai'] == 'liscia': print(f"{nome}.glb: liscia {liscia(glb, v['nodi'], v.get('angolo', 35))} facce")
        if v['fai'] == 'cuci': print(f"{nome}.glb: cucite {cuci(glb, v['nodi'], v.get('presa', .0025))} facce")
        for fai, f in (('contorno', contorno), ('tondo', tondo)):
            for w in voci({'ritocchi_pelle': [v]}, fai): print(f"{nome}.glb: {fai}, fino a {f(glb, w) * 1000:.0f} mm")
        for w in voci({'ritocchi_pelle': [v]}, 'tappo'): print(f"{nome}.glb: tappo, {tappo(glb, w, Image.open(cartella / f'{nome}_colore.webp').convert('RGB'))} facce")
        if v['fai'] == 'fondo': print(f"{nome}.glb: fondo, {fondo(glb, v, v['nero'])} facce")
    conta(cartella / f'{nome}.glb', cartella / 'scheda.json')
    livree = [f for f in sorted(cartella.glob(f'{nome}*_colore.webp')) if 'lontano' not in f.name]
    for fai, file in [('spiana', [cartella / f'{nome}_normali.webp']), ('copia', livree), ('vernicia', [*livree, cartella / f'{nome}_orm.webp', cartella / f'{nome}_normali.webp'])]:
        for f in file:
            suoi = [v for v in voci(ricetta, fai) if (v.get('rilievo') is False or fai != 'vernicia' or not f.stem.endswith('_normali')) and not (v.get('al_posto_di') and f.stem.endswith('_orm'))]
            if not suoi: continue
            img = Image.open(f).convert('RGB')
            for v in suoi:
                img, n = vernicia(img, pos, uv, v, tinta_di(v, f), cartella / f'{nome}.glb') if fai == 'vernicia' else (spiana if fai == 'spiana' else copia)(img, pos, uv, v)
                print(f'{f.name}: {fai} {n} punti')
            salva(img, f, f.stem.endswith('_normali') and ricetta.get('normali_esatte'))
    for v in voci(ricetta, 'schiarisci'):                 # per ultimo: vale sulla mappa orm, anche dopo «vernicia»
        f = cartella / f'{nome}_orm.webp'; img, n = schiarisci(Image.open(f).convert('RGB'), pos, uv, v)
        print(f'{f.name}: schiarisci {n} punti'); salva(img, f, False)
