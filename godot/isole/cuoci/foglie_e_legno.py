#!/usr/bin/env python3
"""Separa bene le foglie dal legno nelle foto delle piante (isole/modelli/piante_{albero,cesp,palma}.webp).

pianta.gdshader riconosce le foglie dal rapporto fra verde e rosso. Nelle foto originali la differenza è minima (0,76 il legno,
1,18 le foglie dell'albero e dei cespugli) e la compressione dei telefoni (ETC2) la cancella: un terzo della chioma diventava grigia come la corteccia.
Qui ogni foglia prende la stessa tinta molto verde (rapporto 2,6) con la SUA luminosità; il legno resta com'è. Lo shader usa
delle foglie solo la luminosità, e la tinta vera la mette lui (FOGLIA_VERA). Si può rilanciare: su foto già fatte non cambia nulla.
    python3 isole/cuoci/foglie_e_legno.py          (vuole numpy e Pillow)
"""
from pathlib import Path

import numpy as np
from PIL import Image

LUCE = np.array([0.3, 0.6, 0.1])
SPINTA = np.array([0.5, 1.3, 0.7])          # somma pesata 1: la luminosità non cambia
CARTELLA = Path(__file__).resolve().parent.parent / "modelli"


def lineare(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def a_schermo(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(np.maximum(c, 1e-9), 1 / 2.4) - 0.055)


for nome in ("albero", "cesp", "palma"):
    via = CARTELLA / f"piante_{nome}.webp"
    foto = np.asarray(Image.open(via).convert("RGBA")).astype(np.float32) / 255
    rgb = lineare(foto[..., :3])
    rapporto = rgb[..., 1] / np.maximum(rgb[..., 0], 0.004)
    verde = np.clip((rapporto - 0.96) / 0.16, 0, 1)
    verde = (verde * verde * (3 - 2 * verde))[..., None]
    lum = rgb @ LUCE
    foglie = (verde[..., 0] > 0.9) & (foto[..., 3] > 0.4)
    tinta = (rgb[foglie] / lum[foglie][:, None]).mean(0)
    if np.abs(tinta - SPINTA).max() < 0.05:
        print(nome, "già fatta")
        continue
    print(nome, "tinta media delle foglie rispetto alla luminosità:", np.round(tinta, 3))
    nuova = rgb * (1 - verde) + lum[..., None] * SPINTA * verde
    foto = np.dstack([a_schermo(nuova), foto[..., 3]])
    Image.fromarray(np.round(np.clip(foto, 0, 1) * 255).astype(np.uint8), "RGBA").save(via, quality=95, method=6, exact=True)
