# Le texture degli occhi: contorno delle palpebre, ombre e iride. Gli occhi di Meshy sono dipinti sul volto e stanno fermi; con queste
# lo shader (personaggi/volto.gdshader) ci disegna sopra un occhio vero, che si gira e si chiude.
# uso: python -I occhi.py <usa|giap>      scrive personaggi/pilota-<chi>/pilota-<chi>_{occhi,iride}.webp
# Riquadro: 104 x 36 mm visto di fronte, centrato sull'altezza degli occhi; i punti qui sotto sono in decimi di millimetro dall'angolo in
# alto a sinistra, presi dal volto originale guardato di fronte (gli angoli dell'occhio, poi la palpebra sopra e quella sotto).
import sys, os, numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter, gaussian_filter1d
CHI = sys.argv[1]
OCCHI = {
    'usa': dict(iride=((.36, .43, .47), (.20, .25, .29), (.50, .47, .38)), contorni=[
        ([(62, 191), (90, 169), (120, 152), (160, 141), (200, 137), (240, 141), (275, 153), (305, 172), (322, 190)],
         [(62, 191), (90, 201), (130, 211), (170, 216), (210, 216), (250, 211), (290, 201), (322, 190)]),
        ([(728, 190), (750, 166), (780, 148), (820, 138), (860, 139), (900, 150), (935, 168), (965, 187), (982, 199)],
         [(728, 190), (755, 201), (790, 211), (830, 215), (870, 214), (910, 209), (945, 204), (982, 199)])]),
    'giap': dict(iride=((.20, .125, .075), (.075, .045, .03), (.30, .19, .11)), contorni=[
        ([(38, 179), (60, 162), (90, 147), (120, 137), (170, 133), (220, 138), (260, 152), (290, 172), (320, 197)],
         [(38, 179), (70, 195), (110, 212), (150, 221), (190, 222), (230, 213), (270, 203), (300, 199), (320, 197)]),
        ([(697, 205), (725, 182), (760, 155), (800, 137), (850, 133), (900, 134), (945, 145), (980, 163), (1002, 176)],
         [(697, 205), (735, 201), (775, 208), (815, 219), (855, 222), (890, 219), (925, 208), (960, 193), (1002, 176)])])}[CHI]
CARTELLA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'personaggi', f'pilota-{CHI}', f'pilota-{CHI}_')
L, A, S = 512, 176, 3                                   # misura finale e quante volte più fitto si calcola
x, y = np.meshgrid((np.arange(L * S) + .5) / (L * S) * 1040, (np.arange(A * S) + .5) / (A * S) * 360)
aperto, alto, luce = np.zeros_like(x), np.zeros_like(x), np.ones_like(x)
for sopra, sotto in OCCHI['contorni']:
    a, b = sopra[0][0], sopra[-1][0]
    c = np.clip(x[0], a, b)
    su, giu = (gaussian_filter1d(PchipInterpolator(*np.array(q, float).T)(c), 6 * S) for q in (sopra, sotto))
    dentro, suo = (x > a) & (x < b), (x < 520) == (b < 520)
    d_su, d_giu = y - su, giu - y                        # positivi dentro l'occhio
    aperto += dentro * np.clip(d_su / 5 + .5, 0, 1) * np.clip(d_giu / 5 + .5, 0, 1)
    alto = np.where(suo, np.clip(d_giu / 120, 0, 1), alto)
    m = np.clip(np.minimum(x - a, b - x) / 45, 0, 1)
    ombra = 1 - .52 * np.exp(-np.clip(d_su, 0, None) / 17) - .20 * np.exp(-np.clip(d_giu, 0, None) / 11)      # la palpebra fa ombra sul bulbo
    ciglia = 1 - .62 * np.exp(-((d_su + 5) / 6.5) ** 2) * np.sqrt(m) - .16 * np.exp(-((d_giu + 4) / 6) ** 2) * m
    luce = np.where(dentro, np.where((d_su > 0) & (d_giu > 0), ombra * (.74 + .26 * m) * ciglia, ciglia), luce)
riduci = lambda q: q.reshape(A, S, L, S).mean((1, 3))
im = np.stack([riduci(gaussian_filter(aperto, S * .6)), riduci(alto), riduci(gaussian_filter(luce, S * .8))], -1)
Image.fromarray((im.clip(0, 1) * 255 + .5).astype(np.uint8)).save(CARTELLA + 'occhi.webp', lossless=True)

# iride: 128 punti, raggio dell'iride = metà lato; pupilla, corona chiara, fibre a raggiera, bordo scuro
N, caso = 128, np.random.default_rng(1942)
v, u = np.mgrid[-1:1:N * S * 1j, -1:1:N * S * 1j]
r, ang = np.hypot(u, v), np.arctan2(v, u)
giro = lambda n, morbido: gaussian_filter1d(caso.normal(size=n), morbido, mode='wrap')
def fibre(n, morbido, torce):
    g = giro(n, morbido); g /= np.abs(g).max()
    return g[(((ang + torce * r) / (2 * np.pi) % 1) * n).astype(int) % n]
f = .55 * fibre(720, 2.2, .25) + .45 * fibre(360, 3, -.2)
medio, scuro, chiaro = (np.array(c) for c in OCCHI['iride'])
sf = lambda a, b, q: (lambda t: t * t * (3 - 2 * t))(np.clip((q - a) / (b - a), 0, 1))
col = medio * (1 + .34 * f[..., None])
col = col + (chiaro - medio) * (np.exp(-((r - .50 - .05 * f) / .10) ** 2) * .75)[..., None]
col = col + (scuro - col) * (sf(.72, .98, r))[..., None]
col = col * (1 - .985 * (1 - sf(.36, .43, r)))[..., None]
col = col.reshape(N, S, N, S, 3).mean((1, 3))
Image.fromarray((col.clip(0, 1) * 255 + .5).astype(np.uint8)).save(CARTELLA + 'iride.webp', lossless=True)
