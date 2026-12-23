"""Il carrello fuso nel Corpo (retratto) torna a parte e scende: per un aereo già cotto (TBD: le ruote erano un pezzo solo con l'ala).

  python carrello_fuso.py ORIGINALE.glb ../../mezzi/aerei/tbd ricette/tbd.json

Voce «carrello_fuso» della ricetta: «perno» (quello del «gira» con cui componi.py ritira il carrello, sistema del gioco dopo «posa»),
«triangoli» (al massimo per gamba o perno), «spicchi» (delle ruote), «gomma» (raggio oltre il quale la ruota è pneumatico, m).

I pezzi sono quelli dell'originale, interi e abbassati come nel file: niente è costruito qui. Dal Corpo se ne vanno le facce della mezza
ruota e delle gambe che sporgevano, il buco si richiude a filo della pelle. Nascono «Carrello_sx» e «Carrello_dx» con l'animazione
«carrello» (0 = su, a metà sotto l'ala come sull'aereo vero). Si rifà solo sull'aereo appena cotto: se i nodi ci sono già si ferma.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

import componi
from cruscotto import Glb
from ritocca import conta, liscia

SECONDI, PASSI = 2.0, 21
CASO = np.random.default_rng(1)


def rx(gradi):
    a = math.radians(gradi)
    return np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])


def pezzi_originali(originale, ricetta):
    """[(lato, punti abbassati, triangoli, pezzo intero)] nel sistema di componi: i pezzi che la ricetta ritira attorno a «perno»"""
    d, voce = ricetta['rifinisci']['componi'], ricetta['carrello_fuso']
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=str(originale), merge_vertices=True)
    maglie = componi._apri(d, list(bpy.context.scene.objects)); componi._posa(maglie, d['posa']); fuori = []
    for o in maglie:
        for k in componi._isole(o):
            lati = componi._scatola(k); g = next((g for g in d['regole'] if componi._prende(g, o.name, lati, k)), {})
            if g.get('gira', {}).get('perno') != voce['perno']:
                continue
            m = k.data; m.calc_loop_triangles()                                        # intero: serve a riconoscere le facce fuse nel Corpo
            intero = np.array([(p.co.x, p.co.z, -p.co.y) for p in m.vertices], float)[np.array([t.vertices[:] for t in m.loop_triangles])]
            ruota = len(k.data.polygons) >= 1000                                       # le due ruote; il resto sono gambe e perni
            if not ruota and len(k.data.polygons) > voce['triangoli']:
                m = k.modifiers.new('riduci', 'DECIMATE'); m.ratio = voce['triangoli'] / len(k.data.polygons)
            m = k.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); m.calc_loop_triangles()
            v = np.array([(p.co.x, p.co.z, -p.co.y) for p in m.vertices], float)
            T = np.array([t.vertices[:] for t in m.loop_triangles])
            if ruota:
                v, T = spicchi(v, T, voce['spicchi'])
            fuori.append((1 if lati[0].mean() > 0 else -1, v, T, intero))
    return fuori


def spicchi(v, T, quanti):
    """la ruota dell'originale (asse x, 64 spicchi) con meno spicchi e senza gli anelli doppi: il profilo resta il suo, e resta tonda
    (la riduzione di Blender la faceva a stella, e il tetto dei triangoli del TBD è 40.000)"""
    c = (v.max(0) + v.min(0)) / 2; d = v - c; r = np.hypot(d[:, 1], d[:, 2]); passo = 2 * math.pi / quanti
    a = np.round(np.arctan2(d[:, 2], d[:, 1]) / passo) * passo; r = np.round(r / .045) * .045; x = np.round(d[:, 0] / .04) * .04
    nuovi = np.stack([x, r * np.cos(a), r * np.sin(a)], 1) + c
    _, primo, w = np.unique(np.round(nuovi, 4), axis=0, return_index=True, return_inverse=True); T = w.ravel()[T]
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]
    _, solo = np.unique(np.sort(T, axis=1), axis=0, return_index=True)
    return nuovi[primo], T[np.sort(solo)]


def campioni(P, quanti):
    a = np.linalg.norm(np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), axis=1); f = CASO.choice(len(P), quanti, p=a / a.sum())
    return (CASO.dirichlet((1, 1, 1), quanti)[:, :, None] * P[f]).sum(1)


def anelli(I, V, via):
    """i contorni aperti lasciati togliendo le facce «via»: elenchi di vertici (indici del Corpo), nel verso che chiude il buco"""
    _, w = np.unique(np.round(V, 4), axis=0, return_inverse=True); J = w[I]; uno = np.zeros(w.max() + 1, int); uno[w] = np.arange(len(V))
    lati = lambda F: [(int(a), int(b)) for f in F for a, b in ((f[0], f[1]), (f[1], f[2]), (f[2], f[0])) if a != b]
    tolti = set(lati(J[via])); restano = set(lati(J[~via]))
    # aperto adesso (manca il gemello fra chi resta) e prima chiuso da una faccia tolta
    aperti = {}
    for a, b in restano:
        if (b, a) not in restano and (b, a) in tolti:
            aperti.setdefault(b, []).append(a)
    fuori = []
    while aperti:
        primo = next(iter(aperti)); giro = [primo]
        while giro[-1] in aperti:
            poi = aperti[giro[-1]].pop()
            if not aperti[giro[-1]]:
                del aperti[giro[-1]]
            if poi == primo:
                break
            giro.append(poi)
        if len(giro) >= 3:
            fuori.append([uno[v] for v in giro])
    return fuori


def monta(originale, cartella, ricetta):
    nome, voce, og = ricetta['id'], ricetta['carrello_fuso'], ricetta['origine']; glb = cartella / f'{nome}.glb'; g = Glb(glb)
    if any(n['name'].startswith('Carrello') for n in g.j['nodes']):
        sys.exit(f'{glb}: il carrello c\'è già, si parte dall\'aereo appena cotto')
    ritira = next(r['gira'] for r in ricetta['rifinisci']['componi']['regole'] if r.get('gira', {}).get('perno') == voce['perno'])
    gradi = ritira['gradi']; perno0 = np.array(voce['perno'], float)
    becco, c = rx(-og['beccheggio']), og['centro']
    cotto = lambda v: v @ becco.T - np.array([c[0], c[1], c[2]])                  # come prepara_aereo.py: scala 1, muso su tolto, baricentro
    pezzi, interi = [], []
    for lato, v, T, intero in pezzi_originali(originale, ricetta):
        p = perno0 * [lato, 1, 1]
        ritirato = lambda q: cotto((q - p) @ rx(gradi).T + p)                      # la posa retratta, nel sistema del gioco cotto
        pezzi.append((lato, ritirato(v)[T])); interi.append(ritirato(intero.reshape(-1, 3)).reshape(-1, 3, 3))
    if not pezzi:
        sys.exit('nessun pezzo ritirato attorno a quel perno')

    corpo = g.j['meshes'][next(n for n in g.j['nodes'] if n['name'] == 'Corpo')['mesh']]['primitives'][0]; at = corpo['attributes']
    I = g.dati[corpo['indices']].reshape(-1, 3).astype(int); V = g.dati[at['POSITION']].astype(float); UV = g.dati[at['TEXCOORD_0']].astype(float); C = V[I]
    tutti = np.concatenate(interi); vicino = cKDTree(campioni(tutti, 900000))
    w = np.array([[.9, .05, .05], [.05, .9, .05], [.05, .05, .9], [1 / 3] * 3, [.45, .45, .1], [.1, .45, .45], [.45, .1, .45]])
    zona = np.flatnonzero(((C.mean(1) > tutti.reshape(-1, 3).min(0) - .05) & (C.mean(1) < tutti.reshape(-1, 3).max(0) + .05)).all(1))
    d = vicino.query(np.einsum('sk,fkc->fsc', w, C[zona]))[0]; via = np.zeros(len(I), bool); via[zona[(d < .015).mean(1) > .8]] = True
    giri = anelli(I, V, via)

    lato_img = Image.open(cartella / f'{nome}_colore.webp').width
    colore = np.asarray(Image.open(cartella / f'{nome}_colore.webp').convert('RGB'), float)
    normale = np.asarray(Image.open(cartella / f'{nome}_normali.webp').convert('RGB').resize((lato_img,) * 2), float)
    pixel = lambda img, uv: img[np.clip((uv[:, 1] * lato_img).astype(int), 0, lato_img - 1), np.clip((uv[:, 0] * lato_img).astype(int), 0, lato_img - 1)]
    mezzi = UV[I].mean(1); liscio = np.abs(pixel(normale, mezzi) - (128, 128, 255)).max(1) < 6      # punti senza rivetti né pieghe
    luce = pixel(colore, mezzi) @ (.3, .6, .1)
    # tinte: la gomma è il punto più scuro della mezza ruota, il metallo la pancia dell'ala accanto al perno
    buio = np.flatnonzero(via & liscio & (luce < 60))
    if not len(buio):
        buio = np.flatnonzero(liscio & (luce < 40))
    gomma = mezzi[buio[np.argsort(luce[buio])[len(buio) // 2]]]
    normali_su = np.cross(C[:, 1] - C[:, 0], C[:, 2] - C[:, 0])[:, 1]
    sotto = np.flatnonzero(~via & liscio & (normali_su < 0) & (luce > 120))
    metallo = mezzi[sotto[cKDTree(C[sotto].mean(1)).query(cotto(perno0[None])[0] + [0, -.1, .2])[1]]]
    print(f'{nome}: tolte {via.sum()} facce dal Corpo, {len(giri)} buchi da chiudere, gomma {pixel(colore, gomma[None])[0]}, metallo {pixel(colore, metallo[None])[0]}')

    # i buchi: ventaglio a filo della pelle, tinta della pancia
    nuovi_v, nuovi_uv, nuove_f = [], [], []
    for giro in giri:
        base = len(V) + len(nuovi_v); p = V[giro]
        for q in (*p, p.mean(0)):
            nuovi_v.append(q); nuovi_uv.append(metallo + CASO.random(2) * 1e-4)
        nuove_f += [(base + i, base + (i + 1) % len(giro), base + len(giro)) for i in range(len(giro))]
    I2 = np.concatenate([I[~via], np.array(nuove_f).reshape(-1, 3)])
    quanti = len(V)
    for chiave, a in list(at.items()):
        dati = g.dati[a]
        piu = np.array(nuovi_v).reshape(-1, 3) if chiave == 'POSITION' else np.array(nuovi_uv).reshape(-1, 2) if chiave == 'TEXCOORD_0' else np.tile([0, -1, 0] if chiave == 'NORMAL' else [1, 0, 0, 1], (len(nuovi_v), 1))
        assert len(dati) == quanti
        at[chiave] = g.nuovo(np.concatenate([dati, piu.astype(dati.dtype)]), g.j['accessors'][a]['type'])
    corpo['indices'] = g.nuovo(I2.ravel().astype(np.uint32 if I2.max() > 65535 else np.uint16), 'SCALAR')

    tempo = g.nuovo(np.linspace(0, SECONDI, PASSI, dtype=np.float32)[:, None], 'SCALAR'); g.j['accessors'][tempo] |= {'min': [0.0], 'max': [SECONDI]}
    canali, curve = [], []
    for lato, nodo in ((-1, 'Carrello_sx'), (1, 'Carrello_dx')):
        perno = cotto((perno0 * [lato, 1, 1])[None])[0]; P, U = [], []
        for suo, q in pezzi:
            if suo != lato:
                continue
            centro = (q.reshape(-1, 3).max(0) + q.reshape(-1, 3).min(0)) / 2; ampio = np.ptp(q.reshape(-1, 3), axis=0)
            m = q.mean(1) - centro
            ruota = ampio.max() > .6 and ampio[0] < .3                                 # il disco: largo poco, alto e lungo quanto la ruota
            scuro = ruota & (np.hypot(m[:, 1], m[:, 2]) > voce['gomma'])
            uv = np.where(np.broadcast_to(scuro, len(q))[:, None], gomma, metallo)
            P.append(q); U.append(uv[:, None, :] + np.array([[0, 0], [1e-4, 0], [0, 1e-4]]))
        P, U = np.concatenate(P), np.concatenate(U)
        prim = {'attributes': {'POSITION': g.nuovo((P.reshape(-1, 3) - perno).astype(np.float32), 'VEC3'), 'NORMAL': g.nuovo(np.tile([0, 1, 0], (len(P) * 3, 1)).astype(np.float32), 'VEC3'),
                               'TEXCOORD_0': g.nuovo(U.reshape(-1, 2).astype(np.float32), 'VEC2')},
                'indices': g.nuovo(np.arange(len(P) * 3).astype(np.uint16), 'SCALAR'), 'material': corpo['material']}
        angoli = [-gradi * k / (PASSI - 1) for k in range(PASSI)]
        quat = np.array([[math.sin(math.radians(a) / 2), 0, 0, math.cos(math.radians(a) / 2)] for a in angoli], np.float32)
        g.j['meshes'].append({'name': nodo, 'primitives': [prim]})
        g.j['nodes'].append({'name': nodo, 'mesh': len(g.j['meshes']) - 1, 'translation': perno.tolist(), 'rotation': quat[-1].tolist()})
        i = len(g.j['nodes']) - 1; g.j['scenes'][0]['nodes'].append(i)
        curve.append({'input': tempo, 'output': g.nuovo(quat, 'VEC4'), 'interpolation': 'LINEAR'}); canali.append({'sampler': len(curve) - 1, 'target': {'node': i, 'path': 'rotation'}})
        print(f'{nodo}: {len(P)} triangoli, perno {np.round(perno, 3)}')
    animazioni = g.j.setdefault('animations', [])
    gia = next((a for a in animazioni if a.get('name') == 'carrello'), None)
    if gia:
        sys.exit('c\'è già un\'animazione «carrello»')
    animazioni.append({'name': 'carrello', 'channels': canali, 'samplers': curve}); g.scrivi(glb)
    print(f'{nome}: {liscia(glb, {"Carrello"}, 40)} con la luce rifatta'); conta(glb, cartella / 'scheda.json')


if __name__ == '__main__':
    monta(Path(sys.argv[1]), Path(sys.argv[2]), json.loads(Path(sys.argv[3]).read_text()))
