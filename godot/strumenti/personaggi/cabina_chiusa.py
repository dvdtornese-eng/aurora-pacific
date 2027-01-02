"""Il pilota visto dai suoi occhi: braccia e gambe in una maglia a parte, e da fuori resta com'era.

  blender -b --factory-startup --python-exit-code 1 --python cabina_chiusa.py -- pilota.glb uscita.glb        (solo numpy)

Dagli occhi il gioco ripiega Petto, Colonna, Collo e Testa sul Bacino e le spalle sul giunto del braccio: i pesi mescolati del busto diventavano teli dalla spalla ai fianchi, e correggerli
sulla maglia intera si vedeva da fuori. Quindi: Pilota e Pilota_corto restano (rifatte solo le normali rovesciate, i triangoli neri sulla coscia), e accanto nascono Pilota_cabina e
Pilota_corto_cabina, che il gioco disegna al loro posto solo dagli occhi (pilota_in_cabina.patch)."""
import json, struct, sys, collections
import numpy as np

ENTRA, ESCE = sys.argv[sys.argv.index('--') + 1:][:2]
d = open(ENTRA, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); bin_ = d[28 + n:]
TETTO, VITA = 4499, -0.56
TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}; QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def dati(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    return np.frombuffer(bin_, TIPI[a['componentType']], a['count'] * QUANTI[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, QUANTI[a['type']]).copy()


sk = j['skins'][0]; NOMI = [j['nodes'][k]['name'] for k in sk['joints']]
M = dati(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
O = {nome: np.linalg.inv(M[i])[:3, 3] for i, nome in enumerate(NOMI)}
PADRE = {'Colonna': 'Bacino', 'Petto': 'Colonna', 'Collo': 'Petto', 'Testa': 'Collo'}
for l in ('Dx', 'Sx'):
    PADRE.update({'Spalla' + l: 'Petto', 'Braccio' + l: 'Spalla' + l, 'Avambraccio' + l: 'Braccio' + l, 'Mano' + l: 'Avambraccio' + l})


def normali_dritte(A, F):
    """le normali di punto rovesciate (le lasciava il taglio dei triangoli) si rifanno dalle facce; dove serve il punto si sdoppia"""
    P, NN = A['POSITION'].astype(float), A['NORMAL']
    G = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); GU = G / np.maximum(np.linalg.norm(G, axis=1), 1e-12)[:, None]
    SUE = np.zeros_like(P)
    for c in range(3):
        np.add.at(SUE, F[:, c], G)
    luogo = np.unique(P.round(4), axis=0, return_inverse=True)[1].ravel()
    nel_luogo = collections.defaultdict(list)
    for i, f in enumerate(F):
        for v in f:
            nel_luogo[luogo[v]].append(i)
    rifatte = 0
    for v in np.unique(F[np.einsum('ij,ikj->ik', GU, NN[F]) < 0.1]):
        mie = SUE[v] / max(np.linalg.norm(SUE[v]), 1e-12)
        s = G[[i for i in nel_luogo[luogo[v]] if GU[i] @ mie > 0]].sum(0) if np.any(mie) else G[max(nel_luogo[luogo[v]], key=lambda i: np.linalg.norm(G[i]))]
        if np.linalg.norm(s) > 1e-12:
            NN[v] = s / np.linalg.norm(s); rifatte += 1
    doppi, visti = [], {}
    for i, c in zip(*np.where(np.einsum('ij,ikj->ik', GU, NN[F]) < 0.1)):
        v = F[i, c]
        s = G[[x for x in nel_luogo[luogo[v]] if GU[x] @ GU[i] > 0.3] or [i]].sum(0); s /= max(np.linalg.norm(s), 1e-12)
        chiave = (v, tuple(s.round(2)))
        if chiave not in visti:
            visti[chiave] = len(P) + len(doppi); doppi.append((v, s))
        F[i, c] = visti[chiave]
    if doppi:
        for k in A:
            A[k] = np.concatenate([A[k], A[k][[v for v, _ in doppi]]])
        A['NORMAL'][len(P):] = [s for _, s in doppi]
    return rifatte


def pieni(A):
    W = A['WEIGHTS_0'].astype(float); W /= W.sum(1, keepdims=True); X = np.zeros((len(W), len(NOMI)))
    for c in range(4):
        np.add.at(X, (np.arange(len(W)), A['JOINTS_0'][:, c]), W[:, c])
    return X


def cabina(A, F):
    """la maglia per gli occhi: solo gambe e braccia, ogni faccia pesata su una parte sola, le maniche e il grembo chiusi"""
    F = F.copy(); F_ORIGINALE = F.copy()
    W = A['WEIGHTS_0'].astype(float); W /= W.sum(1, keepdims=True)
    PESO = np.zeros((len(W), len(NOMI)))
    for c in range(4):
        np.add.at(PESO, (np.arange(len(W)), A['JOINTS_0'][:, c]), W[:, c])
    PARTI = {'dx': ['SpallaDx', 'BraccioDx', 'AvambraccioDx', 'ManoDx'], 'sx': ['SpallaSx', 'BraccioSx', 'AvambraccioSx', 'ManoSx'],
             'gambe': ['Bacino'], 'busto': ['Petto', 'Colonna', 'Collo', 'Testa']}
    # pesi di braccio randagi su cinghie e salvagente, lontani dal braccio vero: passano al busto
    for l in ('Dx', 'Sx'):
        lontano = np.linalg.norm(A['POSITION'] - O['Mano' + l], axis=1) - 0.08
        for a_, b_ in ((O['Braccio' + l], O['Avambraccio' + l]), (O['Avambraccio' + l], O['Mano' + l])):
            t = np.clip((A['POSITION'] - a_) @ (b_ - a_) / ((b_ - a_) @ (b_ - a_)), 0, 1)
            lontano = np.minimum(lontano, np.linalg.norm(A['POSITION'] - a_ - t[:, None] * (b_ - a_), axis=1))
        braccio = [NOMI.index(x + l) for x in ('Braccio', 'Avambraccio', 'Mano')]
        r = np.flatnonzero((lontano > 0.11) & (PESO[:, braccio].sum(1) > 0))
        PESO[np.ix_(r, braccio)] = 0
        PESO[r[PESO[r].sum(1) < 0.05], NOMI.index('Petto')] += 1; PESO[r] /= PESO[r].sum(1, keepdims=True)
    IDX = {k: [NOMI.index(x) for x in v] for k, v in PARTI.items()}

    # ---- di che parte è ogni faccia
    somma = {k: PESO[F][:, :, IDX[k]].sum(2) for k in PARTI}
    braccio_ = np.maximum(somma['dx'].max(1), somma['sx'].max(1)) >= 0.05
    parte = np.where(braccio_, np.where(somma['dx'].sum(1) >= somma['sx'].sum(1), 'dx', 'sx'), np.where(somma['gambe'].sum(1) >= somma['busto'].sum(1), 'gambe', 'busto')).astype('<U5')
    y = A['POSITION'][F][:, :, 1].mean(1)
    parte[(parte == 'busto') & (y < VITA)] = 'gambe'                 # il grembo resta anche in soggettiva


    def pesi_di(v, k):
        """nelle braccia il peso del busto passa alla spalla: fuori si muove uguale (la spalla è rigida col petto), dagli occhi finisce
        nel giunto invece che sui fianchi, e la manica si chiude da sé"""
        w = np.zeros(len(NOMI)); w[IDX[k]] = PESO[v, IDX[k]]
        if k in ('dx', 'sx'):
            w[IDX[k][0]] += PESO[v].sum() - w.sum()
        if w.sum() < 1e-4:
            w[IDX[k][0]] = 1.0
        return w / w.sum()


    nuovi, pesi, vecchio = {}, [], []
    FN = np.empty_like(F)
    for i, f in enumerate(F):
        for c, v in enumerate(f):
            chiave = (v, parte[i])
            if chiave not in nuovi:
                nuovi[chiave] = len(vecchio); vecchio.append(v); pesi.append(pesi_di(v, parte[i]))
            FN[i, c] = nuovi[chiave]
    tieni = parte != 'busto'                                          # dagli occhi il busto non si disegna: non entra nella maglia
    FN = FN[tieni]
    vecchio = np.array(vecchio); N = {k: a[vecchio] for k, a in A.items()}; pesi = list(pesi); F = FN; parte = list(parte[tieni])
    # in cima alle maniche finiscono colletto e cinghie, chiari: le facce fatte soprattutto di punti del busto si vestono del cuoio del braccio, in ombra
    for lato in ('dx', 'sx'):
        meta = O['Avambraccio' + lato.capitalize()] * 0.6 + O['Braccio' + lato.capitalize()] * 0.4
        suoi = np.unique([v for f, k in zip(F, parte) if k == lato for v in f])
        base = suoi[np.argmin(np.linalg.norm(N['POSITION'][suoi] - meta, axis=1))]
        cuoio = {}
        for i, f in enumerate(F):
            if parte[i] != lato or sum(1 - PESO[vecchio[v], IDX[lato]].sum() > 0.5 for v in f) < 2:
                continue
            for c, v in enumerate(f):
                if v not in cuoio:
                    cuoio[v] = len(pesi)
                    for k in N:
                        N[k] = np.concatenate([N[k], N[k][v:v + 1]])
                    pesi.append(pesi[v].copy()); vecchio = np.append(vecchio, vecchio[v])
                    N['TEXCOORD_0'][-1] = N['TEXCOORD_0'][base] + N['POSITION'][v][[0, 2]] * 0.04
                    N['COLOR_0'][-1, :3] = (N['COLOR_0'][base, :3] * 0.7).astype(N['COLOR_0'].dtype)
                F[i, c] = cuoio[v]
    P = N['POSITION']

    # ---- si chiudono le aperture lasciate dal busto, guardando la maglia come la deforma il gioco
    VIA = {'Testa': 'Bacino', 'Collo': 'Bacino', 'Petto': 'Bacino', 'Colonna': 'Bacino', 'SpallaDx': 'BraccioDx', 'SpallaSx': 'BraccioSx'}


    def in_gioco(pos, w):
        return sum(w[i] * (O[VIA[nm]] if nm in VIA else pos) for i, nm in enumerate(NOMI) if w[i])


    def orli(facce, dove):
        """i lati aperti (una sola faccia) di un insieme di facce, saldando i punti che stanno nello stesso posto: {(a, b): (va, vb)}"""
        conta, versi = collections.Counter(), {}
        for f in facce:
            k = [tuple(np.round(dove[v], 3)) for v in f]
            if len(set(k)) < 3:
                continue
            for i in range(3):
                a_, b_ = i, (i + 1) % 3
                conta[frozenset((k[a_], k[b_]))] += 1; versi[frozenset((k[a_], k[b_]))] = (k[a_], k[b_], f[a_], f[b_])
        return {(v[0], v[1]): (v[2], v[3]) for e, v in versi.items() if conta[e] == 1}


    def orecchie(q):
        """triangola un giro di punti nel piano togliendo un angolo alla volta: senza il punto di mezzo niente spicchi accavallati"""
        resto, fatti = list(range(len(q))), []
        segno = np.sign(sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in range(len(q)))) or 1
        lato_ = lambda a_, b_, c_: ((b_[0] - a_[0]) * (c_[1] - a_[1]) - (b_[1] - a_[1]) * (c_[0] - a_[0])) * segno
        while len(resto) > 3:
            for i in range(len(resto)):
                a_, b_, c_ = resto[i - 1], resto[i], resto[(i + 1) % len(resto)]
                if lato_(q[a_], q[b_], q[c_]) > 0 and not any(min(lato_(q[a_], q[b_], q[x]), lato_(q[b_], q[c_], q[x]), lato_(q[c_], q[a_], q[x])) > 0 for x in resto if x not in (a_, b_, c_)):
                    break
            else:
                i = 0                                                   # giro che si accavalla: si toglie comunque un angolo
            fatti.append((resto[i - 1], resto[i], resto[(i + 1) % len(resto)])); resto.pop(i)
        return fatti + [tuple(resto)]


    D = np.array([in_gioco(P[v], pesi[v]) for v in range(len(P))])
    APERTI_DA_SEMPRE = {frozenset((tuple(np.round(A['POSITION'][x], 3)) for x in (a_, b_))) for a_, b_ in orli(F_ORIGINALE, A['POSITION']).values()}
    tappi = collections.Counter()
    for lato in ('dx', 'sx'):
        mie = [f for f, k in zip(F, parte) if k == lato]
        lati = orli(mie, D)
        dopo = collections.defaultdict(list)
        for (a_, b_), vv in lati.items():
            dopo[a_].append((b_, vv))
        liberi = set(lati)
        # il cuoio pulito di un punto della parte, scurito: si legge come l'ombra
        suoi = np.unique([v for f in mie for v in f])
        meta = O['Avambraccio' + lato.capitalize()] * 0.6 + O['Braccio' + lato.capitalize()] * 0.4
        base = suoi[np.argmin(np.linalg.norm(D[suoi] - meta, axis=1))]
        while liberi:
            partenza = next(iter(liberi)); giro, x = [], partenza[0]
            while True:
                passo = next(((b_, vv) for b_, vv in dopo[x] if (x, b_) in liberi), None)
                if passo is None:
                    break
                liberi.discard((x, passo[0])); giro.append(passo[1]); x = passo[0]
                if x == partenza[0]:
                    break
            liberi.discard(partenza)
            nuovi_lati = [1 for a_, b_ in giro if frozenset((tuple(np.round(A['POSITION'][vecchio[a_]], 3)), tuple(np.round(A['POSITION'][vecchio[b_]], 3)))) not in APERTI_DA_SEMPRE]
            # anche le bocche che c'erano già in cima alle maniche: le copriva il busto
            spalla_ = len(giro) >= 3 and np.linalg.norm(np.mean([D[a_] for a_, _ in giro], axis=0) - O['Braccio' + lato.capitalize()]) < 0.12
            if len(giro) < 3 or not (nuovi_lati or spalla_) or np.ptp([D[a_] for a_, _ in giro], axis=0).max() < 0.003:      # chiuso nel giunto
                continue
            punti = [a_ for a_, _ in giro]
            centro = np.mean([D[v] for v in punti], axis=0)
            # il piano che meglio approssima l'orlo, col verso opposto alle facce accanto
            _, _, assi = np.linalg.svd(np.array([D[v] for v in punti]) - centro)
            giro_n = np.sum([np.cross(D[a_] - centro, D[b_] - centro) for a_, b_ in giro], axis=0)
            normale = assi[2] if assi[2] @ giro_n < 0 else -assi[2]
            piatti = np.array([[(D[v] - centro) @ assi[0], (D[v] - centro) @ assi[1]] for v in punti])
            uv0 = N['TEXCOORD_0'][base].copy()
            copie = []
            for v, q in zip(punti, piatti):
                i = len(P)
                for k in N:
                    N[k] = np.concatenate([N[k], N[k][v:v + 1] if k == 'POSITION' else N[k][base:base + 1]])
                P = N['POSITION']; D = np.concatenate([D, D[v:v + 1]]); pesi.append(pesi[v].copy())
                N['NORMAL'][i] = normale
                N['TEXCOORD_0'][i] = uv0 + q * 0.04
                N['COLOR_0'][i, :3] = (N['COLOR_0'][base, :3] * 0.6).astype(N['COLOR_0'].dtype)
                copie.append(i)
            # verso dei triangoli: la faccia buona guarda come la normale
            tre = [[copie[x] for x in t] for t in orecchie(piatti)]
            for t in tre:
                if np.cross(D[t[1]] - D[t[0]], D[t[2]] - D[t[0]]) @ normale < 0:
                    t[1], t[2] = t[2], t[1]
                F = np.concatenate([F, [t]]); parte.append(lato)
            tappi[lato] += len(giro)
    # ---- il grembo: l'orlo lasciato dal busto è grande e aggrovigliato, cucito giro per giro faceva lame. Si chiude con un fondo unico
    # e convesso, appena sotto l'orlo, pesato sul bacino
    mie = [f for f, k in zip(F, parte) if k == 'gambe']
    orlo = np.unique([v for a_, b_ in orli(mie, D).values() for v in (a_, b_)
                      if frozenset((tuple(np.round(A['POSITION'][vecchio[a_]], 3)), tuple(np.round(A['POSITION'][vecchio[b_]], 3)))) not in APERTI_DA_SEMPRE and D[v, 1] < VITA])
    q = sorted({(round(float(D[v, 0]), 4), round(float(D[v, 2]), 4)) for v in orlo})

    def mezzo(punti):
        h = []
        for p_ in punti:
            while len(h) > 1 and (h[-1][0] - h[-2][0]) * (p_[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p_[0] - h[-2][0]) <= 0:
                h.pop()
            h.append(p_)
        return h[:-1]

    giro = mezzo(q) + mezzo(q[::-1])                                     # l'involucro convesso in pianta
    basso = float(np.percentile(D[orlo, 1], 25)) - 0.02
    # la stoffa di una coscia, appena in ombra, e un po' dentro il giro perché non sporga dalle gambe
    cosce = np.unique([v for f in mie for v in f])
    base = cosce[np.argmin(np.linalg.norm(D[cosce] - (0.12, -0.62, -0.25), axis=1))]
    centro = np.mean(giro, axis=0)
    giro = [tuple(centro + (np.array(g_) - centro) * 0.85) for g_ in giro]
    primo = len(P)
    for x_, z_ in giro + [tuple(centro)]:
        i = len(P)
        for k in N:
            N[k] = np.concatenate([N[k], N[k][base:base + 1]])
        P = N['POSITION']; P[i] = (x_, basso, z_); D = np.concatenate([D, P[i:i + 1]])
        w = np.zeros(len(NOMI)); w[IDX['gambe'][0]] = 1; pesi.append(w)
        N['NORMAL'][i] = (0, 1, 0); N['TEXCOORD_0'][i] = N['TEXCOORD_0'][base] + (np.array((x_, z_)) - centro) * 0.04
        N['COLOR_0'][i, :3] = (N['COLOR_0'][base, :3] * 0.8).astype(N['COLOR_0'].dtype)
    for c in range(len(giro)):
        t = [primo + c, primo + (c + 1) % len(giro), primo + len(giro)]
        if np.cross(D[t[1]] - D[t[0]], D[t[2]] - D[t[0]])[1] < 0:
            t[0], t[1] = t[1], t[0]
        F = np.concatenate([F, [t]]); parte.append('gambe')
    tappi['grembo'] = len(giro)
    tappi = dict(tappi)

    # ---- via i punti rimasti soli, pesi a quattro ossa
    usati, F = np.unique(F, return_inverse=True); F = F.reshape(-1, 3)
    N = {k: a[usati] for k, a in N.items()}; pesi = np.array(pesi)[usati]
    primi = np.argsort(-pesi, axis=1)[:, :4]
    N['JOINTS_0'] = primi.astype(N['JOINTS_0'].dtype)
    val = np.take_along_axis(pesi, primi, 1); N['JOINTS_0'][val == 0] = 0
    N['WEIGHTS_0'] = (val / val.sum(1, keepdims=True)).astype(np.float32)
    for f, k in zip(F, parte):                                           # la regola: nessuna faccia a cavallo di due parti
        buone = set(IDX[k])
        assert all(N['JOINTS_0'][v, c] in buone for v in f for c in range(4) if N['WEIGHTS_0'][v, c] > 0), k
    assert len(F) <= TETTO and len(N['POSITION']) < 65535
    print('    per gli occhi: %d triangoli, tappi %s' % (len(F), tappi))
    return N, F


def in_posa(A):
    """la maglia col busto voltato e le braccia mosse, come si vede da fuori"""
    angoli = {'Colonna': ((0, 1, 0), .32), 'Petto': ((1, 1, 0), .48), 'Collo': ((0, 1, 1), .3), 'Testa': ((1, 0, 0), .3), 'BraccioDx': ((1, 0, 0), .4), 'BraccioSx': ((0, 0, 1), .4)}

    def glob(nm):
        T = np.eye(4) if nm == 'Bacino' else glob(PADRE[nm])
        if nm in angoli:
            asse, t = angoli[nm]; x, y, z = np.array(asse, float) / np.linalg.norm(asse)
            K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
            R = np.eye(4); R[:3, :3] = np.eye(3) + np.sin(t) * K + (1 - np.cos(t)) * K @ K; R[:3, 3] = O[nm] - R[:3, :3] @ O[nm]; T = T @ R
        return T

    X = pieni(A); Ph = np.c_[A['POSITION'].astype(float), np.ones(len(X))]
    return sum(X[:, i:i + 1] * (Ph @ glob(nm).T)[:, :3] for i, nm in enumerate(NOMI))


maglie = []
for nodo in [x for x in j['nodes'] if 'mesh' in x]:
    p = j['meshes'][nodo['mesh']]['primitives'][0]
    A = {k: dati(i) for k, i in p['attributes'].items()}; F = dati(p['indices']).reshape(-1, 3).astype(np.int64)
    prima = in_posa(A)[F]
    rifatte = normali_dritte(A, F)
    assert np.abs(in_posa(A)[F] - prima).max() < 1e-5 and len(A['POSITION']) < 65535       # da fuori identico
    print('  %s: %d triangoli, normali rifatte %d' % (nodo['name'], len(F), rifatte))
    maglie.append((nodo, p, A, F))

# ---- si riscrive il file
viste, accessori, corpo_ = [], [], bytearray()


def vista(dati_, bersaglio=None):
    corpo_.extend(b'\0' * (-len(corpo_) % 4)); v = {'buffer': 0, 'byteOffset': len(corpo_), 'byteLength': len(dati_)}
    if bersaglio:
        v['target'] = bersaglio
    viste.append(v); corpo_.extend(dati_); return len(viste) - 1


def accessore(x, modello, bersaglio):
    a = {k: v for k, v in modello.items() if k not in ('byteOffset', 'min', 'max', 'count', 'bufferView')}
    a['count'] = len(x); a['bufferView'] = vista(x.tobytes(), bersaglio)
    if 'min' in modello and x.shape[1] == 3:
        a['min'], a['max'] = x.min(0).tolist(), x.max(0).tolist()
    accessori.append(a); return len(accessori) - 1


vecchi = j['accessors']


def primitiva(p, A, F):
    return {**p, 'attributes': {k: accessore(A[k], vecchi[i], 34962) for k, i in p['attributes'].items()},
            'indices': accessore(F.astype(TIPI[vecchi[p['indices']]['componentType']]).reshape(-1, 1), vecchi[p['indices']], 34963)}


ibm = accessore(dati(sk['inverseBindMatrices']), vecchi[sk['inverseBindMatrices']], None)
for nodo, p, A, F in maglie:
    N, FC = cabina(A, F)
    indice = next(i for i, x in enumerate(j['nodes']) if x is nodo); nome = nodo['name'] + '_cabina'
    j['meshes'].append({'name': nome, 'primitives': [primitiva(p, {k: N[k].astype(A[k].dtype) for k in A}, FC)]})
    j['meshes'][nodo['mesh']]['primitives'] = [primitiva(p, A, F)]
    j['nodes'].append({**nodo, 'name': nome, 'mesh': len(j['meshes']) - 1})
    for x in j['nodes'] + j['scenes']:
        for chiave in ('children', 'nodes'):
            if indice in x.get(chiave, []):
                x[chiave].append(len(j['nodes']) - 1)
for s in j['skins']:
    s['inverseBindMatrices'] = ibm
for im in j['images']:
    v = j['bufferViews'][im['bufferView']]
    im['bufferView'] = vista(bin_[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])
j['accessors'], j['bufferViews'] = accessori, viste
corpo_.extend(b'\0' * (-len(corpo_) % 4)); j['buffers'] = [{'byteLength': len(corpo_)}]
t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
open(ESCE, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(corpo_)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(corpo_), 0x4E4942) + bytes(corpo_))
print('CHIUSO', ESCE, len(d), '->', 28 + len(t) + len(corpo_), 'byte')
