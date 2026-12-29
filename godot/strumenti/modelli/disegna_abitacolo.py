"""Le fiancate e il pavimento della cabina, uguali per tutti gli aerei: mezzi/materiali/abitacolo_disegno.webp (1024×1280, con
trasparenza). La usa lo shader della vernice (mezzi/materiali/abitacolo.gdshaderinc) solo nella vista dalla cabina.

  python disegna_abitacolo.py ../../mezzi/materiali/abitacolo_disegno.webp

Quattro strisce, in metri dagli occhi del pilota (z indietro, y in alto, x destra):
  0 … 384    fiancata sinistra   u = z da -1,15 a 0,65    v = y da -0,22 a -1,02
  384 … 768  fiancata destra     come sopra
  768 … 1024 pavimento           u = z come sopra         v = x da -0,5 a 0,5
  1024 … 1280 piano delle mensole u = z come sopra         v = |x| da 0,14 a 0,50 (vale a destra e a sinistra)
Dove è trasparente resta la vernice dell'aereo; il nero e il bianco trasparenti sono ombre e riflessi dipinti; il resto è il
pezzo (scatole, leve, volantino, bombola, tubi). Niente scritte: valgono per americani e giapponesi. Disegnato tutto qui, nessuna
immagine presa da altri.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, A = 1024, 1280
S = 2                                   # si disegna al doppio e si rimpicciolisce
ZA, ZB = -1.15, 0.65                    # z agli estremi della striscia
MURO, PIANO = 384, 256
CASO = np.random.default_rng(1942)


class Tela:
    def __init__(self, alto, a, b):
        """a, b: il valore in metri sul bordo di sopra e di sotto della striscia"""
        self.alto, self.a, self.b = alto, a, b
        self.im = Image.new('RGBA', (L * S, alto * S), (0, 0, 0, 0))
        self.kx = L * S / (ZB - ZA)
        self.ky = alto * S / abs(b - a)

    def p(self, z, y):
        t = (y - self.a) / (self.b - self.a)
        return ((z - ZA) * self.kx, t * self.alto * S)

    def cm(self, v):
        return v * 0.01 * min(self.kx, self.ky)

    def sopra(self, strato):
        self.im.alpha_composite(strato)

    def nuovo(self):
        s = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        return s, ImageDraw.Draw(s)

    def ombra(self, forma, sposta=(1.6, 2.6), forza=150, sfuma=1.6):
        """l'ombra portata di un pezzo (luce da sopra e un poco da dietro); forma = funzione(draw, riempi) che disegna la sagoma"""
        m = Image.new('L', self.im.size, 0)
        forma(ImageDraw.Draw(m), forza)
        m = m.transform(self.im.size, Image.AFFINE, (1, 0, -self.cm(sposta[0]), 0, 1, -self.cm(sposta[1])))
        m = m.filter(ImageFilter.GaussianBlur(self.cm(sfuma)))
        nero = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        nero.putalpha(m)
        self.sopra(nero)

    # ---- pezzi ----

    def banda(self, z0, z1, y, spessore, chiaro=62, scuro=120):
        """un corrente o un'ordinata: filo di luce sopra, ombra sotto, lamiera in mezzo"""
        s, d = self.nuovo()
        a, b = self.p(z0, y)[0], self.p(z1, y)[0]
        cy = self.p(z0, y)[1]
        h = self.cm(spessore)
        self.ombra(lambda dd, f: dd.rectangle([a, cy - h / 2, b, cy + h / 2], fill=f), (0.4, 1.6), 120, 1.0)
        d.rectangle([a, cy - h / 2, b, cy + h / 2], fill=(255, 255, 255, 14))
        d.rectangle([a, cy - h / 2, b, cy - h / 2 + self.cm(0.5)], fill=(255, 255, 255, chiaro))
        d.rectangle([a, cy + h / 2 - self.cm(0.5), b, cy + h / 2], fill=(0, 0, 0, scuro))
        self.sopra(s)

    def ordinata(self, z, y0, y1, largo=3.6):
        s, d = self.nuovo()
        x = self.p(z, y0)[0]
        a, b = self.p(z, y0)[1], self.p(z, y1)[1]
        w = self.cm(largo)
        self.ombra(lambda dd, f: dd.rectangle([x - w / 2, a, x + w / 2, b], fill=f), (-1.4, 0.3), 110, 1.0)
        d.rectangle([x - w / 2, a, x + w / 2, b], fill=(255, 255, 255, 12))
        d.rectangle([x - w / 2, a, x - w / 2 + self.cm(0.5), b], fill=(255, 255, 255, 46))
        d.rectangle([x + w / 2 - self.cm(0.5), a, x + w / 2, b], fill=(0, 0, 0, 110))
        self.sopra(s)
        for k in range(int(abs(y1 - y0) / 0.055)):                                  # fori di alleggerimento e rivetti
            yy = max(y0, y1) - 0.04 - k * 0.055
            self.rivetto(z - 0.012, yy)
            self.rivetto(z + 0.012, yy)

    def rivetto(self, z, y, r=0.45):
        x, yy = self.p(z, y)
        q = self.cm(r)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.ellipse([x - q, yy - q + self.cm(0.2), x + q, yy + q + self.cm(0.2)], fill=(0, 0, 0, 105))
        d.ellipse([x - q * 0.8, yy - q, x + q * 0.6, yy + q * 0.4], fill=(255, 255, 255, 58))

    def fila(self, z0, z1, y, passo=0.035):
        for k in range(int((z1 - z0) / passo) + 1):
            self.rivetto(z0 + k * passo, y)

    def scatola(self, z, y, w, h, colore=(30, 31, 31), r=1.2, viti=True):
        """una cassetta appesa alla fiancata: w, h in cm, centro (z, y) in metri"""
        cx, cy = self.p(z, y)
        a, b = self.cm(w) / 2, self.cm(h) / 2
        forma = [cx - a, cy - b, cx + a, cy + b]
        self.ombra(lambda dd, f: dd.rounded_rectangle(forma, self.cm(r), fill=f), (1.8, 3.0), 170, 1.8)
        s, d = self.nuovo()
        d.rounded_rectangle(forma, self.cm(r), fill=colore + (255,))
        d.line([(cx - a + self.cm(r), cy - b + self.cm(0.3)), (cx + a - self.cm(r), cy - b + self.cm(0.3))], fill=chiaro(colore, 70) + (255,), width=int(self.cm(0.6)))
        d.line([(cx - a + self.cm(r), cy + b - self.cm(0.3)), (cx + a - self.cm(r), cy + b - self.cm(0.3))], fill=scuro(colore) + (255,), width=int(self.cm(0.6)))
        d.line([(cx - a + self.cm(0.3), cy - b + self.cm(r)), (cx - a + self.cm(0.3), cy + b - self.cm(r))], fill=chiaro(colore, 36) + (255,), width=int(self.cm(0.5)))
        self.sopra(s)
        if viti:
            for sx in (-1, 1):
                for sy in (-1, 1):
                    self.vite(z + sx * (w / 2 - 1.2) / 100, y - sy * (h / 2 - 1.2) / 100)

    def vite(self, z, y, r=0.55):
        x, yy = self.p(z, y)
        q = self.cm(r)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.ellipse([x - q, yy - q, x + q, yy + q], fill=(132, 134, 130, 255), outline=(20, 20, 20, 255))
        d.line([(x - q * 0.6, yy - q * 0.6), (x + q * 0.6, yy + q * 0.6)], fill=(35, 35, 35, 255), width=max(1, int(q * 0.3)))

    def pomello(self, z, y, r, colore):
        x, yy = self.p(z, y)
        q = self.cm(r)
        self.ombra(lambda dd, f: dd.ellipse([x - q, yy - q, x + q, yy + q], fill=f), (1.4, 2.4), 170, 1.0)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.ellipse([x - q, yy - q, x + q, yy + q], fill=scuro(colore) + (255,))
        d.ellipse([x - q * 0.86, yy - q * 0.9, x + q * 0.8, yy + q * 0.76], fill=colore + (255,))
        d.ellipse([x - q * 0.5, yy - q * 0.62, x - q * 0.04, yy - q * 0.18], fill=(255, 255, 250, 150))

    def leva(self, z0, y0, z1, y1, colore, r=2.0, asta=1.3):
        a, b = self.p(z0, y0), self.p(z1, y1)
        self.ombra(lambda dd, f: dd.line([a, b], fill=f, width=int(self.cm(asta))), (1.4, 2.2), 150, 0.8)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.line([a, b], fill=(70, 72, 72, 255), width=int(self.cm(asta)))
        d.line([(a[0] - self.cm(0.25), a[1]), (b[0] - self.cm(0.25), b[1])], fill=(176, 178, 172, 255), width=int(self.cm(asta * 0.35)))
        self.pomello(z1, y1, r, colore)

    def volantino(self, z, y, r):
        x, yy = self.p(z, y)
        q = self.cm(r)
        self.ombra(lambda dd, f: dd.ellipse([x - q, yy - q, x + q, yy + q], outline=f, width=int(self.cm(1.7))), (1.8, 3.0), 170, 1.0)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.ellipse([x - q, yy - q, x + q, yy + q], outline=(22, 22, 22, 255), width=int(self.cm(1.8)))
        d.arc([x - q + self.cm(0.3), yy - q + self.cm(0.3), x + q - self.cm(0.3), yy + q - self.cm(0.3)], 190, 300, fill=(150, 152, 146, 255), width=int(self.cm(0.5)))
        for g in (0, 120, 240):
            d.line([(x, yy), (x + math.cos(math.radians(g + 20)) * q * 0.9, yy + math.sin(math.radians(g + 20)) * q * 0.9)], fill=(58, 60, 60, 255), width=int(self.cm(1.0)))
        for k in range(24):                                                         # zigrinatura
            g = math.radians(k * 15)
            d.line([(x + math.cos(g) * q * 0.9, yy + math.sin(g) * q * 0.9), (x + math.cos(g) * q, yy + math.sin(g) * q)], fill=(60, 60, 60, 255), width=max(1, int(self.cm(0.25))))
        self.pomello(z, y, r * 0.22, (84, 86, 84))
        self.pomello(z + r * 0.7 / 100, y + r * 0.7 / 100, r * 0.2, (36, 36, 36))

    def tubo(self, punti, spessore, colore, anelli=0.0):
        """un cavo o un tubo che corre lungo la fiancata; punti = [(z, y), …] con curve morbide"""
        p = morbida([self.p(z, y) for z, y in punti])
        w = int(self.cm(spessore))
        self.ombra(lambda dd, f: dd.line(p, fill=f, width=w, joint='curve'), (0.9, 1.8), 130, 0.9)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.line(p, fill=scuro(colore) + (255,), width=w, joint='curve')
        d.line([(x, y - w * 0.14) for x, y in p], fill=colore + (255,), width=max(1, int(w * 0.62)), joint='curve')
        d.line([(x, y - w * 0.28) for x, y in p], fill=chiaro(colore, 70) + (190,), width=max(1, int(w * 0.18)), joint='curve')
        if anelli:
            fatto = 0.0
            for (x0, y0), (x1, y1) in zip(p, p[1:]):
                fatto += math.hypot(x1 - x0, y1 - y0)
                if fatto >= self.cm(anelli):
                    fatto = 0.0
                    n = math.atan2(y1 - y0, x1 - x0) + math.pi / 2
                    dx, dy = math.cos(n) * w * 0.55, math.sin(n) * w * 0.55
                    d.line([(x1 - dx, y1 - dy), (x1 + dx, y1 + dy)], fill=(10, 10, 10, 170), width=max(1, int(self.cm(0.3))))

    def targhetta(self, z, y, w, h, righe=3):
        self.scatola(z, y, w, h, (14, 15, 15), 0.3, False)
        d = ImageDraw.Draw(self.im, 'RGBA')
        cx, cy = self.p(z, y)
        a, b = self.cm(w) / 2, self.cm(h) / 2
        d.rectangle([cx - a + self.cm(0.4), cy - b + self.cm(0.4), cx + a - self.cm(0.4), cy + b - self.cm(0.4)], outline=(186, 182, 160, 200), width=max(1, int(self.cm(0.2))))
        for r in range(righe):
            yy = cy - b + (r + 1) * 2 * b / (righe + 1)
            x = cx - a + self.cm(0.9)
            while x < cx + a - self.cm(1.4):
                l = self.cm(float(CASO.uniform(0.4, 1.5)))
                d.line([(x, yy), (min(x + l, cx + a - self.cm(0.9)), yy)], fill=(214, 210, 188, 215), width=max(1, int(self.cm(0.35))))
                x += l + self.cm(0.5)

    def interruttore(self, z, y, su):
        x, yy = self.p(z, y)
        d = ImageDraw.Draw(self.im, 'RGBA')
        q = self.cm(0.9)
        d.ellipse([x - q, yy - q, x + q, yy + q], fill=(110, 112, 108, 255), outline=(12, 12, 12, 255))
        fine = (x, yy + self.cm(-1.8 if su else 1.8))
        d.line([(x, yy), fine], fill=(206, 208, 200, 255), width=int(self.cm(0.75)))
        d.ellipse([fine[0] - self.cm(0.55), fine[1] - self.cm(0.55), fine[0] + self.cm(0.55), fine[1] + self.cm(0.55)], fill=(238, 238, 230, 255))

    def spia(self, z, y, colore):
        x, yy = self.p(z, y)
        q = self.cm(1.0)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.ellipse([x - q * 1.25, yy - q * 1.25, x + q * 1.25, yy + q * 1.25], fill=(128, 130, 124, 255), outline=(14, 14, 14, 255))
        d.ellipse([x - q, yy - q, x + q, yy + q], fill=colore + (255,))
        d.ellipse([x - q * 0.5, yy - q * 0.6, x, yy - q * 0.1], fill=(255, 250, 235, 180))

    def manopola(self, z, y, r, tacca=-60):
        self.pomello(z, y, r, (26, 27, 27))
        x, yy = self.p(z, y)
        q = self.cm(r)
        d = ImageDraw.Draw(self.im, 'RGBA')
        g = math.radians(tacca - 90)
        d.line([(x + math.cos(g) * q * 0.2, yy + math.sin(g) * q * 0.2), (x + math.cos(g) * q * 0.85, yy + math.sin(g) * q * 0.85)], fill=(228, 224, 200, 255), width=max(1, int(self.cm(0.35))))
        for k in range(9):
            g = math.radians(-225 + k * 33.75)
            d.ellipse([x + math.cos(g) * q * 1.5 - 1.5, yy + math.sin(g) * q * 1.5 - 1.5, x + math.cos(g) * q * 1.5 + 1.5, yy + math.sin(g) * q * 1.5 + 1.5], fill=(214, 210, 188, 210))

    def quadrantino(self, z, y, r, lancetta):
        x, yy = self.p(z, y)
        q = self.cm(r)
        self.ombra(lambda dd, f: dd.ellipse([x - q, yy - q, x + q, yy + q], fill=f), (1.2, 2.0), 160, 1.0)
        d = ImageDraw.Draw(self.im, 'RGBA')
        d.ellipse([x - q, yy - q, x + q, yy + q], fill=(96, 98, 94, 255))
        d.ellipse([x - q * 0.84, yy - q * 0.84, x + q * 0.84, yy + q * 0.84], fill=(9, 10, 11, 255))
        for k in range(12):
            g = math.radians(k * 30)
            d.line([(x + math.cos(g) * q * 0.6, yy + math.sin(g) * q * 0.6), (x + math.cos(g) * q * 0.77, yy + math.sin(g) * q * 0.77)], fill=(222, 218, 196, 255), width=max(1, int(q * 0.06)))
        g = math.radians(lancetta)
        d.line([(x, yy), (x + math.cos(g) * q * 0.66, yy + math.sin(g) * q * 0.66)], fill=(244, 240, 220, 255), width=max(2, int(q * 0.1)))
        d.arc([x - q * 0.7, yy - q * 0.7, x + q * 0.7, yy + q * 0.7], 200, 262, fill=(255, 255, 255, 90), width=max(1, int(q * 0.08)))


def chiaro(c, q):
    return tuple(min(255, v + q) for v in c)


def scuro(c, k=0.45):
    return tuple(int(v * k) for v in c)


def morbida(p, passi=14):
    """Catmull-Rom fra i punti"""
    if len(p) < 3:
        return p
    q = [p[0]] + p + [p[-1]]
    fuori = []
    for i in range(1, len(q) - 2):
        a, b, c, d = map(np.array, q[i - 1:i + 3])
        for k in range(passi):
            t = k / passi
            v = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
            fuori.append((float(v[0]), float(v[1])))
    fuori.append(p[-1])
    return fuori


def ossatura(t):
    """la struttura della fiancata, uguale a destra e a sinistra: correnti, ordinate, rivetti, giunte"""
    s, d = t.nuovo()                                                                # sporco verso il fondo
    for i in range(t.im.height):
        k = i / t.im.height
        d.line([(0, i), (t.im.width, i)], fill=(0, 0, 0, int(max(0.0, k - 0.35) / 0.65 * 96)))
    t.sopra(s)
    for z in (-0.92, -0.52, -0.1, 0.3):
        t.ordinata(z, -0.22, -1.02)
    for y, sp in ((-0.265, 4.2), (-0.71, 3.4)):
        t.banda(ZA, ZB, y, sp)
        t.fila(ZA, ZB, y + 0.012)
        t.fila(ZA, ZB, y - 0.012)
    t.fila(ZA, ZB, -0.93, 0.05)


def sinistra():
    t = Tela(MURO, -0.22, -1.02)
    ossatura(t)
    t.tubo([(-1.15, -0.33), (-0.8, -0.32), (-0.55, -0.345), (-0.2, -0.33), (0.2, -0.35), (0.65, -0.33)], 1.5, (38, 40, 40), 5.0)
    t.tubo([(-1.15, -0.355), (-0.8, -0.35), (-0.55, -0.375), (-0.2, -0.36), (0.2, -0.385), (0.65, -0.36)], 1.0, (150, 112, 56), 7.0)
    # quadrante del gas: cassetta con tre leve (gas a pomello nero, miscela rossa, passo gialla)
    t.scatola(-0.52, -0.52, 30, 15, (40, 42, 42))
    for z in (-0.6, -0.53, -0.46):
        t.scatola(z, -0.505, 2.2, 10, (12, 12, 12), 0.8, False)
    t.leva(-0.6, -0.53, -0.66, -0.385, (28, 28, 28), 2.9)
    t.leva(-0.53, -0.52, -0.545, -0.395, (168, 38, 28), 2.2)
    t.leva(-0.46, -0.52, -0.43, -0.415, (206, 160, 34), 2.2)
    t.targhetta(-0.52, -0.625, 22, 4, 2)
    # volantino del compensatore e la sua catena
    t.volantino(-0.2, -0.64, 9.5)
    t.tubo([(-0.2, -0.735), (-0.1, -0.82), (0.25, -0.86), (0.65, -0.85)], 1.1, (92, 92, 88), 1.2)
    t.targhetta(-0.2, -0.485, 13, 7, 4)
    # leva rossa del carrello e dei flap
    t.scatola(-0.81, -0.56, 9, 17, (34, 36, 36))
    t.leva(-0.81, -0.58, -0.87, -0.45, (172, 40, 30), 2.4, 1.6)
    t.leva(-0.79, -0.6, -0.755, -0.5, (214, 210, 196), 1.6, 1.0)
    # selettore del serbatoio
    t.scatola(0.06, -0.6, 14, 14, (52, 54, 52), 7.0, False)
    t.manopola(0.06, -0.6, 3.2, 40)
    t.targhetta(0.06, -0.5, 15, 4.5, 2)
    # cassetta in fondo, verso il sedile
    t.scatola(0.38, -0.52, 17, 20, (30, 31, 31))
    for k, y in enumerate((-0.47, -0.52, -0.57)):
        t.interruttore(0.35, y, k != 1)
        t.spia(0.41, y, ((182, 40, 30), (64, 140, 62), (208, 152, 34))[k])
    t.tubo([(0.38, -0.62), (0.34, -0.76), (0.5, -0.9), (0.65, -0.92)], 1.6, (30, 32, 32), 2.0)
    t.tubo([(-1.15, -0.8), (-0.85, -0.78), (-0.6, -0.84), (-0.35, -0.8), (-0.05, -0.93), (0.65, -0.95)], 2.2, (58, 60, 56), 8.0)
    return t


def destra():
    t = Tela(MURO, -0.22, -1.02)
    ossatura(t)
    t.tubo([(-1.15, -0.315), (-0.75, -0.33), (-0.35, -0.305), (0.1, -0.335), (0.65, -0.31)], 1.7, (34, 36, 36), 4.0)
    # pannello elettrico: due file di interruttori con le spie sopra
    t.scatola(-0.57, -0.5, 30, 18, (24, 25, 25))
    for i in range(6):
        t.interruttore(-0.68 + i * 0.044, -0.515, i not in (2, 5))
        t.interruttore(-0.68 + i * 0.044, -0.565, i in (1, 3))
    for i, c in enumerate(((182, 40, 30), (208, 152, 34), (64, 140, 62), (64, 140, 62))):
        t.spia(-0.66 + i * 0.058, -0.452, c)
    t.targhetta(-0.57, -0.628, 24, 4, 2)
    # radio: cassetta nera con scala e manopole
    t.scatola(-0.17, -0.48, 33, 21, (20, 21, 21))
    t.quadrantino(-0.26, -0.455, 4.6, -120)
    t.quadrantino(-0.155, -0.455, 4.6, -30)
    t.scatola(-0.055, -0.455, 6, 8, (188, 182, 150), 0.5, False)
    for z, g in ((-0.27, -70), (-0.19, 30), (-0.11, -10), (-0.045, 90)):
        t.manopola(z, -0.545, 2.1, g)
    t.tubo([(-0.02, -0.55), (0.06, -0.63), (0.05, -0.74), (-0.1, -0.8), (-0.45, -0.79), (-0.8, -0.86), (-1.15, -0.84)], 1.4, (26, 26, 26))
    # ossigeno: bombola verde fra due fascette, erogatore e tubo a soffietto
    cx0, cy0 = t.p(0.04, -0.7)
    cx1, cy1 = t.p(0.5, -0.82)
    t.ombra(lambda dd, f: dd.rounded_rectangle([cx0, cy0, cx1, cy1], (cy1 - cy0) / 2, fill=f), (2.0, 3.2), 170, 1.8)
    d = ImageDraw.Draw(t.im, 'RGBA')
    d.rounded_rectangle([cx0, cy0, cx1, cy1], (cy1 - cy0) / 2, fill=(58, 92, 52, 255))
    d.rounded_rectangle([cx0 + 4, cy0 + (cy1 - cy0) * 0.14, cx1 - 4, cy0 + (cy1 - cy0) * 0.32], 8, fill=(150, 184, 132, 200))
    d.rounded_rectangle([cx0 + 2, cy0 + (cy1 - cy0) * 0.68, cx1 - 2, cy1 - 2], 10, fill=(16, 30, 14, 150))
    for z in (0.12, 0.42):
        t.scatola(z, -0.76, 3.2, 14, (112, 114, 108), 0.4, False)
    t.scatola(0.4, -0.56, 13, 13, (46, 60, 46), 6.0, False)
    t.quadrantino(0.4, -0.56, 4.4, 60)
    t.tubo([(0.4, -0.62), (0.52, -0.66), (0.56, -0.56), (0.5, -0.44), (0.65, -0.38)], 2.4, (24, 26, 24), 1.3)
    t.targhetta(0.2, -0.56, 12, 9, 5)
    # borsa delle carte, in cuoio
    t.scatola(-0.87, -0.66, 21, 26, (96, 66, 40), 2.0, False)
    t.scatola(-0.87, -0.575, 21, 8, (112, 80, 50), 2.0, False)
    t.vite(-0.87, -0.605, 1.0)
    d = ImageDraw.Draw(t.im, 'RGBA')
    for y in (-0.62, -0.775):
        a, b = t.p(-0.965, y), t.p(-0.775, y)
        x = a[0]
        while x < b[0]:
            d.line([(x, a[1]), (x + t.cm(0.9), a[1])], fill=(206, 178, 130, 190), width=max(1, int(t.cm(0.25))))
            x += t.cm(1.7)
    t.tubo([(-1.15, -0.95), (-0.5, -0.93), (0.0, -0.97), (0.65, -0.94)], 2.0, (62, 64, 60), 6.0)
    return t


def pavimento():
    t = Tela(PIANO, -0.5, 0.5)                                                      # v = x, da sinistra a destra
    d = ImageDraw.Draw(t.im, 'RGBA')
    d.rectangle([0, 0, t.im.width, t.im.height], fill=(30, 33, 32, 190))
    for k in range(18):                                                             # nervature antiscivolo
        z = -1.1 + k * 0.1
        for x in (-0.3, -0.18, 0.18, 0.3):
            a, b = t.p(z, x - 0.035), t.p(z + 0.05, x + 0.035)
            d.line([a, b], fill=(120, 124, 118, 80), width=int(t.cm(0.8)))
            d.line([(a[0], a[1] + t.cm(0.7)), (b[0], b[1] + t.cm(0.7))], fill=(0, 0, 0, 160), width=int(t.cm(0.7)))
    for x in (-0.4, -0.09, 0.09, 0.4):
        t.banda(ZA, ZB, x, 1.6, 90, 170)
        t.fila(ZA, ZB, x + 0.02, 0.06)
    for x in (-0.19, 0.19):                                                         # pedaliera: barra, pedale con la cinghia
        t.tubo([(-1.15, x), (-0.93, x)], 4.0, (86, 88, 86))
        t.scatola(-0.86, x, 12, 14, (96, 98, 94), 2.0)
        d = ImageDraw.Draw(t.im, 'RGBA')
        for k in range(-2, 3):
            a, b = t.p(-0.905, x + k * 0.022), t.p(-0.815, x + k * 0.022)
            d.line([a, b], fill=(28, 29, 29, 255), width=int(t.cm(0.8)))
        t.tubo([(-0.84, x - 0.075), (-0.825, x), (-0.84, x + 0.075)], 2.6, (112, 82, 50))
    # soffietto di cuoio alla base della cloche
    cx, cy = t.p(-0.4, 0.0)
    for k in range(5):
        r = t.cm(10.5 - k * 1.7)
        d = ImageDraw.Draw(t.im, 'RGBA')
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(58 + k * 6, 40 + k * 4, 26 + k * 3, 255), outline=(14, 10, 6, 255), width=int(t.cm(0.5)))
    for x in (-0.36, 0.36):
        t.tubo([(-1.15, x), (-0.5, x * 0.96), (0.1, x), (0.65, x * 1.02)], 1.3, (132, 134, 128), 9.0)
    return t


def mensole():
    """i piani ai due lati del sedile: cassette dei comandi, interruttori, manopole, cavi"""
    t = Tela(PIANO, 0.14, 0.50)                                                     # v = |x|, dal sedile verso la parete
    d = ImageDraw.Draw(t.im, 'RGBA')
    d.rectangle([0, 0, t.im.width, t.im.height], fill=(26, 29, 29, 170))
    for x in (0.165, 0.475):
        t.banda(ZA, ZB, x, 1.4, 80, 160)
        t.fila(ZA, ZB, x + 0.012, 0.06)
    # davanti: cassetta con quattro interruttori e le spie
    t.scatola(-0.78, 0.30, 24, 20, (24, 25, 25))
    for i, c in enumerate(((182, 40, 30), (208, 152, 34), (64, 140, 62), (64, 140, 62))):
        t.interruttore(-0.855 + i * 0.05, 0.325, i != 2)
        t.spia(-0.855 + i * 0.05, 0.262, c)
    t.targhetta(-0.78, 0.375, 18, 3.5, 2)
    # quadrantino e manopola
    t.scatola(-0.49, 0.31, 26, 22, (38, 40, 40))
    t.quadrantino(-0.545, 0.305, 5.0, -100)
    t.manopola(-0.43, 0.29, 2.6, 30)
    t.manopola(-0.43, 0.375, 1.8, -50)
    t.targhetta(-0.545, 0.385, 10, 3.5, 2)
    # radio di bordo, accanto al sedile
    t.scatola(-0.13, 0.31, 32, 24, (19, 20, 20))
    t.scatola(-0.185, 0.265, 11, 6, (188, 182, 150), 0.5, False)
    for z, g in ((-0.22, -60), (-0.13, 45), (-0.04, 0)):
        t.manopola(z, 0.355, 2.3, g)
    t.interruttore(-0.06, 0.265, True)
    t.spia(-0.02, 0.265, (182, 40, 30))
    # dietro: presa dell'ossigeno, interfono, carte
    t.scatola(0.2, 0.30, 16, 16, (50, 60, 48), 7.0, False)
    t.manopola(0.2, 0.30, 3.4, -20)
    t.scatola(0.43, 0.31, 20, 24, (96, 66, 40), 2.0, False)
    t.targhetta(0.43, 0.30, 14, 12, 5)
    t.tubo([(-1.15, 0.43), (-0.75, 0.45), (-0.3, 0.435), (0.05, 0.455), (0.2, 0.39), (0.2, 0.33)], 1.7, (28, 29, 29), 3.0)
    t.tubo([(-1.15, 0.20), (-0.66, 0.205), (-0.62, 0.25), (-0.55, 0.20), (0.3, 0.19), (0.65, 0.22)], 1.2, (142, 106, 54), 6.0)
    return t


def main():
    uscita = Path(sys.argv[1])
    tutto = Image.new('RGBA', (L, A), (0, 0, 0, 0))
    for y, t in ((0, sinistra()), (MURO, destra()), (MURO * 2, pavimento()), (MURO * 2 + PIANO, mensole())):
        # si rimpicciolisce coi colori premoltiplicati, se no i bordi trasparenti fanno l'alone nero
        v = np.asarray(t.im, dtype=np.float32) / 255.0
        v[..., :3] *= v[..., 3:4]
        piccolo = np.stack([np.asarray(Image.fromarray(v[..., i], mode='F').resize((L, t.alto), Image.BOX)) for i in range(4)], -1)
        a = piccolo[..., 3:4]
        piccolo[..., :3] = np.where(a > 1e-3, piccolo[..., :3] / np.maximum(a, 1e-3), 0.0)
        tutto.paste(Image.fromarray(np.clip(piccolo * 255 + 0.5, 0, 255).astype(np.uint8)), (0, y))
    tutto.save(uscita, quality=90, method=6, exact=True)
    print(uscita, tutto.size, uscita.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    main()
