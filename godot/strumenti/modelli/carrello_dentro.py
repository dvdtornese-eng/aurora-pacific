"""Il carrello su che resta appoggiato fuori dall'ala (P-40: 29 cm) si affonda dentro: cambia solo la posa retratta, non la forma.

  python carrello_dentro.py ../../mezzi/aerei/p40 ricette/p40.json        # serve numpy

Voce «carrello_dentro» della ricetta, per la gamba di destra (la sinistra è allo specchio), metri e gradi nel sistema del gioco:
  sposta     [verso fuori, in su, indietro] quanto si sposta la gamba ritirata
  gira       [attorno a x, attorno a z] un'inclinata attorno al suo baricentro, per seguire l'ala
  schiaccia  quanto si assottiglia la ruota ritirata (asse x della gamba, che da retratta sta in verticale)
Giù non cambia niente; nel mezzo i valori vanno dagli uni agli altri insieme alla rotazione. Si rifà solo sull'aereo appena cotto: se la
gamba ha già l'animazione di posto si ferma. Si controlla con prove/modelli/foto_carrello.tscn («sotto la pelle»).
"""
import json
import math
import sys
from pathlib import Path

import numpy as np

from cruscotto import Glb


def matrice(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def quat(asse, gradi):
    a = math.radians(gradi) / 2
    return np.array([*(math.sin(a) * np.array(asse, float)), math.cos(a)])


def per(a, b):
    """prodotto di quaternioni x, y, z, w"""
    return np.array([*(a[3] * b[:3] + b[3] * a[:3] + np.cross(a[:3], b[:3])), a[3] * b[3] - a[:3] @ b[:3]])


def affonda(cartella, ricetta):
    nome, v = ricetta['id'], ricetta['carrello_dentro']; glb = cartella / f'{nome}.glb'; g = Glb(glb)
    anima = next(a for a in g.j['animations'] if a['name'] == 'carrello')
    for nodo in ('Carrello_dx', 'Carrello_sx'):
        lato = 1 if nodo.endswith('dx') else -1
        i = next(k for k, n in enumerate(g.j['nodes']) if n['name'] == nodo); n = g.j['nodes'][i]
        suoi = {c['target']['path']: anima['samplers'][c['sampler']] for c in anima['channels'] if c['target']['node'] == i}
        if 'translation' in suoi or 'scale' in suoi:
            sys.exit(f'{glb}: {nodo} è già stato affondato, si parte dall\'aereo appena cotto')
        p = g.j['meshes'][n['mesh']]['primitives']
        C = np.concatenate([g.dati[q['attributes']['POSITION']].astype(float)[g.dati[q['indices']].reshape(-1, 3).astype(int)] for q in p])
        area = np.linalg.norm(np.cross(C[:, 1] - C[:, 0], C[:, 2] - C[:, 0]), axis=1); baricentro = (C.mean(1) * area[:, None]).sum(0) / area.sum()
        tempi = g.dati[suoi['rotation']['input']][:, 0]; giri = g.dati[suoi['rotation']['output']].astype(float); perno = np.array(n['translation'], float)
        su = giri[0]; c = matrice(su) @ baricentro + perno                             # dove sta il baricentro a carrello su
        posti, nuovi, misure = [], [], []
        for t, q in zip(tempi / tempi[-1], giri):
            k = min(1.0, max(0.0, (t - 0.18) / 0.82)); resta = 1.0 - k * k * (3 - 2 * k)          # come anima_carrello di prepara_aereo.py
            extra = per(quat((0, 0, 1), v['gira'][1] * lato * resta), quat((1, 0, 0), v['gira'][0] * resta))
            dove = c + matrice(extra) @ (perno - c) + np.array(v['sposta']) * [lato, 1, 1] * resta
            posti.append(dove if resta > 0 else perno); nuovi.append(per(extra, q)); misure.append([1 - (1 - v['schiaccia']) * resta, 1, 1])
        suoi['rotation']['output'] = g.nuovo(np.array(nuovi, np.float32), 'VEC4')
        for che, dati in (('translation', posti), ('scale', misure)):
            anima['samplers'].append({'input': suoi['rotation']['input'], 'output': g.nuovo(np.array(dati, np.float32), 'VEC3'), 'interpolation': 'LINEAR'})
            anima['channels'].append({'sampler': len(anima['samplers']) - 1, 'target': {'node': i, 'path': che}})
        print(f'{nodo}: su, il baricentro passa da {np.round(c, 3)} a {np.round(c + np.array(v["sposta"]) * [lato, 1, 1], 3)}')
    g.scrivi(glb)


if __name__ == '__main__':
    affonda(Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text()))
