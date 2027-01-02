#!/usr/bin/env python3
"""Toglie da un glb il pezzo sciolto che sta in un punto (Ki-21: il pezzetto bianco sotto la pancia). Cambia solo l'elenco
delle facce di quella maglia, il resto del file resta byte per byte.

  python3 togli_pezzetto.py ki21.glb uscita.glb -0.65 -1.28 6.38"""
import json, struct, sys

ENTRA, ESCE = sys.argv[1:3]
PUNTO = [float(x) for x in sys.argv[3:6]]
b = open(ENTRA, 'rb').read()
n = struct.unpack_from('<I', b, 12)[0]
j = json.loads(b[20:20 + n])
dati = bytearray(b[28 + n:])
tolte = 0
for nodo in j['nodes']:
    if 'mesh' not in nodo or nodo['name'] != 'Corpo':
        continue
    assert not {'translation', 'rotation', 'scale'} & set(nodo)
    for p in j['meshes'][nodo['mesh']]['primitives']:
        def dove(i):
            a = j['accessors'][i]
            v = j['bufferViews'][a['bufferView']]
            assert 'byteStride' not in v
            return a, v, v.get('byteOffset', 0) + a.get('byteOffset', 0)
        a, v, da = dove(p['attributes']['POSITION'])
        P = [struct.unpack_from('<3f', dati, da + 12 * k) for k in range(a['count'])]
        ai, vi, di = dove(p['indices'])
        c = {5123: 'H', 5125: 'I'}[ai['componentType']]
        I = struct.unpack_from(f'<{ai["count"]}{c}', dati, di)
        padre = list(range(len(P)))

        def trova(k):
            while padre[k] != k:
                padre[k] = padre[padre[k]]
                k = padre[k]
            return k
        visti = {}
        for k, q in enumerate(P):
            chiave = tuple(round(x, 3) for x in q)
            padre[trova(k)] = trova(visti.setdefault(chiave, k))
        facce = [I[k:k + 3] for k in range(0, len(I), 3)]
        for f in facce:
            padre[trova(f[1])] = trova(f[0])
            padre[trova(f[2])] = trova(f[0])
        gruppi = {}
        for f in facce:
            gruppi.setdefault(trova(f[0]), []).append(f)
        via = {g for g, ff in gruppi.items()
               if len(ff) <= 40 and max(abs(P[k][x] - PUNTO[x]) for f in ff for k in f for x in range(3)) < 0.12}
        if not via:
            continue
        resto = [k for f in facce if trova(f[0]) not in via for k in f]
        tolte += len(facce) - len(resto) // 3
        struct.pack_into(f'<{len(resto)}{c}', dati, di, *resto)        # più corto di prima: sta dov'era
        ai['count'] = len(resto)
assert 0 < tolte <= 40, f'facce tolte: {tolte}'
testo = json.dumps(j, separators=(',', ':')).encode()
testo += b' ' * (-len(testo) % 4)
open(ESCE, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(testo) + len(dati)) + struct.pack('<I4s', len(testo), b'JSON') + testo
                       + struct.pack('<I4s', len(dati), b'BIN\0') + bytes(dati))
print('TOLTO', tolte, 'facce da', ESCE.split('/')[-1])
