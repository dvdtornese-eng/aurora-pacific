#!/usr/bin/env python3
"""Trasforma i file grezzi del forno schizzi in .webp, .json e .import (nessuna foto di altri: tutto calcolato).

uso: schizzi_converti.py <cartella_scarti> <cartella_fogli> <nome>...
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

MINUTI = [
    ("punto", "Punto luminoso morbido (bianco, da tingere)."),
    ("scintilla", "Scintilla allungata in verticale: testa netta in alto, coda sfumata in basso."),
    ("lampo_a", "Lampo di scoppio compatto a lobi corti e larghi (colorato, cuore bianco)."),
    ("lampo_b", "Lampo di scoppio sbilanciato da un lato."),
    ("lampo_c", "Lampo di scoppio lacerato, con buchi e fiocchi staccati."),
    ("vampa_lato", "Vampa di bocca vista di lato, verticale: la bocca è in basso al centro (perno 0.5, 0.92)."),
    ("vampa_fronte", "Vampa di bocca vista di fronte, cinque petali larghi."),
    ("anello_urto", "Anello d'urto sottile e irregolare (bianco)."),
    ("bagliore", "Bagliore largo gaussiano (bianco)."),
    ("spruzzo_a", "Goccioline sparse a raggiera dal centro."),
    ("spruzzo_b", "Getto di goccioline a fili verso l'alto che ricade (base in basso, perno 0.5, 0.86)."),
    ("schiuma_chiazza", "Macchia di schiuma vista dall'alto, traforata."),
    ("schiuma_anello", "Anello di schiuma visto dall'alto."),
    ("bruciatura", "Bruciatura a terra vista dall'alto, con piccolo cratere."),
    ("scaglie_a", "Sei scaglie di lamiera d'alluminio viste da angoli diversi."),
    ("scaglie_b", "Sette scaglie di lamiera d'alluminio viste da angoli diversi."),
]


def importa(percorso: Path, strati: bool, params: dict) -> None:
    """Scrive il .import solo se non c'è già: Godot poi ci aggiunge i suoi campi."""
    f = Path(str(percorso) + ".import")
    if f.exists():
        return
    imp, tipo = ("2d_array_texture", "CompressedTexture2DArray") if strati else ("texture", "CompressedTexture2D")
    righe = ["[remap]", "", f'importer="{imp}"', f'type="{tipo}"', "", "[params]", ""]
    righe += [f"{k}={v}" for k, v in params.items()]
    f.write_text("\n".join(righe) + "\n")


def salva(img: Image.Image, percorso: Path, metodo: int = 4) -> None:
    # exact=True: tiene i colori anche dove l'alfa è zero (lo strato B ha alfa = calore = 0)
    img.save(percorso, "WEBP", lossless=True, exact=True, quality=80, method=metodo)


def leggi(f: Path, lato: int, canali: int) -> np.ndarray:
    return np.fromfile(f, np.uint8).reshape(lato, lato, canali)


def arrotonda(a: np.ndarray, passo: int) -> np.ndarray:
    """Toglie il rumore sotto la soglia visibile: il file pesa molto meno (poi diventa comunque VRAM compressa)."""
    return np.minimum((a.astype(np.uint16) + passo // 2) // passo * passo, 255).astype(np.uint8)


def main() -> None:
    scarti, fogli = Path(sys.argv[1]), Path(sys.argv[2])
    fogli.mkdir(parents=True, exist_ok=True)
    for nome in sys.argv[3:]:
        if nome == "minuti":
            a = leggi(scarti / "minuti.raw", 1024, 4)
            salva(Image.fromarray(a, "RGBA"), fogli / "minuti.webp", 6)
            celle = [{"indice": i, "nome": n, "descrizione": d} for i, (n, d) in enumerate(MINUTI)]
            (fogli / "minuti.json").write_text(json.dumps(
                {"colonne": 4, "righe": 4, "cella": 256, "premoltiplicato": True, "celle": celle},
                ensure_ascii=False, indent=1) + "\n")
            importa(fogli / "minuti.webp", False, {
                "compress/mode": 2, "compress/high_quality": "true", "mipmaps/generate": "true",
                "process/fix_alpha_border": "false", "process/premult_alpha": "false", "detect_3d/compress_to": 0})
        else:
            A = leggi(scarti / f"{nome}_A.raw", 2048, 4)
            B = leggi(scarti / f"{nome}_B.raw", 2048, 4)
            tutto = np.concatenate([A, B], axis=1).copy()
            # passo crescente finché il file sta sotto ~4 MB
            for passo in (3, 4, 5, 6, 8):
                t = arrotonda(tutto, passo)
                salva(Image.fromarray(t, "RGBA"), fogli / f"{nome}.webp", 4)
                peso = (fogli / f"{nome}.webp").stat().st_size
                if peso <= 4_200_000:
                    break
            M = leggi(scarti / f"{nome}_M.raw", 510, 3)
            salva(Image.fromarray(M, "RGB"), fogli / f"{nome}_moto.webp", 6)
            (fogli / f"{nome}.json").write_text((scarti / f"{nome}.meta").read_text())
            importa(fogli / f"{nome}.webp", True, {
                "compress/mode": 2, "compress/high_quality": "true", "mipmaps/generate": "true",
                "slices/horizontal": 2, "slices/vertical": 1})
            importa(fogli / f"{nome}_moto.webp", False, {
                "compress/mode": 0, "mipmaps/generate": "false",
                "process/fix_alpha_border": "false", "detect_3d/compress_to": 0})
            print(f"{nome}: passo {passo}, foglio {peso / 1e6:.2f} MB, moto {(fogli / f'{nome}_moto.webp').stat().st_size / 1e3:.0f} kB")


if __name__ == "__main__":
    main()
