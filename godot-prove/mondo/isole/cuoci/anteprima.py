"""Anteprima ombreggiata delle quote (per giudicare la forma senza aprire Godot). Uso: anteprima.py uscita.png"""
import gzip, pathlib, sys
import numpy as np
from PIL import Image

D = pathlib.Path(__file__).resolve().parent.parent / "dati"
h = np.frombuffer(gzip.open(D / "isola_quote.bin.gz").read(), np.float16).reshape(2048, 2048).astype(np.float32)
gz, gx = np.gradient(h, 3.125)
n = np.stack([-gx, np.ones_like(h), -gz], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
luce = np.array([-0.6, 0.55, -0.55]); luce /= np.linalg.norm(luce)
s = np.clip(n @ luce, 0, 1) * 0.85 + 0.15
col = np.where(h[..., None] > 0, np.array([110, 150, 80], np.float32), np.clip(np.array([40, 190, 190]) + h[..., None] * np.array([1.0, 4.0, 2.0]), 0, 255))
col = np.where((h[..., None] > 0) & (np.hypot(gx, gz)[..., None] > 0.8), np.array([140, 125, 110]), col)
s = np.where(h > 0, s, 0.9 + 0.1 * s)
img = (np.clip(col * s[..., None] * 1.15, 0, 255)).astype(np.uint8)
Image.fromarray(img).resize((900, 900), Image.LANCZOS).save(sys.argv[1])
