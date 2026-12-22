"""Proporzioni vere: sposta i vertici a tratti lungo un asse, senza tagliare niente.

I modelli di Meshy sono belli ma non misurati: uno Zero può nascere con le ali corte e la coda lunga. Ogni voce dell'elenco dice
dove sta un punto nel modello e dove deve stare davvero; in mezzo si passa morbidi (curva monotona: non si piega e non si ripiega).

  "stazioni": [
    {"asse": "x", "specchio": true, "punti": [[0, 0], [0.6, 0.6], [4.9, 6.0]]},     ali più lunghe, fusoliera uguale
    {"asse": "z", "punti": [[-4.5, -4.5], [0, 0.2], [4.6, 4.56]]}                    lungo la fusoliera: -z è il muso
  ]

Numeri in metri nel sistema del gioco (x destra, y alto, -z avanti). «specchio»: vale uguale a destra e a sinistra.
«dove» (facoltativo): {"x": [a, b], "sfuma": m} limita la voce a una fascia, per esempio solo le ali.
"""
import numpy as np
from scipy import ndimage
from scipy.interpolate import PchipInterpolator

ASSE = {'x': (0, 1), 'y': (2, 1), 'z': (1, -1)}     # asse del gioco → (asse di Blender, segno)


def curva(punti):
    p = np.array(sorted(map(tuple, punti)), float)
    if np.any(np.diff(p[:, 0]) <= 0) or np.any(np.diff(p[:, 1]) <= 0):
        raise ValueError(f'stazioni: i punti devono crescere da tutte e due le parti: {punti}')
    if len(p) == 2:
        k = (p[1, 1] - p[0, 1]) / (p[1, 0] - p[0, 0])
        return lambda a: p[0, 1] + (a - p[0, 0]) * k
    f = PchipInterpolator(p[:, 0], p[:, 1])
    da, db = float(f.derivative()(p[0, 0])), float(f.derivative()(p[-1, 0]))

    def g(a):
        a = np.asarray(a, float)
        return np.where(a < p[0, 0], p[0, 1] + (a - p[0, 0]) * da, np.where(a > p[-1, 0], p[-1, 1] + (a - p[-1, 0]) * db, f(np.clip(a, p[0, 0], p[-1, 0]))))
    return g


def sposta(v, elenco):
    """v (n,3) in coordinate di Blender (x destra, y avanti, z alto) → copia spostata"""
    v = np.array(v, float)
    for e in elenco:
        i, s = ASSE[e['asse']]
        a = v[:, i] * s
        f = curva(e['punti'])
        n = np.sign(a) * f(np.abs(a)) if e.get('specchio') else f(a)
        if 'dove' in e:
            d = e['dove']
            w = np.ones(len(v))
            for nome, (j, sj) in ASSE.items():
                if nome in d:
                    b = v[:, j] * sj
                    b = np.abs(b) if d.get('specchio', nome == 'x') else b
                    m = max(d.get('sfuma', .2), 1e-3)
                    w *= np.clip((b - d[nome][0]) / m + .5, 0, 1) * np.clip((d[nome][1] - b) / m + .5, 0, 1)
            w = w * w * (3 - 2 * w)
            n = a + (n - a) * w
        v[:, i] = n * s
    return v


def stazioni(oggetto, elenco):
    """applica l'elenco alla maglia di un oggetto Blender già raddrizzato e in metri"""
    m = oggetto.data
    c = np.empty(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get('co', c)
    w = np.array(oggetto.matrix_world)
    v = c.reshape(-1, 3).astype(float) @ w[:3, :3].T + w[:3, 3]
    v = sposta(v, elenco)
    inv = np.linalg.inv(w)
    m.vertices.foreach_set('co', (v @ inv[:3, :3].T + inv[:3, 3]).astype(np.float32).ravel())
    m.update()
    return v.min(0), v.max(0)


# ------------------------------------------------------------------------------------------------ pianta di ali e piani di coda
def _contorno(punti, passo):
    """per ogni fascia di apertura larga «passo»: bordo davanti, bordo dietro e quota di mezzo, misurati sul modello. punti = (|x|, y, z)"""
    k = np.floor(punti[:, 0] / passo).astype(int)
    r = []
    for i in range(k.min(), k.max() + 1):
        p = punti[k == i]
        if len(p) > 3:
            r.append(((i + .5) * passo, p[:, 2].min(), p[:, 2].max(), (p[:, 1].min() + p[:, 1].max()) / 2))
    return np.array(r)


def _tacca(c, e):
    if 'tacca' in e:
        x0, x1 = e['tacca']
        z0, z1 = np.interp(x0, c[:, 0], c[:, 2]), c[c[:, 0] > x1, 2].max()
        k = c[:, 0] > x0
        c[k, 2] = np.minimum(c[k, 2], np.interp(c[k, 0], [x0, x1], [z0, z1]))


def _fitti(v, triangoli, dentro):
    """punti fitti sulle facce della zona, con x sempre positiva"""
    q = v[triangoli[dentro[triangoli].all(1)]]
    pesi = np.array([(1 - a / 6 - b / 6, a / 6, b / 6) for a in range(7) for b in range(7 - a)])
    q = np.einsum('kj,njc->nkc', pesi, q).reshape(-1, 3)
    q[:, 0] = np.abs(q[:, 0])
    return q


def _tondo(davanti, dietro, giri=3):
    """il contorno dato per punti, con gli angoli smussati (Chaikin) anche in punta"""
    p = np.array(davanti + dietro[::-1], float)
    for _ in range(giri):
        a, b = p[:-1], p[1:]
        p = np.concatenate([p[:1], np.stack([a * .75 + b * .25, a * .25 + b * .75], 1).reshape(-1, 2), p[-1:]])
    k = int(np.argmax(p[:, 0] > p[:, 0].max() - 1e-9)) + 1
    return {'davanti': p[:k].T, 'dietro': p[:k - 1:-1].T}


def _zona(v, e, da):
    k = np.abs(v[:, 0]) > da
    for nome, i in (('y', 1), ('z', 2)):
        if nome in e['dove']:
            k &= (v[:, i] >= e['dove'][nome][0]) & (v[:, i] <= e['dove'][nome][1])
    return k


def ricampiona(v, triangoli, e):
    """la stessa ala su una maglia pulita. La pelle dell'originale si misura punto per punto (apertura × radice della corda, sotto e sopra in fila,
    così il bordo davanti resta tondo), si tolgono gradini, solchi e strappi con una mediana e si porta nella pianta vera di «pianta».
    e["ricampiona"] = {"da": x vero dove si toglie l'ala dell'originale, "dentro": x vero dove comincia quella nuova (nella fusoliera: chiude il
    vuoto dietro la radice), "profilo": x vero da cui il profilo si misura, più in dentro resta quello, "passo": m}. Torna una griglia (apertura, giro, 3) della metà destra: giro va dal bordo dietro
    di sotto, al bordo davanti, al bordo dietro di sopra"""
    r = e['ricampiona']
    file, passo = 40, .05
    q = _fitti(v, triangoli, _zona(v, e, e['radice'][0]))
    q = q[q[:, 0] > e['radice'][0]]
    c = _contorno(q, e.get('passo', .05))
    _tacca(c, e)
    da, a = np.interp(q[:, 0], c[:, 0], c[:, 1]), np.interp(q[:, 0], c[:, 0], c[:, 2])
    t = (q[:, 2] - da) / np.maximum(a - da, 1e-4)
    q, t = q[t < 1.01], np.clip(t[t < 1.01], 0, 1)
    i, j = np.round(q[:, 0] / passo).astype(int), np.round(np.sqrt(t) * file).astype(int)
    n = i.max() + 1
    g = np.full((n, 2 * file + 1), np.nan)
    ordine = np.lexsort((q[:, 1], j, i))
    k = (i * (file + 1) + j)[ordine]
    fine = np.r_[np.nonzero(np.diff(k))[0], len(k) - 1]
    inizio = np.r_[0, fine[:-1] + 1]
    ii, jj = k[fine] // (file + 1), k[fine] % (file + 1)
    y = q[ordine, 1]
    # sotto e sopra si separano a metà altezza (una pelle può avere molti più punti dell'altra) e di ognuna si prende il punto all'80%:
    # non il più in fuori, che può essere uno strappo
    confine = np.array([d + np.searchsorted(y[d:f + 1], (y[d] + y[f]) / 2) for d, f in zip(inizio, fine)])
    g[ii, file - jj] = y[(inizio + (np.maximum(confine - 1, inizio) - inizio) * .2).astype(int)]
    g[ii, file + jj] = y[(np.minimum(confine, fine) + (fine - np.minimum(confine, fine)) * .8).astype(int)]
    g = g[tuple(ndimage.distance_transform_edt(np.isnan(g), return_distances=False, return_indices=True))]
    g = ndimage.gaussian_filter(ndimage.median_filter(g, (9, 5), mode='nearest'), (2, 1), mode='nearest')
    # in quale x del modello cade ogni x vera
    f = curva(e['x'])
    xo = np.linspace(e['x'][0][0], e['x'][-1][0], 4000)
    fine_ = e['x'][-1][1]
    X = np.r_[np.arange(r.get('dentro', r['da']), fine_ - .35, r.get('passo', .07)), fine_ - .35 * np.cos(np.linspace(0, np.pi / 2, 12))]
    x = np.interp(np.maximum(X, r.get('profilo', 0)), f(xo), xo)
    s = np.linspace(-1, 1, 2 * file + 1)
    p = np.stack(np.meshgrid(x / passo, (s + 1) * file, indexing='ij'))
    Y = ndimage.map_coordinates(g, p, order=1, mode='nearest')
    m, h = (Y + Y[:, ::-1]) / 2, (Y - Y[:, ::-1]) / 2                      # linea media e mezzo spessore (negativo sotto)
    T = np.broadcast_to(s ** 2, Y.shape)
    if 'sottile' in e:
        k = np.clip((X - e['sottile'][0]) / .4, 0, 1)[:, None] * np.clip((T - .4) / .6, 0, 1) ** 1.2
        h = h * (1 - k * (1 - e['sottile'][1]))
    if 'punta' in e:                                                       # la punta si chiude tonda anche vista di fronte
        h = h * np.sqrt(np.clip(1 - np.clip((X - e['punta']) / (fine_ - e['punta']), 0, 1) ** 2, .02, 1))[:, None]
    h = np.sign(s) * np.maximum(np.abs(h), np.minimum(.0035, .02 * np.abs(s)))
    filo = _tondo(e['davanti'], e['dietro'])
    k = lambda nome: np.interp(X, *filo.get(nome, np.array(e.get(nome, [[0, 0]]), float).T))[:, None]
    if 'mezzo' in e:
        m = m + k('mezzo') - np.interp(x, c[:, 0], ndimage.gaussian_filter1d(c[:, 3], 2, mode='nearest'))[:, None]
    return np.stack([np.broadcast_to(X[:, None], Y.shape), m + h, k('davanti') + T * (k('dietro') - k('davanti'))], -1)


def pianta(v, triangoli, e):
    """ali o piani di coda nella pianta vera, senza rifarli: ogni punto resta alla sua parte di corda, ma il bordo davanti e quello dietro vanno dove
    dice il disegno. v (n,3) nel sistema del gioco. e = {"dove": {"y": [a, b], "z": [a, b]}, "radice": [x0, x1] dove comincia e dove è piena,
    "x": [[modello, vero], …], "davanti": [[x vero, z], …], "dietro": […], "mezzo": [[x vero, y], …] facoltativo (diedro),
    "sottile": [x vero, quanto] facoltativo: da lì in fuori il bordo dietro si assottiglia, "tacca": [x0, x1] del modello: l'alettone finisce in x1,
    prima della punta, con un gradino; da x0 il bordo dietro va dritto fin lì, "sporge": [x0, x1] del modello: lì davanti all'ala c'è qualcosa
    (il tubo di Pitot) che non è il bordo: il bordo si legge ai due lati e ciò che sporge resta davanti com'è}"""
    ax = np.abs(v[:, 0])
    r0, r1 = e['radice']
    dentro = _zona(v, e, r0)
    q = _fitti(v, triangoli, dentro)
    c = _contorno(q[q[:, 0] > r0], e.get('passo', .05))
    _tacca(c, e)
    if 'sporge' in e:
        c = c[(c[:, 0] < e['sporge'][0]) | (c[:, 0] > e['sporge'][1])]
    x = ax[dentro]
    da, a, mezzo = (np.interp(x, c[:, 0], c[:, i]) for i in (1, 2, 3))
    X = curva(e['x'])(x)
    t = np.clip((v[dentro, 2] - da) / np.maximum(a - da, 1e-4), 0, 1)
    n = lambda k: np.interp(X, *np.array(e[k], float).T)
    y = v[dentro, 1]
    avanti = np.minimum(v[dentro, 2] - da, 0) * (x > e['sporge'][0]) * (x < e['sporge'][1]) if 'sporge' in e else 0
    if 'sottile' in e:
        s = np.clip((X - e['sottile'][0]) / .15, 0, 1) * np.clip((t - .45) / .55, 0, 1) ** 1.5
        y = y + (mezzo - y) * s * (1 - e['sottile'][1])
    nuovo = np.stack([np.sign(v[dentro, 0]) * X, y + (n('mezzo') - mezzo if 'mezzo' in e else 0), n('davanti') + t * (n('dietro') - n('davanti')) + avanti], -1)
    w = np.clip((x - r0) / (r1 - r0), 0, 1)
    w = (w * w * (3 - 2 * w))[:, None]
    fuori = v.copy()
    fuori[dentro] = v[dentro] * (1 - w) + nuovo * w
    return fuori
