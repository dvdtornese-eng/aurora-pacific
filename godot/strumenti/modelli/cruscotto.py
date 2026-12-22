"""Mette gli strumenti veri sul cruscotto di un aereo già cotto, e toglie il buio pesto dalla cabina. Non serve rifare la cottura.

  python cruscotto.py ../../mezzi/aerei/p40 --cerca            che cosa vede il pilota davanti a sé: propone la voce per la ricetta
  python cruscotto.py ../../mezzi/aerei/p40 ricette/p40.json   lo monta (si può rilanciare: riparte dal pannello di prima)

  python cruscotto.py ../../mezzi/aerei/d3a ricette/d3a.json --solo 1   aggiunge soltanto il secondo pannello dell'elenco

Voce «cruscotto» della ricetta (metri, sistema del gioco); un elenco se i pannelli sono a profondità diverse:
  disegno    "usa" | "giappone": metà di sopra o di sotto di mezzi/materiali/cruscotto_colore.webp (disegna_cruscotto.py)
  scatola    [[x0, x1], [y0, y1], [z0, z1]]: dentro qui le facce del Corpo girate verso il pilota diventano cruscotto
  centro, alto, largo   dove cade il disegno: x del mezzo, y del bordo di sopra, larghezza in metri (è alto la metà)
  verso      quanto una faccia deve guardare indietro per valere (0,45)
  pezzi      in quali oggetti cercare (["Corpo"])
Voce «luce_cabina» (facoltativa): {"centro", "raggio", "minimo"}: lì attorno l'ombra cotta non scende sotto «minimo» (0,75). Senza la voce
vale attorno agli occhi del pilota.

Le facce si tagliano sul bordo del disegno, passano a un materiale «cruscotto» e prendono UV piane: Vestito ci mette l'immagine comune.
Non nasce nessuna forma nuova: sono le stesse facce del modello, con un'altra pittura."""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

NOME = 'cruscotto'
TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Glb:
    """un .glb letto tutto in memoria: j il testo, dati[i] i numeri dell'accessore i"""

    def __init__(self, file):
        d = Path(file).read_bytes()
        n = struct.unpack('<I', d[12:16])[0]
        self.j = json.loads(d[20:20 + n]); corpo = d[28 + n:]
        self.dati = []
        for a in self.j['accessors']:
            v = self.j['bufferViews'][a['bufferView']]; q = QUANTI[a['type']]
            da = v.get('byteOffset', 0) + a.get('byteOffset', 0)
            assert v.get('byteStride', 0) in (0, q * TIPI[a['componentType']]().nbytes), 'accessore intrecciato'
            self.dati.append(np.frombuffer(corpo, TIPI[a['componentType']], a['count'] * q, da).reshape(-1, q).copy())

    def nuovo(self, x, tipo):
        x = np.asarray(x); comp = {np.dtype(np.float32): 5126, np.dtype(np.uint16): 5123, np.dtype(np.uint32): 5125}[x.dtype]
        a = {'componentType': comp, 'type': tipo}
        if tipo == 'VEC3':
            a |= {'min': [float(v) for v in x.min(0)], 'max': [float(v) for v in x.max(0)]}
        self.j['accessors'].append(a); self.dati.append(x.reshape(-1, QUANTI[tipo]))
        return len(self.dati) - 1

    def scrivi(self, file):
        curve = [s for a in self.j.get('animations', []) for s in a['samplers']]
        usati = sorted({i for m in self.j['meshes'] for p in m['primitives'] for i in [p['indices'], *p['attributes'].values()]}
                       | {s[k] for s in curve for k in ('input', 'output')})
        posto = {v: i for i, v in enumerate(usati)}
        corpo, viste, acc = b'', [], []
        indici = {p['indices'] for m in self.j['meshes'] for p in m['primitives']}
        punti = {i for m in self.j['meshes'] for p in m['primitives'] for i in p['attributes'].values()}
        for i in usati:
            b = self.dati[i].tobytes(); a = {**self.j['accessors'][i], 'bufferView': len(viste), 'count': len(self.dati[i])}
            a.pop('byteOffset', None); acc.append(a)
            viste.append({'buffer': 0, 'byteOffset': len(corpo), 'byteLength': len(b), **({'target': 34963 if i in indici else 34962} if i in indici | punti else {})})
            corpo += b + b'\0' * (-len(b) % 4)
        for m in self.j['meshes']:
            for p in m['primitives']:
                p['indices'] = posto[p['indices']]; p['attributes'] = {k: posto[v] for k, v in p['attributes'].items()}
        for s in curve:
            s['input'], s['output'] = posto[s['input']], posto[s['output']]
        self.j |= {'accessors': acc, 'bufferViews': viste, 'buffers': [{'byteLength': len(corpo)}]}
        t = json.dumps(self.j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
        Path(file).write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(corpo)) + struct.pack('<II', len(t), 0x4E4F534A) + t
                               + struct.pack('<II', len(corpo), 0x004E4942) + corpo)

    def nodo(self, nome):
        return next((n for n in self.j['nodes'] if n.get('name') == nome and 'mesh' in n), None)

    def posa(self, nome):
        """dove sta il nodo, sommando i padri (qui sono solo spostamenti)"""
        padri = {f: i for i, n in enumerate(self.j['nodes']) for f in n.get('children', [])}
        i = next(k for k, n in enumerate(self.j['nodes']) if n.get('name') == nome); p = np.zeros(3)
        while i is not None:
            p += self.j['nodes'][i].get('translation', [0, 0, 0]); i = padri.get(i)
        return p


def ritaglia(poli, asse, dove, sopra):
    """taglia dei poligoni (liste di righe [x y z nx ny nz u v]) con un piano: torna (dentro, fuori)"""
    dentro, fuori = [], []
    for p in poli:
        s = [(v[asse] - dove) * (1 if sopra else -1) for v in p]
        if min(s) >= -1e-6:
            dentro.append(p); continue
        if max(s) <= 1e-6:
            fuori.append(p); continue
        a, b = [], []
        for i, v in enumerate(p):
            w = p[(i + 1) % len(p)]; sv, sw = s[i], s[(i + 1) % len(p)]
            (a if sv >= 0 else b).append(v)
            if (sv > 0) != (sw > 0) and abs(sv - sw) > 1e-9:
                k = v + (w - v) * (sv / (sv - sw)); a.append(k); b.append(k)
        if len(a) > 2: dentro.append(a)
        if len(b) > 2: fuori.append(b)
    return dentro, fuori


def ventaglio(poli):
    """poligoni → righe dei vertici (tre per triangolo), senza quelli degeneri"""
    t = [r for p in poli for i in range(1, len(p) - 1) for r in (p[0], p[i], p[i + 1])]
    t = np.asarray(t, dtype=np.float64).reshape(-1, 3, 8)
    if len(t):
        t = t[np.linalg.norm(np.cross(t[:, 1, :3] - t[:, 0, :3], t[:, 2, :3] - t[:, 0, :3]), axis=1) > 1e-9]
    return t


def unisci(t):
    """triangoli sciolti → vertici senza doppioni e indici"""
    r = t.reshape(-1, t.shape[-1]).astype(np.float32)
    _, primo, inverso = np.unique(np.round(r, 6), axis=0, return_index=True, return_inverse=True)
    return r[primo], inverso.reshape(-1)


def monta(g, voce):
    """sposta le facce sul materiale «cruscotto». Torna quanti metri quadri ne ha trovati"""
    mat = g.j['materials']
    k = next((i for i, m in enumerate(mat) if m['name'] == NOME), None)
    if k is None:
        k = len(mat); mat.append({'doubleSided': True, 'name': NOME, 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .7}})
    (x0, x1), (y0, y1), (z0, z1) = voce['scatola']
    largo, cx, su = voce['largo'], voce.get('centro', 0.0), voce['alto']
    x0, x1, y0, y1 = max(x0, cx - largo / 2), min(x1, cx + largo / 2), max(y0, su - largo / 2), min(y1, su)
    v0 = {'usa': 0.0, 'giappone': .5}[voce['disegno']]; area = 0.0
    for nome in voce.get('pezzi', ['Corpo']):
        n = g.nodo(nome); m = g.j['meshes'][n['mesh']]; qui = g.posa(nome)
        p = next(p for p in m['primitives'] if mat[p['material']]['name'] == 'vernice')
        a = p['attributes']
        righe = np.hstack([g.dati[a['POSITION']].astype(np.float64) + qui, g.dati[a['NORMAL']], g.dati[a['TEXCOORD_0']]])
        tri = g.dati[p['indices']].reshape(-1, 3).astype(np.int64)
        v = righe[tri][:, :, :3]
        nf = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); nf /= np.linalg.norm(nf, axis=1, keepdims=True) + 1e-12
        c, mn, mx = v.mean(1), v.min(1), v.max(1)
        buone = (nf[:, 2] > voce.get('verso', .45)) & (c[:, 2] > z0) & (c[:, 2] < z1) & (mx[:, 0] > x0) & (mn[:, 0] < x1) & (mx[:, 1] > y0) & (mn[:, 1] < y1)
        if not buone.any():
            continue
        dentro = [list(r) for r in righe[tri[buone]]]; fuori = []
        for asse, dove, sopra in ((0, x0, True), (0, x1, False), (1, y0, True), (1, y1, False)):
            dentro, f = ritaglia(dentro, asse, dove, sopra); fuori += f
        d, f = ventaglio(dentro), ventaglio(fuori)
        area += float(np.linalg.norm(np.cross(d[:, 1, :3] - d[:, 0, :3], d[:, 2, :3] - d[:, 0, :3]), axis=1).sum() / 2)
        # quel che resta fuori dal disegno rimane vernice, con le sue UV
        vv, vi = unisci(f) if len(f) else (np.zeros((0, 8), np.float32), np.zeros(0, np.int64))
        base = len(righe); vv = vv.copy(); vv[:, :3] -= qui
        g.dati[a['POSITION']] = np.vstack([g.dati[a['POSITION']], vv[:, :3]]).astype(np.float32)
        g.dati[a['NORMAL']] = np.vstack([g.dati[a['NORMAL']], vv[:, 3:6]]).astype(np.float32)
        g.dati[a['TEXCOORD_0']] = np.vstack([g.dati[a['TEXCOORD_0']], vv[:, 6:8]]).astype(np.float32)
        idx = np.concatenate([tri[~buone].reshape(-1), vi + base]); tipo = np.uint16 if idx.max() < 65535 else np.uint32
        p['indices'] = g.nuovo(idx.astype(tipo), 'SCALAR')
        uv = np.stack([(d[:, :, 0] - cx) / largo + .5, v0 + np.clip((su - d[:, :, 1]) / largo, 0, .5)], -1)
        # il disegno è piatto: anche le normali, un poco (altrimenti le gobbe della lamiera lo sporcano)
        nn = d[:, :, 3:6] * .3 + np.array([0, 0, .7]); nn /= np.linalg.norm(nn, axis=2, keepdims=True)
        w, wi = unisci(np.concatenate([d[:, :, :3] - qui, nn, uv], -1))
        prima = next((q for q in m['primitives'] if q['material'] == k), None)      # un altro pannello c'è già: un pezzo solo, una chiamata di disegno sola
        if prima:
            m['primitives'].remove(prima); b = prima['attributes']; wi = np.concatenate([g.dati[prima['indices']].reshape(-1), wi + len(g.dati[b['POSITION']])])
            w = np.vstack([np.hstack([g.dati[b['POSITION']], g.dati[b['NORMAL']], g.dati[b['TEXCOORD_0']]]), w]).astype(np.float32)
        m['primitives'].append({'attributes': {'POSITION': g.nuovo(w[:, :3], 'VEC3'), 'NORMAL': g.nuovo(w[:, 3:6], 'VEC3'), 'TEXCOORD_0': g.nuovo(w[:, 6:8], 'VEC2')},
                                'indices': g.nuovo(wi.astype(np.uint16), 'SCALAR'), 'material': k})
    return area


def triangoli(g, solo='vernice'):
    """tutti i triangoli dipinti dell'aereo: posizioni e UV"""
    pp, uu = [], []
    for n in g.j['nodes']:
        if 'mesh' not in n:
            continue
        for p in g.j['meshes'][n['mesh']]['primitives']:
            if g.j['materials'][p['material']]['name'] != solo:
                continue
            i = g.dati[p['indices']].reshape(-1, 3).astype(np.int64)
            pp.append((g.dati[p['attributes']['POSITION']] + g.posa(n['name']))[i]); uu.append(g.dati[p['attributes']['TEXCOORD_0']][i])
    return np.concatenate(pp), np.concatenate(uu)


def schiarisci(g, cartella, nome, centro, raggio, minimo):
    """alza l'ombra cotta delle facce della cabina, in _orm e _orm_telefono. Torna quanti punti ha toccato"""
    v, uv = triangoli(g)
    vicine = np.linalg.norm(v.mean(1) - np.asarray(centro), axis=1) < raggio
    toccati = 0
    for coda in ('_orm', '_orm_telefono'):
        f = cartella / f'{nome}{coda}.webp'
        if not f.exists():
            continue
        im = np.array(Image.open(f).convert('RGB')); lato = im.shape[0]; m = np.zeros((lato, lato), bool)
        for t in uv[vicine]:
            t = t * lato
            a, b = np.floor(t.min(0)).astype(int) - 1, np.ceil(t.max(0)).astype(int) + 1
            a, b = np.clip(a, 0, lato - 1), np.clip(b, 1, lato)
            x, y = np.meshgrid(np.arange(a[0], b[0]) + .5, np.arange(a[1], b[1]) + .5)
            d = (t[1, 1] - t[2, 1]) * (t[0, 0] - t[2, 0]) + (t[2, 0] - t[1, 0]) * (t[0, 1] - t[2, 1])
            if abs(d) < 1e-9:
                continue
            p = ((t[1, 1] - t[2, 1]) * (x - t[2, 0]) + (t[2, 0] - t[1, 0]) * (y - t[2, 1])) / d
            q = ((t[2, 1] - t[0, 1]) * (x - t[2, 0]) + (t[0, 0] - t[2, 0]) * (y - t[2, 1])) / d
            lasco = 1.5 / max(1.0, abs(d) ** .5)                                   # un filo oltre il bordo, per i mipmap
            m[a[1]:b[1], a[0]:b[0]] |= (p > -lasco) & (q > -lasco) & (p + q < 1 + lasco)
        r = im[..., 0].astype(np.float32) / 255
        im[..., 0] = np.where(m, np.clip(minimo + (1 - minimo) * r, 0, 1) * 255, im[..., 0]).astype(np.uint8)
        Image.fromarray(im).save(f, quality=90, method=6); toccati += int(m.sum())
    return toccati


def cerca(g, occhi):
    """che cosa vede il pilota davanti e in basso: la lamiera girata verso di lui, da cui la voce per la ricetta"""
    import bpy  # noqa: F401  (porta con sé mathutils)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    v = np.concatenate([triangoli(g, m['name'])[0] for m in g.j['materials'] if m['name'] in ('vernice', NOME)])
    albero = BVHTree.FromPolygons([tuple(p) for p in v.reshape(-1, 3)], [(i, i + 1, i + 2) for i in range(0, len(v) * 3, 3)])
    colpi = []
    for alto in np.arange(-55, 6, 1.5):
        for lato in np.arange(-45, 46, 1.5):
            a, b = np.radians(alto), np.radians(lato)
            r = Vector((np.sin(b) * np.cos(a), np.sin(a), -np.cos(b) * np.cos(a)))
            p, n, _, d = albero.ray_cast(Vector(occhi), r, 2.0)
            if p is not None and abs(n.z) > .6:
                colpi.append((*p, abs(n.z), alto, lato))
    if not colpi:
        print('  nessuna faccia girata verso il pilota'); return
    c = np.array(colpi); z = c[:, 2]
    conta, bordi = np.histogram(z, bins=np.arange(z.min() - .05, z.max() + .1, .05))
    for i in np.argsort(-conta)[:5]:
        if not conta[i]:
            break
        q = c[(z >= bordi[i] - .03) & (z <= bordi[i + 1] + .03)]
        print(f'  z {bordi[i]:.2f}…{bordi[i + 1]:.2f}: {conta[i]} raggi, x {q[:, 0].min():.2f}…{q[:, 0].max():.2f}, y {q[:, 1].min():.2f}…{q[:, 1].max():.2f}, da {q[:, 4].min():.0f}° a {q[:, 4].max():.0f}°')


def applica(cartella, r, solo=None):
    """monta il cruscotto e schiarisce la cabina come dice la ricetta r. Lo chiamano anche prepara_aereo.py e monta_pezzi.py a fine cottura.
    «solo»: monta solo quel pannello dell'elenco, su un .glb che ha già gli altri"""
    cartella = Path(cartella).resolve(); nome = r.get('id', cartella.name); file = cartella / f'{nome}.glb'
    scheda = json.loads((cartella / 'scheda.json').read_text(encoding='utf-8'))
    g = Glb(file)
    if solo is None and any(m['name'] == NOME for m in g.j['materials']):
        sys.exit(f'{nome}: il cruscotto c\'è già: riparti dal .glb di prima (git checkout -- {file.name})')
    occhi = scheda['punti'].get('occhi', [None])[0]
    luce = {'centro': occhi, 'raggio': 1.2, 'minimo': .75, **r.get('luce_cabina', {})}
    if solo is None and luce['centro'] and luce['minimo'] > 0:
        print(f'{nome}: luce in cabina, {schiarisci(g, cartella, nome, luce["centro"], luce["raggio"], luce["minimo"])} punti')
    if 'cruscotto' in r:
        voci = r['cruscotto'] if isinstance(r['cruscotto'], list) else [r['cruscotto']]
        area = sum(monta(g, v) for v in (voci if solo is None else voci[solo:solo + 1]))
        assert area > (.05 if solo is None else .02), f'{nome}: nella scatola non c\'è nessun pannello ({area:.3f} m²)'
        tutti = sum(len(g.dati[p['indices']].reshape(-1, 3)) for n in g.j['nodes'] if 'mesh' in n for p in g.j['meshes'][n['mesh']]['primitives'])
        g.scrivi(file); print(f'{nome}: cruscotto di {area:.2f} m²')
        if NOME not in scheda['materiali']:
            scheda['materiali'].append(NOME)
        if scheda['triangoli']['vicino'] != tutti or solo is None:
            scheda['triangoli']['vicino'] = tutti
            (cartella / 'scheda.json').write_text(json.dumps(scheda, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')


def main():
    cartella = Path(sys.argv[1]).resolve()
    if '--cerca' in sys.argv:
        occhi = json.loads((cartella / 'scheda.json').read_text(encoding='utf-8'))['punti'].get('occhi', [None])[0]
        print(cartella.name, 'occhi', occhi); cerca(Glb(cartella / f'{cartella.name}.glb'), occhi); return
    solo = int(sys.argv[sys.argv.index('--solo') + 1]) if '--solo' in sys.argv else None
    applica(cartella, json.loads(Path(sys.argv[2]).read_text(encoding='utf-8')), solo)


if __name__ == '__main__':
    main()
