#!/usr/bin/env python3
"""I fogli animati degli effetti nelle due misure del gioco: computer (<nome>.webp) e telefono (<nome>_telefono.webp), più i file .import.
I fogli interi li cuoce godot-prove/effetti-combattimento/forno (simulazione nostra, seme fisso) e restano lì, 4096×2048: qui si
rimpiccioliscono e basta. Il tetto della memoria è in prove/effetti/prova_effetti.gd.
Uso: python3 strumenti/effetti/fogli_telefono.py      (serve Pillow e numpy)"""
import pathlib
import numpy as np
from PIL import Image

GODOT = pathlib.Path(__file__).resolve().parents[2]
CARTELLA = GODOT / "effetti" / "fogli"
INTERI = GODOT.parent / "godot-prove" / "effetti-combattimento" / "effetti" / "fogli"
# lato di uno strato: computer, telefono. Un fotogramma è un sesto. 1536 a occhio è uguale al foglio intero (foto affiancate, 22/12);
# a 1024 le zolle e le gocce si impastano, gli scoppi della contraerea no
LATO = {"scoppio": (1536, 1024), "fumo": (1536, 1024), "fiamma": (1536, 512), "acqua": (1536, 1024), "terra": (1536, 512), "flak": (1024, 512)}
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

for nome, (computer, telefono) in LATO.items():
    grande, piccolo = CARTELLA / f"{nome}.webp", CARTELLA / f"{nome}_telefono.webp"
    intero = Image.open(INTERI / f"{nome}.webp").convert("RGBA")
    for via, lato in ((grande, computer), (piccolo, telefono)):
        media(intero, (lato * 2, lato)).save(via, lossless=True, method=6, exact=True)
        importa(via, True, True)
    moto = Image.open(INTERI / f"{nome}_moto.webp").convert("RGB")
    for via, lato in ((CARTELLA / f"{nome}_moto.webp", MOTO), (CARTELLA / f"{nome}_moto_telefono.webp", MOTO_TELEFONO)):
        media(moto, (lato, lato)).save(via, lossless=True, method=6, exact=True)
        importa(via, False, False)
importa(CARTELLA / "minuti.webp", False, True)
