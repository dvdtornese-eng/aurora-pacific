#!/usr/bin/env python3
"""Le copie da telefono dei fogli animati degli effetti (godot/effetti/fogli/<nome>_telefono.webp) e i file .import di tutti.
I fogli interi li cuoce godot-prove/effetti-combattimento/forno (simulazione nostra, seme fisso); qui si rimpiccioliscono e basta.
Uso: python3 strumenti/effetti/fogli_telefono.py      (serve Pillow e numpy)"""
import pathlib
import numpy as np
from PIL import Image

CARTELLA = pathlib.Path(__file__).resolve().parents[2] / "effetti" / "fogli"
LATO = {"scoppio": 1024, "fumo": 1024, "acqua": 1024, "terra": 512, "flak": 512, "fiamma": 512}   # lato di uno strato: tutto insieme sotto 12 MB
MOTO, MOTO_TELEFONO = 252, 126   # multipli di 6: un fotogramma resta un numero intero di punti

def media(im: Image.Image, misura: tuple[int, int]) -> Image.Image:
    """Media a riquadri canale per canale: con RGB già moltiplicato per l'alfa non nascono bordi scuri."""
    return Image.merge(im.mode, [c.resize(misura, Image.Resampling.BOX) for c in im.split()])

def importa(via: pathlib.Path, strati: bool, compressa: bool) -> None:
    tipo = ('importer="2d_array_texture"\ntype="CompressedTexture2DArray"' if strati else 'importer="texture"\ntype="CompressedTexture2D"')
    righe = [f"compress/mode={2 if compressa else 0}", f"compress/high_quality={'true' if compressa else 'false'}", f"mipmaps/generate={'true' if compressa else 'false'}"]
    if strati:
        righe += ["slices/horizontal=2", "slices/vertical=1"]
    else:
        # il ritocco dei bordi di Godot colora i punti vuoti: qui il colore si somma e si vedrebbero quadratini attorno al lampo
        righe += ["detect_3d/compress_to=0", "process/fix_alpha_border=false"]
    dove = via.with_name(via.name + ".import")
    if not dove.exists():
        dove.write_text(f"[remap]\n\n{tipo}\n\n[params]\n\n" + "\n".join(righe) + "\n")

for nome, lato in LATO.items():
    intero = CARTELLA / f"{nome}.webp"
    piccolo = CARTELLA / f"{nome}_telefono.webp"
    media(Image.open(intero).convert("RGBA"), (lato * 2, lato)).save(piccolo, lossless=True, method=6, exact=True)
    moto = Image.open(CARTELLA / f"{nome}_moto.webp").convert("RGB")
    if moto.width != MOTO:
        moto = media(moto, (MOTO, MOTO))
        moto.save(CARTELLA / f"{nome}_moto.webp", lossless=True, method=6, exact=True)
    media(moto, (MOTO_TELEFONO, MOTO_TELEFONO)).save(CARTELLA / f"{nome}_moto_telefono.webp", lossless=True, method=6, exact=True)
    for v in (intero, piccolo):
        importa(v, True, True)
    for v in (f"{nome}_moto.webp", f"{nome}_moto_telefono.webp"):
        importa(CARTELLA / v, False, False)
importa(CARTELLA / "minuti.webp", False, True)
