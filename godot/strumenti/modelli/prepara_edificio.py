"""Dall'originale Meshy all'edificio del gioco: misure vere, tinte, la copia da lontano e la rovina dopo le bombe.

  python prepara_edificio.py ricette/hangar_idrovolanti.json --originale file.glb [--passo forma|cuoci|dipingi|esporta]

La rovina nasce dallo stesso modello: il tetto si apre attorno ai colpi, ne restano le travi (strisce del tetto vero), i pezzi caduti
sono pezzi del tetto posati a terra, i muri si spezzano. Il bordo di ogni taglio è tirato verso l'interno quanto è spesso il muro.
"""
import argparse
import json
import os
import sys

import bpy  # prima di bmesh e mathutils: stanno dentro bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as B  # noqa: E402
import rovina as R  # noqa: E402
from consegna import consegna  # noqa: E402

QUI = os.path.dirname(os.path.abspath(__file__))
MEZZI = os.path.normpath(os.path.join(QUI, '..', '..', 'mezzi'))
CARTELLE = {'edificio': 'edifici', 'terra': 'terra', 'nave': 'navi', 'ordigno': 'ordigni'}


def argomenti():
    a = argparse.ArgumentParser()
    a.add_argument('ricetta')
    a.add_argument('--originale', required=True)
    a.add_argument('--altri', nargs='*', default=[], help='gli altri originali di «unisci»: nome=file.glb')
    a.add_argument('--lavoro', default='/tmp/modelli')
    a.add_argument('--passo', default='forma')
    a.add_argument('--fino', default='esporta')
    a.add_argument('--prova', action='store_true', help='texture piccole, per guardare in fretta')
    return a.parse_args()


# ------------------------------------------------------------------ 1. forma

def in_scatola(p, s):
    """i punti dentro una scatola {"x": [a, b], "y": …, "z": …, "raggio": dal centro in pianta}; un asse che manca vale tutto"""
    dentro = np.ones(len(p), bool)
    for k, asse in enumerate('xyz'):
        if asse in s:
            dentro &= (p[:, k] >= s[asse][0]) & (p[:, k] <= s[asse][1])
    if 'raggio' in s:
        q = np.hypot(p[:, 0], p[:, 1])
        dentro &= (q >= s['raggio'][0]) & (q <= s['raggio'][1])
    return dentro


def spacca(m, s):
    """la maglia divisa da una scatola (dentro, fuori): i triangoli a cavallo si tagliano netti sulle sue facce"""
    lati = [(k, verso, verso * s[asse][verso > 0]) for k, asse in enumerate('xyz') if asse in s for verso in (-1, 1)]
    q = m.v[m.t]
    dentro, fuori = np.ones(len(m.t), bool), np.zeros(len(m.t), bool)
    for k, verso, d in lati:
        dentro &= (q[:, :, k] * verso).max(1) <= d
        fuori |= (q[:, :, k] * verso).min(1) >= d
    pd, pf = R.Pezzi(), R.Pezzi()
    for i in np.where(~dentro & ~fuori)[0]:
        p = [[*m.v[m.t[i, j]], *m.uv[i, j]] for j in range(3)]
        for k, verso, d in lati:
            v = np.eye(3)[k] * verso
            oltre, seg = R.taglia(p, [None] * len(p), -v, -d, None)
            if oltre:
                pf.metti(oltre, seg, v, 0, lambda s: False)
            p, _ = R.taglia(p, [None] * len(p), v, d, None)
            if not p:
                break
        if p:
            pd.metti(p, [None] * len(p), v, 0, lambda s: False)

    def con(maschera, pz):
        intere = m.prendi(maschera)
        return R.unisci([intere, pz.maglia()]) if pz.t else intere
    return con(dentro, pd), con(fuori & ~dentro, pf)


def copia(m, s):
    """un tratto dell'originale messo dove serve, al posto di ciò che c'era: un muro pulito sopra uno rovinato dagli oggetti fusi.
    «specchio»: [asse, piano] lo riflette; «giro» lo ruota in pianta (gradi) attorno al suo centro e «porta» lo sposta"""
    nuovo = spacca(m, s['scatola'])[0]

    def muovi(p):
        p = p.copy()
        if 'specchio' in s:
            k = 'xyz'.index(s['specchio'][0])
            p[:, k] = 2 * s['specchio'][1] - p[:, k]
        else:
            g = np.radians(s.get('giro', 0))
            o = np.array([np.mean(s['scatola'][q]) if q in s['scatola'] else 0 for q in 'xy'])
            p[:, :2] = (p[:, :2] - o) @ np.array([[np.cos(g), np.sin(g)], [-np.sin(g), np.cos(g)]]) + o
            p += s.get('porta', [0, 0, 0])
        return p
    nuovo.v = muovi(nuovo.v)
    if 'specchio' in s:                                          # riflesso: i triangoli si rigirano
        nuovo.t, nuovo.uv = nuovo.t[:, ::-1], nuovo.uv[:, ::-1]
    # se non è detto altro, via quello che sta dove arriva la copia: la scatola di partenza mossa allo stesso modo
    q = muovi(np.array([[x, y, 0] for x in s['scatola'].get('x', [-1e9, 1e9]) for y in s['scatola'].get('y', [-1e9, 1e9])], float))
    arrivo = dict(s['scatola'], x=[q[:, 0].min(), q[:, 0].max()], y=[q[:, 1].min(), q[:, 1].max()])
    return R.unisci([spacca(m, s.get('via', arrivo))[1], nuovo])


def ripeti(m, s):
    """allunga l'edificio senza stirarlo: il tratto da «da» ad «a» (muri e tetto veri) si ripete «volte» volte in più"""
    k = 'xyz'.index(s['asse'])
    lungo = s['a'] - s['da']
    prima, coda = spacca(m, {s['asse']: [-1e9, s['a']]})
    parti = [prima]
    for n in range(1, s['volte'] + 1):
        c = spacca(m, {s['asse']: [s['da'] - .001, s['a'] + .001]})[0]   # un filo di sovrapposizione: niente fessure
        c.v[:, k] += n * lungo
        parti.append(c)
    coda.v[:, k] += s['volte'] * lungo
    return R.unisci(parti + [coda])


def ritaglia(m, s):
    """taglia alla quota s["sopra"] i triangoli che hanno il centro nella scatola: un cartello se ne va senza mordere il muro sotto"""
    qui = in_scatola(m.centri(), s)
    su = R.Pezzi()
    for t, uv in zip(m.t[qui], m.uv[qui]):
        p, segni = R.taglia([[*m.v[k], *w] for k, w in zip(t, uv)], [None] * 3, (0, 0, 1), s['sopra'], None)
        if p:
            if 'orlo' in s:                                      # il bordo del taglio rientra, così non resta una fessura
                p = [[v[0], np.sign(v[1]) * s['orlo'], *v[2:]] if abs(v[2] - s['sopra']) < 1e-6 else v for v in p]
            su.metti(p, segni, (0, 0, 1), 0, lambda q: False)
    resto = m.prendi(~qui)
    return R.unisci([resto, su.maglia()]) if su.t else resto


def raddrizza(m, r):
    """dal file di Meshy ai metri veri: x destra, y avanti (l'ingresso), z alto, zero a terra al centro della pianta"""
    o, assi = r['origine'], {'x': 0, 'y': 1, 'z': 2}
    base = np.zeros((3, 3))
    for riga, nome in enumerate((o['destra'], o['avanti'], o['alto'])):
        base[riga, assi[nome[-1]]] = -1 if nome[0] == '-' else 1
    gira = np.linalg.det(base) < 0
    m = B.Maglia(m.v @ base.T, m.t[:, ::-1] if gira else m.t, m.uv[:, ::-1] if gira else m.uv)
    if 'impenna' in o:                                           # gradi: un aereo fermo sta seduto sulla coda, l'originale è in linea di volo
        g = np.radians(o['impenna'])
        m.v = m.v @ np.array([[1, 0, 0], [0, np.cos(g), np.sin(g)], [0, -np.sin(g), np.cos(g)]])
    if 'ritaglio' in o:                                          # solo i pezzi che stanno per intero in una scatola: un siluro sotto il suo aereo
        p = m.pezzi()
        fuori = np.bincount(p, (~in_scatola(m.v[m.t].reshape(-1, 3), o['ritaglio'])).reshape(-1, 3).any(1)) > 0
        m = m.prendi(~fuori[p])
    if o.get('dritto'):                                          # un palo che pende: ogni quota torna sopra al piede
        for k in (0, 1):
            m.v[:, k] -= np.polyval(np.polyfit(m.v[:, 2], m.v[:, k], 1), m.v[:, 2])
    if 'pezzi' in o:                                             # solo i pezzi staccati più grandi: via casse, carri, bandiere
        p = m.pezzi()
        m = m.prendi(np.isin(p, np.argsort(-np.bincount(p))[:o['pezzi']]))
    for s in o.get('togli', []):                                 # misure dell'originale, già girato
        via, m = spacca(m, s)
        for t in s.get('salvo', []):                             # quello che dentro la scatola resta (i pali di una tettoia)
            tenuto, via = spacca(via, t)
            m = R.unisci([m, tenuto])
        if o.get('tappa') == 'ogni':                             # un taglio per volta: ogni orlo è piano e si chiude dritto
            m = tappa(m, True)
    if o.get('tappa') is True or o.get('tappa') == 1:            # i buchi lasciati da «togli» si chiudono: l'originale era chiuso
        m = tappa(m)
    for s in o.get('copia', []):                                 # nell'ordine: ognuna vede le precedenti
        m = copia(m, s)
    for s in o.get('ripeti', []):
        m = ripeti(m, s)
    for s in o.get('ritaglia', []):                              # via tutto ciò che nella scatola sta sopra «sopra», con un taglio netto
        m = ritaglia(m, s)
    for s in o.get('ridimensiona', []):                          # un pezzo fuori scala (un'arma troppo grande per la sua piazzola)
        pezzo, m = spacca(m, s['scatola'])
        pezzo.v = (pezzo.v - s['attorno']) * s['scala'] + s['attorno']
        m = R.unisci([m, pezzo])
    if o.get('tappa') == 'dopo':                                 # anche i tagli delle copie: per fondere tutto in una pelle serve chiuso
        m = tappa(m)
    a, b = m.v.min(0), m.v.max(0)
    # «misure» porta l'originale a quelle vere asse per asse; «scala» (metri per unità) lo ingrandisce senza deformarlo
    k = np.full(3, r['scala']) if 'scala' in r else [r['misure'][q] for q in ('larghezza', 'lunghezza', 'altezza')] / (b - a)
    m.v = (m.v - [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, a[2]]) * k
    for s in r.get('accorcia', []):                              # toglie un tratto in altezza: una torre troppo alta
        z = m.v[:, 2]
        m.v[:, 2] = np.where(z > s['a'], z - (s['a'] - s['da']), np.minimum(z, s['da']))
    if 'quota' in r:                                             # non poggia a terra: a che altezza sta il suo punto più basso
        m.v[:, 2] += r['quota']
        return m
    return m if 'voxel' in r else senza_fondo(m, r)


def tappa(m, unita=False):
    """chiude i buchi con la tinta dell'orlo; «unita»: una tinta sola per tutto il tappo (un tetto piano)"""
    o = m.crea('tappa')
    B.applica(o, 'WELD', merge_threshold=1e-6)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    orli = [e for e in bm.edges if e.is_boundary]
    f = bmesh.ops.holes_fill(bm, edges=orli, sides=0)['faces']
    uv = bm.loops.layers.uv.active
    for x in f:                                                  # la tinta è quella dell'orlo
        for q in x.loops:
            vicini = [k for k in q.vert.link_loops if k.face not in f]
            q[uv].uv = vicini[0][uv].uv if vicini else (0, 0)
        if unita:
            tinta = x.loops[0][uv].uv.copy()
            for q in x.loops:
                q[uv].uv = tinta
    bmesh.ops.triangulate(bm, faces=f)
    bm.to_mesh(o.data)
    bm.free()
    q = B.leggi(o)
    bpy.data.objects.remove(o)
    B.di('tappati', len(f), 'buchi')
    return q


def senza_fondo(m, r):
    """il fondo appoggiato a terra non si vede mai"""
    n, _ = m.normali()
    return m.prendi(~((n[:, 2] < -.9) & (m.centri()[:, 2] < r.get('fondo', .15))))


def pelle(m, r, passo, quanti, nome, briciole=0, gonfia=0):
    """reti, sacchi, tavole: prima si fondono in una pelle sola a «passo» metri, poi si riduce. Vuole l'originale ancora chiuso.
    «gonfia» (metri) ingrossa prima ogni lastra dalle due parti: una lamiera più sottile del passo si bucherebbe"""
    o = m.crea('pelle')
    if gonfia:
        B.applica(o, 'WELD', merge_threshold=1e-5)
        B.applica(o, 'DISPLACE', strength=gonfia, mid_level=0)
    B.applica(o, 'REMESH', mode='VOXEL', voxel_size=passo)
    q = senza_fondo(B.leggi(o), r)
    bpy.data.objects.remove(o)
    from prepara_nave import grandi_pezzi
    if briciole:                                                 # via i pezzi staccati più piccoli di così, prima e dopo aver ridotto
        q = q.prendi(grandi_pezzi(q, briciole))
    o = q.crea(nome, B.materiale(nome))
    B.riduci(o, quanti)
    if briciole:
        q = B.leggi(o)
        bpy.data.objects.remove(o)
        o = q.prendi(grandi_pezzi(q, briciole)).crea(nome, B.materiale(nome))
    return o


def posa(m, p):
    """la maglia messa in un posto: [x, y, z, giro in pianta (gradi), quanto è inclinata (gradi), ingrandimento]; dopo il giro non serve altro"""
    x, y, z, giro, piega, k = [*p, *[0, 0, 0, 0, 0, 1][len(p):]]
    t = Matrix.Translation((x, y, z)) @ Matrix.Rotation(np.radians(giro), 4, 'Z') @ Matrix.Rotation(np.radians(piega), 4, 'X') @ Matrix.Scale(k, 4)
    t = np.array(t)
    return B.Maglia(m.v @ t[:3, :3].T + t[:3, 3], m.t, m.uv)


def leggera(m, quanti):
    """la stessa maglia ridotta a «quanti» triangoli"""
    o = m.crea('leggera')
    if len(m.t) > quanti:
        B.riduci(o, quanti, 1e-5)
        m = B.leggi(o)
        bpy.data.objects.remove(o)
        o = m.crea('leggera')                                    # Blender, creandola, butta i triangoli doppi e quelli nulli
    q = B.leggi(o)
    bpy.data.objects.remove(o)
    return q


def involucro(m, da=-1e9, a=1e9):
    """il guscio convesso dei punti fra due quote: da lontano una piazzola di sacchi è questo, con sopra la sua immagine"""
    bm = bmesh.new()
    for p in m.v[(m.v[:, 2] >= da) & (m.v[:, 2] <= a)]:
        bm.verts.new(p)
    q = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({x for x in (*q['geom_interior'], *q['geom_unused']) if isinstance(x, bmesh.types.BMVert)}), context='VERTS')
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    v = np.array([x.co for x in bm.verts])
    t = np.array([[x.index for x in f.verts] for f in bm.faces])
    bm.free()
    q = B.Maglia(v, t, np.zeros((len(t), 3, 2)))
    n, _ = q.normali()                                           # tutte le facce guardano in fuori
    dentro = ((q.centri() - v.mean(0)) * n).sum(1) < 0
    q.t[dentro] = q.t[dentro][:, ::-1]
    return q


def di_involucri(m, scatole):
    """la copia lontana fatta di gusci convessi, uno per scatola (la casa, la tettoia, la merce davanti): forme piene e nette con
    pochissimi triangoli. Con «pezzi» ogni cosa staccata nella scatola ha il suo guscio (i tiranti di un traliccio)"""
    fuori = []
    for s in scatole:
        if s.get('pezzi'):
            q = m.prendi(in_scatola(m.centri(), s))
            p = q.pezzi()
            parti = [q.prendi(p == k) for k in np.where(np.bincount(p) >= s['pezzi'])[0]]
        else:
            parti = [m]
        for x in parti:
            v = x.v if s.get('pezzi') else x.v[in_scatola(x.v, s)]
            fuori.append(leggera(involucro(B.Maglia(v, None)), s['triangoli']))
    return R.unisci(fuori)


def chiusa(m, passo):
    """la pelle chiusa di un pezzo fatto di tante cose (un recinto di sacchi): la forma leggera («pelle», metri) parte da qui"""
    o = m.crea('chiusa')
    B.applica(o, 'REMESH', mode='VOXEL', voxel_size=passo)
    q = B.leggi(o)
    bpy.data.objects.remove(o)
    q.uv = np.zeros((len(q.t), 3, 2))
    q.v[:, 2] = np.maximum(q.v[:, 2], q.v[:, 2].min() + .06)     # il primo corso si schiaccia a terra: niente buchi sotto
    return q


def sorgente(nome, mat, r):
    """il materiale da cui si cuoce: l'immagine dell'originale, con «normali_sorgente» anche le sue normali, con «fessure» (metri)
    l'ombra negli incavi dell'originale"""
    return B.materiale_emette(nome, img=B.immagine_colore(mat), normali=B.immagine_normali(mat) if r.get('normali_sorgente') else None,
                              fessure=r.get('fessure', 0.0))


def lontana(m, q):
    """la copia lontana di un pezzo di «unisci»"""
    if 'involucri_lontano' in q:
        return di_involucri(m, q['involucri_lontano'])
    return leggera(involucro(m), q['lontano'])


def composto(r, a, m, em):
    """più originali in un modello solo («unisci»): sacchi di sabbia e casse, una casa e il suo traliccio. Ogni pezzo ha la sua
    riduzione e i suoi posti, e resta un oggetto a parte finché serve («gruppi»: da lontano, un guscio solo ogni tanti posti). Torna Vicino, Lontano e la base della rovina, da srotolare"""
    file = dict(x.split('=', 1) for x in a.altri)
    T = r['triangoli']
    lm = posa(lontana(m, {'lontano': T['lontano'], **r}), r.get('posto', []))
    m = posa(m, r.get('posto', []))
    primo = chiusa(m, r['pelle']) if 'pelle' in r else m
    vicino, lontano, alti, cadono = [leggera(primo, T['vicino'])], [lm], [(m, em)], [None]
    if r.get('primo_intero'):
        cadono[0] = (r.get('posto', []), r.get('posto', []))
    letti = {}
    for q in r['unisci']:
        if q['nome'] not in letti:
            g, mat = B.importa(file[q['nome']])
            letti[q['nome']] = g, sorgente(q['nome'], mat, {**r, **q})
        g, e = letti[q['nome']]
        p = raddrizza(g, q)
        h = base = leggera(p, q.get('alto', 40000))
        if 'involucri' in q:                                     # casse: listelli e maniglie li dà l'immagine, la forma è il loro involucro
            base = R.unisci([involucro(h, *z) for z in q['involucri']])
        if 'pelle' in q:
            base = chiusa(h, q['pelle'])
        v, l = leggera(base, q['vicino']), lontana(h, q)
        for k, posto in enumerate(q['posti']):
            vicino.append(posa(v, posto))
            if 'gruppi' not in q:
                lontano.append(posa(l, posto))
            alti.append((posa(h, posto), e))
            cadono.append((posto, q['posti_rovina'][k]) if 'posti_rovina' in q else None)
        da = 0
        for quanti in q.get('gruppi', []):                       # duecento fusti da lontano sono pochi blocchi: un guscio ogni «quanti» posti
            lontano.append(leggera(involucro(R.unisci(vicino[len(vicino) - len(q['posti']) + da:][:quanti])), q['lontano']))
            da += quanti
        B.di(q['nome'], len(q['posti']), 'x', len(v.t), 'triangoli,', np.ptp(p.v, axis=0).round(2))
    tutto = np.concatenate([x.v for x in vicino])
    via = np.array([*(-(tutto.min(0) + tutto.max(0))[:2] / 2), 0])  # il centro della pianta è quello di tutto l'insieme
    for x in [*vicino, *lontano, *(h for h, _ in alti)]:
        x.v = x.v + via
    for k, e in enumerate({e.name: e for _, e in alti}.values()):  # un oggetto per immagine: la cottura li ripassa tutti ogni volta
        R.unisci([h for h, x in alti if x == e]).crea(f'Vicino_alto{k or ""}', e)
    R.unisci(lontano).crea('Lontano', B.materiale('Lontano'))
    o = R.unisci(vicino).crea('Vicino', B.materiale('Vicino'))
    di_chi = np.repeat(np.arange(len(vicino)), [len(x.t) for x in vicino])
    if len(o.data.polygons) != len(di_chi):
        raise SystemExit('un pezzo ha triangoli doppi o nulli: non so più di chi sono')
    return o, di_chi, cadono, via


def rovina_composta(r, o, di_chi, cadono, via):
    """i pezzi che cadono interi (un traliccio) si stendono dove dice la ricetta; tutto il resto brucia insieme"""
    m = B.leggi(o)
    interi = [k for k, c in enumerate(cadono) if c]
    q = [R.fai(leggera(m.prendi(~np.isin(di_chi, interi)), r['triangoli']['rovina_base']), r['rovina'], spacca)]
    for k in interi:
        x = m.prendi(di_chi == k)
        (px, py, pz, giro, piega, s), fine = [*cadono[k][0], *[0, 0, 0, 0, 0, 1][len(cadono[k][0]):]], cadono[k][1]
        x.v = x.v - via - (px, py, pz)
        t = np.array(Matrix.Rotation(np.radians(giro), 3, 'Z') @ Matrix.Rotation(np.radians(piega), 3, 'X') @ Matrix.Scale(s, 3))
        x.v = x.v @ np.linalg.inv(t).T
        x = spacca(posa(x, fine), {'z': [-.3, 1e9]})[0]          # steso a terra, non sotto
        x.v = x.v + via
        q.append(x)
    return R.unisci(q)


def visibili(o, soglia=2, alzate=(4, 14, 28, 50, 80), maschera=False, pesi=((1 / 3, 1 / 3, 1 / 3),)):
    """le facce che si vedono da fuori, dall'aria (o dalle «alzate» date, in gradi): le altre in lontananza sono solo peso.
    Con «maschera» torna quali triangoli si vedono, invece della maglia; «pesi» sono i punti di ogni triangolo da cui si guarda"""
    m = B.leggi(o)
    dg = bpy.context.evaluated_depsgraph_get()
    from mathutils.bvhtree import BVHTree
    bvh = BVHTree.FromObject(o, dg)
    n, _ = m.normali()
    punti = np.einsum('pk,tkx->tpx', np.array(pesi), m.v[m.t])
    versi = [Vector((np.sin(az) * np.cos(al), np.cos(az) * np.cos(al), np.sin(al)))
             for al in np.radians(alzate) for az in np.radians(np.arange(0, 360, 24) + al * 400)]
    si = np.zeros(len(m.t), bool)
    for i in range(len(m.t)):
        nn = Vector(n[i])
        for c in punti[i]:
            liberi = 0
            for w in versi:
                if w.dot(nn) > .05 and bvh.ray_cast(Vector(c) + nn * .02, w)[0] is None:
                    liberi += 1
                    if liberi >= soglia:
                        si[i] = True
                        break
            if si[i]:
                break
    return si if maschera else m.prendi(si)


def nella_scatola(vicino, scatola):
    """porta il modello esattamente nella scatola che aveva («scatola_fissa», come in scheda.json, coordinate del gioco): chi è
    colpito e chi no non cambia quando si cambia il disegno. La stessa trasformazione vale per tutte le sue copie"""
    bpy.context.view_layer.update()
    (x0, y0, z0), (x1, y1, z1) = scatola
    lo, hi = np.array([x0, -z1, y0]), np.array([x1, -z0, y1])
    m = B.leggi(vicino)
    a, b = m.v.min(0), m.v.max(0)
    k = (hi - lo) / (b - a)
    t = Matrix.Translation(Vector(lo)) @ Matrix.Diagonal((*k, 1.0)) @ Matrix.Translation(Vector(-a))
    for x in [x for x in bpy.data.objects if x.type == 'MESH']:
        x.data.transform(t @ x.matrix_world)
        x.matrix_world = Matrix.Identity(4)
    B.di('scatola fissa: fattori', k.round(3))


def forma(r, a, lav):
    B.vuota()
    grezzo, mat = B.importa(a.originale)
    B.di('originale', len(grezzo.t), 'triangoli')
    m = raddrizza(grezzo, r)
    B.di('misure', np.ptp(m.v, axis=0).round(2), len(m.t), 'triangoli tenuti')
    em = sorgente('originale', mat, r)
    T = r['triangoli']
    if 'unisci' not in r:
        m.crea('Vicino_alto', em)
    if 'unisci' in r:
        o, *chi = composto(r, a, m, em)
    elif 'voxel' in r:
        g = r['voxel'].get('gonfia', [0, 0])
        br = r['voxel'].get('briciole', [0, 0])
        o = pelle(m, r, r['voxel']['vicino'], T['vicino'], 'Vicino', br[0], g[0])
        pelle(m, r, r['voxel']['lontano'], T['lontano'], 'Lontano', br[1], g[1])
    else:
        o = m.crea('Vicino', B.materiale('Vicino'))
        if 'leviga' in r:                                        # un originale troppo squadrato: spigoli arrotondati per suddivisione
            B.applica(o, 'WELD', merge_threshold=1e-3)
            B.applica(o, 'SUBSURF', levels=r['leviga'], render_levels=r['leviga'])
        B.riduci(o, T['vicino'], r.get('salda', 1e-4))     # «salda» (metri): un originale a pezzi aperti non scende se non lo si cuce
        if 'involucri_lontano' in r:
            di_involucri(m, r['involucri_lontano']).crea('Lontano', B.materiale('Lontano'))
        if 'lontano_voxel' in r:                                 # la copia lontana da una pelle sola: fili e antenne spariscono interi
            pelle(m, r, r['lontano_voxel'], T['lontano'], 'Lontano', r.get('briciole', 1.2))
    B.di('vicino', B.triangoli(o), 'triangoli')
    if 'spigoli' in r:                                           # gradi: oltre questi lo spigolo resta vivo (falde e gronde piatte)
        o.data.set_sharp_from_angle(angle=np.radians(r['spigoli']))
    B.srotola(o, a.lato, 60, 4)
    if 'rovina' in r:
        # la rovina parte dalla forma leggera e ne tiene le coordinate di texture
        if 'unisci' in r:
            q = rovina_composta(r, o, *chi).crea('Rovina', B.materiale('Rovina'), liscia=False)
        else:
            c = o.copy()
            c.data = o.data.copy()
            bpy.context.scene.collection.objects.link(c)
            B.riduci(c, T.get('rovina_base', T['vicino'] // 2))
            q = R.fai(B.leggi(c), r['rovina'], spacca).crea('Rovina', B.materiale('Rovina'), liscia=False)
            bpy.data.objects.remove(c)
        B.di('rovina', B.riduci(q, T['rovina'], .004), 'triangoli')
    if 'scatola_fissa' in r:
        nella_scatola(o, r['scatola_fissa'])
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=f'{lav}/forma.blend')


# ------------------------------------------------------------------ 2. cottura

def cuoci(r, a, lav):
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    ob = bpy.data.objects
    s = bpy.context.scene
    s.world = s.world or bpy.data.worlds.new('w')
    s.world.light_settings.distance = r.get('ombra_m', 5.0)
    o, alti = ob['Vicino'], [x for x in ob if x.name.startswith('Vicino_alto')]
    sp, rg = r.get('sporge', .15), r.get('raggio', .5)
    np.save(f'{lav}/colore.npy', B.cuoci(o, 'EMIT', a.lato, alti, sp, rg)[..., :3].astype(np.float16))
    np.save(f'{lav}/normali.npy', B.cuoci(o, 'NORMAL', a.lato, alti, sp, rg)[..., :3].astype(np.float16))
    q = B.cuoci(o, 'POSITION', a.lato)
    np.save(f'{lav}/posto.npy', q[..., :3].astype(np.float32))
    np.save(f'{lav}/pieno.npy', q[..., 3] > .5)
    for x in alti:                                           # l'occlusione è della forma leggera da sola
        bpy.data.objects.remove(x)
    q = B.cuoci(o, 'AO', a.lato // 2, campioni=8 if a.prova else 32)[..., 0]
    np.save(f'{lav}/ombra.npy', ndimage.zoom(ndimage.gaussian_filter(q, .8), 2, order=1).astype(np.float16))
    # la normale vera di ogni punto, per sapere che cosa è tetto e che cosa è muro
    g = o.data.materials[0]
    nt = g.node_tree
    geo, em, u = nt.nodes.new('ShaderNodeNewGeometry'), nt.nodes.new('ShaderNodeEmission'), nt.nodes['Material Output']
    m = nt.nodes.new('ShaderNodeVectorMath')
    m.operation = 'MULTIPLY_ADD'
    m.inputs[1].default_value = m.inputs[2].default_value = (.5, .5, .5)
    nt.links.new(geo.outputs['True Normal'], m.inputs[0])
    nt.links.new(m.outputs[0], em.inputs[0])
    nt.links.new(em.outputs[0], u.inputs[0])
    np.save(f'{lav}/verso.npy', (B.cuoci(o, 'EMIT', a.lato)[..., :3] * 2 - 1).astype(np.float16))


# ------------------------------------------------------------------ 3. pittura

def dipingi(r, a, lav):
    def leggi(cosa):
        return np.load(f'{lav}/{cosa}.npy').astype(np.float32)
    c, p, n, ao = leggi('colore'), leggi('posto'), leggi('verso'), leggi('ombra')
    L = r['livrea']
    z = p[..., 2]
    lum = c @ np.array([.2126, .7152, .0722], np.float32)
    # il dettaglio di Meshy resta (giunti, sporco, spigoli), la tinta la decidono le zone della ricetta
    dett = np.clip(lum / (B.sfoca(lum, 40) + 1e-3), .5, 1.7) ** L.get('dettaglio', .8)
    col = c * L.get('chiaro', 1.0)
    ruv = np.full(z.shape, .8, np.float32)
    met = np.zeros(z.shape, np.float32)
    for q in L['zone']:
        k = np.ones(z.shape, np.float32)
        if 'z' in q:
            k *= np.clip((z - q['z'][0]) / .1, 0, 1) * np.clip((q['z'][1] - z) / .1, 0, 1)
        if 'su' in q:                                            # quanto guarda in alto: [da, a] della normale
            k *= (n[..., 2] >= q['su'][0]) & (n[..., 2] <= q['su'][1])
        if 'luce' in q:                                          # solo dove l'originale è chiaro o scuro così
            k *= np.clip((lum - q['luce'][0]) / .01 + .5, 0, 1) * np.clip((q['luce'][1] - lum) / .01 + .5, 0, 1)
        if 'rosso' in q:                                         # solo dove l'originale è (o non è) rosso: [da, a] di quanto
            rosso = (c[..., 0] - c[..., 1]) / (c.sum(-1) + 1e-3)
            k *= (rosso >= q['rosso'][0]) & (rosso <= q['rosso'][1])
        for asse, v in (('x', p[..., 0]), ('y', p[..., 1])):
            if asse in q:
                k *= (v >= q[asse][0]) & (v <= q[asse][1])
        k *= q.get('forza', 1.0)
        tinta = B.srgb(q['colore']) * (np.ones_like(dett) if q.get('liscio') else dett)[..., None]
        col += (tinta - col) * k[..., None]
        ruv += (q.get('ruvido', .8) - ruv) * k
        met += (q.get('metallo', 0.0) - met) * k
    # lamiere o tavole: ogni foglio una tinta appena diversa, con la fuga scura in mezzo
    f = L.get('fogli')
    if f:
        su = n[..., 2] > .5
        u = np.where(abs(n[..., 0]) > abs(n[..., 1]), p[..., 1], p[..., 0])
        v = np.where(su, p[..., 1], z)
        i, j = u / f['largo'], v / f['alto']
        tono = (np.sin(np.floor(i) * 127.1 + np.floor(j + (np.floor(i) % 2) * .5) * 311.7) * 43758.5453) % 1.0
        fuga = np.minimum(abs(i - np.round(i)) * f['largo'], abs(j + (np.floor(i) % 2) * .5 - np.round(j + (np.floor(i) % 2) * .5)) * f['alto'])
        col *= (1 + (tono - .5) * f.get('scarto', .16))[..., None] * (1 - .25 * np.clip(1 - fuga / .05, 0, 1))[..., None]
    # mimetica: chiazze larghe di un'altra tinta, date a mano libera su muri e tetto
    for k, q in enumerate(L.get('macchie', [])):
        m = np.clip((B.rumore(p, q['passo'], 60 + k) * .75 + B.rumore(p, [x / 3 for x in q['passo']], 70 + k) * .25 - q['soglia']) * 25, 0, 1)
        if 'z' in q:                                             # la mimetica solo da una quota in su (non sui sacchi di sabbia)
            m = m * np.clip((z - q['z'][0]) / .1, 0, 1) * np.clip((q['z'][1] - z) / .1, 0, 1)
        col += (B.srgb(q['colore']) * dett[..., None] - col) * (m * q.get('forza', 1.0))[..., None]
    for q in L.get('insegne', []):
        col = insegna(col, dett, q, p, n)
    # sole, sale e pioggia: macchie larghe, colature in verticale, sabbia ai piedi dei muri
    grana = B.rumore(p, [6, 6, 4], 3) * .6 + B.rumore(p, [1.4, 1.4, 1.1], 4) * .4
    col *= (.84 + .32 * grana)[..., None]
    muro = abs(n[..., 2]) < .5
    cola = np.clip((B.rumore(p, [.5, .5, 5.0], 11) * B.rumore(p, [4, 4, 7], 12) - .4) * 4, 0, 1) * muro
    col += (B.srgb(L.get('colature', '#4C4238')) - col) * (cola * .4)[..., None]
    piede = np.clip(1 - z / 1.2, 0, 1) * muro * (.3 + .7 * B.rumore(p, [1.2, 1.2, .5], 13))
    col += (B.srgb(L.get('sabbia', '#B9AC90')) - col) * (piede * .4)[..., None]
    nn = leggi('normali')
    nn[~np.load(f'{lav}/pieno.npy')] = (.5, .5, 1)
    B.salva(nn, f'{lav}/tex/normali.webp', True, 92)

    def finisci(pre, col, ruv, met):
        # un angolo in ombra è scuro, non nero: il resto lo fa la luce del gioco
        B.salva(col * (.8 + .2 * ao)[..., None], f'{lav}/tex/{pre}colore.webp')
        B.salva(np.stack([.45 + .55 * ao, np.clip(ruv + (grana - .5) * .15, .3, 1), met], -1), f'{lav}/tex/{pre}orm.webp', True, 88)
    finisci('', col, ruv, met)
    if 'rovina' in r:
        col, ruv = brucia(r, col, ruv, p, n, z)
        finisci('rovina_', col, ruv, met * 0)
        B.salva(nn[::2, ::2], f'{lav}/tex/rovina_normali.webp', True, 90)


def insegna(col, dett, q, p, n):
    """stella americana del 1941 (disco rosso al centro) o sole nascente: «sul» asse da cui si guarda («z», «-x»…), centro e raggio in metri"""
    k = 'xyz'.index(q['sul'][-1])
    verso = -1 if q['sul'][0] == '-' else 1
    a, b = [i for i in range(3) if i != k]
    u, v = (p[..., a] - q['centro'][0]) / q['raggio'], (p[..., b] - q['centro'][1]) / q['raggio']
    if q.get('gira'):                                            # la punta della stella verso il muso o verso l'alto
        g = np.radians(q['gira'])
        u, v = u * np.cos(g) - v * np.sin(g), u * np.sin(g) + v * np.cos(g)
    qui = (n[..., k] * verso > .3).astype(np.float32)
    for asse, lim in q.get('dove', {}).items():
        w = p[..., 'xyz'.index(asse)]
        qui = qui * (w >= lim[0]) * (w <= lim[1])
    d, orlo = np.hypot(u, v), .03

    def metti(col, dentro, tinta):
        m = np.clip(dentro / orlo + .5, 0, 1) * qui
        return col + (B.srgb(tinta) * np.clip(dett, .7, 1.2)[..., None] - col) * m[..., None]
    if q['tipo'] == 'sole':
        return metti(col, 1 - d, '#9B2A22')
    ang = (np.arctan2(u, v) + np.pi / 5) % (2 * np.pi / 5) - np.pi / 5            # una punta alla volta
    x, y = d * np.abs(np.sin(ang)), d * np.cos(ang)
    g = np.radians(18)
    stella = (1 - y) * np.sin(g) - x * np.cos(g)
    col = metti(col, 1 - d, '#27324A')
    col = metti(col, stella, '#C9C8BE')
    return metti(col, .31 - d, '#94332B')


def brucia(r, col, ruv, p, n, z):
    d = r['rovina']
    q = p.reshape(-1, 3)
    f = R.forza(q, d).reshape(z.shape).astype(np.float32)
    alto = np.clip(z / d['tetto_da'], 0, 1.2)
    nero = np.clip(d.get('fuliggine', .30) + f * .75 + alto * .18 + (B.rumore(p, [2.4, 2.4, 3.5], 41) - .5) * .7, 0, 1) * d.get('nero', .93)
    col = col + (B.srgb('#14110E') - col) * nero[..., None]
    # il ferro scoperto arrugginisce, il legno diventa carbone grigio
    rug = np.clip((B.rumore(p, [1.1, 1.1, 1.6], 42) - .5) * 3, 0, 1) * np.clip(f, 0, 1)
    col += (B.srgb(d.get('scoperto', '#5B3522')) - col) * (rug * .5)[..., None]
    # cenere chiara a terra e sui pezzi caduti
    cen = np.clip((B.rumore(p, [1.6, 1.6, .8], 43) - .52) * 4, 0, 1) * np.clip(n[..., 2], 0, 1) * np.clip(1.6 - z, 0, 1)
    col += (B.srgb('#8C857A') - col) * (cen * .6)[..., None]
    return col, np.clip(ruv + nero * .15, 0, 1)


# ------------------------------------------------------------------ 4. uscita

def raggruppa(m, quanti, alto):
    """riduce a «quanti» triangoli fondendo i vertici che cadono nella stessa casella (alta «alto» volte il lato): nessun punto
    nuovo fuori dall'originale, e le sagome sottili restano dove la riduzione normale le sbriciola"""
    n, area = m.normali()
    peso = np.zeros(len(m.v))
    for k in range(3):
        np.add.at(peso, m.t[:, k], area + 1e-9)

    def con(lato):
        _, idx = np.unique(np.floor(m.v / (lato, lato, lato * alto)).astype(np.int64), axis=0, return_inverse=True)
        idx = idx.reshape(-1)
        v, p = np.zeros((idx.max() + 1, 3)), np.zeros(idx.max() + 1)
        np.add.at(v, idx, m.v * peso[:, None])
        np.add.at(p, idx, peso)
        t = idx[m.t]
        buoni = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])
        t = t[buoni]
        _, soli, quale = np.unique(np.sort(t, axis=1), axis=0, return_index=True, return_inverse=True)
        fuori = np.zeros((len(soli), 3))                          # da che parte guardavano, insieme, i triangoli fusi in uno
        np.add.at(fuori, quale.reshape(-1), (n * area[:, None])[buoni])
        r = B.Maglia(v / p[:, None], t[soli])
        giro = (r.normali()[0] * fuori).sum(1) < 0
        r.t[giro] = r.t[giro][:, ::-1]
        return r.prendi(slice(None))
    lo, hi = .01, float(np.ptp(m.v, axis=0).max())
    for _ in range(30):
        meta = (lo + hi) / 2
        lo, hi = (meta, hi) if len(con(meta).t) > quanti else (lo, meta)
    return con(hi)


def spoglio(nome):
    """materiale senza immagini: le texture le mette il gioco (mezzi/viste/vestito.gd), a misura di dispositivo"""
    m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
    m.use_nodes = True
    m.use_backface_culling = True
    return m


def in_fila(o, f, rovina):
    """più copie della stessa cosa una accanto all'altra, da destra a sinistra, con la stessa texture: aerei ala contro ala, capanne.
    Nessuna è messa proprio come la vicina; le rovine sono girate di più, e una sì e una no è riflessa"""
    caso = np.random.default_rng(f.get('seme', 7))
    bm = bmesh.new()
    for k in range(f['quanti']):
        g = np.radians((caso.random() - .5) * 2 * f.get('storto', 1.5) * (4 if rovina else 1))
        m = Matrix.Translation(((k - (f['quanti'] - 1) / 2) * f['passo'], (caso.random() - .5) * f.get('sfasa', .6), 0)) @ Matrix.Rotation(g, 4, 'Z')
        c = o.data.copy()
        specchio = rovina and k % 2 == 1
        c.transform(m @ Matrix.Scale(-1, 4, (1, 0, 0)) if specchio else m)
        if specchio:
            c.flip_normals()
        bm.from_mesh(c)
        bpy.data.meshes.remove(c)
    x = [v.co.x for v in bm.verts]
    y = [v.co.y for v in bm.verts]
    if not rovina:
        for v in bm.verts:
            v.co.x -= (min(x) + max(x)) / 2
            v.co.y -= (min(y) + max(y)) / 2
    bm.to_mesh(o.data)
    bm.free()
    o.data.update()


def esporta(r, a, lav):
    from PIL import Image
    bpy.ops.wm.open_mainfile(filepath=f'{lav}/forma.blend')
    ob = bpy.data.objects
    for x in [x for x in ob if x.name.startswith('Vicino_alto')]:
        ob.remove(x)
    fuori = os.path.join(MEZZI, CARTELLE[r['categoria']], r['id']) if not a.prova else f'{lav}/uscita'
    os.makedirs(fuori, exist_ok=True)
    tri = {}
    vicino = ob['Vicino']
    # la copia lontana prima di spogliare gli altri: i colori li prende dall'edificio appena dipinto
    fatto = 'Lontano' in ob
    # «lontano_intero»: gusci con facce grandi, coperte solo a metà: si tengono tutte
    lm = B.leggi(ob['Lontano']) if r.get('lontano_intero') else visibili(ob['Lontano'] if fatto else vicino)
    if fatto:
        ob.remove(ob['Lontano'])
    for q in r.get('lontano_togli', []):                         # ringhiere e fili: in lontananza diventano solo schegge
        lm = lm.prendi(~in_scatola(lm.centri(), q))
    lont = lm.crea('Lontano', liscia=False)
    if 'lontano_griglia' in r:                                   # oggetti piccoli e frastagliati: vertici raggruppati su una griglia
        bpy.data.objects.remove(lont)
        intero = B.leggi(vicino)
        rado = raggruppa(intero, r['triangoli']['lontano'], r['lontano_griglia'])
        lo, hi = rado.v.min(0), rado.v.max(0)                    # raggruppando le punte rientrano: si ridà la misura dell'intero
        rado.v = intero.v.min(0) + (rado.v - lo) * (np.ptp(intero.v, axis=0) / (hi - lo))
        lont = rado.crea('Lontano', liscia=False)
    elif not fatto:
        B.applica(lont, 'WELD', merge_threshold=r.get('lontano_unisci', .06))
        B.applica(lont, 'DECIMATE', decimate_type='DISSOLVE', angle_limit=np.radians(r.get('spiana', 9)))
        B.riduci(lont, r['triangoli']['lontano'], r.get('lontano_unisci', .06))
    lato = r['texture']['lontano']
    lont.data.materials.clear()
    lont.data.materials.append(spoglio('lontano'))
    B.srotola(lont, lato, 66, 3)
    vicino.data.materials[0] = B.materiale_emette('e', img=B.immagine(f'{lav}/tex/colore.webp'))
    c = B.cuoci(lont, 'EMIT', lato, [vicino], *r.get('lontano_cuoci', (1.5, 5.0)), 4, 4)[..., :3]
    vuoto = c.max(-1) < .003                                     # dove il raggio non ha trovato niente: il colore più vicino
    c = c[tuple(ndimage.distance_transform_edt(vuoto, return_distances=False, return_indices=True))]
    B.salva(c, f'{lav}/tex/lontano_colore.webp')
    lont.data.validate(clean_customdata=False)
    for nome, file, mat in (('Vicino', '', 'vernice'), ('Lontano', '_lontano', 'lontano'), ('Rovina', '_rovina', 'rovina')):
        if nome in ob:
            if 'fila' in r:
                in_fila(ob[nome], r['fila'], nome == 'Rovina')
            ob[nome].data.materials[0] = spoglio(mat)
            B.esporta([ob[nome]], f'{fuori}/{r["id"]}{file}.glb')
            tri[nome.lower()] = B.triangoli(ob[nome])
    for f in sorted(os.listdir(f'{lav}/tex')):
        i = Image.open(f'{lav}/tex/{f}')
        q = 84 if 'orm' in f else 90
        i.save(f'{fuori}/{r["id"]}_{f}', quality=q, method=5)
        if f.split('_')[0] != 'lontano' and f != 'rovina_normali.webp':
            i.resize((i.width // 2, i.height // 2), Image.LANCZOS).save(f'{fuori}/{r["id"]}_{f[:-5]}_telefono.webp', quality=q, method=5)
    p = np.array([vicino.matrix_world @ Vector(v) for v in vicino.bound_box])
    lo, hi = p.min(0), p.max(0)
    s = {k: r[k] for k in ('id', 'categoria', 'nome', 'versione')}
    s['misure'] = [round(float(hi[0] - lo[0]), 2), round(float(hi[2] - lo[2]), 2), round(float(hi[1] - lo[1]), 2)]
    s['scatola'] = [B.gioco((lo[0], hi[1], lo[2])), B.gioco((hi[0], lo[1], hi[2]))]
    s.update(scena=f'res://mezzi/{CARTELLE[r["categoria"]]}/{r["id"]}/{r["id"]}.tscn', dal=r['dal'], al=r['al'], licenza=r['licenza'],
             triangoli=tri, texture_px=a.lato, uso=r['uso'], materiali=['vernice'] + (['rovina'] if 'rovina' in tri else []),
             lontano_da=r['lontano_da'], **r.get('scheda', {}), punti=r.get('punti', {}), da_rifare=r.get('da_rifare', []), fonti=r['fonti'])
    B.scrivi_json(f'{fuori}/scheda.json', s)
    consegna(fuori, r)
    B.di(tri, s['misure'])


def main():
    a = argomenti()
    r = json.load(open(a.ricetta, encoding='utf-8'))
    a.lato = 1024 if a.prova else r['texture']['vicino']
    lav = f'{a.lavoro}/{r["id"]}{"-prova" if a.prova else ""}'
    os.makedirs(lav, exist_ok=True)
    passi = ['forma', 'cuoci', 'dipingi', 'esporta']
    for p in passi[passi.index(a.passo):passi.index(a.fino) + 1]:
        B.di('==', p)
        {'forma': forma, 'cuoci': cuoci, 'dipingi': dipingi, 'esporta': esporta}[p](r, a, lav)


if __name__ == '__main__':
    main()
