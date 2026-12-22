#!/usr/bin/env python3
"""Cuoce le tabelle di correzione colore (una per momento) in cielo/dati/toni.bin: cubi 17³ RGB8 in spazio sRGB, dopo
la mappatura dei toni. Aspetto anni '40 a colori, tipo pellicola invertibile (Kodachrome), molto leggero: rossi pieni,
azzurri un filo verso il ciano, verdi più olivastri, ombre fredde e luci calde appena.
Uso: /opt/venv-mondo/bin/python cielo/cuoci/toni.py
"""
import os
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
N = 17
MOMENTI = ["alba", "giorno", "tramonto", "notte", "temporale"]     # stesso ordine di cielo.gd
# contrasto, saturazione, tinta delle ombre, tinta delle luci, nero alzato
RICETTE = {
    "alba":      (0.10, 1.05, (0.000, 0.004, 0.018), (0.018, 0.004, -0.010), 0.004),
    "giorno":    (0.14, 1.07, (-0.006, 0.004, 0.012), (0.010, 0.004, -0.012), 0.000),
    "tramonto":  (0.14, 1.08, (-0.004, 0.000, 0.022), (0.016, 0.006, -0.022), 0.000),
    "notte":     (0.04, 0.90, (-0.004, 0.002, 0.018), (-0.008, 0.000, 0.012), 0.014),
    "temporale": (0.16, 0.82, (-0.006, 0.004, 0.012), (-0.006, 0.000, 0.008), 0.004),
}


def grado(c, ricetta):
    contrasto, satura, ombre, luci, nero = ricetta
    x = c + (c * c * (3.0 - 2.0 * c) - c) * contrasto                       # curva a S morbida
    lum = (x @ np.array([0.2126, 0.7152, 0.0722]))[..., None]
    croma = x - lum
    r, g, b = x[..., 0:1], x[..., 1:2], x[..., 2:3]
    rosso = np.clip((r - np.maximum(g, b)) * 3.0, 0, 1)
    verde = np.clip((g - np.maximum(r, b)) * 4.0, 0, 1)
    azzurro = np.clip((b - np.maximum(r, g)) * 4.0, 0, 1)
    x = lum + croma * (satura + 0.06 * rosso - 0.08 * verde)
    x = x + verde * np.array([0.012, 0.000, -0.008])                        # verdi verso l'oliva
    x = x + azzurro * np.array([-0.012, 0.008, 0.000])                      # azzurri verso il ciano
    # niente rosa salmone: nei toni arancio chiaro il blu scende e il verde segue
    salmone = np.clip((r - g) * 4.0, 0, 1) * np.clip((g - b * 0.9) * 5.0 + 0.3, 0, 1) * np.clip((lum - 0.45) * 3.0, 0, 1)
    x = x + salmone * np.array([0.000, 0.012, -0.022])
    x = x + (1.0 - lum) ** 3 * np.array(ombre) + lum ** 2 * np.array(luci)
    x = nero + x * (1.0 - nero)
    return np.clip(x, 0, 1)


def main():
    # Godot legge il cubo con il colore come coordinata: il voxel i sta in (i + 0,5)/N, quindi si cuoce in quel punto
    v = (np.arange(N) + 0.5) / N
    b, g, r = np.meshgrid(v, v, v, indexing="ij")                           # z = blu, y = verde, x = rosso
    base = np.stack([r, g, b], -1)
    dati = b"".join((grado(base, RICETTE[m]) * 255.0 + 0.5).astype(np.uint8).tobytes() for m in MOMENTI)
    os.makedirs(os.path.join(QUI, "..", "dati"), exist_ok=True)
    with open(os.path.join(QUI, "..", "dati", "toni.bin"), "wb") as f:
        f.write(dati)
    print("toni.bin", len(dati), "byte")


if __name__ == "__main__":
    main()
