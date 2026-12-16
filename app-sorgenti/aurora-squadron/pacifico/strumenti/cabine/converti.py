#!/usr/bin/env python3
# Aurora Squadron: Pacific 1942 — la fotografia di cabina.py (PNG) diventa l'immagine del gioco (WebP con trasparenza).
#   python3 -I strumenti/cabine/converti.py p51d.png src/grafica/cabine/p51d.webp [QUALITA, di base 84]
# Con 84 la differenza dal PNG non si vede (circa 40 dB) e un'immagine pesa 150-300 kB; la trasparenza resta esatta.
import sys
from PIL import Image

im = Image.open(sys.argv[1]).convert('RGBA')
# i pixel del tutto trasparenti diventano neri: si comprimono meglio e sullo schermo non cambia niente
a = im.getchannel('A')
im = Image.composite(im, Image.new('RGBA', im.size, (0, 0, 0, 0)), a.point(lambda v: 255 if v > 0 else 0))
im.save(sys.argv[2], quality=int(sys.argv[3]) if len(sys.argv) > 3 else 84, method=6)
print(sys.argv[2], im.size)
