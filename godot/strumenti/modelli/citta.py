"""Le case di una città vista dall'aereo: da originali Meshy a poche centinaia di triangoli l'una, tutte sulla stessa texture.
Migliaia di copie si disegnano con un materiale solo (MultiMesh): qui non ci sono né scheda, né rovina, né copia lontana.

  python citta.py ricette/citta_tokyo.json --originali CARTELLA [--lavoro CARTELLA] [--solo id]

Esce mezzi/citta/<id>/<id>.glb (una maglia per edificio, con il suo nome, zero a terra al centro della pianta),
<id>_colore.webp (un riquadro per edificio, ombre degli angoli comprese) e RISORSE.json.
"""
import argparse
import json
import os

import bpy
import numpy as np
from scipy import ndimage

import base as B
from consegna import IMPORT
from prepara_edificio import MEZZI, pelle, raddrizza, senza_fondo


def edificio(r, e, a):
    """la maglia leggera e il suo riquadro di texture"""
    lato = r['riquadro']
    B.vuota()
    grezzo, mat = B.importa(f'{a.originali}/{e["originale"]}')
    B.di(e['id'], len(grezzo.t), "triangoli nell'originale")
    m = raddrizza(grezzo, {'fondo': -9, **e})                    # chiuso anche sotto: la pelle a voxel vuole un volume
    B.di('misure', np.ptp(m.v, axis=0).round(2))
    alto = m.crea('alto', B.materiale_emette('originale', img=B.immagine_colore(mat)))
    o = pelle(m, {'fondo': -9}, e['passo'], e['triangoli'], e['id'], e.get('briciole', 0))
    q = senza_fondo(B.leggi(o), {'fondo': e['passo'] * 2})       # adesso sì: il fondo appoggiato a terra non si vede
    bpy.data.objects.remove(o)
    o = q.crea(e['id'], B.materiale(e['id']))
    o.data.set_sharp_from_angle(angle=np.radians(30))
    B.srotola(o, lato, 66, 5)
    c = B.cuoci(o, 'EMIT', lato, [alto], e['passo'] * 2, e['passo'] * 6, 16, 6)
    vuoto = c[..., :3].max(-1) < .004                            # dove il raggio non ha trovato niente: il colore più vicino
    c = c[..., :3][tuple(ndimage.distance_transform_edt(vuoto, return_distances=False, return_indices=True))]
    bpy.data.objects.remove(alto)
    s = bpy.context.scene
    s.world = s.world or bpy.data.worlds.new('w')
    s.world.light_settings.distance = e.get('ombra_m', 4)
    ombra = B.cuoci(o, 'AO', lato, campioni=48)[..., 0]
    c *= e.get('chiaro', 1) * (.55 + .45 * ndimage.gaussian_filter(ombra, .8))[..., None]
    if e.get('spegni'):                                          # insegne e manifesti di oggi: i colori accesi diventano grigi
        alto_c, basso_c = c.max(-1), c.min(-1)
        k = np.clip((alto_c - .12) / .08, 0, 1) * np.clip(((alto_c - basso_c) / (alto_c + .02) - .35) / .1, 0, 1)
        c += ((c @ np.array([.2126, .7152, .0722], np.float32))[..., None] * .8 - c) * ndimage.maximum_filter(k, 3)[..., None]
    B.di(e['id'], B.triangoli(o), 'triangoli', np.ptp(B.leggi(o).v, axis=0).round(2))
    q = B.leggi(o)
    lo, hi = q.v.min(0), q.v.max(0)                              # tolte le briciole il centro può essere cambiato
    q.v -= [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]
    return q, c


def main():
    p = argparse.ArgumentParser()
    p.add_argument('ricetta')
    p.add_argument('--originali', required=True)
    p.add_argument('--lavoro', default='/tmp/modelli')
    p.add_argument('--solo')
    a = p.parse_args()
    r = json.load(open(a.ricetta, encoding='utf-8'))
    lav = f'{a.lavoro}/{r["id"]}'
    os.makedirs(lav, exist_ok=True)
    for e in r['edifici']:
        if a.solo in (None, e['id']):
            m, c = edificio(r, e, a)
            np.savez(f'{lav}/{e["id"]}.npz', v=m.v, t=m.t, uv=m.uv, c=c)
    # tutti insieme: ogni edificio nel suo riquadro
    B.vuota()
    n = int(np.ceil(np.sqrt(len(r['edifici']))))
    foglio = np.zeros((n * r['riquadro'], n * r['riquadro'], 3), np.float32)
    mat, oggetti, conto = B.materiale('citta'), [], {}
    for i, e in enumerate(r['edifici']):
        q = np.load(f'{lav}/{e["id"]}.npz')
        riga, colonna = divmod(i, n)
        k = r['riquadro']
        foglio[riga * k:(riga + 1) * k, colonna * k:(colonna + 1) * k] = q['c']
        m = B.Maglia(q['v'], q['t'], (q['uv'] + [colonna, n - 1 - riga]) / n)
        o = m.crea(e['id'], mat)
        o.data.set_sharp_from_angle(angle=np.radians(30))
        oggetti.append(o)
        conto[e['id']] = {'triangoli': B.triangoli(o), 'misure': [round(float(x), 1) for x in np.ptp(m.v, axis=0)[[0, 2, 1]]]}
    fuori = os.path.join(MEZZI, 'citta', r['id'])
    os.makedirs(fuori, exist_ok=True)
    B.esporta(oggetti, f'{fuori}/{r["id"]}.glb')
    foto = f'{r["id"]}_colore.webp'
    B.salva(foglio, f'{fuori}/{foto}')
    if not os.path.exists(f'{fuori}/{foto}.import'):
        with open(f'{fuori}/{foto}.import', 'w', encoding='utf-8') as f:
            f.write(IMPORT.format(r=f'res://mezzi/citta/{r["id"]}', f=foto, n=0))
    B.scrivi_json(f'{fuori}/RISORSE.json', {'risorse': r['risorse']})
    B.di(conto)


if __name__ == '__main__':
    main()
