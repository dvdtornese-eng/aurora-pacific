"""Il cruscotto comune degli aerei: una sola immagine 1024×1024 in mezzi/materiali/, sopra gli strumenti americani, sotto quelli giapponesi.

  python disegna_cruscotto.py ../../mezzi/materiali/cruscotto_colore.webp

Tutti i quadranti sono disegnati qui (tacche, numeri, archi colorati) con il Noto Sans JP del gioco. Le lancette che si muovono in volo
NON si disegnano: le mette lo shader (mezzi/materiali/abitacolo.gdshaderinc), che conosce gli stessi posti. Se si sposta un quadrante
qui, si sposta anche là. Metà di sopra e metà di sotto sono pannelli 2:1; cruscotto.py li stende sugli aerei.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

QUI = Path(__file__).resolve().parents[2]
KANJI = QUI / 'interfaccia/tema/font/noto-sans-jp-700.woff2'
FITTO = 4                                                # si disegna quattro volte più grande e si rimpicciolisce
L, A = 1024, 512                                         # un pannello
VERDE_ARCO, GIALLO_ARCO, ROSSO_ARCO = (60, 150, 66), (214, 168, 36), (184, 44, 30)

# nome, scritta piccola, x, y, diametro, numeri, gradi di partenza, gradi di corsa, lancetta ferma (parte della corsa, None = si muove
# in volo), archi colorati [(da, a, colore)] in parti della corsa
AMERICANO = [
    ('MAP', 'inHg', 108, 104, 112, ['10', '20', '30', '40', '50', '60'], 135, 270, None, [(.34, .62, VERDE_ARCO), (.84, .9, ROSSO_ARCO)]),
    ('RPM', '×100', 234, 100, 118, ['0', '5', '10', '15', '20', '25', '30'], 135, 270, None, [(.5, .76, VERDE_ARCO), (.9, .93, ROSSO_ARCO)]),
    ('KNOTS', '', 366, 98, 124, ['40', '80', '120', '160', '200', '240', '280', '320'], 120, 315, None, [(.12, .62, VERDE_ARCO), (.62, .82, GIALLO_ARCO)]),
    ('bussola', 'NESW', 512, 104, 118, None, 0, 0, None, []),
    ('ALT', '×100 FT', 658, 98, 124, ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'], -90, 324, None, []),
    ('virata', 'TURN', 790, 100, 118, None, 0, 0, None, []),
    ('CLIMB', '1000 FPM', 916, 104, 112, ['4', '2', '0', '2', '4'], 30, 300, None, []),
    ('CARB', '°C', 130, 240, 104, ['-30', '0', '30', '60'], 135, 270, .55, [(.45, .7, VERDE_ARCO), (.86, .9, ROSSO_ARCO)]),
    ('MAG', '', 252, 246, 88, ['0', 'L', 'R', 'B'], 135, 270, 1.0, []),
    ('orizzonte', '', 512, 252, 146, None, 0, 0, None, []),
    ('FUEL L', 'GAL', 776, 246, 104, ['0', '20', '40', '60'], 135, 270, None, [(0, .1, ROSSO_ARCO)]),
    ('FUEL R', 'GAL', 900, 240, 104, ['0', '20', '40', '60'], 135, 270, None, [(0, .1, ROSSO_ARCO)]),
    ('OIL', 'PSI', 402, 236, 72, ['0', '100', '200'], 135, 270, .42, [(.3, .55, VERDE_ARCO)]),
]
GIAPPONESE = [
    ('吸入圧力', 'mmHg', 108, 104, 112, ['-50', '-30', '-10', '+10', '+30', '+50'], 135, 270, None, [(.4, .66, VERDE_ARCO), (.86, .9, ROSSO_ARCO)]),
    ('回転計', '×100', 234, 100, 118, ['0', '5', '10', '15', '20', '25', '30'], 135, 270, None, [(.5, .8, VERDE_ARCO)]),
    ('速度計', 'ノット', 366, 98, 124, ['40', '80', '120', '160', '200', '240', '280', '320'], 120, 315, None, []),
    ('bussola', '北東南西', 512, 106, 118, None, 0, 0, None, []),
    ('高度計', '×100 米', 658, 98, 124, ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'], -90, 324, None, []),
    ('virata', '旋回計', 790, 100, 118, None, 0, 0, None, []),
    ('昇降計', '米/秒', 916, 104, 112, ['20', '10', '0', '10', '20'], 30, 300, None, []),
    ('油温計', '°C', 130, 238, 92, ['0', '40', '80', '120'], 135, 270, .55, [(.4, .75, VERDE_ARCO)]),
    ('油圧計', 'kg', 240, 244, 92, ['0', '3', '6', '9', '12'], 135, 270, .6, []),
    ('orizzonte', '水平儀', 512, 254, 146, None, 0, 0, None, []),
    ('燃料計', '左', 790, 244, 92, ['0', '20', '40', '60'], 135, 270, None, [(0, .1, ROSSO_ARCO)]),
    ('燃料計', '右', 898, 238, 92, ['0', '20', '40', '60'], 135, 270, None, [(0, .1, ROSSO_ARCO)]),
    ('燃圧計', '', 374, 244, 84, ['0', '2', '4', '6'], 135, 270, .4, []),
    ('気温', '°C', 650, 244, 84, ['0', '3', '6', '9'], 135, 270, .66, []),
]
AVORIO, ROSSO, VERDE = (232, 226, 200), (176, 44, 32), (70, 128, 62)


def fondo(colore, seme):
    """la lamiera verniciata: un colore, un filo di grana, il bordo piegato, le viti e le fessure fra i tre pannelli"""
    caso = np.random.default_rng(seme)
    g = np.repeat(caso.normal(0, 1, (A, L // 8)), 8, axis=1) * .8 + caso.normal(0, 1, (A, L)) * 1.4
    macchie = np.asarray(Image.fromarray(caso.integers(0, 255, (9, 17), dtype=np.uint8)).resize((L, A), Image.BICUBIC), dtype=np.float32) / 255 - .5
    im = Image.fromarray(np.clip(np.array(colore, dtype=np.float32) + (g + macchie * 9)[..., None], 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    chiaro, scuro = tuple(min(255, c + 26) for c in colore), tuple(int(c * .45) for c in colore)
    for x in (316, 708):
        d.line([(x, 172), (x, 500)], fill=scuro, width=2); d.line([(x + 2, 172), (x + 2, 500)], fill=chiaro, width=1)
    d.line([(12, 172), (L - 12, 172)], fill=scuro, width=2); d.line([(12, 174), (L - 12, 174)], fill=chiaro, width=1)
    for x, y in [(24, 22), (L - 24, 22), (24, 160), (L - 24, 160), (300, 160), (724, 160), (24, 490), (L - 24, 490), (300, 490), (724, 490), (332, 490), (692, 490)]:
        vite(d, x, y, 5, colore)
    return im


def vite(d, x, y, r, colore):
    d.ellipse([x - r, y - r, x + r, y + r], fill=tuple(min(255, c + 46) for c in colore), outline=tuple(int(c * .4) for c in colore))
    d.line([(x - r * .6, y - r * .5), (x + r * .6, y + r * .5)], fill=tuple(int(c * .4) for c in colore), width=1)


def ombra(im, x, y, r):
    """lo strumento sporge: un'ombra morbida sotto"""
    v = Image.new('L', im.size, 0)
    ImageDraw.Draw(v).ellipse([x - r - 4, y - r - 2, x + r + 4, y + r + 8], fill=150)
    im.paste((8, 9, 9), (0, 0), v.filter(ImageFilter.GaussianBlur(4)))


def comandi(im, colore, scritte, carattere):
    """la fila in basso: interruttori, spie e pomelli, uguali per tutti"""
    s = FITTO
    q = Image.new('RGBA', (L * s, 170 * s), (0, 0, 0, 0)); d = ImageDraw.Draw(q)
    f = ImageFont.truetype(str(carattere), 13 * s)
    def scritta(x, y, t):
        b = d.textbbox((0, 0), t, font=f)
        d.rectangle([x * s - b[2] / 2 - 5 * s, (y - 9) * s, x * s + b[2] / 2 + 5 * s, (y + 9) * s], fill=(16, 17, 17, 255))
        d.text((x * s, y * s), t, font=f, fill=AVORIO + (255,), anchor='mm')
    for i, x in enumerate(range(70, 290, 44)):                                              # interruttori
        d.rounded_rectangle([(x - 13) * s, 30 * s, (x + 13) * s, 74 * s], 4 * s, fill=(24, 25, 25, 255), outline=(70, 72, 70, 255), width=s)
        su = i in (0, 1, 3)
        d.line([(x * s, 52 * s), (x * s, (36 if su else 68) * s)], fill=(196, 196, 188, 255), width=7 * s)
        d.ellipse([(x - 6) * s, ((36 if su else 68) - 6) * s, (x + 6) * s, ((36 if su else 68) + 6) * s], fill=(222, 222, 214, 255))
    scritta(158, 96, scritte[0])
    for x, c in ((380, ROSSO), (424, (190, 140, 40)), (468, VERDE), (556, VERDE), (600, (190, 140, 40)), (644, ROSSO)):       # spie
        d.ellipse([(x - 14) * s, 38 * s, (x + 14) * s, 66 * s], fill=(30, 31, 31, 255), outline=(120, 120, 112, 255), width=2 * s)
        d.ellipse([(x - 9) * s, 43 * s, (x + 9) * s, 61 * s], fill=c + (255,)); d.ellipse([(x - 5) * s, 45 * s, x * s, 50 * s], fill=(255, 255, 240, 150))
    scritta(424, 88, scritte[1]); scritta(600, 88, scritte[2])
    for x in (770, 838, 906, 966):                                                         # pomelli
        d.ellipse([(x - 20) * s, 32 * s, (x + 20) * s, 72 * s], fill=(18, 19, 19, 255), outline=(64, 66, 64, 255), width=2 * s)
        d.ellipse([(x - 12) * s, 38 * s, (x + 12) * s, 62 * s], fill=(44, 45, 45, 255)); d.line([(x * s, 40 * s), (x * s, 50 * s)], fill=AVORIO + (255,), width=3 * s)
    scritta(868, 94, scritte[3])
    q = q.resize((L, 170), Image.LANCZOS)
    im.paste(q, (0, 336), q)


def quadrante(nome, unita, lato, numeri, da, corsa, dove, archi):
    """uno strumento: ghiera in rilievo, fondo nero opaco, tacche e numeri avorio, archi colorati, il vetro"""
    s = FITTO; n = lato * s; c = n / 2
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([0, 0, n - 1, n - 1], fill=(30, 31, 30, 255))                                   # la ghiera: luce in alto, ombra in basso
    d.chord([n * .005, n * .005, n * .995, n * .995], 180, 360, fill=(104, 108, 102, 255))
    d.ellipse([n * .03, n * .035, n * .97, n * .975], fill=(46, 48, 46, 255))
    d.ellipse([n * .065, n * .065, n * .935, n * .935], fill=(8, 9, 10, 255))
    r = n * .43
    def a(g, k):
        g = math.radians(g); return c + math.cos(g) * r * k, c + math.sin(g) * r * k
    kanji = lambda q: ImageFont.truetype(str(KANJI), max(8, int(n * q)))
    if nome == 'orizzonte':                                                                # sotto quello vivo: cielo, terra, sagoma
        d.ellipse([c - r, c - r, c + r, c + r], fill=(60, 90, 118, 255)); d.chord([c - r, c - r, c + r, c + r], 0, 180, fill=(44, 32, 22, 255))
        d.line([(c - r, c), (c + r, c)], fill=AVORIO + (255,), width=int(n * .012))
        for g in range(-150, -29, 30):
            d.line([a(g, 1), a(g, .86)], fill=AVORIO + (255,), width=int(n * .016))
        if unita:
            d.text((c, c + r * .7), unita, font=kanji(.085), fill=AVORIO + (255,), anchor='mm')
    elif nome == 'bussola':                                                                # la rosa: la lancetta segna la prua
        for i in range(36):
            g = i * 10
            d.line([a(g, .98), a(g, .86 if i % 9 == 0 else .91)], fill=AVORIO + (255,), width=int(n * (.02 if i % 9 == 0 else .009)))
        for i, t in enumerate(unita):
            d.text(a(-90 + 90 * i, .62), t, font=kanji(.15), fill=(AVORIO if i else (228, 92, 60)) + (255,), anchor='mm')
    elif nome == 'virata':                                                                 # virata e sbandamento: tacche e pallina
        for g in (-120, -90, -60):
            d.line([a(g, .97), a(g, .76)], fill=AVORIO + (255,), width=int(n * .03))
        d.arc([c - r * .8, c - r * 1.0, c + r * .8, c + r * .56], 52, 128, fill=AVORIO + (255,), width=int(n * .1))
        d.ellipse([c - n * .042, c + r * .56 - n * .092, c + n * .042, c + r * .56 - n * .008], fill=(10, 10, 10, 255))
        d.text((c, c + r * .78), unita, font=kanji(.1), fill=AVORIO + (255,), anchor='mm')
    else:
        chiuso = corsa > 320
        passi = (len(numeri) if chiuso else len(numeri) - 1)
        for da_q, a_q, colore in archi:
            d.arc([c - r * .97, c - r * .97, c + r * .97, c + r * .97], da + corsa * da_q, da + corsa * a_q, fill=colore + (255,), width=int(n * .032))
        for i in range(passi * 5 + (0 if chiuso else 1)):
            g = da + (360 if chiuso else corsa) * i / (passi * 5)
            d.line([a(g, .93), a(g, .77 if i % 5 == 0 else .85)], fill=AVORIO + (255,), width=int(n * (.022 if i % 5 == 0 else .01)))
        for i, t in enumerate(numeri):
            d.text(a(da + (360 if chiuso else corsa) * i / passi, .58), t, font=kanji(.135 if len(numeri) < 8 else .108), fill=AVORIO + (255,), anchor='mm')
        d.text((c, c + r * .27), nome, font=kanji(.068), fill=(170, 166, 148, 255), anchor='mm')
        if unita:
            d.text((c, c - r * .28), unita, font=kanji(.068), fill=(160, 158, 142, 255), anchor='mm')
        if dove is not None:
            g = da + corsa * dove
            d.line([a(g + 180, .2), a(g, .78)], fill=(238, 234, 216, 255), width=int(n * .03))
            d.ellipse([c - n * .05, c - n * .05, c + n * .05, c + n * .05], fill=(58, 60, 58, 255))
    # il vetro: un riflesso tenue in alto a sinistra e uno più stretto in basso
    v = Image.new('L', (n, n), 0); q = ImageDraw.Draw(v)
    q.chord([n * .1, n * .1, n * .9, n * .9], 195, 285, fill=30)
    q.arc([n * .1, n * .1, n * .9, n * .9], 30, 75, fill=60, width=int(n * .018))
    bianco = Image.new('RGBA', (n, n), (255, 255, 255, 0)); bianco.putalpha(v.filter(ImageFilter.GaussianBlur(n * .014)))
    bianco.putalpha(Image.fromarray(np.minimum(np.asarray(bianco.getchannel('A')), np.asarray(im.getchannel('A')))))
    im.alpha_composite(bianco)
    return im.resize((lato, lato), Image.LANCZOS)


def posa(im, p, x, y):
    ombra(im, x, y, p.width / 2)
    im.paste(p, (round(x - p.width / 2), round(y - p.height / 2)), p)


def main():
    uscita = Path(sys.argv[1])
    usa, giap = (44, 48, 46), (60, 76, 60)
    sopra, sotto = fondo(usa, 7), fondo(giap, 8)
    for pannello, elenco in ((sopra, AMERICANO), (sotto, GIAPPONESE)):
        for nome, unita, x, y, lato, numeri, da, corsa, dove, archi in elenco:
            posa(pannello, quadrante(nome, unita, lato, numeri, da, corsa, dove, archi), x, y)
    comandi(sopra, usa, ('LIGHTS', 'ENGINE', 'GUNS', 'COWL FLAPS'), KANJI)
    comandi(sotto, giap, ('電灯', '発動機', '射撃', '燃料'), KANJI)
    tutto = Image.new('RGB', (L, A * 2)); tutto.paste(sopra, (0, 0)); tutto.paste(sotto, (0, A))
    tutto.save(uscita, quality=92, method=6)
    print(uscita, tutto.size, uscita.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    main()
