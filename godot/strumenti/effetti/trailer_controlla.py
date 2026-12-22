#!/usr/bin/env python3
"""Guarda tutti i fotogrammi del trailer e si ferma se uno è difettoso.
   trailer_controlla.py CARTELLA          (quella di trailer.sh: `fotogrammi/` e `suoni.json`)
- mancante o di un'altra misura, nero o tutto uguale;
- il primo dopo uno stacco con la grana (nuvole senza la loro storia): è molto più diverso dal secondo di quanto il secondo lo sia dal terzo.
Gli altri salti (un aereo che passa a due metri, una vampa) li scrive soltanto: quelli si guardano."""
import json
import statistics
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageFilter, ImageStat

GRANA = 1.5     # quante volte la grana del secondo fotogramma


def grana(im: Image.Image) -> float:
    """quanto cambia un punto rispetto ai suoi vicini, in media"""
    g = im.convert("L")
    return ImageStat.Stat(ImageChops.difference(g, g.filter(ImageFilter.BoxBlur(1)))).mean[0]


def main() -> None:
    d = Path(sys.argv[1])
    s = json.loads((d / "suoni.json").read_text())
    guai, salti, misura, prima, mancano = [], [], None, None, 0
    fps = int(s.get("fps", 60))
    quanti = round(s["durata"] * 30) * (fps // 30)
    stacchi = {round(r["da"] * 30) * (fps // 30): r["nome"] for r in s["riprese"]}      # la griglia di trailer.gd, `_stacco`
    diverso: dict[int, float] = {}
    for i in range(quanti):
        via = d / f"fotogrammi/f{i:05d}.jpg"
        if not via.exists():
            mancano += 1
            prima = None
            continue
        im = Image.open(via)
        misura = misura or im.size
        if im.size != misura:
            guai.append(f"{i} è {im.size}, gli altri {misura}")
        if i in stacchi and via.with_name(f"f{i + 1:05d}.jpg").exists():
            uno, due = grana(im), grana(Image.open(via.with_name(f"f{i + 1:05d}.jpg")))
            print(f"stacco {i} «{stacchi[i]}»: grana {uno:.2f}, poi {due:.2f}")
            if uno > due * GRANA:
                guai.append(f"{i} ha la grana: il primo dopo lo stacco")
        im = Image.open(via)
        im.draft("RGB", (320, 320))
        im = im.convert("RGB")
        if max(ImageStat.Stat(im).stddev) < 3:
            guai.append(f"{i} è vuoto")
        if prima is not None and i not in stacchi:
            diverso[i] = sum(ImageStat.Stat(ImageChops.difference(im, prima)).mean) / 3
        prima = im
    for i, v in diverso.items():
        vicini = [diverso[j] for j in range(i - 8, i + 9) if j in diverso and j != i]
        if vicini and v > statistics.median(vicini) * 1.8 + 0.4:
            salti.append(i)
    print(f"FOTOGRAMMI: {quanti} guardati, salti da vedere a occhio: {salti or 'nessuno'}")
    if mancano:
        guai.append(f"ne mancano {mancano}")
    if guai:
        sys.exit("FOTOGRAMMI: " + "; ".join(guai))


main()
