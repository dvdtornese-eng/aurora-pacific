#!/usr/bin/env python3
"""Cuoce le risorse delle nuvole, tutte da zero (nessun file esterno). Uso: /opt/venv-mondo/bin/python cuoci.py [rumori|forme|atlante]
- risorse/rumore_base.bin    128^3 L8: Perlin-Worley (tecnica di A. Schneider, «Nubis», SIGGRAPH 2015)
- risorse/rumore_fine.bin    32^3 L8: Worley a tre frequenze, per sfrangiare i bordi
- risorse/blu.bin            64x64 L8: rumore blu (void-and-cluster di R. Ulichney, 1993)
- risorse/forme.bin          16 nuvole intere (80x56x80 a testa, due canali: distanza dalla superficie e cielo visibile), gzip
- risorse/forme_densita.bin  le stesse, solo la distanza a metà risoluzione: per densita() senza tenere 11 MB in memoria
- risorse/forme.json         per ogni nuvola: misure, impronta a terra, gobbe grandi
- risorse/atlante_a.png, _b  2048x1024: le stesse 16 nuvole viste di lato, da 40 gradi e dall'alto, luce da 6 direzioni
La forma a schermo è data da densita_nuvola(), che ha le sue copie in meteo.gd e volume/marcia.comp: se cambi l'una,
cambiano tutte. Il seme è fisso: stesso script, stessi byte."""
import gzip
import json
import pathlib
import sys
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter

QUI = pathlib.Path(__file__).resolve().parent / "risorse"
SEME = 1942

# ------------------------------------------------------------ le forme (le stesse costanti in meteo.gd e marcia.comp)
NX, NY, NZ = 80, 56, 80          # voxel di una nuvola
COLONNE, RIGHE = 4, 4            # come stanno le 16 nuvole nella texture 3D
SDF_PIENO = 0.4                  # la distanza salvata va da -0,2 a +0,2 raggi
SCALA_GOBBE = 920.0              # metri: lato del rumore base
SCALA_FINE = 230.0               # metri: lato del rumore fine
GOBBE_MAX = 170.0
GOBBE_R = 0.23
FINE = 46.0
MORBIDO_BASSO, MORBIDO_ALTO = 70.0, 28.0
BASE = 650.0

# nuvole: tipo, raggio di partenza (metri), altezza / raggio
TIPI = ["humilis"] * 4 + ["mediocris"] * 6 + ["congesto"] * 4 + ["cumulonembo"] * 2
RAGGIO = {"humilis": 420.0, "mediocris": 750.0, "congesto": 1050.0, "cumulonembo": 3600.0}
ASPETTO = {"humilis": 0.62, "mediocris": 0.76, "congesto": 1.5, "cumulonembo": 1.45}
VENTO_IN_QUOTA = np.array([0.82, 0.57])
# i quattro congesti sono tutti diversi, così all'orizzonte non sembrano coni in fila: piegato dal vento in quota, a due
# torri, con la cima piatta che si sfilaccia sottovento, massiccio a cupole. Altezza / raggio di ciascuno.
ASPETTO_CONGESTI = [1.6, 1.4, 1.22, 0.95]


# ------------------------------------------------------------ rumori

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


def byte(v):
    return (np.clip(v, 0, 1) * 255 + 0.5).astype(np.uint8)


def scrivi(nome, v):
    (QUI / nome).write_bytes(byte(v).tobytes())
    print(f"{nome}: {(QUI / nome).stat().st_size / 1048576:.2f} MB")


def scrivi_mip(nome, v):
    """tutti i livelli ridotti uno dopo l'altro (128, 64, ... 1), come li vuole la scheda video."""
    pezzi = []
    while True:
        pezzi.append(byte(v).tobytes())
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


def cuoci_rumori():
    rng = np.random.default_rng(SEME)
    scrivi_mip("rumore_base.bin", rumore_base(128, rng))
    scrivi("rumore_fine.bin", rumore_fine(32, rng))
    scrivi("blu.bin", blu(64, rng))


def leggi_rumori():
    base = np.frombuffer((QUI / "rumore_base.bin").read_bytes()[:128 ** 3], np.uint8).reshape(128, 128, 128)
    fine = np.frombuffer((QUI / "rumore_fine.bin").read_bytes(), np.uint8).reshape(32, 32, 32)
    return base.astype(np.float32) / 255.0, fine.astype(np.float32) / 255.0


# ------------------------------------------------------------ le forme

def aspetto_di(i):
    return ASPETTO_CONGESTI[i - TIPI.index("congesto")] if TIPI[i] == "congesto" else ASPETTO[TIPI[i]]


def gobbe(tipo, rng, i):
    """la nuvola come unione di palle (x, y, z, raggio) in unità di raggio; y = 0 è la base piatta.
    Tre ordini di grandezza: le masse, le bugne sulle masse, i riccioli sulle bugne (il «cavolfiore»)."""
    asp = aspetto_di(i)
    masse = []

    def disco(quante, raggio_min, raggio_max, lontano, alto):
        giro = rng.random() * 6.283
        for i in range(quante):
            a = giro + 6.283 * i / quante + rng.uniform(-0.45, 0.45)
            d = lontano * rng.uniform(0.35, 1.0)
            r = rng.uniform(raggio_min, raggio_max)
            masse.append([np.cos(a) * d, r * alto, np.sin(a) * d, r])

    if tipo == "humilis":
        disco(rng.integers(4, 7), 0.17, 0.30, 0.52, 0.35)
        masse.append([rng.uniform(-0.15, 0.15), 0.17, rng.uniform(-0.15, 0.15), 0.31])
    elif tipo == "mediocris":
        disco(rng.integers(5, 8), 0.19, 0.31, 0.50, 0.4)
        for _ in range(rng.integers(2, 4)):
            r = rng.uniform(0.21, 0.31)
            masse.append([rng.uniform(-0.22, 0.22), rng.uniform(0.24, max(0.25, asp - 0.18 - r)), rng.uniform(-0.22, 0.22), r])
        masse.append([0.0, 0.22, 0.0, 0.38])
    elif tipo == "congesto":
        v = VENTO_IN_QUOTA / np.linalg.norm(VENTO_IN_QUOTA)

        def torre(x, z, cima, r, piega=0.0, calo=0.91, da=0.32):
            y = da
            while y < cima - r * 0.6:
                sposta = v * piega * (y / cima) ** 1.5
                masse.append([x + sposta[0] + rng.uniform(-0.07, 0.07), y, z + sposta[1] + rng.uniform(-0.07, 0.07), r])
                y += r * 0.72
                r *= calo * rng.uniform(0.95, 1.05)
            masse.append([x + v[0] * piega, cima - r, z + v[1] * piega, r])

        k = i - TIPI.index("congesto")
        if k == 0:                  # piegato dal vento: la base sopravento, la cima che scappa sottovento
            disco(6, 0.20, 0.30, 0.42, 0.45)
            masse.append([-v[0] * 0.16, 0.3, -v[1] * 0.16, 0.42])
            torre(-v[0] * 0.26, -v[1] * 0.26, asp - 0.2, 0.34, piega=0.62)
            torre(-v[0] * 0.05, -v[1] * 0.05 + 0.2, (asp - 0.2) * 0.5, 0.28, piega=0.2)
        elif k == 1:                # due torri con la sella in mezzo, una più bassa
            disco(7, 0.21, 0.29, 0.46, 0.42)
            torre(-v[0] * 0.38, -v[1] * 0.38, asp - 0.2, 0.27)
            torre(v[0] * 0.40, v[1] * 0.40, (asp - 0.2) * 0.72, 0.29)
        elif k == 2:                # colonna sola con la cima piatta (la incudine di forma() la sfilaccia)
            disco(6, 0.20, 0.30, 0.44, 0.45)
            masse.append([0.0, 0.3, 0.0, 0.44])
            torre(-v[0] * 0.08, -v[1] * 0.08, asp - 0.2, 0.33, piega=0.14, calo=0.95)
        else:                       # massiccio largo a cupole di altezze diverse
            disco(8, 0.22, 0.32, 0.48, 0.5)
            giro = rng.random() * 6.283
            for t, alta in enumerate((1.0, 0.72, 0.6, 0.45)):
                ang = giro + t * 1.75
                lontano = 0.14 if t == 0 else 0.42
                torre(np.cos(ang) * lontano, np.sin(ang) * lontano, (asp - 0.2) * alta + 0.04, 0.31 - 0.02 * t, da=0.26)
    else:
        disco(9, 0.16, 0.24, 0.34, 0.5)
        for t in range(6):
            x, z = rng.uniform(-0.2, 0.2, 2)
            cima = (1.22 if t < 2 else rng.uniform(0.55, 1.0))
            y, r = 0.2, rng.uniform(0.19, 0.25)
            while y < cima - r * 0.5:
                masse.append([x + rng.uniform(-0.05, 0.05), y, z + rng.uniform(-0.05, 0.05), r])
                y += r * 0.7
                r *= rng.uniform(0.9, 1.0)
            masse.append([x, cima - r * 0.7, z, r * 0.9])

    def su_superficie(madri, quante, lo, hi, probabilita, sotto):
        figlie = []
        for x, y, z, r in madri:
            for _ in range(quante):
                if rng.random() > probabilita:
                    continue
                u = rng.normal(size=3)
                u /= np.linalg.norm(u)
                u[1] = abs(u[1]) if rng.random() > sotto else -abs(u[1]) * 0.4
                rr = r * rng.uniform(lo, hi)
                c = np.array([x, y, z]) + u * r * 0.88
                figlie.append([c[0], c[1], c[2], rr])
        return figlie

    bugne = su_superficie(masse, 11 if tipo != "cumulonembo" else 7, 0.30, 0.52, 1.0, 0.22)
    riccioli = su_superficie(bugne, 5 if tipo != "cumulonembo" else 2, 0.30, 0.50, 0.75, 0.15)

    def dentro(palle):
        for p in palle:
            x, y, z, r = p
            d = np.hypot(x, z)
            if d + r > 0.78:                                   # niente oltre il bordo del riquadro
                k = max(0.78 - r, 0.0) / max(d, 1e-6)
                p[0], p[2] = x * k, z * k
            p[1] = min(max(y, 0.0), asp - 0.2 - r)
        return palle

    return dentro(masse), dentro(bugne), dentro(riccioli)


def voxel(asp):
    x = (np.arange(NX, dtype=np.float32) + 0.5) / NX * 2 - 1
    y = (np.arange(NY, dtype=np.float32) + 0.5) / NY * asp
    z = (np.arange(NZ, dtype=np.float32) + 0.5) / NZ * 2 - 1
    return x, y, z


def unione(sdf, assi, palle, k):
    """unione morbida: ogni palla tocca solo i voxel vicini."""
    x, y, z = assi
    margine = 0.25
    for cx, cy, cz, r in palle:
        lim = [np.searchsorted(a, [c - r - margine, c + r + margine]) for a, c in ((x, cx), (y, cy), (z, cz))]
        sx, sy, sz = (slice(int(a), int(b)) for a, b in lim)
        Z, Y, X = np.meshgrid(z[sz] - cz, y[sy] - cy, x[sx] - cx, indexing="ij")
        d = np.sqrt(X * X + Y * Y + Z * Z) - r
        pezzo = sdf[sz, sy, sx]
        h = np.clip(0.5 + 0.5 * (pezzo - d) / k, 0, 1)
        sdf[sz, sy, sx] = pezzo + (d - pezzo) * h - k * h * (1 - h)


def incudine(sdf, assi, quota=1.14, spessa=0.13, mezza=(0.55, 0.40), avanti=0.22):
    """disco schiacciato in cima al cumulonembo, tirato sottovento e sfilacciato."""
    x, y, z = assi
    Z, Y, X = np.meshgrid(z, y, x, indexing="ij")
    v = VENTO_IN_QUOTA / np.linalg.norm(VENTO_IN_QUOTA)
    lungo = X * v[0] + Z * v[1] - avanti
    traverso = -X * v[1] + Z * v[0]
    # orlo frastagliato e spessore che cambia: non un disco
    rng = np.random.default_rng(SEME + 99)
    mosso = lambda f: map_coordinates(rng.random((f, f)).astype(np.float32), [(Z * 0.5 + 0.5) * f, (X * 0.5 + 0.5) * f],
                                      order=3, mode="grid-wrap")
    n1, n2 = mosso(7) - 0.5, mosso(19) - 0.5
    q = np.sqrt((lungo / mezza[0]) ** 2 + (traverso / mezza[1]) ** 2) + n1 * 0.55 + n2 * 0.3
    meta = spessa * np.clip(1.15 - q * 0.9, 0.05, 1.0) * (1.0 + n2)
    d = np.maximum((q - 1.0) * 0.3, np.abs(Y - quota - 0.06 * q) - meta)
    d = np.maximum(d, np.hypot(X, Z) - 0.78)
    np.minimum(sdf, d, out=sdf)


def forma(i, rng):
    tipo = TIPI[i]
    asp = aspetto_di(i)
    assi = voxel(asp)
    masse, bugne, riccioli = gobbe(tipo, rng, i)
    sdf = np.full((NZ, NY, NX), 0.6, np.float32)
    unione(sdf, assi, masse, 0.09)
    unione(sdf, assi, bugne, 0.035)
    unione(sdf, assi, riccioli, 0.015)
    if tipo == "cumulonembo":
        incudine(sdf, assi)
    elif i == TIPI.index("congesto") + 2:
        incudine(sdf, assi, quota=asp - 0.3, spessa=0.085, mezza=(0.56, 0.36), avanti=0.18)
    R = RAGGIO[tipo]
    s = np.clip(0.5 - sdf / SDF_PIENO, 0, 1)
    # cielo visibile da ogni punto: quanta nuvola c'è sopra (liscio, così il ventre non va a blocchi)
    dy = asp * R / NY
    pieno = np.clip(-sdf * R / 60.0, 0, 1)
    sopra = np.flip(np.cumsum(np.flip(pieno, 1), 1), 1) - pieno * 0.5
    cielo = np.exp(-sopra * dy / (240.0 if tipo != "cumulonembo" else 1100.0))
    cielo = gaussian_filter(cielo, 1.6)
    impronta = (s.max(1) > 0.5)                                  # (z, x)
    grandi = sorted(masse, key=lambda p: -(p[3] ** 2) * (0.6 + p[1]))[:7]
    return s, cielo, impronta, grandi


def cuoci_forme():
    rng = np.random.default_rng(SEME + 7)
    tex = np.zeros((NZ * RIGHE, NY, NX * COLONNE, 2), np.uint8)
    elenco = []
    for i, tipo in enumerate(TIPI):
        s, cielo, impronta, grandi = forma(i, rng)
        r, c = divmod(i, COLONNE)
        fetta = tex[r * NZ:(r + 1) * NZ, :, c * NX:(c + 1) * NX]
        fetta[..., 0] = byte(s)
        fetta[..., 1] = byte(cielo)
        # impronta ridotta a 20x20 (una riga = un numero a 20 bit)
        m = impronta.reshape(20, 4, 20, 4).mean((1, 3)) > 0.3
        larga = impronta.reshape(20, 4, 20, 4).any((1, 3))
        cima = np.nonzero((s > 0.5).any((0, 2)))[0]
        elenco.append({
            "tipo": tipo, "raggio": RAGGIO[tipo], "aspetto": aspetto_di(i),
            "cima": round(float(cima[-1] + 1) / NY, 3),
            "impronta": [int(sum(1 << k for k in range(20) if m[j, k])) for j in range(20)],
            "larga": [int(sum(1 << k for k in range(20) if larga[j, k])) for j in range(20)],
            "gobbe": [[round(float(v), 3) for v in p] for p in grandi],
        })
        print(f"forma {i} {tipo}: impronta {m.mean() * 100:.0f}% del riquadro")
    # per densita() (processore) basta la distanza dalla superficie a metà risoluzione, forma dopo forma: la forma
    # intera in memoria peserebbe 11 MB, questa 0,7
    piccole = np.empty((len(TIPI), NZ // 2, NY // 2, NX // 2), np.uint8)
    for i in range(len(TIPI)):
        r, c = divmod(i, COLONNE)
        v = tex[r * NZ:(r + 1) * NZ, :, c * NX:(c + 1) * NX, 0].astype(np.float32)
        piccole[i] = (v.reshape(NZ // 2, 2, NY // 2, 2, NX // 2, 2).mean((1, 3, 5)) + 0.5).astype(np.uint8)
    (QUI / "forme_densita.bin").write_bytes(gzip.compress(piccole.tobytes(), 9, mtime=0))
    # mtime=0: stessi byte a ogni cottura
    (QUI / "forme.bin").write_bytes(gzip.compress(tex.tobytes(), 9, mtime=0))
    (QUI / "forme.json").write_text(json.dumps({"voxel": [NX, NY, NZ], "colonne": COLONNE, "righe": RIGHE, "forme": elenco},
                                               separators=(",", ":")) + "\n")
    print(f"forme.bin: {(QUI / 'forme.bin').stat().st_size / 1048576:.2f} MB (in memoria {tex.nbytes / 1048576:.1f} MB)")


# ------------------------------------------------------------ l'atlante per i telefoni

def campiona(tabella, coord, modo):
    return map_coordinates(tabella, coord, order=1, mode=modo, prefilter=False, output=np.float32)


def densita_nuvola(s_tex, R, h, x, y, z, base_n, fine_n, piega=None):
    """la densità di una nuvola in punti dati in metri rispetto al suo centro (y dalla base). La stessa di marcia.comp."""
    lx, ly, lz = x / R, y / h, z / R
    u = np.clip((lx * 0.5 + 0.5) * NX - 0.5, 0, NX - 1)
    v = np.clip(ly * NY - 0.5, 0, NY - 1)
    w = np.clip((lz * 0.5 + 0.5) * NZ - 0.5, 0, NZ - 1)
    s = campiona(s_tex, [w, v, u], "nearest")
    s[(np.abs(lx) >= 1) | (np.abs(lz) >= 1) | (ly < 0) | (ly >= 1)] = 0
    d = np.zeros_like(s)
    k = s > 0
    if not k.any():
        return d
    x, y, z, ly, s = x[k], y[k], z[k], ly[k], s[k]
    sdf = (0.5 - s) * SDF_PIENO * R
    qy = y + BASE

    def rumore(tab, scala):
        n = tab.shape[0]
        return campiona(tab, [((a / scala) % 1.0) * n - 0.5 for a in (z, qy, x)], "grid-wrap")

    n1 = rumore(base_n, SCALA_GOBBE)
    sdf += (0.52 - n1) * min(GOBBE_MAX, GOBBE_R * R)
    f = rumore(fine_n, SCALA_FINE)
    t = np.clip(ly * 3.0, 0, 1)
    sdf += (f + (1 - 2 * f) * t - 0.5) * FINE
    morbido = MORBIDO_BASSO + (MORBIDO_ALTO - MORBIDO_BASSO) * np.clip(ly * 2.5, 0, 1)
    b = np.clip((y - n1 * 110.0 + 75.0) / 80.0, 0, 1)          # base piatta ma non tagliata col righello
    d[k] = np.clip(-sdf / morbido, 0, 1) * b * b * (3 - 2 * b)
    if piega is not None:                                       # pieghe fra le bugne: come g_piega in marcia.comp
        p = np.clip((n1 + (f - 0.5) * 0.5 - 0.32) / 0.40, 0, 1)
        piega[k] = p * p * (3 - 2 * p)
    return d


def vista(s_tex, cielo_tex, R, h, gradi, larghezza, altezza, base_n, fine_n, fondo=80):
    """la nuvola vista con una camera alzata di `gradi`: x destra, y su, z verso chi guarda (proiezione parallela)."""
    e = np.radians(gradi)
    se, ce = np.float32(np.sin(e)), np.float32(np.cos(e))
    H = h * ce + 2 * R * se
    D = R * ce + h * 0.5 * se
    g = lambda n: (np.arange(n, dtype=np.float32) + 0.5) / n * 2 - 1
    W, V, U = np.meshgrid(g(fondo) * D, -g(altezza) * H * 0.5, g(larghezza) * R, indexing="ij")
    X = U
    Y = h * 0.5 + V * ce + W * se
    Z = -V * se + W * ce
    piega = np.ones_like(X, np.float32)
    d = densita_nuvola(s_tex, R, h, X, Y, Z, base_n, fine_n, piega)
    piega = 0.62 + 0.38 * piega                                      # NUV_PIEGA
    ao = campiona(cielo_tex, [np.clip((Z / R * 0.5 + 0.5) * NZ - 0.5, 0, NZ - 1), np.clip(Y / h * NY - 0.5, 0, NY - 1),
                              np.clip((X / R * 0.5 + 0.5) * NX - 0.5, 0, NX - 1)], "nearest")
    passi = (2 * D / fondo, H / altezza, 2 * R / larghezza)          # metri lungo (verso, su, destra)
    ext = 0.05
    # un po' di luce rimbalza dentro: la stessa curva di luce_sole() in volume/marcia.comp, stessa estinzione
    luce = lambda od: np.exp(-od * 0.34) * 0.84 + np.exp(-od * 0.05) * 0.16

    def attraverso(asse, da_fine):
        v = d * np.float32(ext * passi[asse])
        if da_fine:                          # la luce entra dalla fine dell'asse
            return luce(np.flip(np.cumsum(np.flip(v, asse), asse), asse) - v * 0.5)
        return luce(np.cumsum(v, asse) - v * 0.5)

    opaco = 1 - np.exp(-d * np.float32(ext * passi[0]))
    prima = np.cumprod(np.flip(1 - opaco, 0), 0)
    visto = np.flip(np.concatenate([np.ones((1, altezza, larghezza), np.float32), prima[:-1]]), 0)
    peso = visto * opaco
    alfa = peso.sum(0)
    # asse 0 = verso chi guarda, asse 1 = righe (cresce verso il basso), asse 2 = destra
    luci = {"destra": (2, True), "sinistra": (2, False), "sopra": (1, False), "sotto": (1, True),
            "davanti": (0, True), "dietro": (0, False)}
    col = {k: (attraverso(*v) * piega * peso).sum(0) for k, v in luci.items()}
    col["cielo"] = (ao * (0.4 + 0.6 * piega) * peso).sum(0)
    a = np.stack([col["destra"], col["sopra"], col["dietro"]], -1)
    b = np.stack([col["sinistra"], col["sotto"], col["davanti"], col["cielo"]], -1)
    # dove non c'è nuvola il colore è quello dei vicini: i livelli ridotti non scuriscono l'orlo
    sfoca = lambda t: gaussian_filter(t, (3, 3, 0))
    pa, pb, pp = sfoca(a), sfoca(b), np.maximum(gaussian_filter(alfa, 3), 1e-4)[..., None]
    m = alfa[..., None] > 0.02
    lontano = (pp < 2e-3)
    A = np.where(m, a / np.maximum(alfa, 1e-4)[..., None], np.where(lontano, 0.5, pa / pp))
    B = np.where(m, b / np.maximum(alfa, 1e-4)[..., None], np.where(lontano, 0.5, pb / pp))
    return np.concatenate([A, alfa[..., None]], -1), B


# (inclinazione, riga nel blocco, altezza della cella)
VISTE = [(0.0, 0, 176), (32.0, 176, 176), (90.0, 352, 160)]


def cuoci_atlante():
    from PIL import Image
    base_n, fine_n = leggi_rumori()
    info = json.loads((QUI / "forme.json").read_text())
    tex = np.frombuffer(gzip.decompress((QUI / "forme.bin").read_bytes()), np.uint8).reshape(NZ * RIGHE, NY, NX * COLONNE, 2)
    A = np.zeros((1024, 2048, 4), np.uint8)
    B = np.zeros_like(A)
    A[..., :3] = B[..., :3] = 128
    for i, f in enumerate(info["forme"]):
        r, c = divmod(i, COLONNE)
        fetta = tex[r * NZ:(r + 1) * NZ, :, c * NX:(c + 1) * NX].astype(np.float32) / 255.0
        R, h = f["raggio"], f["raggio"] * f["aspetto"]
        for gradi, y0, alto in VISTE:
            a, b = vista(np.ascontiguousarray(fetta[..., 0]), np.ascontiguousarray(fetta[..., 1]), R, h, gradi, 256, alto, base_n, fine_n)
            x0, yy = (i % 8) * 256, (i // 8) * 512 + y0
            A[yy:yy + alto, x0:x0 + 256] = byte(a)
            B[yy:yy + alto, x0:x0 + 256] = byte(b)
        print(f"atlante {i}", flush=True)
    for nome, v in (("atlante_a.png", A), ("atlante_b.png", B)):
        Image.fromarray(v, "RGBA").save(QUI / nome, optimize=True)
        print(f"{nome}: {(QUI / nome).stat().st_size / 1048576:.2f} MB")
    # anteprima da guardare: sole da sopra a destra, su azzurro
    a, b = A.astype(np.float32) / 255, B.astype(np.float32) / 255
    col = (a[..., 0] * 0.3 + a[..., 1] * 0.6 + b[..., 2] * 0.3)[..., None] * np.array([1.0, 0.96, 0.9]) * 0.85 \
        + b[..., 3:] * np.array([0.16, 0.22, 0.32])
    img = np.array([0.22, 0.42, 0.72]) * (1 - a[..., 3:]) + col * a[..., 3:]
    Image.fromarray(byte(img)).save("/tmp/nuvole_atlante.png")


if __name__ == "__main__":
    QUI.mkdir(exist_ok=True)
    cosa = sys.argv[1:] or ["rumori", "forme", "atlante"]
    for nome, fa in (("rumori", cuoci_rumori), ("forme", cuoci_forme), ("atlante", cuoci_atlante)):
        if nome in cosa:
            fa()
