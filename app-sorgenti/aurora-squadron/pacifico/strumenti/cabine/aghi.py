#!/usr/bin/env python3
# Aurora Squadron: Pacific 1942 — (16/12) toglie dalla fotografia di cabina del P-51D le lancette dipinte, perché il
# trailer ne disegna di vive sopra (src/apertura/strumenti.js). Per ogni quadrante cerca la lancetta (la macchia chiara
# attaccata al centro), la cancella e riempie il buco (inpainting). Stampa in JSON perno, angolo (gradi in senso orario
# dall'alto), lunghezza della punta e della coda di ogni lancetta: sono i numeri di strumenti.js.
#   python3 -I strumenti/cabine/aghi.py strumenti/cabine/p51d-originale.webp src/grafica/cabine/p51d.webp
# Serve numpy, scipy, opencv-python-headless e Pillow. L'originale (con le lancette) si rifà con cabina.py + converti.py.
import sys, json, math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import cv2

# quadranti [nome, centro x, y] in pixel dell'immagine (misurati sul foglio, vedi vedi.py); `togli` = prende le macchie
# chiare entro 10 px dal centro e ignora quelle quasi orizzontali (l'arco della pallina nella virata)
QUADRANTI = [('vel', 1104, 1232), ('man', 1500, 1230), ('alt', 1104, 1359), ('virata', 1240, 1362),
             ('salita', 1374, 1357), ('giri', 1500, 1357)]

src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA')
rgb = np.array(im.convert('RGB'))
lum = rgb.astype(float).mean(axis=2)
mask = np.zeros(lum.shape, np.uint8)
out = {}
R = 62
for nome, cx, cy in QUADRANTI:
    sub = lum[cy - R:cy + R, cx - R:cx + R]
    lab, k = ndi.label(sub > 150, structure=np.ones((3, 3)))
    agh = []
    for i in range(1, k + 1):
        ys, xs = np.nonzero(lab == i)
        if len(ys) < 25 or np.hypot(xs - R, ys - R).min() > 10: continue
        X = np.c_[xs - xs.mean(), ys - ys.mean()]
        w, v = np.linalg.eigh(X.T @ X / len(xs))
        asse = v[:, 1]
        if abs(asse[0]) > 0.97 and nome == 'virata': continue
        # il perno: il punto dell'asse più vicino al centro del quadrante
        mx, my = xs.mean() - R + cx, ys.mean() - R + cy
        t = (cx - mx) * asse[0] + (cy - my) * asse[1]
        px, py = mx + asse[0] * t, my + asse[1] * t
        proiez = (xs - R + cx - px) * asse[0] + (ys - R + cy - py) * asse[1]
        a, b = proiez.max(), proiez.min()
        if abs(a) < abs(b): asse, a, b = -asse, -b, -a          # l'asse guarda dalla parte della punta
        ang = math.degrees(math.atan2(asse[0], -asse[1])) % 360
        agh.append(dict(px=round(px, 1), py=round(py, 1), ang=round(ang, 1), punta=round(a, 1), coda=round(max(0, -b), 1), larga=round(math.sqrt(w[0]) * 3.46, 1)))
        m = (lab == i).astype(np.uint8)
        mask[cy - R:cy + R, cx - R:cx + R] |= m
    out[nome] = agh
mask = cv2.dilate(mask, np.ones((7, 7), np.uint8))
pulito = cv2.inpaint(rgb, mask, 4, cv2.INPAINT_TELEA)
res = Image.fromarray(pulito).convert('RGBA')
res.putalpha(im.getchannel('A'))
res.save(dst, quality=84, method=6)
print(json.dumps(out))
