"""Seconda pelle di una nave già preparata, per chi da vicino sembrava di plastilina. Lavora sul .glb e sulle texture che ci sono:
forma, misure, ponte e ascensori non si toccano.

  python rivesti_nave.py akagi [--fuori cartella]

- normali rifatte: spigoli netti oltre i gradi della ricetta, pareti piane piane (pesate sull'area);
- fianchi spianati: via le conche molli degli oblò (ridipinti tondi nello stesso posto) e le piccole onde;
- orlo del ponte pareggiato (i denti del vecchio piano dell'originale);
- colore, rilievo e ruvidità ridipinti dalla geometria: corsi di lamiera, spigoli consumati, colature, porte, finestre.
L'ombra cotta (rosso di orm) resta. Si accende con la voce «rivesti» della ricetta; si può rilanciare (cambiano solo inezie).
Punti in metri nel sistema del gioco (x destra, y alto, prua verso -z).
"""
import json
import os
import struct
import sys

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

QUI = os.path.dirname(os.path.abspath(__file__))
MEZZI = os.path.normpath(os.path.join(QUI, '..', '..', 'mezzi', 'navi'))
sys.path.insert(0, QUI)
import base as B  # noqa: E402
from dettagli_nave import _copre, _passo, _rettangolo  # noqa: E402

TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
LARGHI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


# ------------------------------------------------------------------ il .glb

class Glb:
    def __init__(self, via):
        d = open(via, 'rb').read()
        n = struct.unpack('<I', d[12:16])[0]
        self.j = json.loads(d[20:20 + n])
        self.bin = d[20 + n + 8:]
        self.viste = [self.bin[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']] for v in self.j['bufferViews']]
        self.scafo = next(m for m in self.j['meshes'] if m['name'] == 'Scafo')['primitives'][0]

    def leggi(self, i):
        a = self.j['accessors'][i]
        v = self.j['bufferViews'][a['bufferView']]
        k, t = LARGHI[a['type']], TIPI[a['componentType']]
        assert v.get('byteStride', k * t().itemsize) == k * t().itemsize
        return np.frombuffer(self.viste[a['bufferView']], t, a['count'] * k, a.get('byteOffset', 0)).reshape(-1, k).copy()

    def metti(self, i, dati):
        a = self.j['accessors'][i]
        vista = a['bufferView']
        assert sum(q['bufferView'] == vista for q in self.j['accessors']) == 1
        dati = np.ascontiguousarray(dati, TIPI[a['componentType']])
        self.viste[vista] = dati.tobytes()
        a['count'] = len(dati)
        a.pop('byteOffset', None)
        if 'min' in a:
            a['min'] = np.atleast_1d(dati.min(0)).tolist()
            a['max'] = np.atleast_1d(dati.max(0)).tolist()

    def scrivi(self, via):
        pezzi, dove = [], 0
        for v, dati in zip(self.j['bufferViews'], self.viste):
            v['byteOffset'], v['byteLength'] = dove, len(dati)
            pezzi.append(dati + b'\0' * (-len(dati) % 4))
            dove += len(pezzi[-1])
        self.j['buffers'] = [{'byteLength': dove}]
        t = json.dumps(self.j, separators=(',', ':')).encode()
        t += b' ' * (-len(t) % 4)
        with open(via, 'wb') as f:
            f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + dove))
            f.write(struct.pack('<I4s', len(t), b'JSON') + t)
            f.write(struct.pack('<I4s', dove, b'BIN\0') + b''.join(pezzi))


# ------------------------------------------------------------------ la forma

def facce(v, t):
    p = v[t]
    n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    a = np.linalg.norm(n, axis=1)
    return n / np.maximum(a, 1e-12)[:, None], a / 2


def profilo(v, t, lato, passo=.1):
    """quanto sporge il fianco («lato» +1 dritta, -1 sinistra), visto di fianco: immagine [quota, lunghezza] di |x|"""
    n, _ = facce(v, t)
    z0, z1, y0, y1 = v[:, 2].min(), v[:, 2].max(), v[:, 1].min(), v[:, 1].max()
    img = np.full((int((y1 - y0) / passo) + 2, int((z1 - z0) / passo) + 2), -1e9, np.float32)
    for tri in v[t][n[:, 0] * lato > .3]:
        q = np.stack([(tri[:, 2] - z0) / passo, (tri[:, 1] - y0) / passo], 1)
        r = _dentro(q, img.shape[1], img.shape[0], 0.0)
        if r is None:
            continue
        sl, m, l = r
        X = (l @ tri[:, 0]) * lato
        img[sl][m] = np.maximum(img[sl][m], X[m])
    liscio = ndimage.median_filter(np.where(img < -1e8, 0, img), 17)
    return img, liscio, (z0, y0, passo)


def oblo_e_fianchi(v, t, q):
    """spiana le conche degli oblò e le onde del fianco; torna i vertici nuovi e i centri degli oblò (x, y, z)"""
    centri = []
    v = v.copy()
    quota_alta = q['oblo_sotto']
    for lato in (1, -1):
        img, liscio, (z0, y0, passo) = profilo(v, t, lato)
        conca = (liscio - img > .09) & (liscio - img < 1.2) & (img > -1e8)
        lab, _ = ndimage.label(conca)
        miei = []
        for sl in ndimage.find_objects(lab):
            alto, largo = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
            y = y0 + (sl[0].start + sl[0].stop) / 2 * passo
            z = z0 + (sl[1].start + sl[1].stop) / 2 * passo
            if 2 <= alto <= 9 and 2 <= largo <= 9 and 1.5 < y < quota_alta:
                x = liscio[int((y - y0) / passo), int((z - z0) / passo)]
                miei.append((x * lato, y, z))
        # solo le file vere: un oblò ha dei vicini alla sua quota
        miei = np.array([c for c in miei if sum(abs(c[1] - d[1]) < .35 for d in miei) >= 8]).reshape(-1, 3)
        centri.append(miei)
        iy = np.clip(((v[:, 1] - y0) / passo).astype(int), 0, img.shape[0] - 1)
        iz = np.clip(((v[:, 2] - z0) / passo).astype(int), 0, img.shape[1] - 1)
        rif = liscio[iy, iz]
        scarto = rif - v[:, 0] * lato
        fianco = (v[:, 1] > 1.0) & (v[:, 1] < quota_alta) & (rif > q['mezza_minima'])
        onde = fianco & (np.abs(scarto) < .1)
        vicino = np.zeros(len(v), bool)
        for c in miei:
            vicino |= np.hypot(v[:, 1] - c[1], v[:, 2] - c[2]) < .55
        sposta = onde | (fianco & vicino & (scarto > 0) & (scarto < 1.2))
        v[sposta, 0] = rif[sposta] * lato
    return v, np.concatenate(centri)


def orlo(v, q):
    """i denti lasciati lungo il bordo del ponte dal vecchio piano: tutti giù, appena sotto il tavolato"""
    z = q['ponte']
    ix, iz, raggio_x, raggio_z = q['isola']
    isola = (np.abs(v[:, 0] - ix) < raggio_x) & (np.abs(v[:, 2] - iz) < raggio_z)
    k = (v[:, 1] > z - .05) & (v[:, 1] < z + .7) & ~isola
    v = v.copy()
    v[k, 1] = z - .08
    return v


def normali_nette(v, t, gradi):
    """normali per angolo di faccia: oltre «gradi» lo spigolo resta vivo; il resto pesato sull'area, così le pareti restano piane.
    Torna anche, per ogni lato di ogni faccia, se è uno spigolo vivo sporgente (+1), rientrante (-1) o niente"""
    _, saldato = np.unique(np.round(v * 500).astype(np.int64), axis=0, return_inverse=True)
    s = saldato.ravel()[t]
    n, a = facce(v, t)
    nf = len(t)
    lati = np.sort(np.stack([s[:, [1, 2]], s[:, [2, 0]], s[:, [0, 1]]], 1).reshape(-1, 2), axis=1)   # il lato k sta di fronte al vertice k
    _, quale = np.unique(lati, axis=0, return_inverse=True)
    ordine = np.argsort(quale.ravel(), kind='stable')
    q = quale.ravel()[ordine]
    coppie = np.nonzero(q[1:] == q[:-1])[0]
    e1, e2 = ordine[coppie], ordine[coppie + 1]
    f1, f2 = e1 // 3, e2 // 3
    liscio = (n[f1] * n[f2]).sum(1) > np.cos(np.radians(gradi))
    vivo = np.zeros(nf * 3, np.int8)
    opposto = v[t[f2, e2 % 3]] - v[t[f1, (e1 % 3 + 1) % 3]]
    segno = np.where((opposto * n[f1]).sum(1) < 0, 1, -1)
    lungo = np.linalg.norm(v[t[f1, (e1 % 3 + 1) % 3]] - v[t[f1, (e1 % 3 + 2) % 3]], axis=1) > .6
    spigolo = ((n[f1] * n[f2]).sum(1) < np.cos(np.radians(65))) & lungo      # consumo e ombra solo sugli angoli veri, non sui tondi
    for e in (e1, e2):
        vivo[e[spigolo]] = segno[spigolo]
    # gli angoli (faccia, vertice) uniti attraverso i lati lisci
    da, a_ = [], []
    for k1 in (1, 2):
        c1 = f1[liscio] * 3 + (e1[liscio] % 3 + k1) % 3
        punto = s.ravel()[c1]
        c2 = f2[liscio][:, None] * 3 + np.arange(3)[None]
        c2 = c2[s.ravel()[c2] == punto[:, None]]
        if len(c2) != len(c1):                       # facce degeneri: il punto compare due volte
            buoni = (s.ravel()[f2[liscio][:, None] * 3 + np.arange(3)] == punto[:, None])
            c2 = f2[liscio] * 3 + buoni.argmax(1)
            c1, c2 = c1[buoni.any(1)], c2[buoni.any(1)]
        da.append(c1)
        a_.append(c2)
    da, a_ = np.concatenate(da), np.concatenate(a_)
    _, gruppo = connected_components(coo_matrix((np.ones(len(da)), (da, a_)), (nf * 3, nf * 3)), directed=False)
    somma = np.zeros((gruppo.max() + 1, 3))
    np.add.at(somma, gruppo, np.repeat(n * np.maximum(a, 1e-7)[:, None], 3, axis=0))
    somma /= np.maximum(np.linalg.norm(somma, axis=1), 1e-12)[:, None]
    nc = somma[gruppo]
    storte = np.linalg.norm(nc, axis=1) < .5
    nc[storte] = np.repeat(n, 3, axis=0)[storte]
    nc[np.linalg.norm(nc, axis=1) < .5] = (0, 1, 0)
    return gruppo, nc, vivo.reshape(nf, 3)


# ------------------------------------------------------------------ la pittura

def _dentro(q, largo, alto, margine):
    """pixel coperti dal triangolo q (3,2): (fetta, maschera, pesi baricentrici)"""
    x0, y0 = np.floor(q.min(0) - margine).astype(int)
    x1, y1 = np.ceil(q.max(0) + margine).astype(int)
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, largo - 1), min(y1, alto - 1)
    if x1 < x0 or y1 < y0:
        return None
    a, b, c = q
    den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(den) < 1e-9:
        return None
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
    l0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / den
    l1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / den
    l = np.stack([l0, l1, 1 - l0 - l1], -1)
    h = abs(den) / np.maximum(np.linalg.norm(q[[1, 2, 0]] - q[[2, 0, 1]], axis=1), 1e-9)      # altezze in pixel
    return (slice(y0, y1 + 1), slice(x0, x1 + 1)), (l * h).min(-1) >= -margine, l


def stendi(v, uv, t, nc, vivo, lato):
    """di ogni punto della texture: faccia, posto, normale, distanza dallo spigolo vivo (+ sporgente, - rientrante)"""
    faccia = np.full((lato, lato), -1, np.int32)
    posto = np.zeros((lato, lato, 3), np.float32)
    nor = np.zeros((lato, lato, 3), np.float32)
    bordo = np.full((2, lato, lato), 9.0, np.float32)
    n3 = nc.reshape(-1, 3, 3)
    _, a = facce(v, t)
    Q = uv[t] * lato
    alte = 2 * a[:, None] / np.maximum(np.linalg.norm(v[t][:, [1, 2, 0]] - v[t][:, [2, 0, 1]], axis=2), 1e-9)   # metri
    for margine in (0.0, 1.5):
        libero = faccia < 0
        for i in range(len(t)):
            r = _dentro(Q[i], lato, lato, margine)
            if r is None:
                continue
            sl, m, l = r
            if margine:
                m = m & libero[sl]
            if not m.any():
                continue
            w = np.clip(l[m], 0, 1)
            w /= w.sum(1)[:, None]
            faccia[sl][m] = i
            posto[sl][m] = w @ v[t[i]]
            nor[sl][m] = w @ n3[i]
            for c, segno in ((0, 1), (1, -1)):
                k = vivo[i] == segno
                d = (w[:, k] * alte[i, k]).min(1) if k.any() else 9.0
                bordo[c][sl][m] = d
    pieno = faccia >= 0
    _, (ry, rx) = ndimage.distance_transform_edt(~pieno, return_indices=True)
    nor /= np.maximum(np.linalg.norm(nor, axis=-1, keepdims=True), 1e-6)
    return faccia[ry, rx], posto[ry, rx], nor[ry, rx].astype(np.float32), bordo[:, ry, rx], pieno


def pareti_larghe(v, t, posto, n, dove, mezza=.8):
    """fra i punti «dove», quelli su una parete che continua per «mezza» metri di qua e di là: porte e finestre solo lì, non sui
    tubi degli alberi e sugli spigoli delle casse"""
    _, a = facce(v, t)
    caso = np.random.default_rng(1)
    q = np.minimum((a * 40).astype(int) + 1, 4000)
    di = np.repeat(np.arange(len(t)), q)
    w = np.sort(caso.random((len(di), 2)), axis=1)
    w = np.stack([w[:, 0], w[:, 1] - w[:, 0], 1 - w[:, 1]], 1)
    albero = cKDTree((v[t][di] * w[..., None]).sum(1))
    p, nn = posto[dove], n[dove]
    lungo = np.cross(nn, (0, 1, 0))
    lungo /= np.maximum(np.linalg.norm(lungo, axis=1), 1e-6)[:, None]
    si = np.ones(len(p), bool)
    for verso in (mezza, -mezza):
        si &= albero.query(p + lungo * verso, distance_upper_bound=.25, workers=2)[0] < .25
    esce = np.zeros(dove.shape, bool)
    esce[dove] = si
    return esce


def ombra_pulita(ao, faccia, t, lato):
    """i pezzi piccoli della texture (cannoni, ringhiere) hanno l'ombra a coriandoli: una sola per pezzo"""
    nv = t.max() + 1
    _, pezzo = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 0]], np.r_[t[:, 1], t[:, 2]])), (nv, nv)), directed=False)
    di = pezzo[t[:, 0]][faccia]
    quanti = np.bincount(di.ravel(), minlength=pezzo.max() + 1)
    media = np.bincount(di.ravel(), ao.ravel(), pezzo.max() + 1) / np.maximum(quanti, 1)
    piccolo = quanti[di] < 1200
    return np.where(piccolo, np.maximum(media[di], .55), ao).astype(np.float32)


def dipingi(q, L, posto, n, bordo, ao, centri, piana, tinte):
    x, y, z = (posto[..., k] for k in range(3))
    ny = n[..., 1]
    pz = np.linalg.norm(np.diff(posto, axis=1, prepend=posto[:, :1]), axis=-1)
    pm = np.clip(pz, .04, .14).astype(np.float32)              # quanto è grande un punto della texture, in metri
    muro = np.abs(ny) < .55
    lungo = np.where(np.abs(n[..., 0]) > np.abs(n[..., 2]), z, x).astype(np.float32)
    ix, iz, rx, rz = q['isola']
    isola = (y > q['ponte'] + .3) & (np.abs(x - ix) < rx) & (np.abs(z - iz) < rz)
    largo_isola = isola & piana(isola & muro)                      # le pareti vere dell'isola, non tubi e traverse

    col = np.empty(posto.shape, np.float32)
    col[...] = B.srgb(L['sotto_acqua'])
    for f in L['fasce']:
        col += (B.srgb(f['colore']) - col) * _copre(f['da'] - y, pm)[..., None]
    ruv = np.full(y.shape, .5, np.float32)
    h = np.zeros(y.shape, np.float32)

    def tinta(k, colore, forza=1.0):
        col[...] += (B.srgb(colore) - col) * (k * forza)[..., None]

    def scurisci(k, quanto):
        col[...] *= (1 - quanto * k)[..., None]

    sopra = y > 1.0
    # coperte, passerelle, tetti: ferro scuro; ciò che guarda in giù sta in ombra
    su = _copre(.72 - ny, .12) * sopra
    tinta(su, '#353A3F', .9)
    ruv += su * .18
    scurisci(_copre(ny + .6, .15) * sopra, .3)

    # lamiere: corsi e giunte di testa sfalsate, ognuna di una tinta appena diversa
    for dove, alto, largo, quanto in ((muro & sopra & ~isola, 2.1, 7.3, .2), (muro & largo_isola, 2.4, 4.2, .12)):
        base = y - (q['ponte'] if alto == 2.4 else 0.0)
        corso = np.floor(base / alto)
        lam = np.floor(lungo / largo + (corso % 2) * .5)
        tono = (np.sin(corso * 127.1 + lam * 311.7) * 43758.5453) % 1.0
        col *= (1 + (tono - .5) * quanto * dove)[..., None]
        ruv += ((tono * 7.3) % 1.0 - .5) * .1 * dove
        oriz = _copre(_passo(base, alto) - .055, pm) * dove
        vert = _copre(_passo(lungo, largo, (corso % 2) * largo * .5) - .045, pm) * dove
        labbro = _copre(_passo(base, alto, -.13) - .045, pm) * dove
        scurisci(np.maximum(oriz, vert), .5)
        tinta(labbro, '#A9B2B8', .3)
        h += labbro * .012 - np.maximum(oriz, vert) * .025

    # oblò dove l'originale aveva le conche: vetro nero, ghiera chiara, la ruggine che cola sotto
    for c in centri:
        si = muro & (np.abs(y - c[1]) < 2.4) & (np.abs(z - c[2]) < .7) & (np.abs(x - c[0]) < .7)
        if not si.any():
            continue
        dy, dz = y[si] - c[1], z[si] - c[2]
        d, p = np.hypot(dy, dz), pm[si]
        vetro = _copre(d - .24, p)
        ghiera = _copre(np.abs(d - .33) - .075, p)
        cola = _copre(np.abs(dz) - .09, p) * np.clip(1 + (dy + .4) / 1.9, 0, 1) * (dy < -.4)
        k = col[si]
        k += (B.srgb('#4A3424') - k) * (cola * .6)[:, None]
        k += (B.srgb('#B4BDC3') - k) * (ghiera * .65)[:, None]
        k += (B.srgb('#06080A') - k) * vetro[:, None]
        k *= (1 - .5 * _copre(np.abs(d - .45) - .04, p) * (dy < 0))[:, None]
        col[si] = k
        h[si] += ghiera * .045 - vetro * .03
        ruv[si] -= vetro * .2

    # porte stagne sulle pareti interne della galleria e al piede dell'isola
    for dove, base, passo, sfasa in ((muro & (np.abs(x) < q['mezza_galleria']) & ~isola, q['ponte'] - 6.6, 13.0, 4.0), (muro & largo_isola, q['ponte'] + .15, 5.2, 1.3)):
        a = (((lungo - sfasa) / passo + .5) % 1.0 - .5) * passo
        d = _rettangolo(a, y - base - 1.0, .48, .95)
        si = dove & (np.abs(y - base - 1.0) < 1.4)
        telaio = _copre(np.abs(d - .09) - .06, pm) * si
        buio = _copre(d, pm) * si
        tinta(telaio, '#B0BAC1', .45)
        scurisci(buio, .6)
        h += telaio * .03 - buio * .015

    # l'isola: finestre di plancia con la loro cornice, e le scale
    for quota in q['finestre']:
        si = muro & largo_isola & (np.abs(y - q['ponte'] - quota) < .9)
        b = y - q['ponte'] - quota
        fascia = _copre(np.abs(b) - .4, pm) * si
        luce = fascia * _copre(.11 - _passo(lungo, .9), pm)
        tinta(fascia, '#9AA5AD', .85)
        tinta(luce, '#081016', .96)
        tinta(luce * np.clip(b / .4, 0, 1), '#56768A', .5)
        cornice = _copre(np.abs(b - .56) - .09, pm) * si
        tinta(cornice, '#B2BCC3', .75)
        scurisci(_copre(np.abs(b - .76) - .09, pm) * si, .45)
        h += cornice * .06 - luce * .025
        ruv -= luce * .2
    a = (((lungo - 2.2) / 6.5 + .5) % 1.0 - .5) * 6.5
    si = muro & largo_isola & (y < q['ponte'] + 8.0)
    scala = np.maximum(_copre(np.abs(np.abs(a) - .28) - .045, pm), _copre(_passo(y, .36) - .04, pm) * (np.abs(a) < .28)) * si
    tinta(scala, '#161B20', .75)
    h += scala * .03

    # spigoli vivi: vernice consumata su quelli sporgenti, ombra stretta nei rientri. È ciò che toglie l'aria di pasta molle
    filo = _copre(bordo[0] - .09, pm) * sopra
    tinta(filo, '#B8C1C7', np.where(isola, .12, .3))
    scurisci(np.clip(1 - bordo[1] / .35, 0, 1) * sopra, .4)

    # le macchie della ricetta (la bocca nera del fumaiolo); lì i numeri sono quelli di Blender: x destra, y avanti, z alto
    for m in tinte:
        cx, cy, cz = m['centro']
        rx_, ry_, rz_ = m['raggi']
        k = ((x - cx) / rx_) ** 2 + ((y - cz) / rz_) ** 2 + ((z + cy) / ry_) ** 2 < 1
        col[k] = B.srgb(m['colore'])

    # poca sporcizia, larga e pulita: sale al galleggiamento, qualche colatura
    grana = B.rumore(posto, [5.0, 3.0, 9.0], 3)
    col *= (.95 + grana * .10)[..., None]
    sale = np.clip(1 - np.abs(y - 1.5) / 1.8, 0, 1) * B.rumore(posto, [1.2, .8, 5.0], 7) ** 2
    tinta(sale, '#A9B0B2', .35)
    cola = np.clip((B.rumore(posto, [7.0, 5.0, .45], 11) - .66) * 5, 0, 1) * muro * sopra * (B.rumore(posto, [9.0, 3.0, 9.0], 12) > .5)
    tinta(cola.astype(np.float32), '#54382A', .4)
    col *= ((.74 + .26 * ao) * np.where(isola, 1.3, np.where(y > .6, 1.15, 1.0)))[..., None]
    return col, np.clip(ruv, .42, .9), h


def rilievo(h, posto):
    """dal rilievo in metri alla mappa delle normali; ai bordi dei pezzi della texture resta piana"""
    pend = []
    for asse in (1, 0):
        passo = np.linalg.norm(np.gradient(posto, axis=asse), axis=-1)
        pend.append(np.where(passo < .3, np.clip(np.gradient(h, axis=asse) / np.maximum(passo, .04), -1.2, 1.2), 0))
    n = np.ones(h.shape + (3,), np.float32)
    n[..., 0] = -pend[0]
    n[..., 1] = pend[1]                                          # la riga 0 è in alto, il verde guarda in su
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * .5 + .5


def scrivi(via, a, qualita, mezza_a=None):
    b = (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
    i = Image.fromarray(b)
    i.save(via + '.webp', quality=qualita, method=5)
    i.resize((mezza_a, mezza_a), Image.LANCZOS).save(via + '_telefono.webp', quality=qualita, method=5)


def rivesti(nome, fuori=None, lato=None):
    da = os.path.join(MEZZI, nome)
    fuori = fuori or da
    os.makedirs(fuori, exist_ok=True)
    ricetta = json.load(open(os.path.join(QUI, 'ricette', nome + '.json'), encoding='utf-8'))
    scheda = json.load(open(os.path.join(da, 'scheda.json'), encoding='utf-8'))
    R = ricetta['rivesti']
    occhi = scheda['punti']['occhi'][0]
    q = dict(R, ponte=scheda['ponte']['quota'], isola=(occhi[0], occhi[2], 9.0, 20.0), oblo_sotto=scheda['ponte']['quota'] - 7.0)

    g = Glb(os.path.join(da, nome + '.glb'))
    at = g.scafo['attributes']
    v = g.leggi(at['POSITION']).astype(np.float64)
    uv = g.leggi(at['TEXCOORD_0']).astype(np.float64)
    t = g.leggi(g.scafo['indices']).astype(np.int64).reshape(-1, 3)
    centri_file = os.path.join(QUI, 'ricette', nome + '_oblo.json')
    v2, centri = oblo_e_fianchi(v, t, q)
    if len(centri) < 40 and os.path.exists(centri_file):         # al secondo giro le conche non ci sono più: valgono quelle di prima
        centri = np.array(json.load(open(centri_file)))
    v2 = orlo(v2, q)
    print('oblò', len(centri), '· vertici spostati', int((np.abs(v2 - v).max(1) > 1e-3).sum()))

    gruppo, nc, vivo = normali_nette(v2, t, R['spigoli'])
    # un vertice per ogni coppia (vertice di prima, gruppo di spigoli)
    chiave = np.stack([t.ravel(), gruppo], 1)
    _, primo, nuovo = np.unique(chiave, axis=0, return_index=True, return_inverse=True)
    di = t.ravel()[primo]
    g.metti(at['POSITION'], v2[di])
    g.metti(at['NORMAL'], nc[primo])
    g.metti(at['TEXCOORD_0'], uv[di])
    indici = nuovo.ravel()
    a = g.j['accessors'][g.scafo['indices']]
    a['componentType'] = 5125 if len(primo) > 65535 else 5123
    g.metti(g.scafo['indices'], indici.reshape(-1, 1))
    g.scrivi(os.path.join(fuori, nome + '.glb'))
    print('vertici', len(v), '→', len(primo))

    orm = np.asarray(Image.open(os.path.join(da, nome + '_orm.webp')).convert('RGB'), np.float32)[..., 0] / 255
    lato = lato or orm.shape[0]
    if lato != orm.shape[0]:
        orm = np.asarray(Image.fromarray((orm * 255).astype(np.uint8)).resize((lato, lato)), np.float32) / 255
    faccia, posto, nor, bordo, _ = stendi(v2, uv, t, nc, vivo, lato)
    ao = ombra_pulita(orm, faccia, t, lato)
    col, ruv, h = dipingi(q, ricetta['livrea'], posto, nor, bordo, ao, centri, lambda dove: pareti_larghe(v2, t, posto, nor, dove), ricetta.get('tinte', []))
    base = os.path.join(fuori, nome + '_')
    scrivi(base + 'colore', B.a_srgb(col), 88, lato // 2)
    scrivi(base + 'normali', rilievo(h, posto), 90, lato // 4)
    scrivi(base + 'orm', np.stack([ao, ruv, np.zeros_like(ruv)], -1), 80, lato // 4)
    with open(centri_file, 'w') as f:
        json.dump([[round(float(k), 2) for k in c] for c in centri], f, separators=(',', ':'))


if __name__ == '__main__':
    argomenti = sys.argv[1:]
    dove = argomenti[argomenti.index('--fuori') + 1] if '--fuori' in argomenti else None
    rivesti(argomenti[0], dove)
