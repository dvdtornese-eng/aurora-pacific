"""Seconda pelle di un aereo già montato, per chi da vicino sembrava di plastica. Lavora sul .glb e sulle texture che ci sono: forma, triangoli,
UV e misura delle immagini non cambiano, quindi nella memoria del telefono pesa uguale.

  python rivesti_aereo.py b17 --lontano      dopo, per dare gli stessi colori alla sagoma da lontano
  python rivesti_aereo.py b17 [--da cartella con glb e texture appena usciti da monta_pezzi] [--fuori cartella] [--livrea nome] [--lato 2048]

Dipinge solo le lamiere verniciate che si vedono da fuori: pannelli di tono appena diverso, giunti, file di rivetti, nervature della tela sulle
parti mobili, spigoli consumati, vernice scolorita dal sole, colature nel verso dell'aria, fumo degli scarichi. Interni, motori, gomme, vetri e
insegne restano come sono (le insegne si invecchiano appena). Si lancia UNA volta dopo monta_pezzi.py: al secondo giro sui propri file
raddoppierebbe tutto, quindi si ferma (la scheda ha «rivestito»); per rifarlo si dà --da coi file di partenza.

Voce «rivesti» della ricetta, metri nel sistema del gioco (x destra, y alto, -z davanti):
  mezza      mezza larghezza della fusoliera; coda_z: da qui in poi le superfici sono di coda
  asse       [[z, y], …] il centro della fusoliera lungo z
  ordinate   ogni quanti metri una giunta attorno alla fusoliera; correnti: quante lamiere nel giro
  gondole    [{"x", "y", "raggio", "z": [da, a]}] (a sinistra allo specchio)
  centine    ogni quanti metri una giunta lungo l'ala; corde: frazioni della corda dove passano i longheroni
  tela       nodi rivestiti di tela
  tono, giunto, sole, sporco, consumo, metallo_nudo   quanto (0..1)
  fumo       [{"da": [x, y, z], "lungo", "largo", "forza"}] (specchio); "sotto": true se corre sotto l'ala
  finestre   [{"z": [da, a], "y": [da, a], "campi": [quanti lungo z, quanti in altezza]}] vetri dipinti sulle fiancate: prendono telaio e riflesso
  tinta      per quanto si moltiplica il colore di partenza, tre numeri; togli_scaglie: via le macchie bianche dipinte dalla catena
  rilievo    (1) quanto resta del rilievo dell'originale, dove ha pieghe e bozzi
  ammorbidisci  al posto di tutto il resto, per chi ha già la pelle dell'originale: {"rilievo": quanto resta di giunti e chiodi, "pezze": quanto resta
             delle differenze fra una lamiera e l'altra nelle tinte di "vernici", "fini": punti sotto cui il segno resta intero}
  passi      [{"x": [..], "z": [..], "quanto"}] dove si cammina sull'ala
"""
import json
import os
import shutil
import sys

import bpy  # noqa: F401  (va prima di mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

QUI = os.path.dirname(os.path.abspath(__file__))
MEZZI = os.path.normpath(os.path.join(QUI, '..', '..', 'mezzi', 'aerei'))
sys.path.insert(0, QUI)
import base as B  # noqa: E402
from dettagli_nave import _copre, _passo  # noqa: E402
from rivesti_nave import Glb as GlbNave, _dentro, facce  # noqa: E402


class Glb(GlbNave):
    def __init__(self, via):
        import struct
        d = open(via, 'rb').read()
        n = struct.unpack('<I', d[12:16])[0]
        self.j = json.loads(d[20:20 + n])
        self.bin = d[20 + n + 8:]
        self.viste = [self.bin[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']] for v in self.j['bufferViews']]

    def vernice(self):
        """tutti i triangoli di vernice in metri dell'aereo: vertici, uv, triangoli, nodo di ogni triangolo"""
        V, U, T, N, nomi, n = [], [], [], [], [], 0
        padre = {f: i for i, x in enumerate(self.j['nodes']) for f in x.get('children', [])}
        for i, x in enumerate(self.j['nodes']):
            if 'mesh' not in x:
                continue
            dove, k = np.zeros(3), i
            while k is not None:
                dove += np.array(self.j['nodes'][k].get('translation', [0, 0, 0]))
                k = padre.get(k)
            for p in self.j['meshes'][x['mesh']]['primitives']:
                if self.j['materials'][p['material']]['name'] != 'vernice':
                    continue
                v = self.leggi(p['attributes']['POSITION']).astype(np.float64) + dove
                V.append(v); U.append(self.leggi(p['attributes']['TEXCOORD_0']).astype(np.float64))
                t = self.leggi(p['indices']).astype(np.int64).reshape(-1, 3)
                T.append(t + n); N += [len(nomi)] * len(t); n += len(v)
            nomi.append(x.get('name', ''))
        return np.concatenate(V), np.concatenate(U), np.concatenate(T), np.array(N), nomi


def esterne(v, t, raggi=14):
    """quanto cielo vede ogni triangolo dal suo davanti, 0..1"""
    aria = BVHTree.FromPolygons([Vector(p) for p in v], t.tolist())
    n, _ = facce(v, t)
    c = v[t].mean(1)
    d = np.random.default_rng(3).normal(size=(raggi, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    esce = np.zeros(len(t), np.float32)
    for i in range(len(t)):
        o = Vector(c[i] + n[i] * 4e-3)
        libero = tot = 0
        for r in d:
            s = float(r @ n[i])
            r = r if s > 0 else -r
            if abs(s) < .15:
                continue
            tot += 1
            libero += aria.ray_cast(o, Vector(r), 30.0)[0] is None
        esce[i] = libero / max(tot, 1)
    return esce


def pezzi(v, t):
    """isole saldate per posizione, con la loro area"""
    _, s = np.unique(np.round(v * 1000).astype(np.int64), axis=0, return_inverse=True)
    s = s.ravel()[t]
    nv = s.max() + 1
    _, g = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[s[:, 0], s[:, 0]], np.r_[s[:, 1], s[:, 2]])), (nv, nv)), directed=False)
    return g[s[:, 0]]


def stendi(v, uv, t, buoni, lato):
    """di ogni punto della texture: triangolo (-1 fuori), posto e normale di faccia"""
    faccia = np.full((lato, lato), -1, np.int32)
    posto = np.zeros((lato, lato, 3), np.float32)
    Q = uv[t] * lato
    for margine in (0.0, 1.6):
        libero = faccia < 0
        for i in np.nonzero(buoni)[0]:
            r = _dentro(Q[i], lato, lato, margine)
            if r is None:
                continue
            sl, m, l = r
            if margine:
                m = m & libero[sl]
            if m.any():
                w = np.clip(l[m], 0, 1)
                faccia[sl][m] = i
                posto[sl][m] = (w / w.sum(1)[:, None]) @ v[t[i]]
    return faccia, posto


def corda(v, t, n, dove, asse, passo=.35):
    """bordo davanti e bordo dietro di una superficie, lungo «asse» (0 ali, 1 deriva)"""
    tt = t[dove]
    q = v[tt]                                   # punti anche lungo i lati: su un'ala di pochi triangoli lunghi i soli vertici mentono
    u = np.linspace(0, 1, 24, endpoint=False)[:, None, None, None]
    q = (q * (1 - u) + np.roll(q, -1, 1) * u).reshape(-1, 3)
    k = (np.abs(q[:, asse]) / passo).astype(int) if asse == 0 else ((q[:, 1] + 10) / passo).astype(int)
    N = k.max() + 2
    da, a = np.full(N, np.nan), np.full(N, np.nan)
    for i in range(N):
        z = q[np.abs(k - i) <= 1, 2]
        if len(z) > 3:
            da[i], a[i] = z.min(), z.max()
    ok = ~np.isnan(da)
    # longheroni e bordi sono dritti: una retta sui due terzi di mezzo, che i raccordi e le punte tonde non piegano
    q = np.nonzero(ok)[0]
    q = q[(q >= np.quantile(q, .2)) & (q <= np.quantile(q, .85))]
    r = [np.polyfit(q, np.median(np.stack([np.roll(k[q], u) for u in (-1, 0, 1)]), 0) if len(q) > 6 else k[q], 1) for k in (da, a)]
    dove = lambda p: (np.abs(p) if asse == 0 else p + 10) / passo - .5
    return lambda p: (np.polyval(r[0], dove(p)), np.polyval(r[1], dove(p)))


def caso(*q):
    s = sum(np.asarray(k, np.float64) * p for k, p in zip(q, (127.1, 311.7, 74.7, 269.5)))
    return (np.sin(s) * 43758.5453 % 1.0).astype(np.float32)


def a_quadretti(a, soglia, passo):
    """Il telefono legge le immagini a quadretti di 4×4 punti, e ciò che scarica pesa quanto i quadretti sono diversi fra loro. Dove dentro un
    quadretto non succede quasi niente (la grana del rumore, che lì non si vede) diventa di un colore solo, uguale ai vicini se già gli somiglia:
    giunti, bordi e insegne non si toccano. Senza questo passaggio ogni aereo pesava 0,6 MB in più"""
    h, w = a.shape[:2]
    q = a.reshape(h // 4, 4, w // 4, 4, 3).astype(np.float32)
    piatto = (q.max((1, 3)) - q.min((1, 3))).max(-1) <= soglia
    media = q.mean((1, 3))
    for _ in range(3):
        g = np.stack([ndimage.median_filter(media[..., k], 5) for k in range(3)], -1)
        media = np.where((piatto & (np.abs(g - media).max(-1) < soglia * .5))[..., None], g, media)
    media = np.round(media / passo) * passo
    return np.where(piatto[:, None, :, None, None], media[:, None, :, None, :], q).reshape(h, w, 3).round().clip(0, 255).astype(np.uint8)


def scrivi(via, a, qualita, telefono, soglia, passo, grana=None):
    """`grana`: per la pelle dell'originale, tutta grana. Senza perdita il file peserebbe il triplo; il numero è la soglia dei quadretti (0 = nessuno)"""
    i = Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    i.save(via + '.webp', quality=qualita, method=5)
    t = i.resize((telefono, telefono), Image.LANCZOS)
    if grana == 0:
        t.save(via + '_telefono.webp', quality=qualita, method=5)
    elif grana:                                   # i colori di una livrea devono stare nel loro pacchetto (tetto 1,8 MB)
        Image.fromarray(a_quadretti(np.asarray(t), grana, 2)).save(via + '_telefono.webp', quality=90, method=5)
    else:
        Image.fromarray(a_quadretti(np.asarray(t), soglia, passo)).save(via + '_telefono.webp', lossless=True, method=4)      # senza perdita: se no la grana ricompare


def leggi(via, lato):
    i = Image.open(via).convert('RGB')
    return np.asarray(i if i.size[0] == lato else i.resize((lato, lato), Image.LANCZOS), np.float32) / 255


def geometria(g, R, lato, tinte, colore):
    v, uv, t, nodo, nomi = g.vernice()
    n, area = facce(v, t)
    cielo = esterne(v, t)
    isola = pezzi(v, t) + nodo * 100000
    _, isola = np.unique(isola, return_inverse=True)
    # verniciata = nel suo centro la texture ha uno dei colori della livrea; decide l'isola intera, così insegne e finestrini dipinti restano dentro
    c = uv[t].mean(1)
    px = colore[np.clip((c[:, 1] * lato).astype(int), 0, lato - 1), np.clip((c[:, 0] * lato).astype(int), 0, lato - 1)]
    vicino = np.min([np.abs(px - q).max(1) for q in tinte], axis=0) < R.get('tolleranza', .10)
    peso = np.bincount(isola, area)
    fuori = ~np.array([k.startswith(('Elica', 'Carrello', 'Vano', 'Canne')) for k in nomi])[nodo]
    quota = np.bincount(isola, area * vicino) / np.maximum(peso, 1e-9)
    vede = np.bincount(isola, area * cielo) / np.maximum(peso, 1e-9)
    buoni = (quota[isola] > .35) & (peso[isola] > R.get('area_minima', .12)) & (vede[isola] > .3) & (cielo > .12) & fuori
    for q in R.get('finestre', []):
        k = v[t].mean(1)
        buoni |= fuori & (cielo > .12) & (np.abs(k[:, 0]) > .3) & (np.abs(n[:, 0]) > .3) & (k[:, 2] > q['z'][0]) & (k[:, 2] < q['z'][1]) & (k[:, 1] > q['y'][0]) & (k[:, 1] < q['y'][1])
    print(f'triangoli dipinti {int(buoni.sum())} su {len(t)}, {area[buoni].sum():.0f} m² su {area.sum():.0f}')
    faccia, posto = stendi(v, uv, t, buoni, lato)
    return v, t, n, nodo, nomi, faccia, posto, buoni


def dipingi(R, v, t, n, nodo, nomi, faccia, posto, buoni, col, ruv, met, metallo):
    """tutto su vettori: un elemento per punto dipinto della texture"""
    m = faccia >= 0
    f = faccia[m]
    p = posto[m].astype(np.float64)
    nn = n[f]
    x, y, z = p.T
    ax = np.abs(x)
    di = np.array(nomi)[nodo][f]
    if R.get('togli_scaglie'):                   # le scaglie già dipinte sono macchie chiare grandi come una mano: via, le nuove sono fini
        chiaro = col.max(-1)
        intorno = ndimage.median_filter(chiaro[::4, ::4], 25).repeat(4, 0).repeat(4, 1)
        sc = m & (chiaro > intorno * 1.35) & (chiaro - col.min(-1) < .5 * chiaro) & (intorno < .2)
        e, _ = ndimage.label(sc)
        piu = np.zeros(e.max() + 1, np.float32)
        np.maximum.at(piu, e[sc], chiaro[sc])
        sc &= (np.bincount(e.ravel()) < 2500)[e] & (piu < .5)[e]       # insegne e numeri sono bianchi, le scaglie grigie
        sc = ndimage.binary_dilation(sc, iterations=3) & m
        i = ndimage.distance_transform_edt(sc | ~m, return_distances=False, return_indices=True)
        col, met, ruv = (np.where(sc[..., None] if k.ndim == 3 else sc, k[i[0], i[1]], k) for k in (col, met, ruv))
    c = col[m] * np.array(R.get('tinta', [1, 1, 1]), np.float32)
    pm = np.clip(np.linalg.norm(np.diff(posto, axis=1, prepend=posto[:, :1]), axis=-1)[m], .008, .05).astype(np.float32)
    tono, giunto, sole, sporco, consumo, nudo = (R.get(k, d) for k, d in (('tono', .5), ('giunto', .6), ('sole', .5), ('sporco', .5), ('consumo', .4), ('metallo_nudo', 0.0)))

    asse = np.array(R['asse'], float)
    cy = np.interp(z, asse[:, 0], asse[:, 1])
    mezza = np.interp(z, [R['coda_z'], v[t[buoni]][..., 2].max()], [R['mezza'], R['mezza'] * .35])
    alto = np.interp(z, [R['coda_z'], v[t[buoni]][..., 2].max()], [R.get('alta', R['mezza'] * 1.25), R['mezza'] * .7])
    gond = np.zeros(len(x), bool)
    ang_g = np.zeros(len(x))
    for q in R.get('gondole', []):
        k = (np.hypot(ax - q['x'], y - q['y']) < q['raggio']) & (z > q['z'][0]) & (z < q['z'][1])
        gond |= k
        ang_g[k] = np.arctan2(ax[k] - q['x'], y[k] - q['y'])
    piatta = np.abs(nn[:, 1]) > .55
    fus = (ax < mezza + .04) & (np.abs(y - cy) < alto) & ~gond & ~((ax > mezza * .8) & piatta & (z < R['coda_z']))
    dietro = z > R['coda_z']
    deriva = ~fus & ~gond & dietro & (np.abs(nn[:, 0]) > .6)
    coda = ~fus & ~gond & dietro & ~deriva
    ala = ~fus & ~gond & ~dietro

    # coordinate di lamiera: a = lungo le ordinate/centine, b = nell'altro verso; ognuna col suo passo
    a, b, pa, pb = (np.zeros(len(x)) for _ in range(4))
    giro = np.arctan2(x, y - cy)
    a[fus], pa[fus] = z[fus], R['ordinate']
    raggio = np.hypot(x, y - cy)
    b[fus], pb[fus] = (giro * R['mezza'])[fus], np.pi * 2 * R['mezza'] / R['correnti']
    a[gond], pa[gond] = z[gond], R.get('ordinate_gondole', .9)
    b[gond], pb[gond] = ang_g[gond] * 1.0, np.pi * 2 / 6
    tri = v[t].mean(1)
    tn = n
    piatti = buoni & (np.abs(tn[:, 1]) > .5)
    fuori_g = np.ones(len(t), bool)
    for q in R.get('gondole', []):
        fuori_g &= np.abs(np.abs(tri[:, 0]) - q['x']) > q['raggio']
    linee = np.full(len(x), 9.0)
    frazioni = np.zeros(len(x))
    gruppo_corda = np.zeros(len(x), int)
    for dove, scelti, asse_, corde, passo in (
            (ala, piatti & fuori_g & (np.abs(tri[:, 0]) > R['mezza']) & (tri[:, 2] < R['coda_z']), 0, R['corde'], R['centine']),
            (coda, piatti & (tri[:, 2] > R['coda_z']) & (np.abs(tri[:, 0]) > R['mezza'] * .6), 0, R.get('corde_coda', [.12, .55]), R['centine'] * .6),
            (deriva, buoni & (np.abs(tn[:, 0]) > .6) & (tri[:, 2] > R['coda_z']) & (np.abs(tri[:, 1] - np.interp(tri[:, 2], asse[:, 0], asse[:, 1])) > R['mezza'] * .5), 1, R.get('corde_coda', [.12, .55]), R['centine'] * .6)):
        if not dove.any() or not scelti.any():
            continue
        s = (ax if asse_ == 0 else y)[dove]
        z0, z1 = corda(v, t, tn, scelti, asse_)(s)
        lunga = np.maximum(z1 - z0, .3)
        fr = np.clip((z[dove] - z0) / lunga, 0, 1)
        frazioni[dove] = fr
        a[dove], pa[dove] = s, passo
        linee[dove] = np.min([np.abs(fr - q) * lunga for q in corde], axis=0)
        gruppo_corda[dove] = np.searchsorted(corde, fr)
    superf = ala | coda | deriva
    tela = np.isin(di, R.get('tela', [])) | np.isin(np.char.replace(np.char.replace(di.astype(str), '_dx', ''), '_sx', ''), R.get('tela', []))

    ka = np.floor(a / np.maximum(pa, .1) + .5)
    kb = np.where(superf, gruppo_corda, np.floor(b / np.maximum(pb, .05) + .5))
    zona = fus * 1 + gond * 2 + ala * 3 + coda * 4 + deriva * 5 + (nn[:, 1] < 0) * superf * 7 + (x < 0) * superf * 13 + gond * np.round(ax / 3)
    t1, t2 = caso(ka, kb, zona), caso(kb + 3, ka, zona + 5)

    d_a = np.abs(a / np.maximum(pa, .1) + .5 - np.round(a / np.maximum(pa, .1) + .5)) * pa
    d_b = np.where(superf, linee, np.abs(b / np.maximum(pb, .05) + .5 - np.round(b / np.maximum(pb, .05) + .5)) * pb)
    d_a[tela] = 9.0
    d_b[tela] = 9.0
    lin = np.maximum(_copre(d_a - .004, pm), _copre(d_b - .004, pm))          # fessura di 8 mm: se il punto è più largo, più pallida e non più larga
    ombra = np.maximum(np.clip(1 - d_a / .09, 0, 1), np.clip(1 - d_b / .09, 0, 1)) ** 2       # solo per la vernice che salta: dipinta gonfia i pannelli
    # rivetti: due file a tre centimetri dal giunto, uno ogni cinque; più le file delle ordinate e centine di mezzo
    lungo_a = np.where(superf, z, b)
    mezzo = np.abs(a / np.maximum(pa / 3, .1) - np.round(a / np.maximum(pa / 3, .1))) * pa / 3
    fila_a = _copre(np.abs(d_a - .032) - .006, pm) * _copre(_passo(lungo_a, .055) - .009, pm)
    fila_b = _copre(np.abs(d_b - .032) - .006, pm) * _copre(_passo(a, .055) - .009, pm)
    fila_m = _copre(mezzo - .006, pm) * _copre(_passo(lungo_a, .055) - .009, pm)
    riv = np.maximum(np.maximum(fila_a, fila_b), fila_m * .7) * ~tela
    riga_m = _copre(mezzo - .012, np.maximum(pm, .02)) * ~tela               # da mezza distanza la fila è una riga appena più scura

    lin = lin.astype(np.float32)
    h = np.zeros(len(x), np.float32)
    h -= lin * .0008                                         # fra un giunto e l'altro la lamiera resta liscia: niente pance, niente onde
    h += riv * .0003
    nerv = np.abs(a / .33 - np.round(a / .33)) * .33 if tela.any() else 9.0
    h += np.where(tela, np.exp(-(nerv / .035) ** 2) * .0008, 0)
    c *= 1 - (np.where(tela, np.exp(-((np.abs(nerv) - .05) / .03) ** 2) * .05, 0))[:, None]

    # toni
    c *= (1 + (t1 - .5) * .14 * tono)[:, None]
    c *= 1 + (t2 - .5)[:, None] * np.array([.04, .01, -.03]) * tono
    su = np.clip(nn[:, 1], 0, 1)
    grigio = c @ np.array([.3, .59, .11])
    macchia = B.rumore(p, [2.6, 2.0, 3.6], 5) * .6 + B.rumore(p, [.8, .7, 1.1], 6) * .4
    k = sole * (.15 + .85 * su) * np.clip(macchia * 2.2 - .55, 0, 1) * (1 - .75 * nudo)
    k *= np.where(c.max(1) - c.min(1) > .8 * c.max(1), .4, 1)     # il rosso delle insegne non diventa rosa
    c += ((c * .55 + grigio[:, None] * .45) * 1.5 + .018 - c) * k[:, None]
    c *= (1 - (1 - B.rumore(p, [.35, .35, .5], 8)) * .16 * sporco)[:, None]

    # sporco nel verso dell'aria: strisce lunghe e sottili che partono dai giunti
    st = np.clip((B.rumore(p, [.10, .10, 2.4], 9) - .52) * 2.6, 0, 1) * (.35 + .65 * B.rumore(p, [1.5, 1.2, 2.5], 10))
    c *= (1 - st * .38 * sporco)[:, None]
    c *= (1 - riga_m * .06 * giunto)[:, None]
    c *= (1 - lin * .75 * giunto)[:, None]
    c *= (1 - riv * .16)[:, None]

    # l'olio dei motori: una striscia larga dietro ogni gondola, sopra e sotto l'ala
    for q in R.get('gondole', []):
        dz = z - q['z'][0] - .9
        lungo = q['z'][1] - q['z'][0] + 1.5
        k = np.exp(-((ax - q['x']) / (q['raggio'] * .8)) ** 2) * np.clip(dz / .8, 0, 1) * np.clip(1.35 - dz / lungo, 0, 1) * (gond | ala)
        c *= (1 - k * .55 * sporco * (.25 + .75 * B.rumore(p, [.14, .3, 2.0], 15)))[:, None]
    # verso la radice e i piedi delle superfici si accumula
    c *= (1 - .22 * sporco * np.clip(1 - (ax - mezza) / .9, 0, 1) * superf)[:, None]

    # vernice saltata: bordi d'attacco, giunti, dove si cammina
    graffi = B.rumore(p, [.03, .03, .05], 12) * .6 + B.rumore(p, [.12, .12, .22], 13) * .4
    dove = np.zeros(len(x))
    dove[superf] = np.clip(1 - frazioni[superf] / .04, 0, 1) * .27
    dove += np.maximum(lin, riv) * .10 + ombra * .05
    for q in R.get('passi', []):
        k = ala & (su > .3) & (ax > q['x'][0]) & (ax < q['x'][1]) & (z > q['z'][0]) & (z < q['z'][1])
        dove += k * q['quanto']
    for q in R.get('gondole', []):
        dove += (gond & (z < q['z'][0] + .35)) * .16
    sc = np.clip((dove * consumo * 1.6 + graffi - .90) * 14, 0, 1).astype(np.float32) * (nudo < .5) * ~tela
    c += (B.srgb(metallo) * (.8 + .4 * t2[:, None]) - c) * (sc * .6)[:, None]

    fumo = np.zeros(len(x))
    for q in R.get('fumo', []):
        qx, qy, qz = q['da']
        dz = z - qz
        largo = q['largo'] * (1 + 1.4 * np.clip(dz / q['lungo'], 0, 1))
        k = np.exp(-(((ax - qx) / largo) ** 2)) * np.exp(-(((y - qy) / q.get('spesso', .5)) ** 2)) * (dz > -.1)
        k *= np.clip(1 - dz / q['lungo'], 0, 1) ** 1.3 * np.clip((dz + .1) / .3, 0, 1) * (.55 + .45 * B.rumore(p, [.12, .3, 1.6], 14))
        fumo = np.maximum(fumo, k * q['forza'] * ((nn[:, 1] < .3) if q.get('sotto') else (nn[:, 1] > -.3)))
    c += (np.array([.018, .017, .016]) - c) * np.clip(fumo, 0, .85)[:, None]

    r = ruv[m] + (t2 - .5) * .04 * (1 + nudo) + st * .06 + (macchia - .5) * .10 + fumo * .2
    r = r + (.40 - r) * sc * .6
    M = met[m]
    M = M + (.75 - M) * sc * .7
    M = np.clip(M * (1 - .7 * np.clip(fumo, 0, 1)), 0, 1)
    if nudo:
        r -= nudo * .06 * (t1 - .3)
    for q in R.get('finestre', []):
        (z0, z1), (y0, y1), (nz, ny) = q['z'], q['y'], q.get('campi', [1, 1])
        si = fus & (ax > .3) & (np.abs(nn[:, 0]) > .25) & (z > z0 - .12) & (z < z1 + .12) & (y > y0 - .12) & (y < y1 + .12)
        zz, yy, pp = z[si], y[si], np.maximum(pm[si], .01)
        d = np.maximum(np.abs(zz - (z0 + z1) / 2) - (z1 - z0) / 2, np.abs(yy - (y0 + y1) / 2) - (y1 - y0) / 2)
        quota = np.clip((yy - y0) / (y1 - y0), 0, 1)
        vetro = B.srgb('#0A1114') + (B.srgb('#55707C') - B.srgb('#0A1114')) * (np.clip(quota + (zz - z0) / (z1 - z0) * .35 - .55, 0, 1) ** 1.5)[:, None]
        dentro = _copre(d + .008, pp)
        sbarre = np.zeros(len(zz), np.float32)
        for u, u0, u1, k in ((zz, z0, z1, nz), (yy, y0, y1, ny)):
            for j in range(1, k):
                sbarre = np.maximum(sbarre, _copre(np.abs(u - u0 - (u1 - u0) * j / k) - .014, pp))
        telaio = np.maximum(_copre(np.abs(d - .02) - .02, pp), sbarre * dentro)
        base_ = np.median(c[si & (c.sum(1) > .02)], 0) if (si & (c.sum(1) > .02)).any() else B.srgb('#404040')
        k = c[si]
        k += (vetro - k) * dentro[:, None]
        k *= (1 - .45 * _copre(np.abs(d - .055) - .02, pp))[:, None]
        k += (base_ * 1.45 + .006 - k) * telaio[:, None]
        c[si] = k
        r[si] += (.3 - r[si]) * (dentro * (1 - telaio))
        h[si] = h[si] * (1 - dentro) + telaio * .008
    out_c, out_r, out_m, out_h = col.copy(), ruv.copy(), met.copy(), np.zeros(faccia.shape, np.float32)
    out_c[m], out_r[m], out_m[m], out_h[m] = np.clip(c, 0, 1), np.clip(r, .3, .95), M, h
    return out_c, out_r, out_m, out_h, m


def rilievo(prima, h, posto, m):
    """le normali di prima più la pendenza del rilievo nuovo (metri): riga 0 in alto, il verde guarda in su"""
    n = prima * 2 - 1
    for asse, canale, segno in ((1, 0, -1), (0, 1, 1)):
        passo = np.linalg.norm(np.gradient(posto, axis=asse), axis=-1)
        dentro = m & np.roll(m, 1, asse) & np.roll(m, -1, asse) & (passo > 1e-4) & (passo < .12)
        n[..., canale] += segno * np.where(dentro, np.clip(np.gradient(h, axis=asse) / np.maximum(passo, .004), -.55, .55), 0)
    n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
    return n * .5 + .5


def smussa(nor, m, resta, largo_px, chiodi=None):
    """abbassa il rilievo dell'originale; la parte larga non si tocca: è la forma tonda dell'aereo. `chiodi`: quanto resta dei segni finissimi
    (chiodi e fili dei giunti, entro pochi punti), che non bombano la lamiera"""
    pesi = ndimage.gaussian_filter(m.astype(np.float32), largo_px) + 1e-6
    n = nor * 2 - 1
    largo = np.stack([ndimage.gaussian_filter(n[..., k] * m, largo_px) / pesi for k in (0, 1)], -1)
    fine = 0 if chiodi is None else (n[..., :2] - np.stack([ndimage.gaussian_filter(n[..., k], 3) for k in (0, 1)], -1)) * (chiodi - resta)
    n[..., :2] = np.where(m[..., None], largo + (n[..., :2] - largo) * resta + fine, n[..., :2])
    n[..., 2] = np.where(m, np.sqrt(np.clip(1 - (n[..., :2] ** 2).sum(-1), .01, 1)), n[..., 2])
    return n * .5 + .5


def ammorbidisci(q, m, col, ruv, met, nor):
    """per gli aerei con la pelle dell'originale: giunti e chiodi restano ma bassi, le lamiere di tono diverso si avvicinano fra loro"""
    for k in q.get('vernici', []) if q.get('pezze', 1) < 1 else []:      # a 1 i colori non si toccano: il fumo resta sfumato. Lineari, non srgb; solo i punti di quella tinta, e sempre meno quanto più se ne allontanano
        k = B.srgb(k)
        g = col.max(-1)
        d = np.abs(col / np.maximum(g, 1e-4)[..., None] - k / k.max()).max(-1)
        qui = m & (d < .12) & (g > k.max() * .4) & (g < k.max() * 2.2)
        if not qui.any():      # una tinta della ricetta che su questa livrea non c'è
            continue
        vale = np.clip(1.5 - np.abs(np.log(np.maximum(g, 1e-4) / np.median(g[qui]))) / .3, 0, 1) * np.clip((.12 - d) / .04, 0, 1)      # il fumo e le linee restano, senza un taglio netto
        for a in (g, ruv, met):
            medio = np.median(a[qui])
            largo = ndimage.gaussian_filter(a, q['fini']) if 'fini' in q else a      # i segni più sottili di così (chiodi, fili dei giunti) restano
            r = (medio + (largo - medio) * (1 - (1 - q['pezze']) * vale)) / np.maximum(largo, 1e-4)
            if a is g:
                col = np.where(qui[..., None], col * r[..., None], col)
            else:
                a[qui] = (a * r)[qui]
    nor = smussa(nor, m, q['rilievo'], 14, q.get('chiodi'))
    if 'resto' in q:      # carrello, motore, tettuccio: quanto resta delle loro pieghe, che nell'originale sono più marcate che negli altri aerei
        n = nor * 2 - 1
        n[~m, :2] *= q['resto']
        n[~m, 2] = np.sqrt(np.clip(1 - (n[~m, :2] ** 2).sum(-1), .01, 1))
        nor = n * .5 + .5
    return np.clip(col, 0, 1), ruv, met, nor


def rivesti(nome, da=None, fuori=None, lato=None, solo_livrea=None):
    casa = os.path.join(MEZZI, nome)
    da, fuori = da or casa, fuori or casa
    os.makedirs(fuori, exist_ok=True)
    ricetta = json.load(open(os.path.join(QUI, 'ricette', nome + '.json'), encoding='utf-8'))
    scheda = json.load(open(os.path.join(da, 'scheda.json'), encoding='utf-8'))
    if scheda.get('rivestito'):
        sys.exit(f'{nome} è già rivestito: serve --da con i file di prima')
    R = ricetta['rivesti']
    g = Glb(os.path.join(da, nome + '.glb'))
    intero = Image.open(os.path.join(da, nome + '_colore.webp')).size[0]
    lato = lato or intero
    livree = [('', ricetta['livrea'])] + [(k, q) for k, q in ricetta.get('livree', {}).items() if os.path.exists(os.path.join(da, f'{nome}_{k}_colore.webp'))]
    fatto = None
    for k, L in livree:
        if solo_livrea is not None and k != solo_livrea:
            continue
        base = f'{nome}_{k}_' if k else nome + '_'
        srgb = leggi(os.path.join(da, base + 'colore.webp'), lato)
        if fatto is None:
            tinte = [np.array([int(q['colore'][i:i + 2], 16) for i in (1, 3, 5)]) / 255 for q in L['zone'] if q['colore'].lower() not in [s.lower() for s in R.get('non_vernice', [])]]
            fatto = geometria(g, R, lato, tinte, srgb)
            orm = leggi(os.path.join(da, nome + '_orm.webp'), lato)
            nor = leggi(os.path.join(da, nome + '_normali.webp'), lato)
        v, t, n, nodo, nomi, faccia, posto, buoni = fatto
        lin = np.where(srgb <= .04045, srgb / 12.92, ((srgb + .055) / 1.055) ** 2.4).astype(np.float32)
        if 'ammorbidisci' in R:
            c, r, me, piane = ammorbidisci(R['ammorbidisci'], faccia >= 0, lin, orm[..., 1].copy(), orm[..., 2].copy(), nor)
        else:
            piane = None
            c, r, me, h, m = dipingi(R, v, t, n, nodo, nomi, faccia, posto, buoni, lin, orm[..., 1], orm[..., 2], ricetta.get('usura', {}).get('metallo', '#8E918F'))
        scrivi(os.path.join(fuori, base + 'colore'), B.a_srgb(c), 84, lato // 2, 17, 3, None if piane is None else 9)
        if not k:
            scrivi(os.path.join(fuori, nome + '_normali'), rilievo(smussa(nor, m, R['rilievo'], 30) if 'rilievo' in R else nor, h, posto, m) if piane is None else piane, 82, lato // 2, 18, 4, None if piane is None else 0)
            o = Image.fromarray((np.clip(np.stack([orm[..., 0], r, me], -1), 0, 1) * 255 + .5).astype(np.uint8)).resize((lato // 2, lato // 2), Image.LANCZOS)
            o.save(os.path.join(fuori, nome + '_orm.webp'), quality=80, method=5)
            o.resize((lato // 4, lato // 4), Image.LANCZOS).save(os.path.join(fuori, nome + '_orm_telefono.webp'), quality=80, method=5)
    via = os.path.join(fuori, 'scheda.json')
    if os.path.exists(via):
        testo = open(via, encoding='utf-8').read()
        if '"rivestito"' not in testo:
            open(via, 'w', encoding='utf-8').write(testo.replace('"categoria"', '"rivestito": true,\n' + testo.split('"categoria"')[0].split('\n')[-1] + '"categoria"', 1))
    if fuori != da and da != casa:
        shutil.copy(os.path.join(da, nome + '.glb'), os.path.join(fuori, nome + '.glb'))


def lontano(nome):
    """i colori nuovi anche sulla sagoma da lontano che c'è già, senza rifarne la forma (lontano_aereo.py la rifarebbe, e non sempre viene meglio)"""
    import lontano_aereo as L
    from pathlib import Path
    casa = Path(MEZZI) / nome
    intero = L.intero_di(casa / f'{nome}.glb')
    gia = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(casa / f'{nome}_lontano.glb'))
    basso = next(o for o in bpy.data.objects if o not in gia and o.type == 'MESH')
    basso.data.transform(basso.matrix_world)
    basso.matrix_world.identity()
    for via in [casa / f'{nome}_lontano_colore.webp', *sorted(casa.glob(f'{nome}_lontano_*_colore.webp'))]:
        livrea = via.name[len(f'{nome}_lontano'):-len('_colore.webp')]
        copia = L.P.copia(intero, 'da_cuocere')
        L.cuoci_colore(basso, copia, casa / f'{nome}{livrea}_colore.webp', via)
        L.P.butta(copia)


if __name__ == '__main__':
    arg = sys.argv[1:]
    def dopo(k):
        return arg[arg.index(k) + 1] if k in arg else None
    lontano(arg[0]) if '--lontano' in arg else rivesti(arg[0], dopo('--da'), dopo('--fuori'), int(dopo('--lato')) if dopo('--lato') else None, dopo('--livrea'))
