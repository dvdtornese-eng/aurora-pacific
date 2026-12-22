#!/usr/bin/env python3
"""Fonde a quattro a quattro i fotogrammi delle riprese girate quattro volte più fitte (`"fitta": true` in trailer.json).
  trailer_fitte.py CARTELLA RIPRESE            da CARTELLA/fitti a CARTELLA/fotogrammi, poi cancella quelli fitti
  trailer_fitte.py CARTELLA RIPRESE --mancano  stampa solo quali non hanno ancora tutti i fotogrammi
RIPRESE è un elenco come 3,13; vuoto = tutte quelle fitte."""
import json
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, JpegImagePlugin

QUANTI = 4

d, quali = Path(sys.argv[1]), [int(x) for x in sys.argv[2].split(",") if x]
riprese = [r for r in json.loads((d / "suoni.json").read_text())["riprese"] if r["fitta"] and (not quali or r["numero"] in quali)]


def finito(i: int) -> Path:
    return d / f"fotogrammi/f{i:05d}.jpg"


def fondi(i: int) -> None:
    fitti = [d / f"fitti/f{i * QUANTI + k:05d}.jpg" for k in range(QUANTI)]
    somma = None
    for f in fitti:
        im = Image.open(f)
        grana = JpegImagePlugin.get_sampling(im)      # lo stesso formato degli altri: ffmpeg non deve cambiare passo a metà filmato
        a = np.asarray(im.convert("RGB"), dtype=np.uint16)
        somma = a if somma is None else somma + a
    Image.fromarray(((somma + QUANTI // 2) // QUANTI).astype(np.uint8)).save(finito(i), quality=97, subsampling=max(grana, 0))
    for f in fitti:
        f.unlink()


if "--mancano" in sys.argv:
    print(",".join(str(r["numero"]) for r in riprese if not all(finito(i).exists() for i in range(r["primo"], r["fine"]))))
else:
    for r in riprese:
        with ThreadPoolExecutor(6) as gruppo:
            list(gruppo.map(fondi, range(r["primo"], r["fine"])))
        print(f"ripresa {r['numero']}: {r['fine'] - r['primo']} fotogrammi fusi da {QUANTI}")
