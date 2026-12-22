"""Le case di una città vista dall'aereo: da originali Meshy a poche centinaia di triangoli l'una, tutte sulla stessa texture.
Migliaia di copie si disegnano con un materiale solo (MultiMesh): qui non ci sono né scheda, né rovina, né copia lontana.

  python citta.py ricette/citta_tokyo.json --originali CARTELLA [--lavoro CARTELLA] [--solo id]

Esce mezzi/citta/<id>/<id>.glb (per ogni edificio due maglie, <nome> e <nome>_lontana, zero a terra al centro della pianta),
<id>_colore.webp (un riquadro per edificio, ombre degli angoli comprese) e RISORSE.json.
"""
import argparse
import json
import os

import bpy
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import base as B
from consegna import IMPORT
from prepara_edificio import MEZZI, pelle, raddrizza, senza_fondo


def forma(m, e, passo, quanti, nome, gonfia=0):
    """la pelle a voxel ridotta a «quanti» triangoli, senza il fondo appoggiato a terra: quello non si vede"""
    o = pelle(m, {'fondo': -9}, passo, quanti, nome, e.get('briciole', 0), gonfia)
    q = senza_fondo(B.leggi(o), {'fondo': min(passo * 2, 1)})
    bpy.data.objects.remove(o)
    lo, hi = q.v.min(0), q.v.max(0)                              # tolte le briciole il centro può essere cambiato
    q.v -= [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]
    return q, np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]])


def oggetto(m, nome):
    o = m.crea(nome, B.materiale(nome))
    o.data.set_sharp_from_angle(angle=np.radians(30))
    return o


def impacchetta(vicino, lontano, lato, quota):
    """le due maglie nello stesso riquadro: quella lontana con meno punti per metro"""
    for o, k in ((vicino, 1), (lontano, quota)):
        B.srotola(o, lato, 66, 5)
        uv = np.empty(len(o.data.loops) * 2, np.float32)
        o.data.uv_layers[0].data.foreach_get('uv', uv)
        m = B.leggi(o)
        p, q = m.uv[:, 1] - m.uv[:, 0], m.uv[:, 2] - m.uv[:, 0]
        su_foglio = np.abs(p[:, 0] * q[:, 1] - p[:, 1] * q[:, 0]).sum() / 2
        o.data.uv_layers[0].data.foreach_set('uv', uv * k * np.sqrt(m.normali()[1].sum() / su_foglio))
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in (vicino, lontano):
        o.select_set(True)
    bpy.context.view_layer.objects.active = vicino
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=5 / lato, shape_method='CONCAVE')
    bpy.ops.object.mode_set(mode='OBJECT')


def tetto(maglie, lato):
    """quali punti del foglio sono di facce che guardano in su, dalla metà dell'edificio in poi (uno scalino non è un tetto)"""
    foglio = Image.new('L', (lato, lato))
    d = ImageDraw.Draw(foglio)
    for m in maglie:
        for uv in m.uv[(m.normali()[0][:, 2] > .3) & (m.centri()[:, 2] > m.v[:, 2].max() * .45)]:
            d.polygon([(float(u) * lato, (1 - float(v)) * lato) for u, v in uv], fill=255, outline=255)
    return ndimage.binary_dilation(np.asarray(foglio) > 0, iterations=2)


def edificio(r, e, a):
    """la maglia vicina, quella lontana e il loro riquadro di texture"""
    lato = r['riquadro']
    B.vuota()
    grezzo, mat = B.importa(f'{a.originali}/{e["originale"]}')
    B.di(e['id'], len(grezzo.t), "triangoli nell'originale")
    m = raddrizza(grezzo, {'fondo': -9, **e})                    # chiuso anche sotto: la pelle a voxel vuole un volume
    B.di('misure', np.ptp(m.v, axis=0).round(2))
    da = e['lontana']
    vicina, centro = forma(m, e, e['passo'], e['triangoli'], 'v', e.get('gonfia', 0))
    lontana, _ = forma(m, e, da['passo'], da['triangoli'], 'l', da.get('gonfia', 0))
    # riducendo gli spigoli rientrano: si ridà la misura della vicina, così al cambio non si vede il salto
    lontana.v *= np.ptp(vicina.v, axis=0) / np.ptp(lontana.v, axis=0)
    m.v -= centro
    alto = m.crea('alto', B.materiale_emette('originale', img=B.immagine_colore(mat)))
    ov, ol = oggetto(vicina, e['id']), oggetto(lontana, da['nome'])
    impacchetta(ov, ol, lato, .35)
    s = bpy.context.scene
    s.world = s.world or bpy.data.worlds.new('w')
    s.world.light_settings.distance = e.get('ombra_m', 4)
    foglio, pieno = np.zeros((lato, lato, 3), np.float32), np.zeros((lato, lato), bool)
    for o, passo in ((ov, e['passo']), (ol, da['passo'] * 1.5)):
        c = B.cuoci(o, 'EMIT', lato, [alto], passo * 2, passo * 6, 16, 0)
        ombra = B.cuoci(o, 'AO', lato, campioni=48, margine=2)[..., 0]
        qui = B.cuoci(o, 'POSITION', lato, margine=0)[..., 3] > .5
        buono = qui & (c[..., :3].max(-1) >= .004)               # dove il raggio non ha trovato niente: il colore più vicino
        foglio[buono] = c[buono, :3] * (.55 + .45 * ndimage.gaussian_filter(ombra, .8))[buono][:, None]
        pieno |= buono
    c = foglio[tuple(ndimage.distance_transform_edt(~pieno, return_distances=False, return_indices=True))]
    if e.get('spegni'):                                          # insegne e manifesti di oggi: i colori accesi diventano grigi
        alto_c, basso_c = c.max(-1), c.min(-1)
        k = np.clip((alto_c - .12) / .08, 0, 1) * np.clip(((alto_c - basso_c) / (alto_c + .02) - .35) / .1, 0, 1)
        c += ((c @ np.array([.2126, .7152, .0722], np.float32))[..., None] * .8 - c) * ndimage.maximum_filter(k, 3)[..., None]
    if 'tinte' in e:                                             # lo stesso edificio di un altro materiale: pietra al posto dei mattoni, paglia
        lum, sopra = c @ np.array([.2126, .7152, .0722], np.float32), tetto([B.leggi(ov), B.leggi(ol)], lato)       # al posto della lamiera
        for dove, qui in (('muri', ~sopra), ('tetto', sopra)):
            if dove in e['tinte']:
                q = e['tinte'][dove]
                k = np.clip(lum / np.percentile(lum[pieno & qui], 60), .12, 1.6)[..., None]
                c += (B.srgb(q['colore']) * k - c) * (qui * q.get('forza', .85))[..., None]
    B.di(e['id'], B.triangoli(ov), 'triangoli, da lontano', B.triangoli(ol), np.ptp(vicina.v, axis=0).round(2))
    return {e['id']: B.leggi(ov), da['nome']: B.leggi(ol)}, c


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
            maglie, c = edificio(r, e, a)
            np.savez(f'{lav}/{e["id"]}.npz', c=c, **{f'{n}.{k}': getattr(m, k) for n, m in maglie.items() for k in ('v', 't', 'uv')})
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
        for nome in (e['id'], e['lontana']['nome']):
            m = B.Maglia(q[nome + '.v'], q[nome + '.t'], (q[nome + '.uv'] + [colonna, n - 1 - riga]) / n)
            o = m.crea(nome, mat)
            o.data.set_sharp_from_angle(angle=np.radians(30))
            oggetti.append(o)
            conto[nome] = {'triangoli': B.triangoli(o), 'misure': [round(float(x), 1) for x in np.ptp(m.v, axis=0)[[0, 2, 1]]]}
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
