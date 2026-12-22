#!/usr/bin/env python3
"""I filari d'alberi lungo le strade: scrive il codice 8 in `piante_<area>.bin` leggendo le strade da `maschera_<area>.webp`.

Si può rilanciare quante volte si vuole (prima toglie i filari di prima) e non tocca nient'altro della mappa:
    /opt/venv-mondo/bin/python isole/cuoci/filari.py oahu
Lo chiama anche `cuoci_oahu.py` alla fine.
"""
import gzip, json, sys
from pathlib import Path

import numpy as np
from PIL import Image

from rumore import Campo

DATI = Path(__file__).resolve().parents[1] / "dati"
MAPPE = Path(__file__).resolve().parents[2] / "dati" / "mappe"
NIENTE, CANNA, FILARE = 0, 1, 8
RIVA = 3.5            # metri fra il bordo della strada e il filare
LIBERO_PISTA = 140.0  # metri senza alberi attorno a una pista (oltre a 900 m sulle testate)
# quanta parte delle strade ha un filare: soglia su un rumore a tratti di circa 700 m
SOGLIE = {"oahu": 0.05}


def distanza_piste(x, z, piste, lati=LIBERO_PISTA, testate=900.0):
    """Quanto un punto è dentro la zona da tenere libera attorno alle piste (positivo = dentro), in metri."""
    s = np.full(x.shape, -1e9, np.float32)
    for p in piste:
        ux, uz = p["direzione"]
        dx, dz = x - p["centro"][0], z - p["centro"][1]
        lungo = p["lunghezza"] / 2 + testate - np.abs(dx * ux + dz * uz)
        largo = p["larghezza"] / 2 + lati - np.abs(-dx * uz + dz * ux)
        s = np.maximum(s, np.minimum(lungo, largo))
    return s


def fai(mappa):
    info = json.loads((DATI / mappa / "isole.json").read_text())
    piste = json.loads((MAPPE / f"{mappa}.json").read_text()).get("piste", [])
    for nome, area in info["aree"].items():
        via = DATI / mappa / f"piante_{nome}.bin"
        if not via.exists():
            continue
        n, passo = area["lati"][0], area["passo"]
        q = np.frombuffer(gzip.decompress(via.read_bytes()), np.uint8).reshape(n, n).copy()
        m = np.asarray(Image.open(DATI / mappa / f"maschera_{nome}.webp").convert("RGBA"))
        assert m.shape[:2] == (n, n), (nome, m.shape, n)
        strada = (m[..., 0].astype(np.float32) / 255.0 - 0.5) * 32.0
        coltura = m[..., 2].astype(np.float32) / 255.0
        q[q == FILARE] = np.where((coltura > 0.9) & (strada < -7.0), CANNA, NIENTE)[q == FILARE]
        v = (np.arange(n) + 0.5) * passo
        x, z = np.meshgrid(area["x0"] + v, area["z0"] + v)
        tratti = Campo(911, 9000, n=512, beta=1.0, minimo=3.0, massimo=26)(x, z)
        fila = (strada < -RIVA) & (strada > -RIVA - passo) & (tratti > SOGLIE.get(mappa, 0.05))
        fila &= (q == NIENTE) | (q == CANNA)
        fila &= distanza_piste(x, z, piste) < 0.0
        q[fila] = FILARE
        with open(via, "wb") as grezzo, gzip.GzipFile(filename="", fileobj=grezzo, mode="wb", compresslevel=9, mtime=0) as f:
            f.write(q.tobytes())
        print(f"{mappa} {nome}: {int(fila.sum())} punti di filare su {n}x{n}, {via.stat().st_size // 1024} KB")


if __name__ == "__main__":
    for mappa in sys.argv[1:] or ["oahu"]:
        fai(mappa)
