#!/usr/bin/env python3
# Aurora Squadron: Pacific 1942 — i quadranti degli strumenti delle cabine (7/12), disegnati qui: nessuna foto di altri.
# Ogni quadrante è un'immagine quadrata (fondo nero, segni color crema, lancette bianche, archi verdi e rossi come quelli
# dipinti sui vetri) che strumenti/cabine/cabina.py mette sul cruscotto. Si disegna quattro volte più grande e si riduce:
# i bordi restano morbidi anche da piccoli.
#   python3 -I quadranti.py CARTELLA      scrive un PNG per quadrante e un foglio di prova (foglio.png)
import math, os, sys
from PIL import Image, ImageDraw, ImageFont

N, S = 320, 4            # lato finale e ingrandimento del disegno
L = N * S
NERO, CREMA, BIANCO = (10, 10, 11), (226, 220, 196), (240, 238, 228)
VERDE, ROSSO, GIALLO, AZZURRO = (70, 150, 70), (196, 44, 36), (222, 186, 44), (70, 120, 170)
FONT = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'
# Per le scritte giapponesi dei bombardieri (G4M): il primo carattere che si trova tra questi (Noto Sans CJK JP, OFL, o IPAGothic).
# Nell'immagine finita restano solo i pixel; se nessuno c'è, le scritte giapponesi si saltano (vedi giapponese()).
FONT_JP_PROVE = ('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc', '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc',
                 '/usr/share/fonts/truetype/noto/NotoSansCJK-Bold.ttc', '/usr/share/fonts/truetype/noto/NotoSansCJK-Regular.ttc',
                 os.environ.get('FONT_GIAPPONESE', ''),
                 '/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf', '/usr/share/fonts/truetype/fonts-japanese-gothic.ttf')
FONT_JP = next((f for f in FONT_JP_PROVE if f and os.path.exists(f)), None)


def carattere(px):
    return ImageFont.truetype(FONT, max(6, int(px * S)))


def punto(a, r, c=(0.5, 0.5)):
    """Il punto a raggio r (frazione del lato) e angolo a (gradi, in senso orario dall'alto)."""
    t = math.radians(a)
    return ((c[0] + r * math.sin(t)) * L, (c[1] - r * math.cos(t)) * L)


def scritta(d, testo, a, r, px, col=CREMA, c=(0.5, 0.5)):
    x, y = punto(a, r, c)
    d.text((x, y), testo, font=carattere(px), fill=col, anchor='mm')


def tacca(d, a, r0, r1, larga, col=CREMA, c=(0.5, 0.5)):
    d.line([punto(a, r0, c), punto(a, r1, c)], fill=col, width=max(1, int(larga * S)))


def arco(d, a0, a1, r, larga, col, c=(0.5, 0.5)):
    box = [(c[0] - r) * L, (c[1] - r) * L, (c[0] + r) * L, (c[1] + r) * L]
    d.arc(box, a0 - 90, a1 - 90, fill=col, width=max(1, int(larga * S)))


def lancetta(d, a, lunga, larga=5, coda=0.08, col=BIANCO, c=(0.5, 0.5), punta=True):
    t = math.radians(a)
    dx, dy = math.sin(t), -math.cos(t)
    nx, ny = -dy, dx
    cx, cy = c[0] * L, c[1] * L
    w = larga * S / 2
    p = [(cx - dx * coda * L + nx * w, cy - dy * coda * L + ny * w),
         (cx + dx * lunga * L * (0.86 if punta else 1) + nx * w, cy + dy * lunga * L * (0.86 if punta else 1) + ny * w),
         (cx + dx * lunga * L, cy + dy * lunga * L),
         (cx + dx * lunga * L * (0.86 if punta else 1) - nx * w, cy + dy * lunga * L * (0.86 if punta else 1) - ny * w),
         (cx - dx * coda * L - nx * w, cy - dy * coda * L - ny * w)]
    d.polygon(p, fill=col)


def perno(d, r=0.035, col=(34, 34, 36), c=(0.5, 0.5)):
    d.ellipse([(c[0] - r) * L, (c[1] - r) * L, (c[0] + r) * L, (c[1] + r) * L], fill=col, outline=(70, 70, 72), width=S)


def base():
    im = Image.new('RGB', (L, L), NERO)
    return im, ImageDraw.Draw(im)


def fine(im):
    return im.resize((N, N), Image.LANCZOS)


def scala(titolo, sotto, lo, hi, a0, a1, grande, piccolo, numeri, valore, archi=(), div=1, rossa=None, fmt='{:g}',
          px=0.062, r_num=0.30, titolo_y=0.30):
    """Lo strumento a scala rotonda: da lo a hi tra gli angoli a0 e a1; tacche ogni `piccolo`, grandi ogni `grande`,
    numeri ogni `numeri` (divisi per div). archi: (da, a, colore) sul bordo. rossa: la tacca rossa del limite."""
    im, d = base()
    ang = lambda v: a0 + (v - lo) / (hi - lo) * (a1 - a0)
    for da, a, col in archi:
        arco(d, ang(da), ang(a), 0.455, 7, col)
    n = int(round((hi - lo) / piccolo))
    for i in range(n + 1):
        v = lo + i * piccolo
        g = abs(v / grande - round(v / grande)) < 1e-6
        tacca(d, ang(v), 0.37 if g else 0.40, 0.44, 3.2 if g else 1.6)
    n = int(round((hi - lo) / numeri))
    for i in range(n + 1):
        v = lo + i * numeri
        scritta(d, fmt.format(v / div), ang(v), r_num, px * N)
    if rossa is not None:
        tacca(d, ang(rossa), 0.34, 0.455, 4, ROSSO)
    if titolo:
        d.text((L / 2, L * titolo_y), titolo, font=carattere(0.05 * N), fill=CREMA, anchor='mm')
    if sotto:
        d.text((L / 2, L * 0.69), sotto, font=carattere(0.042 * N), fill=CREMA, anchor='mm')
    lancetta(d, ang(valore), 0.36)
    perno(d)
    return fine(im)


def giapponese(im, titolo, sotto=None, y_titolo=0.30, y_sotto=0.69):
    """Scrive sopra un quadrante già disegnato (senza titolo) la scritta giapponese al posto di quella inglese: titolo in alto, e
    sotto l'unità. Se non c'è un carattere giapponese sul computer la lascia com'è."""
    if not FONT_JP:
        return im
    d = ImageDraw.Draw(im)
    d.text((N / 2, N * y_titolo), titolo, font=ImageFont.truetype(FONT_JP, int(0.062 * N)), fill=CREMA, anchor='mm')
    if sotto:
        d.text((N / 2, N * y_sotto), sotto, font=ImageFont.truetype(FONT_JP, int(0.046 * N)), fill=CREMA, anchor='mm')
    return im


def altimetro(quota=4200):
    im, d = base()
    for i in range(50):
        tacca(d, i * 7.2, 0.37 if i % 5 == 0 else 0.405, 0.44, 3.2 if i % 5 == 0 else 1.5)
    for i in range(10):
        scritta(d, str(i), i * 36, 0.30, 0.085 * N)
    d.text((L / 2, L * 0.33), 'ALT', font=carattere(0.05 * N), fill=CREMA, anchor='mm')
    # la finestrella della pressione
    d.rectangle([L * 0.63, L * 0.455, L * 0.80, L * 0.545], fill=(30, 30, 30), outline=CREMA, width=S)
    d.text((L * 0.715, L * 0.5), '29.9', font=carattere(0.045 * N), fill=CREMA, anchor='mm')
    lancetta(d, quota / 10000 * 36, 0.17, 9, 0.0)                 # decine di migliaia
    lancetta(d, quota / 1000 * 36, 0.25, 7, 0.03)                 # migliaia
    lancetta(d, (quota % 1000) / 1000 * 360, 0.38, 4, 0.08)       # centinaia
    perno(d)
    return fine(im)


def orizzonte(rollio=-6, beccheggio=0.02):
    """L'orizzonte artificiale degli anni '40: quadrante nero, la barra bianca dell'orizzonte, l'aeroplanino fisso."""
    im, d = base()
    t = math.radians(rollio)
    cx, cy = L / 2, L * (0.5 + beccheggio)
    dx, dy = math.cos(t) * L * 0.6, math.sin(t) * L * 0.6
    cielo = Image.new('RGB', (L, L), (22, 40, 58))
    m = Image.new('L', (L, L), 0)
    ImageDraw.Draw(m).polygon([(cx - dx, cy - dy), (cx + dx, cy + dy), (cx + dx, cy + dy - L), (cx - dx, cy - dy - L)], fill=255)
    im.paste(cielo, (0, 0), m)
    d.line([(cx - dx, cy - dy), (cx + dx, cy + dy)], fill=BIANCO, width=5 * S)
    for a in (-60, -30, -20, -10, 0, 10, 20, 30, 60):
        tacca(d, a + rollio, 0.38 if a % 30 == 0 else 0.41, 0.45, 3.5 if a % 30 == 0 else 2)
    d.polygon([punto(0, 0.36), punto(-5, 0.30), punto(5, 0.30)], fill=GIALLO)
    # l'aeroplanino
    d.line([(L * 0.24, L * 0.5), (L * 0.42, L * 0.5)], fill=GIALLO, width=6 * S)
    d.line([(L * 0.58, L * 0.5), (L * 0.76, L * 0.5)], fill=GIALLO, width=6 * S)
    d.ellipse([L * 0.475, L * 0.475, L * 0.525, L * 0.525], fill=GIALLO)
    # il pomello in basso
    d.rectangle([L * 0.40, L * 0.86, L * 0.60, L * 1.0], fill=NERO)
    return fine(im)


def girodirezionale(prua=225):
    """La girobussola: una finestra con la striscia dei gradi che scorre dietro la linea di fede."""
    im, d = base()
    d.rectangle([L * 0.12, L * 0.34, L * 0.88, L * 0.62], fill=(24, 24, 24), outline=(90, 90, 86), width=2 * S)
    for k in range(-4, 5):
        v = (prua + k * 5) % 360
        x = L * (0.5 + k * 0.085)
        alta = v % 10 == 0
        d.line([(x, L * 0.36), (x, L * (0.43 if alta else 0.40))], fill=CREMA, width=(3 if alta else 2) * S)
        if v % 30 == 0:
            d.text((x, L * 0.52), {0: 'N', 90: 'E', 180: 'S', 270: 'W'}.get(v, str(v // 10)), font=carattere(0.085 * N), fill=CREMA, anchor='mm')
    d.line([(L * 0.5, L * 0.30), (L * 0.5, L * 0.66)], fill=GIALLO, width=2 * S)
    d.text((L / 2, L * 0.22), 'DIRECTIONAL GYRO', font=carattere(0.042 * N), fill=CREMA, anchor='mm')
    d.ellipse([L * 0.43, L * 0.76, L * 0.57, L * 0.90], fill=(30, 30, 31), outline=(80, 80, 80), width=S)
    return fine(im)


def virata():
    """Virata e sbandamento: la lancetta in alto, sotto il tubo curvo con la pallina."""
    im, d = base()
    for a in (-30, 0, 30):
        d.polygon([punto(a - 4, 0.42), punto(a + 4, 0.42), punto(a + 4, 0.30), punto(a - 4, 0.30)], fill=CREMA)
    lancetta(d, 8, 0.36, 9, 0.0, c=(0.5, 0.56))
    c = (0.5, 0.02)
    arco(d, 160, 200, 0.66, 30, (200, 196, 176), c)
    arco(d, 161, 199, 0.66, 24, (26, 26, 24), c)
    x, y = punto(183, 0.66, c)
    d.ellipse([x - 11 * S, y - 11 * S, x + 11 * S, y + 11 * S], fill=(16, 16, 16), outline=(60, 60, 60))
    for a in (176.5, 183.5):
        tacca(d, a, 0.625, 0.695, 2, BIANCO, c)
    d.text((L / 2, L * 0.86), 'TURN & BANK', font=carattere(0.042 * N), fill=CREMA, anchor='mm')
    return fine(im)


def orologio(ore=10, minuti=9):
    im, d = base()
    for i in range(60):
        tacca(d, i * 6, 0.39 if i % 5 == 0 else 0.42, 0.45, 3 if i % 5 == 0 else 1.4)
    for i in range(1, 13):
        scritta(d, str(i), i * 30, 0.31, 0.075 * N)
    lancetta(d, (ore + minuti / 60) * 30, 0.22, 8, 0.03)
    lancetta(d, minuti * 6, 0.36, 5, 0.05)
    lancetta(d, 222, 0.38, 2, 0.1, col=CREMA, punta=False)
    perno(d, 0.03)
    return fine(im)


def tripla(valori=(70, 75, 17)):
    """Lo strumento triplo del motore: temperatura dell'olio in alto, pressione dell'olio e della benzina sotto."""
    im, d = base()
    def mezza(c, a0, a1, lo, hi, passo, numeri, v, nome, r=0.36, np=0.05):
        ang = lambda x: a0 + (x - lo) / (hi - lo) * (a1 - a0)
        n = int(round((hi - lo) / passo))
        for i in range(n + 1):
            x = lo + i * passo
            g = abs(x / numeri - round(x / numeri)) < 1e-6
            tacca(d, ang(x), r * (0.80 if g else 0.88), r, 3 if g else 1.5, c=c)
            if g:
                scritta(d, '{:g}'.format(x), ang(x), r * 0.62, np * N, c=c)
        lancetta(d, ang(v), r * 0.9, 4, 0.0, c=c)
        perno(d, 0.02, c=c)
        return ang
    mezza((0.5, 0.52), -70, 70, 0, 100, 10, 50, valori[0], 'TEMP', r=0.42, np=0.055)
    d.text((L / 2, L * 0.34), 'OIL °C', font=carattere(0.04 * N), fill=CREMA, anchor='mm')
    mezza((0.30, 0.60), 200, 340, 0, 200, 25, 100, valori[1], 'OIL', r=0.26, np=0.042)
    mezza((0.70, 0.60), 20, 160, 0, 25, 5, 10, valori[2], 'FUEL', r=0.26, np=0.042)
    d.text((L * 0.30, L * 0.86), 'OIL', font=carattere(0.04 * N), fill=CREMA, anchor='mm')
    d.text((L * 0.70, L * 0.86), 'FUEL', font=carattere(0.04 * N), fill=CREMA, anchor='mm')
    arco(d, 50, 70, 0.455, 6, ROSSO)
    arco(d, -10, 40, 0.455, 6, VERDE)
    return fine(im)


def doppia(titolo, sotto, lo, hi, a0, a1, grande, piccolo, numeri, v1, v2, archi=(), div=1, rossa=None):
    """Due lancette sullo stesso quadrante (i due motori del P-38): L e R."""
    im = scala(titolo, sotto, lo, hi, a0, a1, grande, piccolo, numeri, v1, archi, div, rossa).resize((L, L), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    ang = lambda v: a0 + (v - lo) / (hi - lo) * (a1 - a0)
    lancetta(d, ang(v2), 0.33, 5)
    for v, t in ((v1, 'L'), (v2, 'R')):
        x, y = punto(ang(v), 0.20)
        d.ellipse([x - 9 * S, y - 9 * S, x + 9 * S, y + 9 * S], fill=NERO)
        d.text((x, y), t, font=carattere(0.05 * N), fill=BIANCO, anchor='mm')
    perno(d)
    return fine(im)


def bussola(prua=225):
    """La bussola a distanza: la rosa intera e la lancetta doppia."""
    im, d = base()
    for i in range(72):
        tacca(d, i * 5, 0.39 if i % 2 == 0 else 0.415, 0.445, 2.6 if i % 6 == 0 else 1.4)
    for i in range(12):
        v = i * 30
        scritta(d, {0: 'N', 90: 'E', 180: 'S', 270: 'W'}.get(v, str(v // 10)), v, 0.31, (0.085 if v % 90 == 0 else 0.062) * N)
    lancetta(d, prua, 0.36, 8, 0.0)
    lancetta(d, prua + 180, 0.26, 3, 0.0, punta=False)
    perno(d)
    return fine(im)


def carburante(titolo='FUEL', v=0.7):
    im, d = base()
    ang = lambda x: -120 + x * 240
    for i in range(9):
        tacca(d, ang(i / 8), 0.36 if i % 2 == 0 else 0.40, 0.44, 3.2 if i % 2 == 0 else 1.6)
    for x, t in ((0, 'E'), (0.25, '¼'), (0.5, '½'), (0.75, '¾'), (1, 'F')):
        scritta(d, t, ang(x), 0.28, 0.075 * N)
    arco(d, ang(0), ang(0.12), 0.455, 7, ROSSO)
    d.text((L / 2, L * 0.70), titolo, font=carattere(0.05 * N), fill=CREMA, anchor='mm')
    d.text((L / 2, L * 0.79), 'GALLONS', font=carattere(0.036 * N), fill=CREMA, anchor='mm')
    lancetta(d, ang(v), 0.36)
    perno(d)
    return fine(im)


def ossigeno():
    """Il «blinker» dell'ossigeno: le due palpebre che si aprono a ogni respiro."""
    im, d = base()
    d.rounded_rectangle([L * 0.2, L * 0.34, L * 0.8, L * 0.66], radius=L * 0.16, fill=(30, 30, 30), outline=CREMA, width=2 * S)
    d.pieslice([L * 0.24, L * 0.36, L * 0.52, L * 0.64], 100, 260, fill=BIANCO)
    d.pieslice([L * 0.48, L * 0.36, L * 0.76, L * 0.64], -80, 80, fill=BIANCO)
    d.text((L / 2, L * 0.22), 'OXYGEN', font=carattere(0.055 * N), fill=CREMA, anchor='mm')
    d.text((L / 2, L * 0.78), 'FLOW', font=carattere(0.055 * N), fill=CREMA, anchor='mm')
    return fine(im)


def tutti():
    q = {}
    q['velocita'] = scala('AIR SPEED', 'MPH', 0, 700, 0, 335, 100, 10, 100, 310, archi=((0, 505, None),)[:0], rossa=505, px=0.058)
    q['altimetro'] = altimetro(4900)
    q['giro'] = girodirezionale(225)
    q['orizzonte'] = orizzonte(-5, 0.015)
    q['virata'] = virata()
    q['salita'] = scala('CLIMB', '1000 FT/MIN', -6, 6, -260, 80, 1, 0.5, 2, 0.6, fmt='{:.0f}', px=0.07, titolo_y=0.36)
    q['pressione'] = scala('MANIFOLD', 'IN. HG', 10, 75, -140, 140, 5, 1, 10, 46, archi=((26, 46, VERDE), (61, 61.6, ROSSO)), rossa=61)
    q['giri'] = scala('R.P.M.', 'x100', 0, 45, -150, 150, 5, 1, 5, 27, archi=((16, 27, VERDE),), rossa=30)
    q['liquido'] = scala('COOLANT', '°C', 0, 150, -130, 130, 10, 5, 50, 105, archi=((100, 110, VERDE),), rossa=121)
    q['tripla'] = tripla()
    q['orologio'] = orologio()
    q['bussola'] = bussola(225)
    q['aspirazione'] = scala('SUCTION', 'IN. HG', 0, 10, -130, 130, 1, 0.5, 2, 4.2, archi=((3.75, 4.25, VERDE),))
    q['accelerometro'] = scala('G UNITS', '', -5, 12, -150, 150, 1, 0.5, 2, 1, rossa=8, fmt='{:.0f}')
    q['carburatore'] = scala('CARB AIR', '°C', -50, 50, -130, 130, 10, 5, 50, 22, archi=((15, 40, VERDE),), rossa=40, fmt='{:.0f}')
    q['benzina'] = carburante('FUEL', 0.72)
    q['benzina2'] = carburante('AUX', 0.45)
    q['ossigeno'] = ossigeno()
    q['ossigeno_p'] = scala('OXYGEN', 'LBS SQ IN', 0, 500, -130, 130, 100, 50, 100, 380, archi=((0, 100, ROSSO),))
    q['idraulica'] = scala('HYD PRESS', 'LBS SQ IN', 0, 2000, -130, 130, 500, 100, 500, 1050, archi=((950, 1100, VERDE),), div=100, rossa=1250)
    q['amperometro'] = scala('AMPERES', '', 0, 150, -110, 110, 50, 10, 50, 40)
    q['teste'] = scala('CYL HEAD', '°C', 0, 350, -130, 130, 50, 10, 100, 205, archi=((150, 232, VERDE),), rossa=260)
    q['olio_t'] = scala('OIL TEMP', '°C', 0, 150, -130, 130, 10, 5, 50, 72, archi=((60, 85, VERDE),), rossa=95)
    q['turbo'] = scala('TURBO', 'RPM x1000', 0, 25, -140, 140, 5, 1, 5, 14, rossa=22)
    # il P-38: due motori, due lancette
    q['pressione2'] = doppia('MANIFOLD', 'IN. HG', 10, 75, -140, 140, 5, 1, 10, 44, 47, archi=((26, 46, VERDE),), rossa=60)
    q['giri2'] = doppia('R.P.M.', 'x100', 0, 45, -150, 150, 5, 1, 5, 26, 28, archi=((16, 27, VERDE),), rossa=30)
    q['liquido2'] = doppia('COOLANT', '°C', 0, 150, -130, 130, 10, 5, 50, 98, 106, archi=((85, 110, VERDE),), rossa=125)
    q['olio2'] = doppia('OIL PRESS', 'LBS', 0, 200, -130, 130, 50, 10, 50, 68, 76, archi=((60, 80, VERDE),), rossa=100)
    # i bombardieri bimotori (C-47, G4M): una serie di strumenti per ogni motore (la «B» è il secondo motore, con le lancette
    # un po' diverse), la pressione dell'olio e della benzina da soli, e due lancette sullo stesso quadrante
    q['giriB'] = scala('R.P.M.', 'x100', 0, 45, -150, 150, 5, 1, 5, 28, archi=((16, 27, VERDE),), rossa=30)
    q['pressioneB'] = scala('MANIFOLD', 'IN. HG', 10, 75, -140, 140, 5, 1, 10, 48, archi=((26, 46, VERDE),), rossa=61)
    q['olio_p'] = scala('OIL PRESS', 'LBS SQ IN', 0, 200, -130, 130, 50, 10, 50, 72, archi=((60, 90, VERDE),), rossa=100)
    q['olio_pB'] = scala('OIL PRESS', 'LBS SQ IN', 0, 200, -130, 130, 50, 10, 50, 76, archi=((60, 90, VERDE),), rossa=100)
    q['olio_tB'] = scala('OIL TEMP', '°C', 0, 150, -130, 130, 10, 5, 50, 76, archi=((60, 85, VERDE),), rossa=95)
    q['testeB'] = scala('CYL HEAD', '°C', 0, 350, -130, 130, 50, 10, 100, 214, archi=((150, 232, VERDE),), rossa=260)
    q['benzinaB'] = carburante('FUEL', 0.66)
    q['pressione_b'] = scala('FUEL PRESS', 'LBS SQ IN', 0, 25, -130, 130, 5, 1, 5, 16, archi=((14, 18, VERDE),), rossa=22)
    q['teste2'] = doppia('CYL HEAD', '°C', 0, 350, -130, 130, 50, 10, 100, 205, 214, archi=((150, 232, VERDE),), rossa=260)
    q['olio_t2'] = doppia('OIL TEMP', '°C', 0, 150, -130, 130, 10, 5, 50, 72, 76, archi=((60, 85, VERDE),), rossa=95)
    q['carburatore2'] = doppia('CARB AIR', '°C', -50, 50, -130, 130, 10, 5, 50, 20, 24, archi=((15, 40, VERDE),), rossa=40)
    # il G4M: gli strumenti principali con il nome giapponese al posto dell'inglese [DA VERIFICARE: i nomi sono quelli d'uso
    # comune nella marina giapponese, non copiati da uno strumento vero]
    q['velocita_j'] = giapponese(scala('', 'KNOTS', 0, 700, 0, 335, 100, 10, 100, 310, rossa=505, px=0.058), '速度計')
    q['altimetro_j'] = giapponese(altimetro(4900), '高度計', y_titolo=0.33)
    q['salita_j'] = giapponese(scala('', '', -6, 6, -260, 80, 1, 0.5, 2, 0.6, fmt='{:.0f}', px=0.07), '昇降計', y_titolo=0.36)
    q['giri_j'] = giapponese(scala('', 'x100', 0, 45, -150, 150, 5, 1, 5, 27, archi=((16, 27, VERDE),), rossa=30), '回転計')
    q['pressione_j'] = giapponese(scala('', 'cmHg', 10, 75, -140, 140, 5, 1, 10, 46, archi=((26, 46, VERDE),), rossa=61), '吸気圧力計', y_titolo=0.30)
    q['giriB_j'] = giapponese(scala('', 'x100', 0, 45, -150, 150, 5, 1, 5, 28, archi=((16, 27, VERDE),), rossa=30), '回転計')
    q['pressioneB_j'] = giapponese(scala('', 'cmHg', 10, 75, -140, 140, 5, 1, 10, 48, archi=((26, 46, VERDE),), rossa=61), '吸気圧力計', y_titolo=0.30)
    q['olio_p_j'] = giapponese(scala('', 'kg/cm²', 0, 200, -130, 130, 50, 10, 50, 72, archi=((60, 90, VERDE),), rossa=100), '油圧計')
    q['olio_pB_j'] = giapponese(scala('', 'kg/cm²', 0, 200, -130, 130, 50, 10, 50, 76, archi=((60, 90, VERDE),), rossa=100), '油圧計')
    q['olio_t_j'] = giapponese(scala('', '°C', 0, 150, -130, 130, 10, 5, 50, 72, archi=((60, 85, VERDE),), rossa=95), '油温計')
    q['olio_tB_j'] = giapponese(scala('', '°C', 0, 150, -130, 130, 10, 5, 50, 76, archi=((60, 85, VERDE),), rossa=95), '油温計')
    return q


if __name__ == '__main__':
    cart = sys.argv[1] if len(sys.argv) > 1 else '.'
    os.makedirs(cart, exist_ok=True)
    q = tutti()
    for nome, im in q.items():
        im.save(os.path.join(cart, nome + '.png'))
    col = 7
    righe = (len(q) + col - 1) // col
    foglio = Image.new('RGB', (col * N, righe * N), (40, 40, 40))
    for i, im in enumerate(q.values()):
        foglio.paste(im, ((i % col) * N, (i // col) * N))
    foglio.save(os.path.join(cart, 'foglio.png'))
    print(len(q), 'quadranti in', cart)
