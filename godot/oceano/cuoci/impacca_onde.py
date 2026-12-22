"""Come stanno su disco le onde cotte: ogni voce è un atlante WebP senza perdita, uno dopo l'altro in onde.bin.

Spostamenti e dettagli variano poco da un punto al vicino, e WebP lo sfrutta: 1,6 MB invece dei 2,7 di gzip, con gli stessi byte.
"""
import hashlib
import io

import numpy as np
from PIL import Image


def impacca(dati):
    """{nome: (strati, lato, lato, 4) uint8} -> (byte di onde.bin, voci per onde.json, impronta dei byte aperti)"""
    voci, pezzi, pos, impronta = {}, [], 0, hashlib.sha256()
    for nome, a in dati.items():
        strati, n = a.shape[0], a.shape[1]
        colonne = min(8, strati)
        righe = -(-strati // colonne)
        atlante = np.zeros((righe * n, colonne * n, 4), np.uint8)
        for s in range(strati):
            y, x = divmod(s, colonne)
            atlante[y * n:(y + 1) * n, x * n:(x + 1) * n] = a[s]
        uscita = io.BytesIO()
        Image.fromarray(atlante, "RGBA").save(uscita, "WEBP", lossless=True, quality=100, method=6, exact=True)
        b = uscita.getvalue()
        voci[nome] = {"inizio": pos, "byte": len(b), "strati": strati, "lato": n, "colonne": colonne}
        pezzi.append(b)
        pos += len(b)
        impronta.update(a.tobytes())
    return b"".join(pezzi), voci, impronta.hexdigest()
