#!/usr/bin/env python3
"""Noto Sans JP (licenza OFL) ridotto ai segni che il gioco usa davvero: kana, punteggiatura e i kanji di lingue/*.csv, dei testi della
campagna e delle battute. Si rilancia quando prova_lingue.gd dice «caratteri senza disegno».

    mkdir -p /tmp/fj && cd /tmp/fj && npm i @expo-google-fonts/noto-sans-jp      (i TTF interi: non vanno nel repository)
    pip install fonttools brotli
    python3 godot/strumenti/interfaccia/font_giapponese.py /tmp/fj/node_modules/@expo-google-fonts/noto-sans-jp
    godot --headless --path godot --import
"""
import csv
import json
import pathlib
import sys

from fontTools import subset

QUI = pathlib.Path(__file__).resolve().parents[2]
PESI = {400: "400Regular/NotoSansJP_400Regular.ttf", 700: "700Bold/NotoSansJP_700Bold.ttf"}
SEMPRE = [(0x20, 0x7E), (0xA0, 0xA0), (0x2010, 0x2027), (0x3000, 0x30FF), (0xFF00, 0xFFEF)]


def giapponese(x, dentro=False):
    """tutte le frasi scritte sotto una chiave «ja», a qualsiasi profondità"""
    if isinstance(x, str):
        return x if dentro else ""
    if isinstance(x, dict):
        return "".join(giapponese(v, dentro or k == "ja") for k, v in x.items())
    return "".join(giapponese(v, dentro) for v in x) if isinstance(x, list) else ""


def segni():
    testo = ""
    for f in sorted((QUI / "lingue").glob("*.csv")):
        with open(f, encoding="utf-8", newline="") as aperto:
            testo += "".join(r.get("ja") or "" for r in csv.DictReader(aperto))
    for f in [*sorted((QUI / "dati").rglob("*.json")), QUI / "personaggi/voci/battute.json"]:
        testo += giapponese(json.loads(f.read_text(encoding="utf-8")))
    return {ord(c) for c in testo if c >= " "} | {c for a, b in SEMPRE for c in range(a, b + 1)}


def main():
    voluti = segni()
    for peso, dove in PESI.items():
        opzioni = subset.Options(flavor="woff2", layout_features=["*"])
        font = subset.load_font(str(pathlib.Path(sys.argv[1]) / dove), opzioni)
        mancano = voluti - set(font.getBestCmap())
        taglio = subset.Subsetter(opzioni)
        taglio.populate(unicodes=voluti)
        taglio.subset(font)
        esce = QUI / f"interfaccia/tema/font/noto-sans-jp-{peso}.woff2"
        subset.save_font(font, str(esce), opzioni)
        strani = "".join(chr(c) for c in sorted(mancano) if 0x3400 <= c <= 0x9FFF)
        print(f"{esce.name}: {len(font.getBestCmap())} segni, {esce.stat().st_size // 1024} KB" + (f", kanji che Noto non ha: {strani}" if strani else ""))


if __name__ == "__main__":
    main()
