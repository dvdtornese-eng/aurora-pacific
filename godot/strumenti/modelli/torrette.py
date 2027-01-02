"""Stacca torrette e canne da un aereo già montato, perché nel gioco girino verso dove sparano.

  python torrette.py b25 [altri…]      # lavora sul .glb finito in mezzi/aerei/<id>/ (senza argomenti: tutti quelli di torrette.json)
  python torrette.py --elenco b25      # dice che cosa prenderebbe ogni scatola, senza scrivere

monta_pezzi.py lo chiama da sé in fondo; a mano serve solo dopo aver cambiato torrette.json (prima: git checkout del .glb).
Qui non si costruisce niente: canne e cupole sono i triangoli del modello, riconosciuti da dove stanno. Dove un aereo non ha la canna
si copia quella vera di un'altra postazione (stesso aereo) o di un altro aereo nostro.

Nodi che nascono, per la postazione i-esima della voce (i da 1):
  Torretta_i          perno che gira di lato (attorno alla verticale)
  Torretta_i_ferro    le parti di metallo della cupola, se gira anche lei
  Torretta_i_vetro    il suo vetro
  Canne_i             perno delle canne: la sua rotazione a riposo dice dove puntano (il suo -Z)
Il nome della postazione del volo (dati/aerei/<id>.json) è in scheda.json → torrette_mobili, nello stesso ordine.

torrette.json, per aereo, una voce per postazione (misure in metri nel sistema del gioco: x destra, y alto, -z davanti):
  nome         come in dati/aerei: «DORSAL TURRET»
  perno        attorno a cui gira di lato;  perno_canne (se diverso) attorno a cui le canne alzano
  riposo       dove puntano le canne così come sono nel modello
  canne        scatole [[x0,y0,z0],[x1,y1,z1]]: le isole del Corpo che ci stanno per intero
  cupola       scatole: le isole di Corpo e Vetro che girano di lato con la torretta (si prendono dopo le canne)
  occhio       [su, indietro, di lato, sporgenza, chino, salita] in metri dal perno delle canne, per chi ci sta (indietro < 0 = oltre il perno):
               sporgenza = avanti mirando molto in alto o in basso; chino = giù mirando dalla parte opposta al riposo; salita = su mirando
               quasi a picco. Gli ultimi quattro si possono omettere. Si prova con prove/modelli/foto_postazioni.gd
  copia        {"scatole", "perno", "riposo", "da": altro aereo, "scala", "uv": [u,v] punto scuro della texture di arrivo}
  tubi         come copia: la canna vera da mettere dove il modello ha solo un triangolo (vedi tubi())
  sostegno     [lungo, raggio, braccio]: il tubo che tiene l'arma appesa alla pancia, dal perno in su, e quello dal perno alle canne
  raddrizza    true se nel modello la canna è storta rispetto a «riposo» (vedi raddrizza())
A parte, «_mirini»: per aereo, le scatole del mirino disegnato nel modello, da togliere (il gioco monta il collimatore).
"""
import json
import math
import struct
import sys
from pathlib import Path

QUI = Path(__file__).resolve().parent
AEREI = QUI.parent.parent / 'mezzi' / 'aerei'
TIPI = {5120: 'b', 5121: 'B', 5122: 'h', 5123: 'H', 5125: 'I', 5126: 'f'}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


# ---------------------------------------------------------------- vettori
def piu(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def meno(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def per(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def scalare(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def vettore(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def unita(a):
    n = math.sqrt(scalare(a, a))
    return (a[0] / n, a[1] / n, a[2] / n)


def guarda(d):
    """le tre colonne di Basis.looking_at(d) di Godot: il -Z guarda d, l'alto resta alto"""
    z = per(unita(d), -1.0)
    x = unita(vettore((0.0, 1.0, 0.0), z))
    return (x, vettore(z, x), z)


def in_base(b, v):
    """v del mondo letto nella base b"""
    return (scalare(v, b[0]), scalare(v, b[1]), scalare(v, b[2]))


def da_base(b, v):
    return piu(piu(per(b[0], v[0]), per(b[1], v[1])), per(b[2], v[2]))


def quaternione(b):
    m00, m10, m20 = b[0]
    m01, m11, m21 = b[1]
    m02, m12, m22 = b[2]
    t = m00 + m11 + m22
    if t > 0:
        s = math.sqrt(t + 1.0) * 2
        q = ((m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, s / 4)
    elif m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2
        q = (s / 4, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s)
    elif m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2
        q = ((m01 + m10) / s, s / 4, (m12 + m21) / s, (m02 - m20) / s)
    else:
        s = math.sqrt(1.0 + m22 - m00 - m11) * 2
        q = ((m02 + m20) / s, (m12 + m21) / s, s / 4, (m10 - m01) / s)
    return [round(c, 7) for c in q]


# ---------------------------------------------------------------- glb
class Glb:
    def __init__(self, percorso):
        dati = Path(percorso).read_bytes()
        n = struct.unpack('<I', dati[12:16])[0]
        self.j = json.loads(dati[20:20 + n])
        resto = dati[20 + n:]
        self.bin = resto[8:8 + struct.unpack('<I', resto[:4])[0]]
        self.valori = [self._leggi(i) for i in range(len(self.j['accessors']))]

    def _leggi(self, i):
        a = self.j['accessors'][i]
        v = self.j['bufferViews'][a['bufferView']]
        t, k = TIPI[a['componentType']], QUANTI[a['type']]
        lungo = struct.calcsize(t) * k
        passo = v.get('byteStride') or lungo
        da = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return [struct.unpack_from('<' + t * k, self.bin, da + passo * r) for r in range(a['count'])]

    def nodo(self, nome):
        for x in self.j['nodes']:
            if x.get('name') == nome:
                return x
        return None

    def primitive(self, nome):
        """[{materiale, pos, nor, uv, idx}] della mesh di un nodo"""
        out = []
        for p in self.j['meshes'][self.nodo(nome)['mesh']]['primitives']:
            a = p['attributes']
            out.append({'materiale': p.get('material'), 'pos': self.valori[a['POSITION']], 'nor': self.valori[a['NORMAL']],
                        'uv': self.valori[a['TEXCOORD_0']], 'idx': [x[0] for x in self.valori[p['indices']]]})
        return out

    def accessore(self, righe, tipo, comp, estremi=False):
        a = {'componentType': comp, 'type': tipo, 'count': len(righe)}
        if estremi:
            a['min'] = [min(c) for c in zip(*righe)]
            a['max'] = [max(c) for c in zip(*righe)]
        self.j['accessors'].append(a)
        self.valori.append(righe)
        return len(self.j['accessors']) - 1

    def mesh(self, nome, prim):
        """una mesh nuova dalle primitive date, coi soli vertici che usa"""
        fatte = []
        for p in prim:
            usati = {}
            idx = [usati.setdefault(i, len(usati)) for i in p['idx']]
            if not idx:
                continue
            ordine = list(usati)
            fatta = {'attributes': {
                'POSITION': self.accessore([p['pos'][i] for i in ordine], 'VEC3', 5126, True),
                'NORMAL': self.accessore([p['nor'][i] for i in ordine], 'VEC3', 5126),
                'TEXCOORD_0': self.accessore([p['uv'][i] for i in ordine], 'VEC2', 5126)},
                'indices': self.accessore([(i,) for i in idx], 'SCALAR', 5123 if len(ordine) < 65535 else 5125)}
            if p['materiale'] is not None:
                fatta['material'] = p['materiale']
            fatte.append(fatta)
        self.j['meshes'].append({'name': nome, 'primitives': fatte})
        return len(self.j['meshes']) - 1

    def scrivi(self, percorso):
        """riscrive il file: restano solo le mesh e gli accessori che qualcuno usa"""
        j = self.j
        usate = sorted({x['mesh'] for x in j['nodes'] if 'mesh' in x})
        nuova = {m: i for i, m in enumerate(usate)}
        j['meshes'] = [j['meshes'][m] for m in usate]
        for x in j['nodes']:
            if 'mesh' in x:
                x['mesh'] = nuova[x['mesh']]
        buoni = []
        nr = {}

        def segna(i):
            if i not in nr:
                nr[i] = len(buoni)
                buoni.append(i)
            return nr[i]

        for m in j['meshes']:
            for p in m['primitives']:
                p['attributes'] = {k: segna(v) for k, v in p['attributes'].items()}
                p['indices'] = segna(p['indices'])
        for an in j.get('animations', []):
            for s in an['samplers']:
                s['input'], s['output'] = segna(s['input']), segna(s['output'])
        blocco = bytearray()
        viste, accessori = [], []
        for i in buoni:
            a = dict(j['accessors'][i])
            t = TIPI[a['componentType']]
            dati = b''.join(struct.pack('<' + t * QUANTI[a['type']], *r) for r in self.valori[i])
            while len(blocco) % 4:
                blocco.append(0)
            viste.append({'buffer': 0, 'byteOffset': len(blocco), 'byteLength': len(dati)})
            blocco += dati
            a['bufferView'], a['byteOffset'] = len(viste) - 1, 0
            accessori.append(a)
        while len(blocco) % 4:
            blocco.append(0)
        j['accessors'], j['bufferViews'], j['buffers'] = accessori, viste, [{'byteLength': len(blocco)}]
        testa = json.dumps(j, separators=(',', ':')).encode()
        testa += b' ' * (-len(testa) % 4)
        Path(percorso).write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(testa) + len(blocco))
                                   + struct.pack('<II', len(testa), 0x4E4F534A) + testa
                                   + struct.pack('<II', len(blocco), 0x004E4942) + bytes(blocco))


def isole(prim):
    """i gusci di una mesh: [(primitiva, [triangoli], minimo, massimo)], saldando i vertici che stanno nello stesso punto"""
    padre = {}

    def radice(x):
        while padre.setdefault(x, x) != x:
            padre[x] = padre[padre[x]]
            x = padre[x]
        return x

    chiave = [[tuple(round(c, 4) for c in v) for v in p['pos']] for p in prim]
    for k, p in enumerate(prim):
        for t in range(0, len(p['idx']), 3):
            a, b, c = (chiave[k][i] for i in p['idx'][t:t + 3])
            padre[radice(b)] = radice(a)
            padre[radice(c)] = radice(a)
    gruppi = {}
    for k, p in enumerate(prim):
        for t in range(0, len(p['idx']), 3):
            gruppi.setdefault((radice(chiave[k][p['idx'][t]]), k), []).append(t)
    out = []
    for (_r, k), tri in gruppi.items():
        punti = [prim[k]['pos'][i] for t in tri for i in prim[k]['idx'][t:t + 3]]
        out.append((k, tri, tuple(map(min, zip(*punti))), tuple(map(max, zip(*punti)))))
    return out


def dentro(mn, mx, scatole):
    return any(all(s[0][i] - 0.005 <= mn[i] and mx[i] <= s[1][i] + 0.005 for i in range(3)) for s in scatole)


def prendi(prim, gusci, scatole, presi):
    """i triangoli dei gusci dentro le scatole (una primitiva per materiale); presi = gusci già assegnati"""
    scelti = [[] for _ in prim]
    quanti = 0
    for n, (k, tri, mn, mx) in enumerate(gusci):
        if n in presi or not dentro(mn, mx, scatole):
            continue
        presi.add(n)
        quanti += 1
        for t in tri:
            scelti[k] += prim[k]['idx'][t:t + 3]
    return [dict(p, idx=scelti[k]) for k, p in enumerate(prim)], quanti


def porta(prim, perno, base):
    """gli stessi triangoli visti dal perno, nella base del nodo"""
    return [dict(p, pos=[in_base(base, meno(v, perno)) for v in p['pos']], nor=[in_base(base, v) for v in p['nor']]) for p in prim]


DRITTA = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))


def copiate(voce, tipo, prima):
    """le canne di un'altra postazione (o di un altro aereo), messe in questa: già nella base delle canne"""
    c = voce['copia']
    g = Glb(AEREI / c.get('da', tipo) / f"{c.get('da', tipo)}.glb") if c.get('da') else prima
    prim = g.primitive('Corpo')
    # l'aereo di partenza può essere già stato staccato: le sue canne sono nei nodi Canne_*, portate nel loro posto
    for i, x in enumerate(g.j['nodes']):
        if str(x.get('name', '')).startswith('Canne_'):
            padre = next(p for p in g.j['nodes'] if i in p.get('children', []))
            qx, qy, qz, qw = x.get('rotation', [0, 0, 0, 1])
            base = ((1 - 2 * (qy * qy + qz * qz), 2 * (qx * qy + qz * qw), 2 * (qx * qz - qy * qw)),
                    (2 * (qx * qy - qz * qw), 1 - 2 * (qx * qx + qz * qz), 2 * (qy * qz + qx * qw)),
                    (2 * (qx * qz + qy * qw), 2 * (qy * qz - qx * qw), 1 - 2 * (qx * qx + qy * qy)))
            dove = piu(tuple(padre.get('translation', [0, 0, 0])), tuple(x.get('translation', [0, 0, 0])))
            for p in g.primitive(x['name']):
                prim.append(dict(p, pos=[piu(da_base(base, v), dove) for v in p['pos']], nor=[da_base(base, v) for v in p['nor']]))
    scelte, quanti = prendi(prim, isole(prim), c['scatole'], set())
    assert quanti, f"{tipo} {voce['nome']}: la copia non trova canne"
    partenza = guarda(c['riposo'])
    k = c.get('scala', 1.0)
    out = []
    for p in scelte:
        if not p['idx']:
            continue
        uv = p['uv']
        if 'uv' in c:                       # la texture di arrivo è un'altra: tutto attorno a un suo punto scuro
            u0 = sum(uv[i][0] for i in p['idx']) / len(p['idx'])
            v0 = sum(uv[i][1] for i in p['idx']) / len(p['idx'])
            uv = [(c['uv'][0] + (u - u0) * 0.004, c['uv'][1] + (v - v0) * 0.004) for u, v in uv]
        out.append({'materiale': 0, 'idx': p['idx'], 'uv': uv,
                    'pos': [per(in_base(partenza, meno(v, tuple(c['perno']))), k) for v in p['pos']],
                    'nor': [in_base(partenza, v) for v in p['nor']]})
    return out


def tubi(prim, voce, tipo, prima):
    """le canne fatte di un solo triangolo (cartoncini): al loro posto va una canna vera copiata da un altro aereo, lunga quanto il cartoncino"""
    gusci = isole(prim)
    piccoli = [x for x in gusci if len(x[1]) <= 3]
    lunghe = [x for x in piccoli if x[3][2] - x[2][2] > 0.25]
    if not lunghe:
        return prim
    canna = copiate({'copia': voce['tubi'], 'nome': voce['nome']}, tipo, prima)
    punti = [p['pos'][i] for p in canna for i in p['idx']]       # solo i vertici usati
    da, a = tuple(map(min, zip(*punti))), tuple(map(max, zip(*punti)))
    mezzo = tuple((da[i] + a[i]) / 2 for i in range(3))
    via = [set() for _ in prim]
    for k, tri, _mn, _mx in piccoli:
        via[k].update(tri)
    out = [dict(p, idx=[x for t in range(0, len(p['idx']), 3) if t not in via[k] for x in p['idx'][t:t + 3]]) for k, p in enumerate(prim)]
    for k, tri, mn, mx in lunghe:
        bocca = [v for t in tri for i in prim[k]['idx'][t:t + 3] for v in [prim[k]['pos'][i]] if v[2] < mn[2] + 0.01]
        x, y = (sum(c) / len(bocca) for c in list(zip(*bocca))[:2])
        lunga = (mx[2] - mn[2]) / (a[2] - da[2])
        for p in canna:
            out.append(dict(p, pos=[(v[0] - mezzo[0] + x, v[1] - mezzo[1] + y, mn[2] + (v[2] - da[2]) * lunga) for v in p['pos']]))
    return out


def _ruota(v, da, a):
    """v girato di quanto porta il verso «da» sul verso «a» (tutti e due lunghi 1)"""
    k = vettore(da, a)
    s = math.sqrt(scalare(k, k))
    if s < 1e-9:
        return v
    k, c = per(k, 1.0 / s), scalare(da, a)
    return piu(piu(per(v, c), per(vettore(k, v), s)), per(k, scalare(k, v) * (1 - c)))


def raddrizza(prim, come=True):
    """canne storte nel modello rispetto al loro «riposo»: girano attorno alla bocca, che resta dov'è, fino al -Z del perno (la linea dei colpi).
    come = {"castello": verso, "giunto": punto} quando la canna è anche piegata rispetto al castello: prima si allinea a quello."""
    punti = [p['pos'][i] for p in prim for i in set(p['idx'])]      # su un aereo appena montato «pos» ha i vertici di tutto il Corpo
    davanti = min(v[2] for v in punti)
    bocca = [v for v in punti if v[2] < davanti + 0.01]
    bocca = tuple(sum(c) / len(bocca) for c in zip(*bocca))
    verso = (0.0, 0.0, 0.0)             # gli spigoli lunghi che partono dalla bocca corrono lungo la canna
    for p in prim:
        for t in range(0, len(p['idx']), 3):
            for i in range(3):
                a = p['pos'][p['idx'][t + i]]
                if a[2] > davanti + 0.06:
                    continue
                for j in (1, 2):
                    lato = meno(a, p['pos'][p['idx'][t + (i + j) % 3]])
                    lungo = math.sqrt(scalare(lato, lato))
                    if lungo > 0.12 and -lato[2] / lungo > 0.7:
                        verso = piu(verso, lato)
    verso = unita(verso)
    avanti = (0.0, 0.0, -1.0)
    out = []
    for p in prim:
        pos, nor = list(p['pos']), list(p['nor'])
        if come is not True:
            castello, giunto = unita(come['castello']), tuple(come['giunto'])
            for i, v in enumerate(pos):
                if v[2] < giunto[2] - 0.002:
                    pos[i] = piu(giunto, _ruota(meno(v, giunto), verso, castello))
                    nor[i] = _ruota(nor[i], verso, castello)
        out.append(dict(p, pos=pos, nor=nor))
    if come is not True:
        punti = [p['pos'][i] for p in out for i in set(p['idx'])]
        davanti = min(v[2] for v in punti)
        bocca = [v for v in punti if v[2] < davanti + 0.01]
        bocca = tuple(sum(c) / len(bocca) for c in zip(*bocca))
        verso = unita(come['castello'])
    return [dict(p, pos=[piu(bocca, _ruota(meno(v, bocca), verso, avanti)) for v in p['pos']],
                 nor=[_ruota(v, verso, avanti) for v in p['nor']]) for p in out]


def triangoli(g):
    return sum(len(g.valori[p['indices']]) // 3 for x in g.j['nodes'] if 'mesh' in x for p in g.j['meshes'][x['mesh']]['primitives'])


def togli_mirini(glb, scatole, scrivi_scheda=True):
    """via dal Corpo e dal Vetro i mirini disegnati nel modello: al loro posto il gioco monta il collimatore"""
    g = Glb(glb)
    tolti = 0
    for nome in ('Corpo', 'Vetro'):
        if not g.nodo(nome):
            continue
        prim = g.primitive(nome)
        scelti, n = prendi(prim, isole(prim), scatole, set())
        if not n:
            continue
        via = [{tuple(p['idx'][t:t + 3]) for t in range(0, len(p['idx']), 3)} for p in scelti]
        g.nodo(nome)['mesh'] = g.mesh(nome, [dict(p, idx=[x for t in range(0, len(p['idx']), 3) if tuple(p['idx'][t:t + 3]) not in via[k]
                                                         for x in p['idx'][t:t + 3]]) for k, p in enumerate(prim)])
        tolti += n
    if not tolti:
        return
    g.scrivi(glb)
    scheda = Path(glb).with_name('scheda.json')
    if scrivi_scheda and scheda.exists():
        testo = scheda.read_text()
        d = json.loads(testo)
        d['triangoli']['vicino'] = triangoli(Glb(glb))
        scheda.write_text(json.dumps(d, ensure_ascii=False, indent=1) + ('\n' if testo.endswith('\n') else ''))
    print(f'{Path(glb).stem}: tolti {tolti} pezzi del mirino di prima')


def sostegno(voce, braccio=False, lati=8):
    """il tubo dal perno alla pancia e, con `braccio`, quello dal perno alla coda delle canne (che parte più avanti): otto lati"""
    lungo, raggio = (voce['sostegno'][2], voce['sostegno'][1]) if braccio else voce['sostegno'][:2]
    gira = (lambda x, y, z: (x, z, -y)) if braccio else (lambda x, y, z: (x, y, z))
    pos, nor, idx = [], [], []
    for i in range(lati):
        a = 2 * math.pi * i / lati
        for y in (-raggio, lungo):
            pos.append(gira(raggio * math.cos(a), y, raggio * math.sin(a)))
            nor.append(gira(math.cos(a), 0.0, math.sin(a)))
        b, c = 2 * i, 2 * ((i + 1) % lati)
        idx += [b, b + 1, c, c, b + 1, c + 1]
    return [{'materiale': 0, 'idx': idx, 'uv': [tuple(voce['copia']['uv'])] * len(pos), 'pos': pos, 'nor': nor}]


def applica(glb, tipo, elenco=False, scrivi_scheda=True):
    """lavora sul .glb dato; torna i nomi delle postazioni in ordine di nodo"""
    tutte = json.loads((QUI / 'torrette.json').read_text())
    scatole = tutte.get('_mirini', {}).get(tipo)
    if scatole and not elenco:
        togli_mirini(glb, scatole, scrivi_scheda)
    voci = tutte.get(tipo)
    if not voci:
        return []
    g = Glb(glb)
    if g.nodo('Torretta_1'):
        print(f'{tipo}: torrette già staccate (per rifarle: git checkout del .glb), aggiorno solo la scheda')
        if scrivi_scheda:
            _scheda(glb, g, voci)
        return [v['nome'] for v in voci]
    corpo, vetro = g.primitive('Corpo'), g.primitive('Vetro') if g.nodo('Vetro') else []
    gusci_c, gusci_v = isole(corpo), isole(vetro)
    presi_c, presi_v = set(), set()
    mesh_copie = {}
    fatte = []
    for n, voce in enumerate(voci, 1):
        perno = tuple(voce['perno'])
        perno_canne = tuple(voce.get('perno_canne', perno))
        base = guarda(voce['riposo'])
        canne, quante = prendi(corpo, gusci_c, voce.get('canne', []), presi_c) if voce.get('canne') else ([], 0)
        fatte.append({'voce': voce, 'n': n, 'perno': perno, 'perno_canne': perno_canne, 'base': base, 'canne': canne, 'quante': quante})
    for f in fatte:                     # le cupole dopo TUTTE le canne: una scatola larga non si porta via le canne di un'altra
        voce = f['voce']
        f['ferro'], nf = prendi(corpo, gusci_c, voce.get('cupola', []), presi_c) if voce.get('cupola') else ([], 0)
        f['vetro'], nv = prendi(vetro, gusci_v, voce.get('cupola', []), presi_v) if voce.get('cupola') else ([], 0)
        conta = lambda prim: sum(len(p['idx']) for p in prim) // 3
        print(f"{tipo} {f['n']} {voce['nome']:22s} canne {f['quante']:3d} gusci {conta(f['canne']):5d} tri · ferro {nf:3d}/{conta(f['ferro']):5d} · "
              f"vetro {nv:3d}/{conta(f['vetro']):5d}{' · copia' if 'copia' in voce else ''}")
        assert f['quante'] or 'copia' in voce, f"{tipo} {voce['nome']}: nessuna canna"
    if elenco:
        return [v['nome'] for v in voci]
    # le copie si prendono PRIMA di togliere le canne dal Corpo
    for f in fatte:
        if 'copia' in f['voce']:
            mesh_copie[f['n']] = copiate(f['voce'], tipo, g)

    def resto(prim, gusci, presi):
        via = [set() for _ in prim]
        for i, (k, tri, _mn, _mx) in enumerate(gusci):
            if i in presi:
                via[k].update(tri)
        return [dict(p, idx=[x for t in range(0, len(p['idx']), 3) if t not in via[k] for x in p['idx'][t:t + 3]]) for k, p in enumerate(prim)]

    g.nodo('Corpo')['mesh'] = g.mesh('Corpo', resto(corpo, gusci_c, presi_c))
    if presi_v:
        g.nodo('Vetro')['mesh'] = g.mesh('Vetro', resto(vetro, gusci_v, presi_v))
    scena = g.j['scenes'][g.j.get('scene', 0)]['nodes']

    def nuovo(x):
        g.j['nodes'].append(x)
        return len(g.j['nodes']) - 1

    for f in fatte:
        n, perno = f['n'], f['perno']
        figli = []
        for nome, prim in (('ferro', f['ferro']), ('vetro', f['vetro'])):
            if any(p['idx'] for p in prim):
                figli.append(nuovo({'name': f'Torretta_{n}_{nome}', 'mesh': g.mesh(f'Torretta_{n}_{nome}', porta(prim, perno, DRITTA))}))
        if 'sostegno' in f['voce']:
            figli.append(nuovo({'name': f'Torretta_{n}_sostegno', 'mesh': g.mesh(f'Torretta_{n}_sostegno', sostegno(f['voce']))}))
        prim = mesh_copie[n] if n in mesh_copie else porta(f['canne'], f['perno_canne'], f['base'])
        if 'tubi' in f['voce']:
            prim = tubi(prim, f['voce'], tipo, g)
        if f['voce'].get('raddrizza'):
            prim = raddrizza(prim, f['voce']['raddrizza'])
        figli.append(nuovo({'name': f'Canne_{n}', 'mesh': g.mesh(f'Canne_{n}', prim), 'translation': list(meno(f['perno_canne'], perno)),
                            'rotation': quaternione(f['base'])}))
        if 'sostegno' in f['voce']:
            g.j['nodes'][figli[-1]]['children'] = [nuovo({'name': f'Torretta_{n}_braccio', 'mesh': g.mesh(f'Torretta_{n}_braccio', sostegno(f['voce'], True))})]
        scena.append(nuovo({'name': f'Torretta_{n}', 'translation': list(perno), 'children': figli}))
    g.scrivi(glb)
    if scrivi_scheda:
        _scheda(glb, g, voci)
    return [v['nome'] for v in voci]


def _scheda(glb, g, voci):
    scheda = Path(glb).with_name('scheda.json')
    testo = scheda.read_text()
    d = json.loads(testo)
    d['torrette_mobili'] = [v['nome'] for v in voci]
    d['torrette_occhi'] = [v.get('occhio') for v in voci]      # null = quello di sempre
    d['triangoli']['vicino'] = triangoli(Glb(glb))             # riletto dal file (scrivi() rinumera); le canne copiate contano
    scheda.write_text(json.dumps(d, ensure_ascii=False, indent=1) + ('\n' if testo.endswith('\n') else ''))


def main():
    arg = [a for a in sys.argv[1:] if not a.startswith('-')]
    tutte = json.loads((QUI / 'torrette.json').read_text())
    for tipo in arg or sorted({k for k in tutte if not k.startswith('_')} | set(tutte.get('_mirini', {}))):
        applica(AEREI / tipo / f'{tipo}.glb', tipo, '--elenco' in sys.argv)


if __name__ == '__main__':
    main()
