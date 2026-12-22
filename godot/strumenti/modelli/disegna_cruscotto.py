"""Il cruscotto comune degli aerei: una sola immagine 1024×1024 in mezzi/materiali/, sopra gli strumenti americani, sotto quelli giapponesi.

  python disegna_cruscotto.py /percorso/douglas_tbd_devastator.glb ../../mezzi/materiali/cruscotto_colore.webp

I quadranti americani sono quelli del TBD Devastator di helijah (CC BY 4.0), fotografati di fronte e rimessi in fila; quelli giapponesi
sono disegnati qui (tacche, numeri, lancette) con il Noto Sans JP del gioco. Metà di sopra e metà di sotto sono pannelli 2:1.
cruscotto.py li stende sugli aerei: qui si cambia il disegno, lì il posto.
"""
import math
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

QUI = Path(__file__).resolve().parents[2]
KANJI = QUI / 'interfaccia/tema/font/noto-sans-jp-700.woff2'
FITTO = 4                                                # si disegna quattro volte più grande e si rimpicciolisce
L, A = 1024, 512                                         # un pannello
PEZZI_TBD = [10, 11, 12, 14, 15, 16, 17, 19, 20, 21, 23, 26, 27]        # pannello e strumenti, «Object_<n>»

# centro x, y e mezzo lato nella foto del TBD (2048 punti per 1,04 m)
FOTO = {
    'salita': (393, 317, 77), 'velocita': (591, 288, 88), 'quota': (808, 278, 86), 'bussola': (1024, 280, 86, 98), 'virata': (1457, 279, 87),
    'giri': (1659, 323, 86), 'pressione': (1799, 485, 76), 'carrello': (266, 452, 55), 'magneti': (189, 591, 67), 'orizzonte': (1024, 633, 98),
    'aria': (1516, 610, 80), 'benzina': (610, 840, 80),
}
# chi, x, y, diametro sul pannello
AMERICANO = [
    ('pressione', 108, 104, 112), ('giri', 234, 100, 118), ('velocita', 366, 98, 124), ('bussola', 512, 104, 118), ('quota', 658, 98, 124),
    ('virata', 790, 100, 118), ('salita', 916, 104, 112),
    ('aria', 130, 240, 104), ('magneti', 252, 246, 88), ('orizzonte', 512, 252, 146), ('benzina', 776, 246, 104), ('benzina', 900, 240, 104),
    ('carrello', 402, 236, 72),
]
# nome, unità, x, y, diametro, da, a, numeri, gradi di partenza, gradi di corsa, lancetta (parte della corsa)
GIAPPONESE = [
    ('吸入圧力', 'mmHg', 108, 104, 112, ['-50', '-30', '-10', '+10', '+30', '+50'], 135, 270, .55),
    ('回転計', '×100', 234, 100, 118, ['0', '5', '10', '15', '20', '25', '30'], 135, 270, .72),
    ('速度計', 'ノット', 366, 98, 124, ['40', '80', '120', '160', '200', '240', '280', '320'], 120, 315, .55),
    ('高度計', '×100 米', 658, 98, 124, ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'], -90, 324, .22),
    ('旋回計', '', 790, 100, 118, None, 0, 0, 0), ('昇降計', '米/秒', 916, 104, 112, ['20', '10', '0', '10', '20'], 30, 300, .5),
    ('油温計', '°C', 130, 238, 92, ['0', '40', '80', '120'], 135, 270, .55), ('油圧計', 'kg', 240, 244, 92, ['0', '3', '6', '9', '12'], 135, 270, .6),
    ('羅針', '', 512, 106, 118, None, 0, 0, 0), ('水平儀', '', 512, 254, 146, None, 0, 0, 0),
    ('燃料計', '左', 790, 244, 92, ['0', '20', '40', '60'], 135, 270, .8), ('燃料計', '右', 898, 238, 92, ['0', '20', '40', '60'], 135, 270, .78),
    ('燃圧計', '', 374, 244, 84, ['0', '2', '4', '6'], 135, 270, .4), ('気温', '°C', 650, 244, 84, ['0', '3', '6', '9'], 135, 270, .66),
]
AVORIO, ROSSO, VERDE = (226, 220, 196), (176, 44, 32), (70, 128, 62)


def fotografa(originale, uscita):
    """il pannello del TBD visto di fronte, senza prospettiva e con luce uguale dappertutto (Blender)"""
    import bpy
    from mathutils import Matrix
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(originale))
    voluti = {f'Object_{n}' for n in PEZZI_TBD}
    s = bpy.context.scene
    for o in list(s.objects):
        if o.type == 'MESH' and o.name not in voluti:
            bpy.data.objects.remove(o)
    s.render.engine = 'CYCLES'; s.cycles.samples = 64; s.cycles.use_denoising = False; s.cycles.max_bounces = 2
    s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('luce'); s.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    c = bpy.data.objects.new('occhio', bpy.data.cameras.new('occhio')); s.collection.objects.link(c); s.camera = c
    c.data.type = 'ORTHO'; c.data.ortho_scale = 1.04
    # nel file il muso è verso -x di glTF: si guarda verso -x da dietro, con z di glTF che va a sinistra
    muso = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, .51), (0, 0, 0, 1)))
    c.matrix_world = muso @ Matrix.Translation((0, 0, float(-1.6 if len(sys.argv) < 4 else sys.argv[3])))
    s.render.resolution_x = 2048; s.render.resolution_y = 945; s.render.film_transparent = True
    s.render.filepath = str(uscita); bpy.ops.render.render(write_still=True)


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


def ritaglia(foto, voce, lato):
    """uno strumento dalla foto, tondo (o quadro) e a misura"""
    x, y, r = FOTO[voce][:3]
    ry = FOTO[voce][3] if len(FOTO[voce]) > 3 else r
    p = foto.crop((x - r, y - ry, x + r, y + ry)).convert('RGBA')
    m = Image.new('L', p.size, 0); d = ImageDraw.Draw(m)
    if voce in ('quota', 'bussola'):
        d.rounded_rectangle([1, 1, p.width - 2, p.height - 2], 26, fill=255)
    else:
        d.ellipse([1, 1, p.width - 2, p.height - 2], fill=255)
    p.putalpha(m)
    return p.resize((lato, round(lato * ry / r)), Image.LANCZOS)


def quadrante(nome, unita, lato, numeri, da, corsa, dove):
    """uno strumento giapponese: ghiera, fondo nero, tacche e numeri avorio, lancetta"""
    s = FITTO; n = lato * s; c = n / 2
    im = Image.new('RGBA', (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse([0, 0, n - 1, n - 1], fill=(52, 54, 52, 255)); d.ellipse([n * .02, n * .02, n * .98, n * .98], fill=(26, 27, 27, 255))
    d.ellipse([n * .065, n * .065, n * .935, n * .935], fill=(10, 11, 12, 255))
    r = n * .43
    def a(g, k):
        g = math.radians(g); return c + math.cos(g) * r * k, c + math.sin(g) * r * k
    kanji = lambda q: ImageFont.truetype(str(KANJI), max(8, int(n * q)))
    if nome == '水平儀':                                                                   # orizzonte: cielo grigio, terra nera, sagoma
        d.ellipse([c - r, c - r, c + r, c + r], fill=(92, 102, 106, 255)); d.chord([c - r, c - r, c + r, c + r], 0, 180, fill=(30, 29, 26, 255))
        d.line([(c - r, c), (c + r, c)], fill=AVORIO + (255,), width=int(n * .012))
        for g in range(-150, -29, 30):
            d.line([a(g, 1), a(g, .86)], fill=AVORIO + (255,), width=int(n * .014))
        d.line([(c - r * .6, c + n * .012), (c - r * .18, c + n * .012), (c, c + r * .16), (c + r * .18, c + n * .012), (c + r * .6, c + n * .012)], fill=(224, 158, 48, 255), width=int(n * .022), joint='curve')
        d.text((c, c + r * .62), nome, font=kanji(.09), fill=AVORIO + (255,), anchor='mm')
    elif nome == '羅針':                                                                   # bussola: la rosa vista dalla finestrella
        d.ellipse([c - r, c - r, c + r, c + r], fill=(34, 36, 35, 255))
        d.rounded_rectangle([c - r * .8, c - r * .42, c + r * .8, c + r * .3], n * .03, fill=(8, 9, 9, 255), outline=(110, 112, 104, 255), width=int(n * .012))
        for i, t in enumerate(('33', '北', '3')):
            d.text((c + (i - 1) * r * .52, c - r * .14), t, font=kanji(.15), fill=AVORIO + (255,), anchor='mm')
        for i in range(-7, 8):
            d.line([(c + i * r * .1, c + r * .26), (c + i * r * .1, c + r * (.1 if i % 5 == 0 else .17))], fill=AVORIO + (255,), width=int(n * .01))
        d.line([(c, c - r * .42), (c, c + r * .3)], fill=(200, 60, 40, 255), width=int(n * .012))
        d.text((c, c + r * .62), nome, font=kanji(.1), fill=AVORIO + (255,), anchor='mm')
    elif nome == '旋回計':                                                                 # virata e sbandamento: lancetta e pallina
        for g in (-120, -90, -60):
            d.line([a(g, .95), a(g, .74)], fill=AVORIO + (255,), width=int(n * .03))
        d.line([(c, c + r * .1), a(-90, .7)], fill=AVORIO + (255,), width=int(n * .03))
        d.arc([c - r * .8, c - r * 1.0, c + r * .8, c + r * .56], 52, 128, fill=AVORIO + (255,), width=int(n * .1))
        d.ellipse([c - n * .042, c + r * .56 - n * .092, c + n * .042, c + r * .56 - n * .008], fill=(10, 10, 10, 255))
        d.text((c, c + r * .76), nome, font=kanji(.1), fill=AVORIO + (255,), anchor='mm')
    else:
        chiuso = corsa > 320
        passi = (len(numeri) if chiuso else len(numeri) - 1)
        for i in range(passi * 5 + (0 if chiuso else 1)):
            g = da + (360 if chiuso else corsa) * i / (passi * 5)
            d.line([a(g, 1), a(g, .84 if i % 5 == 0 else .92)], fill=AVORIO + (255,), width=int(n * (.018 if i % 5 == 0 else .009)))
        for i, t in enumerate(numeri):
            d.text(a(da + (360 if chiuso else corsa) * i / passi, .66), t, font=kanji(.115 if len(numeri) < 8 else .1), fill=AVORIO + (255,), anchor='mm')
        d.text((c, c + r * .29), nome, font=kanji(.088), fill=AVORIO + (255,), anchor='mm')
        if unita:
            d.text((c, c - r * .3), unita, font=kanji(.075), fill=AVORIO + (255,), anchor='mm')
        g = da + corsa * dove
        d.line([a(g + 180, .2), a(g, .8)], fill=(238, 234, 216, 255), width=int(n * .026)); d.ellipse([c - n * .05, c - n * .05, c + n * .05, c + n * .05], fill=(58, 60, 58, 255))
    # il vetro: un riflesso tenue in alto a sinistra
    v = Image.new('L', (n, n), 0); ImageDraw.Draw(v).chord([n * .1, n * .1, n * .9, n * .9], 195, 285, fill=26)
    im.paste((255, 255, 255, 255), (0, 0), v.filter(ImageFilter.GaussianBlur(n * .02)))
    return im.resize((lato, lato), Image.LANCZOS)


def posa(im, p, x, y):
    ombra(im, x, y, p.width / 2)
    im.paste(p, (round(x - p.width / 2), round(y - p.height / 2)), p)


def main():
    originale, uscita = Path(sys.argv[1]), Path(sys.argv[2])
    if originale.suffix == '.png':
        foto = Image.open(originale)
    else:
        with tempfile.TemporaryDirectory() as t:
            fotografa(originale, Path(t) / 'tbd.png'); foto = Image.open(Path(t) / 'tbd.png'); foto.load()
    usa, giap = (58, 62, 60), (72, 88, 70)
    sopra, sotto = fondo(usa, 7), fondo(giap, 8)
    for voce, x, y, lato in AMERICANO:
        posa(sopra, ritaglia(foto, voce, lato), x, y)
    for nome, unita, x, y, lato, numeri, da, corsa, dove in GIAPPONESE:
        posa(sotto, quadrante(nome, unita, lato, numeri, da, corsa, dove), x, y)
    comandi(sopra, usa, ('LIGHTS', 'ENGINE', 'GUNS', 'COWL FLAPS'), KANJI)
    comandi(sotto, giap, ('電灯', '発動機', '射撃', '燃料'), KANJI)
    tutto = Image.new('RGB', (L, A * 2)); tutto.paste(sopra, (0, 0)); tutto.paste(sotto, (0, A))
    tutto.save(uscita, quality=88, method=6)
    print(uscita, tutto.size, uscita.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    main()
