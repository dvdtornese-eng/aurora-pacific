"""Aggiunge al pilota di cabina una seconda maglia, «Pilota_corto», ferma alle ginocchia: la usano gli aerei col pavimento vecchio.

  python ginocchia.py ../../personaggi/pilota-cabina/usa.glb        # serve numpy

Prima stacca dalle braccia cinghie e salvagente: il modello li pesava in parte sull'avambraccio, che muovendosi se li tirava dietro.

Le due maglie hanno gli stessi dati, cambiano solo i triangoli e i punti portati sul taglio (z = -0,44, davanti alla testa)."""
import json
import struct
import sys
from pathlib import Path

import numpy as np

TAGLIO = -.44
TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def stacca_cinghie(punti, facce, ossa, pesi, nomi):
    """i pezzi piccoli staccati dal vestito che stanno quasi tutti sul busto ci stanno per intero; restituisce quanti punti cambiano"""
    _, u = np.unique(punti.round(5), axis=0, return_inverse=True); u = u.ravel(); g = np.arange(u.max() + 1); lati = u[facce]
    while True:                                                     # ogni pezzo prende il numero del suo punto più piccolo
        h = g.copy(); np.minimum.at(h, lati.ravel(), np.repeat(g[lati].min(1), 3)); h = h[h]
        if (h == g).all():
            break
        g = h
    busto = [nomi.index(n) for n in ('Bacino', 'Colonna', 'Petto')]; forte = ossa[np.arange(len(ossa)), pesi.argmax(1)]; cambiati = 0
    for pezzo in np.unique(g[u]):
        q = g[u] == pezzo; quanti = np.bincount(forte[q], minlength=len(nomi)); suoi = quanti[busto].sum()
        if q.sum() < 400 and q.sum() > suoi > q.sum() / 2:
            fuori = q & ~np.isin(forte, busto); ossa[fuori] = [busto[int(quanti[busto].argmax())], 0, 0, 0]; pesi[fuori] = [pesi.max(), 0, 0, 0]; cambiati += int(fuori.sum())
    return cambiati


def corto(file):
    d = Path(file).read_bytes(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); corpo = bytearray(d[28 + n:])
    if len(j['meshes']) > 1:
        sys.exit('ha già la maglia corta')

    def dati(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
        return np.frombuffer(bytes(corpo), TIPI[a['componentType']], a['count'] * QUANTI[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, QUANTI[a['type']])

    def nuovo(x, a):
        corpo.extend(b'\0' * (-len(corpo) % 4)); j['bufferViews'].append({'buffer': 0, 'byteOffset': len(corpo), 'byteLength': x.nbytes}); corpo.extend(x.tobytes())
        j['accessors'].append({**{k: v for k, v in a.items() if k != 'byteOffset'}, 'bufferView': len(j['bufferViews']) - 1, 'count': len(x)}); return len(j['accessors']) - 1

    p = j['meshes'][0]['primitives'][0]; a = p['attributes']; punti = dati(a['POSITION']).copy(); facce = dati(p['indices']).reshape(-1, 3)
    nomi = [j['nodes'][k]['name'] for k in j['skins'][0]['joints']]; pesi = dati(a['WEIGHTS_0']).astype(float)
    ossa = dati(a['JOINTS_0']).copy(); forza = dati(a['WEIGHTS_0']).copy(); staccati = stacca_cinghie(punti, facce, ossa, forza, nomi)
    if staccati:
        pesi = forza.astype(float); a['JOINTS_0'] = nuovo(ossa, j['accessors'][a['JOINTS_0']]); a['WEIGHTS_0'] = nuovo(forza, j['accessors'][a['WEIGHTS_0']])
    bacino = ((dati(a['JOINTS_0']) == nomi.index('Bacino')) & (pesi > pesi.max() / 2)).any(1)
    if punti[bacino][:, 2].min() > TAGLIO - .05:            # le sue gambe finiscono già prima: basta una maglia
        return scrivi(file, j, corpo, f'{staccati} punti delle cinghie via dalle braccia')
    oltre = bacino & (punti[:, 2] <= TAGLIO); resta = facce[~oltre[facce].all(1)]; punti[oltre, 2] = TAGLIO
    q = {**p, 'attributes': {**a, 'POSITION': nuovo(punti, {**j['accessors'][a['POSITION']], 'min': punti.min(0).tolist(), 'max': punti.max(0).tolist()})},
         'indices': nuovo(resta.reshape(-1, 1), j['accessors'][p['indices']])}
    j['meshes'].append({'name': 'Pilota_corto', 'primitives': [q]})
    i = next(k for k, x in enumerate(j['nodes']) if 'mesh' in x); j['nodes'].append({**j['nodes'][i], 'name': 'Pilota_corto', 'mesh': 1}); k = len(j['nodes']) - 1
    padre = next((x for x in j['nodes'] if i in x.get('children', [])), None); (padre['children'] if padre else j['scenes'][0]['nodes']).append(k)
    scrivi(file, j, corpo, f'{len(facce)} triangoli interi, {len(resta)} fino alle ginocchia, {staccati} punti delle cinghie via dalle braccia')


def scrivi(file, j, corpo, detto):
    corpo.extend(b'\0' * (-len(corpo) % 4)); j['buffers'][0]['byteLength'] = len(corpo)
    t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    Path(file).write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(corpo)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(corpo), 0x4E4942) + corpo)
    print(detto)


if __name__ == '__main__':
    corto(sys.argv[1])
