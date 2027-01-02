"""Le tre immagini degli interni (una serie per nazione): colore (sRGB), normali (OpenGL) e orm, 2048 punti.
  python3 disegna_interni.py usa <cartella>          Tutto disegnato qui, nessuna immagine presa da altri.
L'atlante è quello di REG in interni.py."""
import math
import random
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

L = 2048
CASO = random.Random(1942)
FONT = '/System/Library/Fonts/Supplemental/DIN Condensed Bold.ttf'
TINTE = {
    'usa': dict(verde=(86, 94, 58), tela=(134, 118, 80), cinghia=(112, 106, 70), pelle=(82, 50, 31), legno=(46, 44, 34), allum=(158, 160, 154)),
    'giappone': dict(verde=(104, 112, 92), tela=(128, 112, 82), cinghia=(146, 132, 98), pelle=(70, 42, 28), legno=(72, 78, 64), allum=(150, 154, 150)),
}
NAZIONE, USCITA = sys.argv[1], sys.argv[2]
T = TINTE[NAZIONE]

col = Image.new('RGB', (L, L), (60, 60, 60))
alt = Image.new('L', (L, L), 128)          # altezza
ruv = Image.new('L', (L, L), 170)
met = Image.new('L', (L, L), 0)


def rumore(w, h, passo, forza, seme):
    r = random.Random(seme)
    p = Image.frombytes('L', (max(2, w // passo), max(2, h // passo)), bytes(r.getrandbits(8) for _ in range(max(2, w // passo) * max(2, h // passo))))
    p = p.resize((w, h), Image.BICUBIC)
    return p.point(lambda v: int(128 + (v - 128) * forza))


def chiazza(base, passo, forza, seme):
    """colore di base con chiazze morbide più chiare e più scure"""
    w, h = base.size
    n = ImageChops.add(rumore(w, h, passo, forza, seme), rumore(w, h, max(1, passo // 8), forza * 0.6, seme + 1), 1.0, -128)
    return Image.merge('RGB', [ImageChops.add(c, n, 1.0, -128) for c in base.split()])


def zona(x, y, w, h, tinta, r, m, passo=64, forza=0.12, grana=0.10, gpasso=2):
    c = chiazza(Image.new('RGB', (w, h), tinta), passo, forza, x * 7 + y + w)
    col.paste(c, (x, y))
    ruv.paste(ImageChops.add(Image.new('L', (w, h), r), rumore(w, h, passo // 2 or 1, 0.25, x + y * 3 + 1), 1.0, -128), (x, y))
    met.paste(m, (x, y, x + w, y + h))
    if grana:
        alt.paste(rumore(w, h, gpasso, grana, x * 5 + y * 11 + 3), (x, y))


dc, da = ImageDraw.Draw(col), ImageDraw.Draw(alt)


def graffi(x, y, w, h, n, tinta, lungo=26):
    for _ in range(n):
        a, b = x + CASO.random() * w, y + CASO.random() * h
        g, l = CASO.random() * math.pi, 3 + CASO.random() ** 2 * lungo
        dc.line([(a, b), (min(x + w - 1, max(x, a + math.cos(g) * l)), min(y + h - 1, max(y, b + math.sin(g) * l)))], fill=tinta, width=1)


def scheggia(x, y, w, h, n, tinta, metallo=True):
    for _ in range(n):
        a, b, r = x + CASO.random() * (w - 8), y + CASO.random() * (h - 8), 1 + CASO.random() ** 3 * 4
        punti = [(a + r * math.cos(k) * (0.5 + CASO.random()), b + r * math.sin(k) * (0.5 + CASO.random())) for k in (0, 1.3, 2.5, 3.9, 5.1)]
        dc.polygon(punti, fill=tinta)
        if metallo:
            ImageDraw.Draw(met).polygon(punti, fill=220)
            ImageDraw.Draw(ruv).polygon(punti, fill=100)


def ribattino(x, y, r=4.2, tinta=None):
    da.ellipse([x - r, y - r, x + r, y + r], fill=186)
    da.ellipse([x - r * 0.45, y - r * 0.45, x + r * 0.45, y + r * 0.45], fill=205)
    dc.ellipse([x - r, y - r, x + r, y + r], outline=tinta or tuple(int(c * 0.78) for c in T['verde']))


def cucitura(x0, x1, y, passo=11, filo=(190, 178, 140)):
    for x in range(x0, x1, passo):
        dc.line([(x, y), (x + passo * 0.6, y)], fill=filo, width=3)
        da.line([(x, y), (x + passo * 0.6, y)], fill=150, width=3)
    da.line([(x0, y + 4), (x1, y + 4)], fill=112, width=2)


# ---- lamiera verniciata: giunti, file di ribattini, scrostature
zona(0, 0, 1024, 1024, T['verde'], 150, 0, passo=96, forza=0.14, grana=0.07)
for x in range(75, 1024, 150):
    da.line([(x, 0), (x, 1023)], fill=84, width=3)
    dc.line([(x, 0), (x, 1023)], fill=tuple(int(c * 0.72) for c in T['verde']), width=2)
    for y in range(12, 1024, 34):
        ribattino(x + 11, y)
for y in (22, 238, 420, 640, 880):
    da.line([(0, y), (1023, y)], fill=92, width=2)
    for x in range(14, 1024, 38):
        ribattino(x, y + 11)
graffi(0, 0, 1024, 1024, 500, tuple(min(255, int(c * 1.35)) for c in T['verde']))
scheggia(0, 0, 1024, 1024, 220, (150, 152, 146))

# ---- nero raggrinzito
zona(1024, 0, 512, 512, (27, 27, 28), 140, 0, forza=0.07, grana=0.16, gpasso=3)
graffi(1024, 0, 512, 512, 140, (78, 78, 78), 14)
scheggia(1024, 0, 512, 512, 60, (122, 124, 120))

# ---- alluminio spazzolato
zona(1536, 0, 512, 512, T['allum'], 96, 235, passo=48, forza=0.16, grana=0.05)
for _ in range(2600):
    a, b = 1536 + CASO.random() * 470, CASO.random() * 511
    v = int(CASO.uniform(-22, 22))
    dc.line([(a, b), (a + CASO.uniform(8, 40), b)], fill=tuple(c + v for c in T['allum']), width=1)
graffi(1536, 0, 512, 512, 90, (98, 100, 98))

# ---- cuoio: grana a chicchi e pieghe
zona(1024, 512, 512, 512, T['pelle'], 138, 0, passo=40, forza=0.09, grana=0.22, gpasso=5)
for _ in range(1500):
    a, b, r = 1024 + CASO.random() * 500, 512 + CASO.random() * 500, 2 + CASO.random() * 5
    da.ellipse([a, b, a + r, b + r], outline=104)
for _ in range(70):
    a, b = 1040 + CASO.random() * 440, 530 + CASO.random() * 470
    punti = [(a, b)]
    for _ in range(5):
        a += CASO.uniform(4, 16)
        b += CASO.uniform(-6, 6)
        punti.append((min(a, 1535), b))
    da.line(punti, fill=92, width=2)
    dc.line(punti, fill=tuple(int(c * 0.78) for c in T['pelle']), width=1)
graffi(1024, 512, 512, 512, 200, tuple(min(255, int(c * 1.45)) for c in T['pelle']), 14)


# ---- tela e cinghie: trama a fili
def trama(x, y, w, h, passo, forza):
    m = Image.new('L', (passo * 2, passo * 2), 128)
    d = ImageDraw.Draw(m)
    d.rectangle([0, 0, passo - 1, passo - 1], fill=int(128 + forza))
    d.rectangle([passo, passo, passo * 2 - 1, passo * 2 - 1], fill=int(128 + forza))
    t = Image.new('L', (w, h))
    for i in range(0, w, passo * 2):
        for j in range(0, h, passo * 2):
            t.paste(m, (i, j))
    alt.paste(t.filter(ImageFilter.GaussianBlur(passo * 0.35)), (x, y))
    pezzo = col.crop((x, y, x + w, y + h))
    sh = t.point(lambda v: int(128 + (v - 128) * 0.28))
    col.paste(Image.merge('RGB', [ImageChops.add(c, sh, 1.0, -134) for c in pezzo.split()]), (x, y))


zona(1536, 512, 512, 512, T['tela'], 225, 0, passo=56, forza=0.08, grana=0)
trama(1536, 512, 512, 512, 4, 55)
graffi(1536, 512, 512, 512, 120, tuple(int(c * 0.8) for c in T['tela']), 10)
zona(0, 1024, 1024, 128, T['cinghia'], 225, 0, passo=40, forza=0.16, grana=0)
trama(0, 1024, 1024, 128, 4, 55)
for y in (1040, 1135):
    cucitura(0, 1012, y)
for y in (1024, 1148):
    dc.rectangle([0, y, 1023, y + 3], fill=tuple(int(c * 0.6) for c in T['cinghia']))

# ---- gomma rigata, vernici piene
zona(0, 1152, 256, 256, (24, 23, 22), 215, 0, forza=0.08, grana=0.16)
for y in range(1160, 1408, 18):
    da.line([(0, y), (255, y)], fill=170, width=7)
for x, y, t in ((256, 1152, (150, 34, 24)), (384, 1152, (196, 158, 30)), (512, 1152, (205, 200, 184))):
    zona(x, y, 128, 128, t, 120, 0, passo=24, forza=0.10, grana=0.06)
    scheggia(x, y, 128, 128, 10, (120, 120, 112))

# ---- pavimento: compensato verniciato, consumato dove si appoggia
zona(0, 1408, 1024, 640, T['legno'], 185, 0, passo=72, forza=0.22, grana=0.12, gpasso=3)
for _ in range(240):
    a, b = CASO.random() * 900, 1410 + CASO.random() * 634
    dc.line([(a, b), (a + CASO.uniform(20, 120), b + CASO.uniform(-2, 2))], fill=tuple(int(c * CASO.uniform(1.15, 1.6)) for c in T['legno']), width=1)
for x in (10, 340, 680, 1012):
    da.line([(x, 1408), (x, 2047)], fill=70, width=4)
    dc.line([(x, 1408), (x, 2047)], fill=(16, 15, 12), width=2)
    for y in range(1428, 2048, 88):
        da.ellipse([x + 7, y, x + 19, y + 12], fill=190)
        da.line([(x + 9, y + 6), (x + 17, y + 6)], fill=90, width=2)
        dc.ellipse([x + 7, y, x + 19, y + 12], fill=(104, 102, 92))
scheggia(0, 1408, 1024, 640, 160, (116, 92, 60), False)


# ---- i quadretti: disegnati nelle proporzioni del pezzo vero, poi stesi nel riquadro quadrato
def scritta(d, x, y, testo, alto, tinta=(222, 218, 196)):
    f = ImageFont.truetype(FONT, alto)
    d.text((x, y), testo, font=f, fill=tinta, anchor='mm')


def quadro(px, py, larghezza, disegna):
    w, h = larghezza, 512
    c = Image.new('RGB', (w, h), (25, 26, 26))
    a = Image.new('L', (w, h), 128)
    dcc, daa = ImageDraw.Draw(c), ImageDraw.Draw(a)
    daa.rectangle([6, 6, w - 7, h - 7], outline=170, width=5)
    for x, y in ((20, 20), (w - 20, 20), (20, h - 20), (w - 20, h - 20)):
        dcc.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(132, 132, 124))
        dcc.line([(x - 5, y), (x + 5, y)], fill=(50, 50, 48), width=2)
        daa.ellipse([x - 7, y - 7, x + 7, y + 7], fill=190)
    disegna(dcc, daa, w, h)
    col.paste(chiazza(c.resize((512, 512), Image.LANCZOS), 64, 0.06, px + py), (px, py))
    alt.paste(a.resize((512, 512), Image.LANCZOS), (px, py))
    ruv.paste(120, (px, py, px + 512, py + 512))
    met.paste(0, (px, py, px + 512, py + 512))


def interruttori(d, a, w, h):
    scritta(d, w / 2, 34, 'ELECTRICAL', 30)
    for i, nome in enumerate(['BATT', 'GEN', 'GUN HTR', 'PITOT', 'BOOST', 'LIGHTS']):
        y = 86 + i * 72
        for x, s in ((w * 0.28, 'ON'), (w * 0.72, 'OFF')):
            d.ellipse([x - 17, y - 17, x + 17, y + 17], fill=(120, 122, 116), outline=(60, 60, 58), width=3)
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(190, 190, 180))
            a.ellipse([x - 17, y - 17, x + 17, y + 17], fill=180)
        scritta(d, w / 2, y + 30, nome, 24)


def radio_comandi(d, a, w, h):
    scritta(d, w / 2, 36, 'RADIO CONTROL', 30)
    for i, nome in enumerate(['OFF', 'A', 'B', 'C', 'D']):
        y = 90 + i * 66
        d.rectangle([24, y - 24, 98, y + 24], outline=(150, 148, 130), width=3)
        a.rectangle([24, y - 24, 98, y + 24], fill=150)
        scritta(d, 61, y, nome, 34)
        d.ellipse([w - 110, y - 22, w - 66, y + 22], fill=(52, 52, 50), outline=(120, 120, 112), width=4)
        a.ellipse([w - 110, y - 22, w - 66, y + 22], fill=176)
    d.rectangle([24, h - 92, w - 24, h - 36], fill=(196, 188, 158))
    scritta(d, w / 2, h - 64, 'VHF SCR-522', 28, (30, 28, 24))


def quadrante(d, a, x, y, r, angolo, nome):
    d.ellipse([x - r - 8, y - r - 8, x + r + 8, y + r + 8], fill=(86, 88, 84))
    a.ellipse([x - r - 8, y - r - 8, x + r + 8, y + r + 8], fill=186)
    d.ellipse([x - r, y - r, x + r, y + r], fill=(12, 12, 13))
    a.ellipse([x - r, y - r, x + r, y + r], fill=104)
    for k in range(36):
        g = math.radians(k * 10)
        r0 = r * (0.74 if k % 3 == 0 else 0.84)
        d.line([(x + r0 * math.cos(g), y + r0 * math.sin(g)), (x + r * 0.94 * math.cos(g), y + r * 0.94 * math.sin(g))], fill=(208, 206, 190), width=3 if k % 3 == 0 else 2)
    g = math.radians(angolo)
    d.line([(x - r * 0.18 * math.cos(g), y - r * 0.18 * math.sin(g)), (x + r * 0.72 * math.cos(g), y + r * 0.72 * math.sin(g))], fill=(232, 228, 210), width=6)
    d.ellipse([x - 8, y - 8, x + 8, y + 8], fill=(150, 150, 140))
    scritta(d, x, y + r * 0.42, nome, int(r * 0.28))


def radio(d, a, w, h):
    scritta(d, w / 2, 40, 'BC-625-A TRANSMITTER', 34)
    quadrante(d, a, w * 0.22, h * 0.40, 74, 215, 'METER')
    for i, x in enumerate((0.50, 0.66, 0.82)):
        cx, cy = w * x, h * 0.38
        d.ellipse([cx - 40, cy - 40, cx + 40, cy + 40], fill=(48, 48, 46), outline=(130, 130, 120), width=4)
        d.line([(cx, cy), (cx + 30 * math.cos(i * 2), cy + 30 * math.sin(i * 2))], fill=(225, 220, 200), width=6)
        a.ellipse([cx - 40, cy - 40, cx + 40, cy + 40], fill=192)
    for i in range(6):
        cx = w * 0.12 + i * w * 0.15
        d.rectangle([cx - 26, h * 0.70, cx + 26, h * 0.70 + 60], fill=(16, 16, 16), outline=(110, 110, 100), width=3)
        a.rectangle([cx - 26, h * 0.70, cx + 26, h * 0.70 + 60], fill=96)
    d.rectangle([w * 0.2, h - 74, w * 0.8, h - 32], fill=(196, 188, 158))
    scritta(d, w / 2, h - 52, 'SIGNAL CORPS U.S. ARMY', 26, (30, 28, 24))


def strumenti(d, a, w, h):
    quadrante(d, a, w / 2, h * 0.27, w * 0.30, 140, 'OXYGEN PSI')
    quadrante(d, a, w / 2, h * 0.73, w * 0.30, 300, 'HYDRAULIC')


quadro(1024, 1024, 205, interruttori)
quadro(1536, 1024, 290, radio_comandi)
quadro(1024, 1536, 720, radio)
quadro(1536, 1536, 440, strumenti)

# ---- normali (OpenGL: verde verso l'alto dell'immagine) dall'altezza
sf = alt.filter(ImageFilter.GaussianBlur(0.8))
dx = sf.filter(ImageFilter.Kernel((3, 3), [1, 0, -1, 2, 0, -2, 1, 0, -1], scale=2.2, offset=128))
dy = sf.filter(ImageFilter.Kernel((3, 3), [1, 2, 1, 0, 0, 0, -1, -2, -1], scale=2.2, offset=128))
# la direzione dei filtri si prova su una rampa: x verso destra deve dare rosso < 128, e in basso più alto verde > 128
prova = Image.linear_gradient('L')
assert prova.rotate(90).filter(ImageFilter.Kernel((3, 3), [1, 0, -1, 2, 0, -2, 1, 0, -1], scale=2.2, offset=128)).getpixel((128, 128)) < 128
assert prova.filter(ImageFilter.Kernel((3, 3), [1, 2, 1, 0, 0, 0, -1, -2, -1], scale=2.2, offset=128)).getpixel((128, 128)) > 128
Image.merge('RGB', [dx, dy, Image.new('L', (L, L), 255)]).save(f'{USCITA}/interni_{NAZIONE}_normali.webp', quality=88, method=6)
# orm: ombra solo nelle fessure
fessure = ImageChops.subtract(alt.filter(ImageFilter.GaussianBlur(6)), alt)
occ = fessure.point(lambda v: max(150, 255 - v * 3))
Image.merge('RGB', [occ, ruv, met]).save(f'{USCITA}/interni_{NAZIONE}_orm.webp', quality=86, method=6)
col.save(f'{USCITA}/interni_{NAZIONE}_colore.webp', quality=86, method=6)
print('fatto', NAZIONE)
