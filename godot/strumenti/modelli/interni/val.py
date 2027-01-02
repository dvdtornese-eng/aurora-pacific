#!/usr/bin/env python3
"""Val (D3A): le culatte delle mitragliatrici scendono e si accorciano, e dove passavano si mettono due pannellini del cruscotto
(giri e olio a sinistra, virata e benzina a destra: nel modello di partenza lì il cruscotto è bucato).

  python3 val.py d3a.glb uscita.glb

Si toccano solo le posizioni delle culatte e le liste del materiale «cruscotto»: tutto il resto del file resta byte per byte."""
import json, struct, sys

ENTRA, ESCE = sys.argv[1:3]
GIU, DA = 0.10, 0.19            # m: quanto scendono le culatte, e dove comincia ora il loro capo verso il pilota (era 0,121)
b = open(ENTRA, 'rb').read()
n = struct.unpack_from('<I', b, 12)[0]
j = json.loads(b[20:20 + n])
dati = bytearray(b[28 + n:])
TIPI = {5126: ('f', 4), 5123: ('H', 2)}
LUNGO = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}


def leggi(i):
    a = j['accessors'][i]
    v = j['bufferViews'][a['bufferView']]
    assert 'byteStride' not in v
    c, w = TIPI[a['componentType']]
    da = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    k = LUNGO[a['type']]
    piatto = struct.unpack_from(f'<{a["count"] * k}{c}', dati, da)
    return [list(piatto[x:x + k]) for x in range(0, len(piatto), k)], da


corpo = next(m for m in j['meshes'] if m['name'] == 'Corpo')
spostati = 0
crus = None
capi = []            # i vertici del cruscotto che stanno sulle culatte: avevano un pezzo di quadrante
for pr in corpo['primitives']:
    nome = j['materials'][pr['material']]['name']
    if nome.startswith('cruscotto'):
        crus = pr
    P, da = leggi(pr['attributes']['POSITION'])
    I = [x[0] for x in leggi(pr['indices'])[0]]
    zona = [0.09 < abs(x) < 0.19 and 0.42 < y < 0.52 and -0.41 < z < -0.10 for x, y, z in P]
    facce = [I[k:k + 3] for k in range(0, len(I), 3)]
    via = [f for f in facce if all(zona[v] for v in f)]
    suoi = {v for f in via for v in f}
    assert not any(v in suoi for f in facce if f not in via for v in f), 'una culatta è saldata al resto'
    for v in suoi:
        x, y, z = P[v]
        P[v] = [x, y - GIU, -(DA + (-z - 0.121) * (0.391 - DA) / (0.391 - 0.121))]
        struct.pack_into('<3f', dati, da + 12 * v, *P[v])
    spostati += len(suoi)
    if nome.startswith('cruscotto'):
        capi = sorted(suoi)
    a = j['accessors'][pr['attributes']['POSITION']]
    a['min'] = [min(p[c] for p in P) for c in range(3)]
    a['max'] = [max(p[c] for p in P) for c in range(3)]
assert spostati >= 50, 'culatte non trovate'

# i due pannellini: rettangoli rivolti al pilota (+z), 4 mm davanti ai fianchi del cruscotto; uv in pixel dell'immagine 1024 (metà giapponese)
P = leggi(crus['attributes']['POSITION'])[0]
N = leggi(crus['attributes']['NORMAL'])[0]
U = leggi(crus['attributes']['TEXCOORD_0'])[0]
I = leggi(crus['indices'])[0]
for v in capi:
    U[v] = [763 / 1024, 906 / 1024]          # una manopola scura: sui capi delle culatte niente quadranti
for x0, x1, u0, u1 in ((-0.170, -0.096, 163, 311), (0.096, 0.170, 716, 864)):
    k = len(P)
    y0, y1, z = 0.422, 0.578, -0.146
    P += [[x0, y0, z], [x1, y0, z], [x1, y1, z], [x0, y1, z]]
    N += [[0.0, 0.0, 1.0]] * 4
    U += [[u0 / 1024, 839 / 1024], [u1 / 1024, 839 / 1024], [u1 / 1024, 527 / 1024], [u0 / 1024, 527 / 1024]]
    I += [[k], [k + 1], [k + 2], [k], [k + 2], [k + 3]]
for chiave, valori in (('POSITION', P), ('NORMAL', N), ('TEXCOORD_0', U), ('indices', I)):
    a = j['accessors'][crus['indices'] if chiave == 'indices' else crus['attributes'][chiave]]
    c = TIPI[a['componentType']][0]
    nuovo = struct.pack(f'<{len(valori) * LUNGO[a["type"]]}{c}', *[x for riga in valori for x in riga])
    dati += b'\0' * (-len(dati) % 4)
    v = j['bufferViews'][a['bufferView']]
    v['byteOffset'], v['byteLength'] = len(dati), len(nuovo)
    dati += nuovo
    a['count'], a['byteOffset'] = len(valori), 0
    if chiave == 'POSITION':
        a['min'] = [min(p[i] for p in valori) for i in range(3)]
        a['max'] = [max(p[i] for p in valori) for i in range(3)]
dati += b'\0' * (-len(dati) % 4)
j['buffers'][0]['byteLength'] = len(dati)
testo = json.dumps(j, separators=(',', ':')).encode()
testo += b' ' * (-len(testo) % 4)
open(ESCE, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(testo) + len(dati)) + struct.pack('<I4s', len(testo), b'JSON') + testo
                       + struct.pack('<I4s', len(dati), b'BIN\0') + bytes(dati))
print('VAL culatte: vertici spostati', spostati, '| cruscotto', len(P), 'vertici', len(I) // 3, 'triangoli |', len(b), '->', 28 + len(testo) + len(dati), 'byte')
