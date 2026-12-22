#!/usr/bin/env python3
"""Il foglio delle inquadrature del trailer: per ogni ripresa tre istanti in orizzontale, uno in piedi, i tempi, che cosa si vede e come si gira.

  trailer_foglio.py CARTELLA_ORIZZONTALE CARTELLA_IN_PIEDI USCITA.jpg      (le cartelle sono quelle di trailer.sh)

I testi vengono da effetti/trailer/trailer.json (`si_vede`, `si_gira`): si cambiano lì.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

GODOT = Path(__file__).resolve().parents[2]
ALTO, BORDO, TESTO = 270, 16, 560
CARTA, INCHIOSTRO, TENUE, ACCENTO = (246, 241, 230), (28, 34, 46), (104, 108, 116), (176, 58, 40)


def carattere(corpo):
    for nome in ("Inter-Regular.otf", "DejaVuSans.ttf"):      # quello interno di Pillow non ha tutte le lettere accentate
        try:
            return ImageFont.truetype(nome, corpo)
        except OSError:
            pass
    return ImageFont.load_default(corpo)


def virgola(numero, cifre=2):
    return f"{numero:.{cifre}f}".replace(".", ",")


def a_capo(d, testo, font, largo):
    righe, riga = [], ""
    for parola in testo.split():
        prova = f"{riga} {parola}".strip()
        if d.textlength(prova, font=font) > largo and riga:
            righe.append(riga)
            riga = parola
        else:
            riga = prova
    return righe + [riga]


def fotogramma(cartella, secondo):
    im = Image.open(cartella / "fotogrammi" / f"f{round(secondo * 60):04d}.jpg").convert("RGB")
    return im.resize((round(im.width * ALTO / im.height), ALTO), Image.LANCZOS)


def main():
    largo, piedi, uscita = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    film = json.loads((GODOT / "effetti/trailer/trailer.json").read_text())
    musica = film["musica"]
    scheda = json.loads((GODOT / "mezzi/aerei" / film["protagonista"] / "scheda.json").read_text())
    opaco = not scheda["punti"].get("occhi")          # come RipresaFilm.scritta: col tettuccio opaco il primo piano si gira da fuori
    righe = [{**r, **(r.get("se_opaco", {}) if opaco else {})} for r in film["riprese"]]
    l16, l9 = round(ALTO * 16 / 9), round(ALTO * 9 / 16)
    W = BORDO * 6 + TESTO + l16 * 3 + l9
    f = Image.new("RGB", (W, 110 + (ALTO + BORDO) * len(righe) + 50), CARTA)
    d = ImageDraw.Draw(f)
    d.text((BORDO, 18), f"{film['titolo']}: il foglio delle inquadrature", font=carattere(40), fill=INCHIOSTRO)
    d.text((BORDO, 70), f"{virgola(righe[-1]['a'], 1)} secondi, {len(righe)} inquadrature. Protagonista: {film['protagonista'].upper()}, avversario: {film['avversario'].upper()}. "
           f"Ogni taglio cade su un colpo di musica (uno ogni {virgola(musica['ogni'])} s).", font=carattere(22), fill=TENUE)
    y = 110
    for n, r in enumerate(righe, 1):
        x = BORDO
        d.text((x, y), f"{n}", font=carattere(64), fill=ACCENTO)
        d.text((x + 62, y + 4), r["nome"], font=carattere(32), fill=INCHIOSTRO)
        d.text((x + 62, y + 44), f"da {virgola(r['da'])} a {virgola(r['a'])} s, dura {virgola(r['a'] - r['da'])}", font=carattere(20), fill=TENUE)
        yy = y + 84
        for testo, colore in ((r["si_vede"], INCHIOSTRO), (r["si_gira"], TENUE)):
            for riga in a_capo(d, testo, carattere(21), TESTO):
                d.text((x, yy), riga, font=carattere(21), fill=colore)
                yy += 27
            yy += 8
        x += TESTO + BORDO
        quanto = r["a"] - r["da"]
        for parte in (0.1, 0.5, 0.86):
            f.paste(fotogramma(largo, r["da"] + quanto * parte), (x, y))
            x += l16 + BORDO
        f.paste(fotogramma(piedi, r["da"] + quanto * 0.6), (x, y))
        y += ALTO + BORDO
    d.text((BORDO, y + 6), "Tutto girato nel motore del gioco, coi suoi modelli e i suoi effetti. Musica: «At Launch», Kevin MacLeod (incompetech.com), licenza CC BY 4.0.", font=carattere(20), fill=TENUE)
    f.save(uscita, quality=88)
    print(uscita, f.size)


if __name__ == "__main__":
    main()
