"""Toglie dal Corpo di un aereo i mobili vecchi della cabina (sedile, pavimento, cloche dipinti nel modello), quando arrivano gli interni a parte.

  python via_mobili.py ../../mezzi/aerei/p51/p51.glb interni/p51_mobili.json        # serve numpy

«volumi»: nome → [x0, x1, y0, y1, z0, z1] in metri. Se ne va ogni pezzo sciolto (facce che hanno un punto in comune) che sta tutto dentro un volume; il cruscotto resta.
"""
import json
import sys
from pathlib import Path

import numpy as np

from cruscotto import Glb


def via(glb, volumi):
    g = Glb(glb); tolti = dict.fromkeys(volumi, 0)
    for p in g.j['meshes'][g.nodo('Corpo')['mesh']]['primitives']:
        if g.j['materials'][p['material']]['name'] == 'cruscotto':
            continue
        punti = g.dati[p['attributes']['POSITION']].astype(float); facce = g.dati[p['indices']].reshape(-1, 3).astype(int)
        gruppo = np.arange(len(punti))
        while True:                                              # ogni punto prende il numero più basso fra quelli delle sue facce
            prima = gruppo.copy(); m = gruppo[facce].min(1)
            for k in range(3):
                np.minimum.at(gruppo, facce[:, k], m)
            gruppo = gruppo[gruppo]
            if (gruppo == prima).all():
                break
        suo = gruppo; resta = np.ones(len(facce), bool)
        basso = np.full((len(gruppo), 3), np.inf); alto = -basso
        np.minimum.at(basso, suo, punti); np.maximum.at(alto, suo, punti)
        for nome, v in volumi.items():
            v = np.array(v).reshape(3, 2); qui = ((basso >= v[:, 0] - .002) & (alto <= v[:, 1] + .002)).all(1)[suo[facce[:, 0]]] & resta
            tolti[nome] += int(qui.sum()); resta &= ~qui
        usati, nuovi = np.unique(facce[resta], return_inverse=True)
        p['indices'] = g.nuovo(nuovi.ravel().astype(np.uint32), 'SCALAR')
        for k, i in p['attributes'].items():
            p['attributes'][k] = g.nuovo(g.dati[i][usati], g.j['accessors'][i]['type'])
    g.scrivi(glb); print(tolti)


if __name__ == '__main__':
    via(Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text())['volumi'])
