#!/usr/bin/env python3
"""Cuoce le risorse delle nuvole, tutte da zero (nessun file esterno). Uso: /opt/venv-mondo/bin/python cuoci.py
- risorse/rumore_base.bin    128^3 L8: Perlin-Worley (tecnica di A. Schneider, «Nubis», SIGGRAPH 2015)
- risorse/rumore_fine.bin    32^3 L8: Worley a tre frequenze, per sfrangiare i bordi
- risorse/blu.bin            64x64 L8: rumore blu (void-and-cluster di R. Ulichney, 1993)
- risorse/sagome_a.bin, _b   512x512 RGBA8: 4 sbuffi con la luce da 6 direzioni («six-way lighting»), per i telefoni
I file si ripetono senza cuciture e il seme è fisso: stesso script, stessi byte."""
import pathlib
import numpy as np
from scipy.ndimage import map_coordinates

QUI = pathlib.Path(__file__).resolve().parent / "risorse"
SEME = 1942


def punti(n):
    return [(np.arange(n, dtype=np.float32) + 0.5) / n for _ in range(3)]


def worley(n, f, rng):
    """1 al centro delle bolle, 0 lontano: rumore a celle periodico."""
    pts = rng.random((f, f, f, 3), dtype=np.float32)
    x = (np.arange(n, dtype=np.float32) + 0.5) / n * f
    cella = np.floor(x).astype(np.int32)
    fr = x - cella
    Z, Y, X = np.meshgrid(cella, cella, cella, indexing="ij")
    fz, fy, fx = np.meshgrid(fr, fr, fr, indexing="ij")
    best = np.full((n, n, n), 9.0, np.float32)
    for dz in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                p = pts[(Z + dz) % f, (Y + dy) % f, (X + dx) % f]
                d = (dx + p[..., 0] - fx) ** 2 + (dy + p[..., 1] - fy) ** 2 + (dz + p[..., 2] - fz) ** 2
                np.minimum(best, d, out=best)
    return 1.0 - np.clip(np.sqrt(best), 0, 1)


def perlin(n, f, rng):
    g = rng.normal(size=(f, f, f, 3)).astype(np.float32)
    g /= np.linalg.norm(g, axis=-1, keepdims=True)
    x = (np.arange(n, dtype=np.float32) + 0.5) / n * f
    c = np.floor(x).astype(np.int32)
    fr = x - c
    Z, Y, X = np.meshgrid(c, c, c, indexing="ij")
    fz, fy, fx = np.meshgrid(fr, fr, fr, indexing="ij")
    s = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
    tot = 0.0
    for dz in (0, 1):
        for dy in (0, 1):
            for dx in (0, 1):
                gr = g[(Z + dz) % f, (Y + dy) % f, (X + dx) % f]
                v = gr[..., 0] * (fx - dx) + gr[..., 1] * (fy - dy) + gr[..., 2] * (fz - dz)
                peso = (s(fx) if dx else 1 - s(fx)) * (s(fy) if dy else 1 - s(fy)) * (s(fz) if dz else 1 - s(fz))
                tot = tot + v * peso
    return np.clip(tot * 0.9 + 0.5, 0, 1)


def stira(v, basso=0.5, alto=99.5):
    a, b = np.percentile(v, [basso, alto])
    return np.clip((v - a) / (b - a), 0, 1)


def scrivi(nome, v):
    (QUI / nome).write_bytes((np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8).tobytes())
    print(f"{nome}: {(QUI / nome).stat().st_size / 1048576:.2f} MB")


def scrivi_mip(nome, v):
    """tutti i livelli ridotti uno dopo l'altro (128, 64, ... 1), come li vuole la scheda video."""
    pezzi = []
    while True:
        pezzi.append((np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8).tobytes())
        if v.shape[0] == 1:
            break
        m = v.shape[0] // 2
        v = v.reshape(m, 2, m, 2, m, 2).mean((1, 3, 5))
    (QUI / nome).write_bytes(b"".join(pezzi))
    print(f"{nome}: {(QUI / nome).stat().st_size / 1048576:.2f} MB (con i livelli ridotti)")


def rumore_base(n, rng):
    pf = sum(perlin(n, f, rng) * a for f, a in ((4, 0.57), (8, 0.29), (16, 0.14)))
    wb = worley(n, 5, rng) * 0.625 + worley(n, 10, rng) * 0.25 + worley(n, 20, rng) * 0.125
    wa = worley(n, 9, rng) * 0.6 + worley(n, 18, rng) * 0.25 + worley(n, 36, rng) * 0.15
    pw = wb + stira(pf) * (1.0 - wb)                       # Perlin dilatato dalle bolle
    return stira(np.clip((pw - (wa - 1.0)) / (2.0 - wa), 0, 1) * 0.45 + wa * 0.55, 1.0, 99.0)


def rumore_fine(n, rng):
    return stira(worley(n, 3, rng) * 0.6 + worley(n, 6, rng) * 0.27 + worley(n, 11, rng) * 0.13)


def blu(n, rng):
    """void-and-cluster: ordina i punti in modo che ogni soglia sia sparsa in modo uniforme."""
    d = np.minimum(np.arange(n), n - np.arange(n))
    nucleo = np.exp(-(d[:, None] ** 2 + d[None, :] ** 2) / (2 * 1.9 ** 2))
    K = np.fft.rfft2(nucleo)
    bit = np.zeros((n, n), bool)
    bit.flat[rng.choice(n * n, n * n // 10, replace=False)] = True
    energia = np.fft.irfft2(np.fft.rfft2(bit) * K, s=(n, n))
    metti = lambda i, s: np.roll(np.roll(nucleo, i // n, 0), i % n, 1) * s
    for _ in range(n * n):
        stretto = np.argmax(np.where(bit, energia, -1e9))
        bit.flat[stretto] = False
        energia += metti(stretto, -1)
        vuoto = np.argmin(np.where(bit, 1e9, energia))
        bit.flat[vuoto] = True
        energia += metti(vuoto, 1)
        if vuoto == stretto:
            break
    rango = np.zeros((n, n))
    b, e, uni = bit.copy(), energia.copy(), int(bit.sum())
    for r in range(uni - 1, -1, -1):
        i = np.argmax(np.where(b, e, -1e9))
        b.flat[i] = False
        e += metti(i, -1)
        rango.flat[i] = r
    b, e = bit.copy(), energia.copy()
    for r in range(uni, n * n):
        i = np.argmin(np.where(b, 1e9, e))
        b.flat[i] = True
        e += metti(i, 1)
        rango.flat[i] = r
    return rango / (n * n - 1)


def sbuffo(base, fine, rng, lato=256, fondo=112):
    """uno sbuffo di cumulo visto di fronte: x destra, y su, z verso chi guarda. Ritorna le due texture RGBA."""
    g = (np.arange(lato, dtype=np.float32) + 0.5) / lato * 2 - 1
    gz = (np.arange(fondo, dtype=np.float32) + 0.5) / fondo * 2 - 1
    Z, Y, X = np.meshgrid(gz, g[::-1], g, indexing="ij")

    def leggi(t, freq, sposta):
        n = t.shape[0]
        c = [((a * freq + s) % 1.0) * n - 0.5 for a, s in zip((Z, Y, X), sposta)]
        return map_coordinates(t, c, order=1, mode="grid-wrap")

    # un corpo centrale e tante gobbe sulla sua superficie, più fitte in alto: il «cavolfiore»
    corpo = np.clip((0.56 - np.sqrt(X ** 2 + (Y * 1.12) ** 2 + Z ** 2)) / 0.56 * 2.4, 0, 1)
    for _ in range(26):
        u = rng.normal(size=3)
        u /= np.linalg.norm(u)
        u[1] = abs(u[1]) * 0.9 - 0.25
        c = u * rng.uniform(0.40, 0.58)
        r = rng.uniform(0.17, 0.34)
        d = np.sqrt((X - c[0]) ** 2 + (Y - c[1]) ** 2 + (Z - c[2]) ** 2)
        corpo = np.maximum(corpo, np.clip((r - d) / r * 2.2, 0, 1))
    off = rng.random(3)
    n1 = leggi(base, 0.62, off)
    n2 = leggi(fine, 1.7, off[::-1])
    d = np.clip((corpo - (1 - n1) * 0.62) * 2.4, 0, 1)
    d = np.clip(d - (1 - n2) * 0.55 * (1 - d), 0, 1)
    d *= np.clip((0.97 - np.sqrt(X ** 2 + Y ** 2 + Z ** 2)) / 0.12, 0, 1)      # niente tagli sul quadrato
    sigma = 17.0
    ds = d * sigma
    passo = 2.0 / fondo, 2.0 / lato, 2.0 / lato
    davanti = lambda od: np.exp(-od * 0.55) * 0.75 + np.exp(-od * 0.13) * 0.25   # un po' di luce rimbalza dentro

    def profondita(asse, verso):
        v = ds * passo[asse]
        if verso > 0:                       # la luce entra dalla fine dell'asse
            return np.flip(np.cumsum(np.flip(v, asse), asse), asse) - v * 0.5
        return np.cumsum(v, asse) - v * 0.5

    # asse 0 = z (cresce verso chi guarda), asse 1 = righe (cresce verso il basso), asse 2 = x (cresce a destra)
    luci = {"destra": (2, 1), "sinistra": (2, -1), "sopra": (1, -1), "sotto": (1, 1), "davanti": (0, 1), "dietro": (0, -1)}
    opaco = 1 - np.exp(-ds * passo[0])
    prima = np.cumprod(np.flip(1 - opaco, 0), 0)
    vista = np.flip(np.concatenate([np.ones((1, lato, lato), np.float32), prima[:-1]]), 0)   # quanto si vede ogni fetta
    peso = vista * opaco
    alfa = peso.sum(0)
    col = {k: (davanti(profondita(*v)) * peso).sum(0) / np.maximum(alfa, 1e-4) for k, v in luci.items()}
    spessore = (d * passo[0]).sum(0)
    a = np.stack([col["destra"], col["sopra"], col["dietro"], alfa], -1)
    b = np.stack([col["sinistra"], col["sotto"], col["davanti"], np.clip(spessore / 0.9, 0, 1)], -1)
    vuoto = alfa < 0.004
    for t in (a, b):
        t[..., :3][vuoto] = 0.5
    return a, b


if __name__ == "__main__":
    QUI.mkdir(exist_ok=True)
    rng = np.random.default_rng(SEME)
    base = rumore_base(128, rng)
    fine = rumore_fine(32, rng)
    scrivi_mip("rumore_base.bin", base)
    scrivi("rumore_fine.bin", fine)
    scrivi("blu.bin", blu(64, rng))
    A = np.zeros((512, 512, 4), np.float32)
    B = np.zeros_like(A)
    for i in range(4):
        a, b = sbuffo(base.astype(np.float32), fine.astype(np.float32), rng)
        y, x = divmod(i, 2)
        A[y * 256:(y + 1) * 256, x * 256:(x + 1) * 256] = a
        B[y * 256:(y + 1) * 256, x * 256:(x + 1) * 256] = b
    scrivi("sagome_a.bin", A)
    scrivi("sagome_b.bin", B)
    try:    # anteprima da guardare: illuminata da sopra a destra, su azzurro
        from PIL import Image
        luce = A[..., 0] * 0.45 + A[..., 1] * 0.75
        img = np.array([0.25, 0.45, 0.75]) * (1 - A[..., 3:]) + (luce[..., None] * 0.9 + 0.08) * A[..., 3:]
        Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save("/tmp/nuvole_sbuffi.png")
    except ImportError:
        pass
