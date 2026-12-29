"""La sagoma da lontano di un aereo, rifatta dal modello intero FINITO (<id>.glb): non servono gli originali.

  python lontano_aereo.py a5m d3a j2m ki43 p51 tbd          (vuole bpy e fast-simplification da pip)

Scrive <id>_lontano.glb (nodo «Lontano», materiale «lontano»), <id>_lontano_colore.webp (e le livree in più che hanno già il loro file)
e aggiorna triangoli.lontano in scheda.json. Restano fuori eliche e carrello; i portelli sono chiusi, il vetro è scuro.

La riduzione di Blender su questi modelli, fatti di tanti pezzi accostati, si mangia la fusoliera o tira triangoli a vuoto: qui si saldano
i bordi a 6 cm (da lontano non si vede) e si riduce con fast-simplification, che tiene la forma. Lo controlla
prove/modelli/prova_sagome_intere.gd.
"""
import json
import re
import sys
from pathlib import Path

import bpy
import bmesh
import fast_simplification
import numpy as np
from PIL import Image

import base as B
import prepara_aereo as P

QUI = Path(__file__).resolve().parent
AEREI = QUI.parents[1] / 'mezzi' / 'aerei'
FUORI = ('Elica', 'Carrello')
SALDA = 0.06                                         # m: i bordi doppi fra un pezzo e l'altro diventano uno
SCURO = {'vetro': '#1f2a31', 'cruscotto': '#20241f'}  # ciò che non ha la pelle dipinta


def riduci(o, quanti):
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=SALDA)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.to_mesh(o.data); bm.free()
    o.data.calc_loop_triangles()
    v = np.array([x.co for x in o.data.vertices], np.float32)
    t = np.array([x.vertices for x in o.data.loop_triangles], np.int32)
    P.butta(o)
    for _ in range(4):                                # un giro solo non sempre arriva al numero chiesto
        if len(t) <= quanti * 1.05:
            break
        v, t = fast_simplification.simplify(v, t, target_count=quanti, agg=7)
    me = bpy.data.meshes.new('Lontano')
    me.from_pydata(v.tolist(), [], t.tolist())
    me.validate()
    n = bpy.data.objects.new('Lontano', me)
    bpy.context.scene.collection.objects.link(n)
    return n


def intero_di(via):
    """il modello del gioco fuso in un oggetto solo, a portelli chiusi"""
    B.vuota()
    bpy.ops.import_scene.gltf(filepath=str(via))
    bpy.context.scene.frame_set(0)                    # «carrello» al tempo zero: tutto chiuso
    bpy.context.view_layer.update()
    copie = []
    for o in [o for o in bpy.data.objects if o.type == 'MESH' and not o.name.startswith(FUORI)]:
        c = P.copia(o, 'intero')
        c.data.transform(o.matrix_world)
        copie.append(c)
    for o in list(bpy.data.objects):
        if o not in copie:
            P.butta(o) if o.type == 'MESH' else bpy.data.objects.remove(o)
    return B.fondi(copie, 'intero')


def cuoci_colore(basso, sorgente, dipinta, via):
    for i, m in enumerate(sorgente.data.materials):
        nome = m.name.split('.')[0]
        if nome in SCURO:
            e = B.materiale_emette('scuro_' + nome)
            e.node_tree.nodes['Emission'].inputs[0].default_value = (*B.srgb(SCURO[nome]), 1)
        else:
            e = B.materiale_emette('dipinto', B.immagine(str(dipinta)))
        sorgente.data.materials[i] = e
    lato = Image.open(via).width                      # la risoluzione di oggi
    q = P.riempi(B.cuoci(basso, 'EMIT', lato, [sorgente], .06, .18, 4, 0))[..., :3]
    P.salva(np.dstack([B.a_srgb(q), np.ones(q.shape[:2], np.float32)])[::-1], via.with_suffix(''), False)


def rifai(nome):
    cartella = AEREI / nome
    ricetta = json.loads((QUI / 'ricette' / f'{nome}.json').read_text())
    quanti = ricetta['triangoli']['lontano']
    intero = intero_di(cartella / f'{nome}.glb')
    originali = [m.name for m in intero.data.materials]
    sorgente = P.copia(intero, 'sorgente')

    basso = riduci(P.copia(intero, 'da_ridurre'), quanti)
    B.di(nome, 'triangoli', len(basso.data.polygons))
    try:
        P.stendi([basso], .004)
    except SystemExit:                                # tante isole piccole (D3A): con meno margine fra loro ci stanno
        P.stendi([basso], .001)
    P.porta_luce(intero, basso)
    P.butta(intero)

    basso.data.materials.append(B.materiale('lontano'))
    colori = [cartella / f'{nome}_lontano_colore.webp', *sorted(cartella.glob(f'{nome}_lontano_*_colore.webp'))]
    for via in colori:
        livrea = via.name[len(f'{nome}_lontano'):-len('_colore.webp')]      # '' oppure '_<livrea>'
        copia = P.copia(sorgente, 'da_cuocere')
        assert [m.name for m in copia.data.materials] == originali
        cuoci_colore(basso, copia, cartella / f'{nome}{livrea}_colore.webp', via)
        P.butta(copia)
    P.butta(sorgente)
    m = basso.data.materials[0]
    m.node_tree.nodes.remove(m.node_tree.nodes['cottura'])
    basso.hide_render = False
    P.esporta(cartella / f'{nome}_lontano.glb', [basso])

    scheda = cartella / 'scheda.json'
    testo, n = re.subn(r'("triangoli":\s*\{[^}]*"lontano":\s*)\d+', lambda q: q[1] + str(len(basso.data.polygons)), scheda.read_text())
    if n != 1:
        raise SystemExit(f'{nome}: in scheda.json manca triangoli.lontano')
    scheda.write_text(testo)


if __name__ == '__main__':
    for nome in sys.argv[1:]:
        rifai(nome)
