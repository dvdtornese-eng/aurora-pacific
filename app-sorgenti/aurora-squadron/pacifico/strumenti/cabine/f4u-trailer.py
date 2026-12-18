#!/usr/bin/env python3
# Aurora Squadron: Pacific 1942 — la cabina del Corsair per il trailer (18/12). Solo grafica, niente src/sim.
# La cabina del Corsair (src/grafica/cabine/f4u.webp, il collimatore Mk 8 e il cruscotto del F4U-1D) ha le lancette dipinte, ferme.
# Nel trailer (src/apertura/strumenti.js) le lancette si disegnano vive sopra la foto, come già sul P-51D (aghi.py), quindi qui:
#  1. si cancellano le lancette dei sei quadranti (velocità, pressione, altimetro, virata, salita, giri) e si stampano in JSON
#     perno, angolo, lunghezza della punta e della coda e larghezza di ognuna: sono i numeri di strumenti.js;
#  2. la foto pulita esce in src/apertura/cabina-f4u.webp (solo il trailer la carica: il gioco tiene la sua, con le lancette
#     dipinte). La targhetta «F4U-1D CORSAIR» resta: è la cabina del Corsair, non cambia nulla d'altro.
#   python3 -I strumenti/cabine/f4u-trailer.py src/grafica/cabine/f4u.webp src/apertura/cabina-f4u.webp
# Serve numpy, scipy, opencv-python-headless e Pillow (come aghi.py).
import sys, json, math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import cv2

src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA')
rgb = np.array(im.convert('RGB'))
lum = rgb.astype(float).mean(axis=2)

# quadranti: nome, centro approssimato (pixel della foto, misurati sul foglio), quante lancette. Le lancette sono i raggi chiari
# che partono dal centro (corsa continua di pixel chiari lungo un raggio): a differenza della ricerca per macchie non si
# attaccano ai numeri e alle tacche che la punta sfiora
# (i centri stanno su una griglia: colonne 994, 1116, 1239, 1482 e righe 1246,7 e 1373,3, misurate sulla foto)
QUADRANTI = [('alt', 994, 1246.7, 3), ('vel', 1116, 1246.7, 1), ('man', 1482, 1246.7, 1),
             ('virata', 1116, 1373.3, 1), ('salita', 1239, 1373.3, 1), ('giri', 1482, 1373.3, 1)]
SOGLIA, R = 85, 60
rr = np.arange(0, R, 0.5)

def corse(cx, cy):
    out = np.zeros(720)
    for k in range(720):
        th = math.radians(k / 2)
        pr = ndi.map_coordinates(lum, [cy - math.cos(th) * rr, cx + math.sin(th) * rr], order=1)
        ok = pr > SOGLIA
        if not ok[:16].any(): continue
        j = 0
        while j < len(ok) and (ok[j] or j < 12 or (j + 3 < len(ok) and ok[j + 1:j + 4].any() and j < 90)): j += 1
        out[k] = j * 0.5
    return out

def picchi(c, n):
    c = c.copy(); P = []
    for _ in range(n):
        i = int(c.argmax())
        if c[i] < 12: break
        P.append((i / 2, float(c[i])))
        for d in range(-30, 31): c[(i + d) % 720] = 0
    return P

def asse(cx, cy, ang, lung):
    # la retta vera di una lancetta: a ogni distanza r dal centro stimato si cerca il baricentro della luce nel corridoio
    # ortogonale (±4 px), poi una retta ai minimi quadrati fra distanza e scarto: dà l'angolo e dove passa davvero
    th = math.radians(ang); d = np.array([math.sin(th), -math.cos(th)]); o = np.array([-d[1], d[0]])
    rs, vs = [], []
    t = np.arange(-4, 4.01, 0.5)
    for r in np.arange(9, lung * 0.8, 1.0):
        c0 = np.array([cx, cy]) + d * r
        pr = ndi.map_coordinates(lum, [c0[1] + o[1] * t, c0[0] + o[0] * t], order=1)
        pr = np.maximum(pr - pr.min() - 25, 0)
        if pr.sum() > 0: rs.append(r); vs.append((pr * t).sum() / pr.sum())
    k, v0 = np.polyfit(rs, vs, 1)                      # scarto(r) = k r + v0
    e = d + o * k; e /= np.linalg.norm(e)
    punto = np.array([cx, cy]) + o * v0                # dove la retta passa a r = 0
    # la larghezza: a metà lancetta, l'ampiezza a mezza altezza del profilo ortogonale
    m = np.array([cx, cy]) + o * v0 + e * (lung * 0.45); on = np.array([-e[1], e[0]]); tt = np.arange(-7, 7.01, 0.25)
    pr = ndi.map_coordinates(lum, [m[1] + on[1] * tt, m[0] + on[0] * tt], order=1)
    return punto, e, float((pr > (pr.max() + pr.min()) / 2).sum() * 0.25)

mask = np.zeros(lum.shape, np.uint8)
out = {}
for nome, x0, y0, n in QUADRANTI:
    P = picchi(corse(x0, y0), n)
    rette = [asse(x0, y0, ang, punta) + (punta,) for ang, punta in P]
    # il perno: dove le rette si incontrano (altimetro, tre lancette) oppure il punto della retta più vicino al centro misurato
    A = np.zeros((2, 2)); B = np.zeros(2)
    for m, e, _, _ in rette:
        N = np.eye(2) - np.outer(e, e); A += N; B += N @ m
    cx, cy = (np.linalg.solve(A, B) if len(rette) >= 3 else
              rette[0][0] + rette[0][1] * ((np.array([x0, y0]) - rette[0][0]) @ rette[0][1]))
    c = corse(round(cx), round(cy))
    agh = []
    for (m, e, w, punta), (ang0, _) in zip(rette, P):
        ang = math.degrees(math.atan2(e[0], -e[1])) % 360
        punta = float(c[int(round(ang * 2)) % 720]) if c[int(round(ang * 2)) % 720] > 12 else float(dict(P)[ang0])
        coda = float(c[int(round(((ang + 180) % 360) * 2)) % 720])
        coda = min(coda, 14)
        agh.append(dict(ang=round(ang, 1), punta=round(punta, 1), coda=round(coda, 1), w=round(min(7, max(2.4, w)), 1)))
        # la maschera: un nastro un poco più largo della lancetta, dalla coda alla punta (+2 px)
        d = np.array(e); o = np.array([-d[1], d[0]])
        a, b = np.array([cx, cy]) - d * (coda + 2), np.array([cx, cy]) + d * (punta + 2)
        h = min(7, max(2.4, w)) / 2 + 2.5
        pts = np.array([a + o * h, b + o * h, b - o * h, a - o * h]).round().astype(np.int32)
        cv2.fillPoly(mask, [pts], 1)
    out[nome] = dict(perno=[round(float(cx), 1), round(float(cy), 1)], lancette=agh)

mask = cv2.dilate(mask, np.ones((5, 5), np.uint8))
pulito = cv2.inpaint(rgb, mask, 5, cv2.INPAINT_TELEA)
res = Image.fromarray(pulito).convert('RGBA')
res.putalpha(im.getchannel('A'))
res.save(dst, quality=84, method=6)
print(json.dumps(out))
