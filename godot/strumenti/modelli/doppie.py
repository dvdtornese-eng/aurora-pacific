"""Dà un rovescio alle lamiere della cabina che si guardano di spalle: nel gioco le facce hanno un lato solo, e lì si vedrebbe il cielo.

  python doppie.py ../../mezzi/aerei/p40        # serve numpy; l'aereo ha già i suoi interni (via_mobili.py)

Tira raggi dagli occhi del pilota e da fuori, accanto alla cabina, come prova_visuali.gd. Dove la prima faccia è di spalle e quella buona
è più lontana di 10 cm, aggiunge la faccia girata (Corpo e interni, versione piena e leggera). Si può rilanciare: non raddoppia niente.
"""
import json
import sys
from pathlib import Path

import numpy as np

from cruscotto import Glb


def pezzi(g, nodi=None):
    """(primitiva, facce, triangoli in metri dell'aereo) di ogni pezzo pieno"""
    for n in g.j['nodes']:
        if 'mesh' not in n or n['name'].startswith(('Elica', 'Disco', 'Lontano')) or nodi and n['name'] not in nodi:
            continue
        for p in g.j['meshes'][n['mesh']]['primitives']:
            if g.j['materials'][p['material']]['name'] != 'vetro':
                f = g.dati[p['indices']].reshape(-1, 3).astype(int)
                yield p, f, (g.dati[p['attributes']['POSITION']].astype(float) + g.posa(n['name']))[f]


def raggi(occhi):
    """da dove e verso dove"""
    da, verso = [], []
    for a in np.radians(np.arange(-150, 151, 1.5)):
        for b in np.radians(np.arange(-70, 27, 1)):
            da.append(occhi); verso.append([np.sin(a) * np.cos(b), np.sin(b), -np.cos(a) * np.cos(b)])
    for lato in (-1, 1):
        for su in (.25, .7):
            for z in np.arange(-.9, .9, .03):
                for y in np.arange(-.5, .2, .02):
                    p = occhi + [lato * 1.9, su, 0]; d = occhi + [0, y, z] - p; da.append(p); verso.append(d / np.linalg.norm(d))
    return np.array(da), np.array(verso)


def di_spalle(tri, da, verso):
    """le facce che da qualche raggio si incontrano di spalle prima di una buona"""
    a = tri[:, 0]; u = tri[:, 1] - a; v = tri[:, 2] - a; n = np.cross(u, v); prese = set()
    for o, d in zip(da, verso):
        det = n @ -d; ok = np.abs(det) > 1e-12; s = o - a; e = np.cross(s, d)
        with np.errstate(divide='ignore', invalid='ignore'):
            t = (s * n).sum(1) / det; q = (v * e).sum(1) / det; r = -(u * e).sum(1) / det
            m = np.where(ok & (q >= 0) & (r >= 0) & (q + r <= 1) & (t > .001) & (t < 4))[0]
        buone = t[m][det[m] > 0]; prima = buone.min() if len(buone) else 9.
        prese.update(m[(det[m] < 0) & (t[m] < prima - .1)].tolist())
    return prese


def gira(g, p, facce, quali):
    """aggiunge alla primitiva le facce girate, 1,5 mm dietro a quelle vere: sullo stesso piano CampoVisivo ne incontra una sola"""
    f = facce[quali]; usati, nuovi = np.unique(f, return_inverse=True); base = len(g.dati[p['attributes']['POSITION']])
    q = g.dati[p['attributes']['POSITION']][f].astype(float); m = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); m /= np.linalg.norm(m, axis=1)[:, None] + 1e-12
    scosto = np.zeros((len(usati), 3)); [np.add.at(scosto, nuovi.reshape(-1, 3)[:, k], m) for k in range(3)]      # le normali del modello a volte guardano altrove
    scosto *= .0015 / (np.linalg.norm(scosto, axis=1)[:, None] + 1e-12)
    for k, i in list(p['attributes'].items()):
        x = g.dati[i][usati].copy()
        if k == 'NORMAL':
            x = -x
        elif k == 'POSITION':
            x = (x + scosto).astype(x.dtype)
        y = np.concatenate([g.dati[i], x]); vecchio = g.j['accessors'][i]
        g.j['accessors'].append({**{c: w for c, w in vecchio.items() if c not in ('bufferView', 'byteOffset', 'count')}}); g.dati.append(y); p['attributes'][k] = len(g.dati) - 1
    p['indices'] = g.nuovo(np.concatenate([facce, nuovi.reshape(-1, 3)[:, ::-1] + base]).ravel().astype(np.uint16 if base + len(usati) < 65536 else np.uint32), 'SCALAR')


def doppie(cartella):
    d = Path(cartella); s = json.loads((d / 'scheda.json').read_text()); occhi = np.array(s['punti']['occhi'][0], float); da, verso = raggi(occhi)
    corpo = Glb(d / f'{d.name}.glb'); fuori = {'Corpo': 0}
    for quale in ('interni', 'interni_leggeri'):
        dentro = Glb(d / f'{d.name}_{quale}.glb'); tutti = [(corpo, *x) for x in pezzi(corpo)] + [(dentro, *x) for x in pezzi(dentro)]
        vicine = [np.where((np.abs(t.mean(1) - occhi) < [1.6, 1.4, 3]).all(1))[0] for *_, t in tutti]
        prese = np.array(sorted(di_spalle(np.concatenate([t[v] for (*_, t), v in zip(tutti, vicine)]), da, verso)), int); inizio = 0
        for (g, p, f, _), v in zip(tutti, vicine):
            k = prese[(prese >= inizio) & (prese < inizio + len(v))] - inizio; inizio += len(v)
            if len(k):
                gira(g, p, f, v[k]); nome = 'Corpo' if g is corpo else quale; fuori[nome] = fuori.get(nome, 0) + len(k)
        dentro.scrivi(d / f'{d.name}_{quale}.glb')
    corpo.scrivi(d / f'{d.name}.glb'); print(d.name, fuori)


if __name__ == '__main__':
    doppie(sys.argv[1])
