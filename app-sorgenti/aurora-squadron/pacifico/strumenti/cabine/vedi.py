# Aurora Squadron: Pacific 1942 — prova delle cabine (7/12): la fotografia su un cielo e un mare finti, con l'anello
# del mirino, e i ritagli dello schermo del gioco (PC 16:9, telefono in orizzontale e in verticale).
#   python3 -I strumenti/cabine/vedi.py p51d.png 900     (900: la focale della fotografia in pixel, FOCALE di cabina.py)
import sys
from PIL import Image, ImageDraw
src, f = sys.argv[1], float(sys.argv[2])            # immagine, focale in pixel dell'immagine
im = Image.open(src).convert('RGBA')
cx, cy = im.width / 2, 0.0
import math
cy = math.tan(math.radians(46)) * f
bg = Image.new('RGBA', im.size, (132, 170, 210, 255))
d = ImageDraw.Draw(bg)
d.rectangle([0, cy + 0.03 * f, im.width, im.height], fill=(28, 78, 118, 255))
bg.alpha_composite(im)
R = 0.0794 * f
d = ImageDraw.Draw(bg)
d.ellipse([cx - R, cy - R, cx + R, cy + R], outline=(255, 170, 60, 255), width=max(1, int(f / 300)))
for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
    d.line([cx + dx * R * 0.3, cy + dy * R * 0.3, cx + dx * R * 1.42, cy + dy * R * 1.42], fill=(255, 170, 60, 255), width=max(1, int(f / 300)))
bg = bg.convert('RGB')
bg.save(src.replace('.png', '-v.png'))
def schermo(nome, W, H, fov_v, giu=0.06):
    fs = (H / 2) / math.tan(math.radians(fov_v / 2))          # focale dello schermo
    k = f / fs
    y0 = cy - (H / 2 - giu * fs) * k
    box = (cx - W / 2 * k, y0, cx + W / 2 * k, y0 + H * k)
    bg.crop(tuple(int(round(b)) for b in box)).resize((W, H), Image.LANCZOS).save(src.replace('.png', '-' + nome + '.png'))
schermo('pc', 1280, 720, 60)
schermo('tel-o', 844, 390, 60)
# telefono in piedi: il campo orizzontale è almeno 54 gradi
W, H = 390, 844
fv = 2 * math.degrees(math.atan(math.tan(math.radians(27)) * H / W))
schermo('tel-v', W, H, min(96, max(60, fv)))
