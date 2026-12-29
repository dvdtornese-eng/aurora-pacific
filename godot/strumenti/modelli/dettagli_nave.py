"""I particolari dipinti su una nave vista da vicino: corsi di lamiera, oblò, porte, scale, finestre di plancia sullo scafo e
sull'isola; comenti, ferri, cavi e bordo sul ponte di volo. Tutto nelle texture (colore, ruvidità, rilievo): la forma non si tocca.
Si accende con la voce «dettagli» nella ricetta di prepara_nave.py; le altre navi non cambiano.

Punti in metri nel sistema di Blender (x destra, y avanti, z alto).
"""
import numpy as np
from scipy import ndimage, sparse
from scipy.spatial import cKDTree

import base as B


def _copre(d, pm):
    """d: distanza con segno in metri (negativa = dentro) → copertura 0..1 senza scalette"""
    return np.clip(.5 - d / pm, 0, 1).astype(np.float32)


def _passo(v, passo, sfasa=0.0):
    """distanza dalla linea più vicina di una griglia"""
    return np.abs(((v - sfasa) / passo + .5) % 1.0 - .5) * passo


def _rettangolo(a, b, mezzo_a, mezzo_b):
    return np.maximum(np.abs(a) - mezzo_a, np.abs(b) - mezzo_b)


def leviga(o, giri=8, netto=.45, al_piu=.22):
    """toglie le gobbe molli dell'originale senza arrotondare gli spigoli (filtro bilaterale delle normali delle facce, poi i vertici le
    seguono): le pareti tornano piane. I bordi aperti stanno fermi e nessun vertice si sposta più di «al_piu» metri"""
    m = o.data
    v = np.empty(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get('co', v)
    v = v.reshape(-1, 3).astype(float)
    t = np.array([q.vertices[:] for q in m.polygons])                 # tutti triangoli, dopo la riduzione
    nf = len(t)
    vf = sparse.csr_matrix((np.ones(nf * 3), (np.repeat(np.arange(nf), 3), t.ravel())), shape=(nf, len(v)))
    i, j = (vf @ vf.T).nonzero()                                      # facce che si toccano, anche in un punto solo

    def facce(q):
        a, b, c = q[t[:, 0]], q[t[:, 1]], q[t[:, 2]]
        k = np.cross(b - a, c - a)
        lung = np.linalg.norm(k, axis=1)
        return k / np.maximum(lung, 1e-12)[:, None], lung / 2, (a + b + c) / 3
    n, area, c = facce(v)
    d2 = ((c[i] - c[j]) ** 2).sum(1)
    peso = area[j] * np.exp(-d2 / (2 * (d2.mean() + 1e-9) * 2))
    for _ in range(giri):
        w = peso * np.exp(-((n[i] - n[j]) ** 2).sum(1) / (2 * netto * netto))
        s = np.stack([np.bincount(i, w * n[j, k], nf) for k in range(3)], 1)
        lung = np.linalg.norm(s, axis=1)
        n = np.where(lung[:, None] > 1e-12, s / np.maximum(lung, 1e-12)[:, None], n)
    lati = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), axis=1)
    lati, quanti = np.unique(lati, axis=0, return_counts=True)
    fermi = np.zeros(len(v), bool)
    fermi[lati[quanti == 1].ravel()] = True
    fermi |= ((v < v.min(0) + .3) | (v > v.max(0) - .3)).any(1)      # gli estremi: le misure della nave restano quelle
    nn, aa, _ = facce(v)
    nv = np.stack([np.bincount(t.ravel(), np.repeat(nn[:, k] * aa, 3), len(v)) for k in range(3)], 1)
    nv /= np.maximum(np.linalg.norm(nv, axis=1), 1e-12)[:, None]
    coppie = cKDTree(v).query_pairs(.5, output_type='ndarray')       # pali, canne, ringhiere: dietro c'è subito l'altra faccia,
    di_schiena = coppie[(nv[coppie[:, 0]] * nv[coppie[:, 1]]).sum(1) < -.6]   # e a levigarli si assottigliano in punte
    fermi[di_schiena.ravel()] = True
    di_quante = np.maximum(np.bincount(t.ravel(), minlength=len(v)), 1)
    nuovo = v.copy()
    for _ in range(giri * 2):
        c = nuovo[t].mean(1)
        passo = np.zeros_like(v)
        for k in range(3):
            q = n * (n * (c - nuovo[t[:, k]])).sum(1)[:, None]
            for a in range(3):
                passo[:, a] += np.bincount(t[:, k], q[:, a], len(v))
        nuovo = nuovo + passo / di_quante[:, None]
        scarto = nuovo - v
        lung = np.linalg.norm(scarto, axis=1)
        nuovo = np.clip(v + scarto * np.minimum(1, al_piu / np.maximum(lung, 1e-9))[:, None], v.min(0), v.max(0))
        nuovo[fermi] = v[fermi]
    m.vertices.foreach_set('co', nuovo.astype(np.float32).ravel())
    m.update()
    B.di('levigato', o.name, f'spostamento medio {np.linalg.norm(nuovo - v, axis=1).mean() * 100:.1f} cm')


def scafo(r, p, n, pieno, col, z_ponte):
    """colore già tinto (lineare) e posto/normale di ogni punto della texture → colore, ruvidità aggiunta, rilievo in metri"""
    D = r['dettagli']
    x, y, z = (p[..., k].astype(np.float32) for k in range(3))
    du = np.linalg.norm(np.gradient(p, axis=1), axis=-1)
    pm = np.clip(du, .02, .09).astype(np.float32)                 # quanto è grande un punto della texture, in metri
    muro = (np.abs(n[..., 2]) < .5) & pieno
    lungo = np.where(np.abs(n[..., 0]) > np.abs(n[..., 1]), y, x)    # la direzione che corre lungo la parete
    isola = (z > z_ponte + .4) & (x > D['isola_da_x'])
    fianco = muro & (z < z_ponte - 1.6) & (z > D['oblo_righe'][0] - 1.5)
    h = np.zeros(z.shape, np.float32)
    ruv = np.zeros(z.shape, np.float32)
    col[isola] *= D['isola_chiara']                               # in ombra di cielo l'isola usciva un blocco scuro

    def scurisci(k, quanto):
        col[...] *= (1 - quanto * k)[..., None]

    def tinta(k, colore, forza=1.0):
        col[...] += (B.srgb(colore) - col) * (k * forza)[..., None]

    # ciò che guarda in su è blu di coperta, come il ponte: toglie il «nevicato» dell'originale; dentro l'aviorimessa è buio
    tinta(np.clip((n[..., 2] - .3) / .3, 0, 1).astype(np.float32) * (pieno & (z > 3.0)), '#2C3945', .8)
    h_ = D['aviorimessa']
    dentro_h = ((np.abs(x) < h_['mezza']) & (z > h_['z'][0]) & (z < h_['z'][1])).astype(np.float32)
    scurisci(dentro_h, .6)

    # gli impianti a lato del ponte: ferro scuro, così le loro gobbe si leggono come armi e non come pasta chiara
    impianti = pieno & (np.abs(x) > D['canne_da_x'] - 3.3) & (z > z_ponte - 3.0) & (z < z_ponte + .5) & (n[..., 2] > .1)
    tinta(impianti.astype(np.float32), '#2B343B', .7)

    # canne e affusti che sporgono dai ballatoi: brunito, non la stessa pasta dello scafo
    canne = pieno & (np.abs(x) > D['canne_da_x']) & (z > z_ponte - 4.0) & (z < z_ponte + .5)
    col[canne] = B.srgb('#23272A')

    # sotto il bordo del ponte c'è il ballatoio: in ombra, con candelieri e corrimano, non un cordone bianco
    ballatoio = pieno & (z > z_ponte - 1.5) & (z < z_ponte + .1) & (np.abs(x) < D['canne_da_x'] - 3.0) & ((np.abs(x) > 8.0) | (np.abs(y) > 95))
    tinta(ballatoio.astype(np.float32), '#26303A', .85)
    b = z - (z_ponte - 1.5)
    ritto = ballatoio & (np.abs(n[..., 2]) < .35)
    corrimano = _copre(np.minimum(np.abs(b - .45), np.abs(b - .95)) - .03, pm) * ritto
    candelieri = _copre(_passo(np.where(np.abs(n[..., 0]) > np.abs(n[..., 1]), y, x), 1.83) - .035, pm) * (b < .95) * ritto
    tinta(np.maximum(corrimano, candelieri), '#77838C', .55)

    # corsi di lamiera: un comento scuro con il labbro chiaro sotto, e le giunte di testa sfalsate
    for dove, alto, largo in ((fianco, 2.1, 7.3), (muro & isola, 1.5, 3.6)):
        corso = np.floor(z / alto)
        oriz = _copre(_passo(z, alto) - .03, pm) * dove
        vert = _copre(_passo(lungo, largo, (corso % 2) * largo * .5) - .025, pm) * dove
        labbro = _copre(_passo(z, alto, -.07) - .025, pm) * dove
        scurisci(np.maximum(oriz, vert), .42)
        tinta(labbro, '#AEB8BF', .22)
        h -= np.maximum(oriz, vert) * .012
        h += labbro * .006
        # teste dei chiodi lungo i comenti
        chiodi = _copre(np.hypot(_passo(lungo, .42), _passo(z, alto, .17)) - .045, pm) * dove
        tinta(chiodi, '#B9C1C6', .25)
        h += chiodi * .008

    def oblo(dove, quota, passo, raggio, sfasa):
        nonlocal col, h, ruv
        d = np.hypot(_passo(lungo, passo, sfasa), z - quota)
        si = dove & (np.abs(z - quota) < .6)
        vetro = _copre(d - raggio, pm) * si
        anello = _copre(np.abs(d - raggio - .05) - .05, pm) * si
        aperto = np.sin(np.floor((lungo - sfasa) / passo + .5) * 78.23 + quota * 3.1) > -.72    # qualcuno è tappato
        vetro *= aperto
        tinta(anello * aperto, '#9AA5AD', .5)
        tinta(vetro, '#07090B', .9)
        sotto = dove & (z < quota - raggio) & (z > quota - 1.5)
        cola = _copre(_passo(lungo, passo, sfasa) - .05, pm) * sotto * np.clip((z - quota + 1.5) / 1.2, 0, 1)
        tinta(cola * B.rumore(p, [3.0, 3.0, 9.0], 41), '#4A3526', .55)
        h += anello * .03 - vetro * .02
        ruv -= vetro * .3

    for q in D['oblo_righe']:
        oblo(fianco, q, 2.45, .19, 0.0)
    for q in D['oblo_isola']:
        oblo(muro & isola, z_ponte + q, 1.7, .17, .4)

    # porte stagne dell'isola e dei fianchi: un contorno scuro, il telaio chiaro, due cerniere e il volantino
    for dove, base, passo, sfasa in [(muro & isola, z_ponte + q, 7.0, 1.3) for q in D['porte_isola']] + [(fianco, D['porte_scafo'], 19.0, 6.0)]:
        a, b = ((lungo - sfasa) / passo + .5) % 1.0, z - (base + 1.0)
        a = (a - .5) * passo
        d = _rettangolo(a, b, .45, .9)
        si = dove & (np.abs(b) < 1.3)
        tinta(_copre(np.abs(d - .08) - .05, pm) * si, '#AFB9C0', .55)
        buio = _copre(np.abs(d) - .04, pm) * si
        scurisci(buio, .7)
        volante = _copre(np.abs(np.hypot(a - .15, b) - .16) - .03, pm) * si
        cerniere = _copre(_rettangolo(a + .4, np.abs(b) - .55, .09, .05), pm) * si
        scurisci(np.maximum(volante, cerniere), .55)
        h += volante * .03 + cerniere * .02 - buio * .02

    # scale a pioli sulle pareti dell'isola
    for sfasa, passo in ((2.8, 11.0),):
        a = (((lungo - sfasa) / passo + .5) % 1.0 - .5) * passo
        si = muro & isola & (np.abs(a) < .5) & (z < z_ponte + D['scale_fino'])
        montanti = _copre(np.abs(np.abs(a) - .24) - .03, pm) * si
        pioli = _copre(_passo(z, .32) - .028, pm) * (np.abs(a) < .24) * si
        k = np.maximum(montanti, pioli)
        tinta(k, '#1B2026', .7)
        h += k * .025

    # finestre di plancia: una fascia di vetri scuri coi montanti chiari, sotto una cornice
    for q in D['finestre']:
        si = muro & isola & (y > D['finestre_da_y']) & (np.abs(z - z_ponte - q) < .9)
        b = z - z_ponte - q
        fascia = _copre(np.abs(b) - .42, pm) * si
        luce = fascia * _copre(.07 - _passo(lungo, .72), pm)
        tinta(fascia, '#8E99A1', .8)
        tinta(luce, '#0A1116', .95)
        riflesso = luce * np.clip(b / .42, 0, 1)
        tinta(riflesso, '#5C7A8C', .45)
        cornice = _copre(np.abs(b - .56) - .08, pm) * si
        tinta(cornice, '#A7B1B8', .6)
        ombra = _copre(np.abs(b - .72) - .06, pm) * si
        scurisci(ombra, .4)
        h += cornice * .06 + (fascia - luce) * .015 - luce * .02
        ruv -= luce * .35

    return col, ruv, h


def normali(base, h, p, pieno, muri, spiana):
    """la mappa delle normali cotta, più il rilievo dei particolari. «spiana» (0..1) toglie dai muri dello scafo le gobbe dell'originale"""
    n = base * 2 - 1
    k = np.where(muri, 1 - spiana, 1.0)
    n[..., :2] *= k[..., None]
    dentro = ndimage.binary_erosion(pieno, iterations=2)
    pend = []
    for asse in (1, 0):
        passo = np.linalg.norm(np.gradient(p, axis=asse), axis=-1)
        g = np.gradient(h, axis=asse) / np.maximum(passo, .02)
        pend.append(np.where(dentro & (passo < .25), np.clip(g, -1.4, 1.4), 0))
    n[..., 0] -= pend[0]
    n[..., 1] += pend[1]                                          # la riga 0 è in alto, il verde guarda in su
    n[..., 2] = np.maximum(n[..., 2], .2)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return (n * .5 + .5).astype(np.float32)


def ponte(r, col, ruv, met, h, p, xx, yy, pm, m):
    """sopra il legno già dipinto: comenti fra le tavole, ferri d'ancoraggio con gli occhielli, cavi tesi, golfari e bordo.
    m: la mezza larghezza del ponte a ogni riga"""
    P = r['ponte']
    forma = h.shape
    X, Y = np.broadcast_to(xx, forma), np.broadcast_to(yy, forma)

    def tinta(k, colore, forza=1.0):
        col[...] += (B.srgb(colore) - col) * (k * forza)[..., None]

    def scurisci(k, quanto):
        col[...] *= (1 - quanto * k)[..., None]

    # il comento di pece fra una tavola e l'altra (una riga ogni tre, più netta: si legge anche da lontano)
    comento = _copre(_passo(Y, .152) - .012, pm)
    grosso = _copre(_passo(Y, .456) - .022, pm)
    scurisci(np.maximum(comento * .5, grosso), .5)
    h -= comento * .004 + grosso * .004
    # assi scolorite a gruppi: chiazze con il taglio netto delle tavole, non macchie sfumate
    tav = np.floor(Y / .456)
    pezzo = np.floor((X + 40) / 3.1 + (tav * .37) % 1.0)
    caso = (np.sin(tav * 91.7 + pezzo * 47.3) * 43758.5453) % 1.0
    col *= (1 + (caso - .5) * .16)[..., None]
    tinta((caso > .94).astype(np.float32), '#6B7078', .12)
    # ferri d'ancoraggio: una lamiera incassata con gli occhielli ogni 90 cm
    ferro = _copre(_passo(Y + 400, 2.438, 1.2) - .065, pm)
    filo = _copre(np.abs(_passo(Y + 400, 2.438, 1.2) - .085) - .018, pm)
    tinta(ferro, '#20272E', .85)
    tinta(filo, '#76818A', .35)
    occhi = _copre(np.hypot(_passo(X, .9), _passo(Y + 400, 2.438, 1.2)) - .05, pm)
    tinta(occhi, '#8D969C', .55)
    met[...] = np.maximum(met, ferro * .35)
    ruv[...] = ruv * (1 - ferro) + .5 * ferro
    h += filo * .006 - ferro * .008 + occhi * .006
    # cavi d'arresto: il cavo teso sopra il legno, la sua ombra, i supporti e le pulegge ai capi
    Xc = X - P['corsia_x']
    for yc in P['cavi']:
        dentro = _copre(np.abs(Xc) - P['cavi_mezza'], pm)
        ombra = _copre(np.abs(Y - yc + .11) - .06, pm) * dentro
        cavo = _copre(np.abs(Y - yc) - .045, pm) * dentro
        archi = _copre(_rettangolo(_passo(Xc, 3.8, 1.9), Y - yc, .07, .16), pm) * dentro
        capi = _copre(_rettangolo(np.abs(Xc) - P['cavi_mezza'], Y - yc, .28, .28), pm)
        scurisci(ombra, .65)
        tinta(np.maximum(archi, capi), '#161B20', .9)
        tinta(cavo, '#B7BDC0', .95)
        tinta(_copre(np.hypot(np.abs(Xc) - P['cavi_mezza'], Y - yc) - .13, pm), '#9AA2A8', .8)
        met[...] = np.maximum(met, cavo * .75)
        ruv[...] = ruv * (1 - cavo) + .45 * cavo
        h += cavo * .03 + archi * .02 + capi * .025
    # piatti degli ascensori: la fessura nera, il telaio d'acciaio e gli angoli segnati
    for s in r['ascensori']:
        d = _rettangolo(X - s['x'], Y - s['y'], s['largo'] / 2, s['lungo'] / 2)
        telaio = _copre(np.abs(d + .2) - .13, pm)
        tinta(telaio, '#7D878F', .7)
        tinta(_copre(np.abs(d) - .06, pm), '#05070A', .95)
        angoli = telaio * ((np.abs(np.abs(X - s['x']) - s['largo'] / 2) < 1.4) & (np.abs(np.abs(Y - s['y']) - s['lungo'] / 2) < 1.4))
        tinta(angoli, '#C3C9CC', .7)
        met[...] = np.maximum(met, telaio * .4)
        h += telaio * .008
    # bordo: cordolo d'acciaio con il filo scuro e gli ombrinali
    dal_bordo = m - np.abs(X)
    cordolo = _copre(np.abs(dal_bordo - .2) - .14, pm)
    tinta(cordolo, '#8A949C', .75)
    tinta(_copre(np.abs(dal_bordo - .45) - .05, pm), '#0C1014', .85)
    buchi = _copre(_rettangolo(dal_bordo - .7, _passo(Y, 3.05), .09, .22), pm)
    tinta(buchi, '#0B0E12', .9)
    h += cordolo * .03 - buchi * .015
    return col, ruv, met, h
