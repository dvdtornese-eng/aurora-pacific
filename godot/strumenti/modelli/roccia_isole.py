"""La roccia delle isole (nodi «roccia» e «roccia-media» di isole/modelli/piante.glb), fatta coi pezzi del muro di «Mossy Battery»
di hogemin (CC0, il modello di mezzi/terra/mitragliere_127): quattro spicchi di muro sovrapposti e fusi in una pelle sola, con
l'ingombro, i triangoli e il colore medio di prima. Qui non si disegna niente: si prende, si scala e si sposta.
Alberi, cespugli e palme restano byte per byte.

  python roccia_isole.py          # serve bpy e Pillow; riscrive piante.glb e piante_roccia.jpg
"""
import io
import json
import os
import struct
import sys

import bpy  # prima di bmesh e mathutils: stanno dentro bpy
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base as B  # noqa: E402
import prepara_edificio as P  # noqa: E402
import rovina as R  # noqa: E402
import pezzi_liberi as L  # noqa: E402

MODELLI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'isole', 'modelli')
GLB = os.path.join(MODELLI, 'piante.glb')
FUORI = 30.0                                                     # la copia media sta a parte mentre si stende e si cuoce


def leggi_glb(via):
    b = open(via, 'rb').read()
    lungo = struct.unpack_from('<I', b, 12)[0]
    j = json.loads(b[20:20 + lungo])
    dati = b[20 + lungo + 8:]
    viste = [dati[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']] for v in j['bufferViews']]
    return j, viste


def scrivi_glb(via, j, viste):
    dati = bytearray()
    for v, pezzo in zip(j['bufferViews'], viste):
        dati += b'\0' * (-len(dati) % 4)
        v['byteOffset'], v['byteLength'] = len(dati), len(pezzo)
        dati += pezzo
    dati += b'\0' * (-len(dati) % 4)
    j['buffers'] = [{'byteLength': len(dati)}]
    testo = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode()
    testo += b' ' * (-len(testo) % 4)
    with open(via, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(testo) + len(dati)))
        f.write(struct.pack('<I4s', len(testo), b'JSON') + testo)
        f.write(struct.pack('<I4s', len(dati), b'BIN\0') + dati)


def spicchio(m, x0, x1):
    """un tratto di muro della postazione (senza gradini né arma), chiuso e portato in una scatola di un metro, lungo x"""
    q = P.tappa(L.nella(m, x=(x0, x1), y=(-1.15, 1.15)))
    return L.a_misura(L.messo(q, giro=90.0), 1.0, 1.0, 1.0)


def sorgente():
    """i quattro spicchi messi insieme: un picco alto, un dorso e due massi in testa"""
    m, (colore, _) = L.fonte('terra/mitragliere_127')
    a, b = spicchio(m, .75, 2.0), spicchio(m, -2.0, -.75)
    parti = [L.messo(a, .9, .1, 0, 8, (3.6, 2.7, 3.3)), L.messo(b, -.9, -.3, 0, 186, (3.4, 2.9, 2.2)),
             L.messo(a, -2.5, .25, 0, 105, (2.1, 1.9, 1.4)), L.messo(b, 2.3, -.45, 0, 250, (2.3, 1.8, 2.0))]
    return R.unisci(parti), colore


def pelle(m, quanti):
    o = m.crea('pelle')
    B.applica(o, 'REMESH', mode='VOXEL', voxel_size=.14)
    B.riduci(o, quanti)
    q = B.leggi(o)
    bpy.data.objects.remove(o)
    return q


def vertici(m, spigolo=40.0):
    """posizioni, normali, coordinate e indici per glTF: oltre «spigolo» gradi lo spigolo resta vivo"""
    n, area = m.normali()
    attorno = [[] for _ in m.v]
    for i, t in enumerate(m.t):
        for k in t:
            attorno[k].append(i)
    soglia = np.cos(np.radians(spigolo))
    fatti, pos, nor, uv, ind = {}, [], [], [], []
    for i, t in enumerate(m.t):
        for c, k in enumerate(t):
            vicine = [f for f in attorno[k] if n[f] @ n[i] >= soglia]
            s = (n[vicine] * area[vicine, None]).sum(0)
            s /= max(np.linalg.norm(s), 1e-12)
            p, u = m.v[k], m.uv[i, c]
            chiave = (k, *np.round(s, 3), *np.round(u, 5))
            if chiave not in fatti:
                fatti[chiave] = len(pos)
                pos.append((p[0], p[2], -p[1]))                  # da Blender a glTF
                nor.append((s[0], s[2], -s[1]))
                uv.append((u[0], 1.0 - u[1]))
            ind.append(fatti[chiave])
    return np.array(pos, np.float32), np.array(nor, np.float32), np.array(uv, np.float32), np.array(ind, np.uint16)


def main():
    j, viste = leggi_glb(GLB)
    nodi = {n['name']: j['meshes'][n['mesh']] for n in j['nodes']}
    primitive = [nodi[n]['primitives'][0] for n in ('roccia', 'roccia-media')]
    quanti = [j['accessors'][p['indices']]['count'] // 3 for p in primitive]
    ingombri = [(np.array(a['min']), np.array(a['max'])) for a in (j['accessors'][p['attributes']['POSITION']] for p in primitive)]
    media_colore = np.array(nodi['roccia']['extras']['colore'])   # la media in lineare: il gioco la conta uguale a prima

    m, colore = sorgente()
    forme = [pelle(m, quanti[0]), pelle(m, quanti[1])]
    da_cuocere = []
    for i, (f, (mn, mx)) in enumerate(zip(forme, ingombri)):
        # l'ingombro di prima, preciso (mn e mx sono in assi glTF: alto y, avanti -z)
        a, b = np.array([mn[0], -mx[2], mn[1]]), np.array([mx[0], -mn[2], mx[1]])
        s0, s1 = f.v.min(0), f.v.max(0)
        k = (b - a) / (s1 - s0)
        f.v = a + (f.v - s0) * k
        alta = R.unisci([m])                                     # la sorgente stirata allo stesso modo della sua pelle
        alta.v = a + (alta.v - s0) * k + (i * FUORI, 0, 0)
        f.v = f.v + (i * FUORI, 0, 0)
        da_cuocere.append(alta)

    B.vuota()
    mat = B.materiale_emette('muro', img=bpy.data.images.load(colore))
    alti = [a.crea(f'alta{i}', mat) for i, a in enumerate(da_cuocere)]
    nv = len(forme[0].v)
    insieme = B.Maglia(np.concatenate([f.v for f in forme]), np.concatenate([forme[0].t, forme[1].t + nv]))
    o = insieme.crea('roccia', B.materiale('roccia'), liscia=False)
    B.srotola(o, 512, 66, 6)
    cotta = B.cuoci(o, 'EMIT', 512, alti, .35, .9, 4, 8)
    piena = cotta[..., 3] > .5
    c = cotta[..., :3]
    c = np.clip(c * (media_colore / c[piena].mean(0)), 0, 1)
    c[~piena] = media_colore
    srgb = np.where(c <= .0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - .055)
    jpg = io.BytesIO()
    Image.fromarray((srgb * 255 + .5).astype(np.uint8)).save(jpg, 'JPEG', quality=80, optimize=True)
    jpg = jpg.getvalue()

    q = B.leggi(o)
    uv = q.uv
    primo = q.t.max(1) < nv
    viste[j['images'][0]['bufferView']] = jpg
    for i, (p, quali) in enumerate(zip(primitive, (primo, ~primo))):
        f = B.Maglia(q.v - (i * FUORI, 0, 0), q.t[quali], uv[quali])
        pos, nor, tx, ind = vertici(f.prendi(np.ones(len(f.t), bool)))
        acc = j['accessors']
        vista = acc[p['attributes']['POSITION']]['bufferView']
        viste[vista] = np.hstack([pos, nor, tx]).astype(np.float32).tobytes()
        j['bufferViews'][vista]['byteStride'] = 32
        for nome, spiazzo in (('POSITION', 0), ('NORMAL', 12), ('TEXCOORD_0', 24)):
            a = acc[p['attributes'][nome]]
            a['count'], a['byteOffset'] = len(pos), spiazzo
        acc[p['attributes']['POSITION']]['min'] = pos.min(0).tolist()
        acc[p['attributes']['POSITION']]['max'] = pos.max(0).tolist()
        a = acc[p['indices']]
        vi, da = a['bufferView'], a.get('byteOffset', 0)
        assert len(ind) <= a['count'], 'più triangoli di prima'
        a['count'] = len(ind)
        viste[vi] = viste[vi][:da] + ind.tobytes() + viste[vi][da + len(ind) * 2:]
        print(p and ('roccia', 'roccia-media')[i], len(ind) // 3, 'triangoli', len(pos), 'vertici', np.ptp(pos, axis=0).round(2))
    scrivi_glb(GLB, j, viste)
    open(os.path.join(MODELLI, 'piante_roccia.jpg'), 'wb').write(jpg)
    print('colore', len(jpg), 'byte', 'piante.glb', os.path.getsize(GLB), 'byte')


if __name__ == '__main__':
    main()
