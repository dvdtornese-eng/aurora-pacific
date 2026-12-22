"""Da dove si vede fuori attraverso la lamiera, guardando dal posto del pilota.
  python spiragli.py <id>.glb scheda.json mappa.png          (oppure il .blend che monta_pezzi.py scrive con --fino forma: mezzo minuto, prima di cuocere)

Nel gioco le facce hanno un lato solo: se un raggio dagli occhi incontra per prima una faccia di spalle, e dietro non c'è una fodera, lì si vede il cielo.
Mappa: azzurro = aria, verde = cabina, rosso = buco. Di solito si chiude allungando la scatola della «fodera» verso il cofano.
La stessa regola la controlla prova_visuali.gd (prova_dalla_cabina_non_si_passa_attraverso).
"""
import json
import math
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image

SU, GIU, LATO, VICINO = 25, -55, 65, 1.0          # gradi guardati; m entro cui una fodera chiude il buco


def lamiera(file):
    """vertici e facce del modello, senza eliche (girano) e senza vetri"""
    if file.endswith('.blend'):
        bpy.ops.wm.open_mainfile(filepath=file)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=file)
    bpy.context.view_layer.update(); punti, facce = [], []
    for o in bpy.context.scene.objects:
        if o.type != 'MESH' or o.name.startswith('Elica') or 'vetr' in o.name.lower():
            continue
        da = len(punti); punti += [o.matrix_world @ v.co for v in o.data.vertices]
        for f in o.data.polygons:
            if not (o.data.materials and o.data.materials[f.material_index].name.startswith('vetro')):
                facce.append([da + i for i in f.vertices])
    return punti, facce


def buco(albero, punti, facce, da, verso):
    """0 aria, 1 cabina, 2 buco"""
    prima = None; p = da
    for _ in range(12):
        q, _, i, _ = albero.ray_cast(p, verso, 30)
        if q is None:
            return 0 if prima is None else 2
        a, b, c = (punti[k] for k in facce[i][:3])
        if (b - a).cross(c - a).dot(verso) < 0:
            return 1 if prima is None or (q - prima).length < VICINO else 2
        prima = prima or q; p = q + verso * 1e-4
    return 1


def main():
    file, scheda, mappa = sys.argv[1:4]
    punti, facce = lamiera(file); albero = BVHTree.FromPolygons(punti, facce)
    x, y, z = json.load(open(scheda))['punti']['occhi'][0]; occhi = Vector((x, -z, y))
    esito = np.zeros((SU - GIU, 2 * LATO), int)
    for r in range(esito.shape[0]):
        for c in range(esito.shape[1]):
            su, giro = math.radians(SU - r), math.radians(c - LATO)
            esito[r, c] = buco(albero, punti, facce, occhi, Vector((math.sin(giro) * math.cos(su), math.cos(giro) * math.cos(su), math.sin(su))))
    colori = np.array([(150, 190, 230), (50, 70, 50), (255, 0, 0)], np.uint8)[esito]
    Image.fromarray(colori).resize((esito.shape[1] * 6, esito.shape[0] * 6), Image.Resampling.NEAREST).save(mappa)
    print(f'{file}: buchi {(esito == 2).mean() * 100:.2f}% dello sguardo')


if __name__ == '__main__':
    main()
