"""Aggiunge al pilota di cabina una seconda maglia, «Pilota_corto», ferma alle ginocchia: la usano gli aerei col pavimento vecchio.

  python ginocchia.py ../../personaggi/pilota-cabina/usa.glb        # serve numpy

Le due maglie hanno gli stessi dati, cambiano solo i triangoli e i punti portati sul taglio (z = -0,44, davanti alla testa)."""
import json
import struct
import sys
from pathlib import Path

import numpy as np

TAGLIO = -.44
TIPI = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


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
    bacino = ((dati(a['JOINTS_0']) == nomi.index('Bacino')) & (pesi > pesi.max() / 2)).any(1)
    oltre = bacino & (punti[:, 2] <= TAGLIO); resta = facce[~oltre[facce].all(1)]; punti[oltre, 2] = TAGLIO
    q = {**p, 'attributes': {**a, 'POSITION': nuovo(punti, {**j['accessors'][a['POSITION']], 'min': punti.min(0).tolist(), 'max': punti.max(0).tolist()})},
         'indices': nuovo(resta.reshape(-1, 1), j['accessors'][p['indices']])}
    j['meshes'].append({'name': 'Pilota_corto', 'primitives': [q]})
    i = next(k for k, x in enumerate(j['nodes']) if 'mesh' in x); j['nodes'].append({**j['nodes'][i], 'name': 'Pilota_corto', 'mesh': 1}); k = len(j['nodes']) - 1
    padre = next((x for x in j['nodes'] if i in x.get('children', [])), None); (padre['children'] if padre else j['scenes'][0]['nodes']).append(k)
    corpo.extend(b'\0' * (-len(corpo) % 4)); j['buffers'][0]['byteLength'] = len(corpo)
    t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
    Path(file).write_bytes(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(corpo)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(corpo), 0x4E4942) + corpo)
    print(f'{len(facce)} triangoli interi, {len(resta)} fino alle ginocchia')


if __name__ == '__main__':
    corto(sys.argv[1])
