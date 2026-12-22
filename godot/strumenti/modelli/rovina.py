"""La rovina di un edificio, ricavata dallo stesso modello: niente forme inventate, solo il suo tetto e i suoi muri spezzati.

Lo spazio si divide in celle irregolari (Voronoi su una griglia mossa): dove un colpo è forte le celle cadono, e i triangoli
dell'edificio si tagliano lungo i loro bordi. Dove è caduto il tetto restano strisce del tetto stesso, come travi. I pezzi caduti
si posano a terra storti. Le coordinate della texture restano quelle dell'edificio intero: cambia solo l'immagine, bruciata.
"""
import numpy as np
from mathutils import Euler

import base as B


class Celle:
    def __init__(self, passo, seme):
        self.passo, self.seme, self.punti = np.array(passo, float), seme, {}

    def punto(self, i):
        if i not in self.punti:
            caso = np.random.default_rng(abs(hash((i, self.seme))) % (1 << 32))
            self.punti[i] = (np.array(i) + .5 + (caso.random(3) - .5) * .62) * self.passo
        return self.punti[i]

    def attorno(self, a, b):
        """le celle che possono toccare la scatola a-b"""
        lo, hi = np.floor(a / self.passo).astype(int) - 1, np.floor(b / self.passo).astype(int) + 1
        return [(x, y, z) for x in range(lo[0], hi[0] + 1) for y in range(lo[1], hi[1] + 1) for z in range(lo[2], hi[2] + 1)]

    def vicine(self, i):
        return [(i[0] + x, i[1] + y, i[2] + z) for x in (0, -1, 1) for y in (0, -1, 1) for z in (0, -1, 1) if x or y or z]


def taglia(p, segni, n, d, segno):
    """la parte di poligono dove n·p <= d. p: liste [x, y, z, u, v]; segni[k]: chi ha tagliato il lato k→k+1"""
    q = [n[0] * v[0] + n[1] * v[1] + n[2] * v[2] - d for v in p]
    if max(q) <= 1e-6:
        return p, segni
    if min(q) >= -1e-6:
        return [], []
    fuori, nuovi = [], []
    for k in range(len(p)):
        j = (k + 1) % len(p)
        if q[k] <= 0:
            fuori.append(p[k])
            nuovi.append(segni[k])
        if (q[k] < 0 < q[j]) or (q[j] < 0 < q[k]):
            f = q[k] / (q[k] - q[j])
            v = [a + (b - a) * f for a, b in zip(p[k], p[j])]
            if q[k] <= 0:                                        # si esce: il lato nuovo nasce qui
                fuori.append(v)
                nuovi.append(segno)
            else:
                fuori.append(v)
                nuovi.append(segni[k])
    return (fuori, nuovi) if len(fuori) > 2 else ([], [])


class Pezzi:
    """poligoni che diventano triangoli, con i bordi dei tagli tirati dentro il muro"""

    def __init__(self):
        self.v, self.t, self.uv = [], [], []

    def _tri(self, *q):
        k = len(self.v)
        self.v += [x[:3] for x in q]
        self.uv.append([x[3:] for x in q])
        self.t.append([k, k + 1, k + 2])

    def metti(self, p, segni, n, spesso, chiude):
        for k in range(1, len(p) - 1):
            self._tri(p[0], p[k], p[k + 1])
        for k in range(len(p)):
            if segni[k] is None or not chiude(segni[k]):
                continue
            a, b = p[k], p[(k + 1) % len(p)]
            a2, b2 = ([*(x[i] - n[i] * spesso for i in range(3)), x[3], x[4]] for x in (a, b))
            self._tri(b, a, a2)
            self._tri(b, a2, b2)

    def maglia(self):
        return B.Maglia(np.array(self.v, float).reshape(-1, 3), np.array(self.t, int).reshape(-1, 3), np.array(self.uv, float).reshape(-1, 3, 2))


def forza(p, d):
    """quanto è colpito un punto: 1 nel cratere, 0 lontano. Senza rumore: due triangoli vicini si piegano uguale"""
    f = np.zeros(len(p))
    for x, y, raggio in d['colpi']:
        q = np.hypot(p[:, 0] - x, p[:, 1] - y) / raggio
        f = np.maximum(f, np.clip(1.3 - q, 0, 1))
    return f


def unisci(maglie):
    v, t, uv, n = [], [], [], 0
    for m in maglie:
        v.append(m.v), t.append(m.t + n), uv.append(m.uv)
        n += len(m.v)
    return B.Maglia(np.concatenate(v), np.concatenate(t), np.concatenate(uv))


def guscio(m, spesso):
    """un originale pieno non ha interno: glielo dà una copia rovesciata delle sue facce, più piccola quanto è spesso il muro"""
    n, area = m.normali()
    nv = np.zeros_like(m.v)
    for k in range(3):
        np.add.at(nv, m.t[:, k], n * area[:, None])
    nv /= np.maximum(np.linalg.norm(nv, axis=1), 1e-9)[:, None]
    v = m.v - nv * spesso
    v[:, 2] = np.maximum(v[:, 2], .05)
    return unisci([m, B.Maglia(v, m.t[:, ::-1], m.uv[:, ::-1])])


def a_terra(m, alto=.3):
    """niente pezzi per aria: ciò che non tocca più il suolo (una trave senza pali) scende fino a posarsi"""
    p = m.pezzi()
    base = np.full(p.max() + 1, np.inf)
    np.minimum.at(base, p, m.v[m.t][:, :, 2].min(1))
    giu = np.zeros(len(m.v))
    giu[m.t.reshape(-1)] = np.repeat(np.where(base[p] > alto, base[p], 0), 3)
    m.v[:, 2] -= giu
    return m


def siede(v, d):
    """una nave posata sul fondo del porto: ogni punto scende di quanto dice la tabella [[y, metri], …] lungo la chiglia"""
    y, giu = np.array(d['siede'], float).T
    v[:, 2] -= np.interp(v[:, 1], y, giu)
    return v


def pende(m, d, spacca):
    """ciò che non si spezza ma si piega intero (un albero, un fumaiolo): ogni voce di «pende» taglia la sua scatola e la gira in avanti
    (verso +y) di «gradi» attorno a «perno» [y, z]; «porta» la sposta; «segue» dice quale voce, dopo di lei, si trascina dietro"""
    parti = []
    for q in d['pende']:
        x, m = spacca(m, q['scatola'])
        parti.append(x)
    for k, x in enumerate(parti):
        while k is not None:
            q = d['pende'][k]
            g, o = np.radians(q['gradi']), np.array([0, *q['perno']], float)
            gira = np.array([[1, 0, 0], [0, np.cos(g), np.sin(g)], [0, -np.sin(g), np.cos(g)]])
            x.v = (x.v - o) @ gira.T + o + q.get('porta', [0, 0, 0])
            k = q.get('segue')
    return m, parti


def fai(m, d, spacca=None):
    """m: l'edificio leggero con le sue coordinate di texture. d: la voce «rovina» della ricetta. Torna la maglia della rovina"""
    interi = []
    if 'pende' in d:
        m, interi = pende(m, d, spacca)
    if 'guscio' in d:
        m = guscio(m, d['guscio'])
    caso = np.random.default_rng(d.get('seme', 1942))
    celle = Celle(d['celle'], d.get('seme', 1942))
    n, _ = m.normali()
    c = m.centri()
    tetto = (c[:, 2] > d['tetto_da']) & (abs(n[:, 2]) > d.get('pendenza', .5))
    stato = {}

    def caduta(i, e_tetto):
        k = (i, bool(e_tetto))
        if k not in stato:
            s = celle.punto(i)
            r = np.random.default_rng(abs(hash((i, 7))) % (1 << 32)).random()
            caso_qui = d.get('caso', .35)
            if not e_tetto:                                      # sui muri meno caso: un pezzo alto non resta su se sotto è caduto
                caso_qui = d.get('caso_muri', caso_qui)
            f = float(forza(s[None], d)[0]) + (r - .5) * caso_qui
            if e_tetto:
                stato[k] = f > d.get('soglia', .3)
            else:                                                # i muri: più sono colpiti, più bassi restano
                stato[k] = s[2] > d['tetto_da'] * np.clip(1.35 - f * d.get('muri', .9), d.get('muro_minimo', .12), 9)
        return stato[k]
    raggio = max(d['colpi'], key=lambda q: q[2])[2]
    tocca = forza(c, d) > 0
    for k in range(3):
        tocca |= forza(m.v[m.t[:, k]], d) > 0
    su, crolli, tr = Pezzi(), {}, d['travi']
    famiglie = [(tr['asse'], tr['passo'], tr['mezza'], d.get('rompe_trave', .8)),
                (1 - tr['asse'], tr['passo_corto'], tr['mezza_corta'], d.get('rompe_arcareccio', .55))]
    for q in range(len(m.t)):
        p = [[*m.v[m.t[q, k]], *m.uv[q, k]] for k in range(3)]
        if not tocca[q]:
            su.metti(p, [None] * 3, n[q], 0, lambda s: False)
            continue
        a = m.v[m.t[q]]
        for i in celle.attorno(a.min(0), a.max(0)):
            s = celle.punto(i)
            pz, seg = p, [None] * 3
            for j in celle.vicine(i):
                t = celle.punto(j)
                w = t - s
                pz, seg = taglia(pz, seg, w, float(w @ (t + s)) / 2, j)
                if not pz:
                    break
            if not pz:
                continue
            if not caduta(i, tetto[q]):
                su.metti(pz, seg, n[q], d['spessore'] / 2, lambda j: caduta(j, tetto[q]))
                continue
            crolli.setdefault(i, []).append((pz, seg, n[q]))
            if not tetto[q]:
                continue
            for asse, passo, mezza, rompe in famiglie:           # le travi: strisce del tetto vero che restano su
                xs = [v[asse] for v in pz]
                for k in range(int(np.floor(min(xs) / passo - .5)), int(np.ceil(max(xs) / passo - .5)) + 1):
                    x = (k + .5) * passo
                    v = [0.0, 0.0, 0.0]
                    v[asse] = 1.0
                    st, sg = taglia(pz, [None] * len(pz), v, x + mezza, 1)
                    if st:
                        st, sg = taglia(st, sg, [-w for w in v], -x + mezza, 1)
                    if not st:
                        continue
                    centro = np.mean(np.array(st)[:, :3], 0)
                    r = np.random.default_rng(abs(hash((asse, k, int(centro[1 - asse] // tr.get('tratto', 6)), 3))) % (1 << 32)).random()
                    if forza(centro[None], d)[0] + (r - .5) * .5 < rompe:
                        su.metti(st, sg, n[q], tr.get('alta', d['spessore']) / 2, lambda s: True)
    in_piedi = su.maglia()
    # il tetto si piega in giù attorno ai colpi e i muri si storcono: quanto sono alti decide quanto si muovono
    f = forza(in_piedi.v, d)
    alto = np.clip(in_piedi.v[:, 2] / d['tetto_da'], 0, 1.3) ** 2
    in_piedi.v[:, 2] -= f * alto * d['cede'] * (.5 + B.rumore(in_piedi.v, [9, 9, 60], 33))
    in_piedi.v[:, :2] += (np.stack([B.rumore(in_piedi.v, [11, 11, 11], k) for k in (34, 35)], 1) - .5) * (f * alto)[:, None] * d.get('storce', 1.2)
    if 'affonda' in d:                                           # un aereo bruciato non ha più il carrello sotto
        in_piedi.v[:, 2] -= d['affonda']
        in_piedi = in_piedi.prendi(in_piedi.v[in_piedi.t][:, :, 2].max(1) > 0)
    if interi:
        in_piedi = unisci([in_piedi, *interi])
    if 'siede' in d:
        in_piedi.v = siede(in_piedi.v, d)
        in_piedi = in_piedi.prendi(in_piedi.v[in_piedi.t][:, :, 2].max(1) > d.get('sotto', -3))
        in_piedi.v[:, 2] = np.maximum(in_piedi.v[:, 2], d.get('sotto', -3))
    if 'briciole' in d:                                          # via le schegge rimaste per aria, più piccole di così (metri)
        p = in_piedi.pezzi()
        q, i = in_piedi.v[in_piedi.t].reshape(-1, 3), np.repeat(p, 3)
        lo, hi = np.full((p.max() + 1, 3), np.inf), np.full((p.max() + 1, 3), -np.inf)
        np.minimum.at(lo, i, q), np.maximum.at(hi, i, q)
        in_piedi = in_piedi.prendi((((hi - lo).max(1) > d['briciole']) | (lo[:, 2] < .3))[p])
    if d.get('cadono'):
        in_piedi = a_terra(in_piedi)
    if 'tetto_massimo' in d:                                     # niente schegge sospese sopra questa quota
        in_piedi = in_piedi.prendi(in_piedi.centri()[:, 2] < d['tetto_massimo'])
    # i pezzi caduti: ognuno è una cella intera, rigida, posata a terra vicino a dove stava
    giu = [in_piedi]
    lo, hi = m.v.min(0), m.v.max(0)
    for i, pezzi in sorted(crolli.items()):
        if caso.random() > d.get('macerie', .7):
            continue
        g = Pezzi()
        for pz, seg, nn in pezzi:
            g.metti(pz, seg, nn, d['spessore'] / 2, lambda j: True)
        g = g.maglia()
        dim = np.ptp(g.v, axis=0)
        if dim.max() < .8:
            continue
        o = (g.v.max(0) + g.v.min(0)) / 2
        st = d.get('storte', 1.0)                               # < 1: i pezzi si posano più piatti
        e = Euler(((caso.random() - .5) * .8 * st, (caso.random() - .5) * .8 * st, (caso.random() - .5) * 1.6 * st))
        if dim[2] > max(dim[0], dim[1]) * .9:                    # un pezzo di muro cade sdraiato
            e.rotate_axis('X' if dim[0] > dim[1] else 'Y', 1.3 * (1 if caso.random() > .5 else -1))
        g.v = (g.v - o) @ np.array(e.to_matrix()).T * d.get('macerie_misura', .85)
        dove = np.clip(o[:2] + caso.normal(0, d.get('macerie_sparse', 1.5), 2), lo[:2] - d.get('macerie_fuori', 3), hi[:2] + d.get('macerie_fuori', 3))
        g.v += [dove[0], dove[1], 0]
        g.v[:, 2] -= g.v[:, 2].min() + min(np.ptp(g.v[:, 2]) * (.2 + .25 * caso.random()), .9) - d.get('suolo', .1)
        giu.append(g)
    B.di('rovina:', len(in_piedi.t), 'triangoli in piedi,', len(giu) - 1, 'pezzi caduti,', sum(len(x.t) for x in giu[1:]), 'triangoli')
    return unisci(giu)
