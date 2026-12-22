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
