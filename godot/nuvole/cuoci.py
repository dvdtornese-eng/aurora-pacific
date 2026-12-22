#!/usr/bin/env python3
"""Cuoce le risorse delle nuvole, tutte da zero (nessun file esterno). Uso: /opt/venv-mondo/bin/python cuoci.py [rumori|forme|atlante]
- risorse/rumore_piccolo.bin una fetta 128x128 e il livello da 64^3 di rumore_base.bin: ciò che ne usano meteo e sagome (il browser riceve solo questo)
- risorse/rumore_base.bin    128^3 L8: Perlin-Worley (tecnica di A. Schneider, «Nubis», SIGGRAPH 2015)
- risorse/rumore_fine.bin    32^3 L8: Worley a tre frequenze, per sfrangiare i bordi
- risorse/blu.bin            64x64 L8: rumore blu (void-and-cluster di R. Ulichney, 1993)
- risorse/forme.bin          16 nuvole intere (80x56x80 a testa, due canali: distanza dalla superficie e cielo visibile), gzip
- risorse/forme_densita.bin  le stesse, solo la distanza a metà risoluzione: per densita() senza tenere 11 MB in memoria
- risorse/forme.json         per ogni nuvola: misure, impronta a terra, gobbe grandi
- risorse/atlante_a.png, _b  2048x1024: le stesse 16 nuvole viste di lato, da 32 gradi e dall'alto, luce da 6 direzioni
- risorse/atlante_contorni.json  per ogni vista il riquadro della cella e il poligono di otto punti attorno al disegno
La forma a schermo è data da densita_nuvola(), che ha le sue copie in meteo.gd e volume/marcia.comp: se cambi l'una,
cambiano tutte. Il seme è fisso: stesso script, stessi byte."""
import gzip
import json
import pathlib
import sys
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter, binary_dilation, zoom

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
    b = (QUI / "rumore_base.bin").read_bytes()
    (QUI / "rumore_piccolo.bin").write_bytes(b[:128 ** 2] + b[128 ** 3:128 ** 3 + 64 ** 3])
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
        # cumulonembo: una torre robusta che si allarga salendo, stretta fra torri minori di altezze diverse, e in cima una
        # cupola che buca l'incudine (la stende forma())
        v = VENTO_IN_QUOTA / np.linalg.norm(VENTO_IN_QUOTA)
        disco(10, 0.17, 0.25, 0.50, 0.55)
        y, r = 0.25, 0.33
        while y < 0.94:
            masse.append([v[0] * 0.14 * y + rng.uniform(-0.05, 0.05), y, v[1] * 0.14 * y + rng.uniform(-0.05, 0.05), r])
            y += r * 0.45
            r *= rng.uniform(0.98, 1.05)
        masse.append([v[0] * 0.06, 1.04, v[1] * 0.06, 0.20])
        giro = rng.random() * 6.283
        for t, alta in enumerate((0.86, 0.68, 0.56, 0.44, 0.36)):
            ang = giro + t * 2.4 + rng.uniform(-0.3, 0.3)
            lontano = 0.33 + 0.05 * t
            y, r = 0.18, 0.21 - 0.008 * t
            while y < alta - r * 0.6:
                masse.append([np.cos(ang) * lontano + rng.uniform(-0.04, 0.04), y, np.sin(ang) * lontano + rng.uniform(-0.04, 0.04), r])
                y += r * 0.62
                r *= rng.uniform(0.92, 1.0)
            masse.append([np.cos(ang) * lontano * 0.95, alta - r, np.sin(ang) * lontano * 0.95, r])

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

    bugne = su_superficie(masse, 11, 0.30, 0.52, 1.0, 0.22)
    riccioli = su_superficie(bugne, 5 if tipo != "cumulonembo" else 3, 0.30, 0.50, 0.75, 0.15)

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


def incudine(sdf, assi, quota=1.14, spessa=0.13, mezza=(0.55, 0.40), avanti=0.22, attacco=0.0):
    """disco schiacciato in cima al cumulonembo, tirato sottovento e sfilacciato. Con `attacco` si fonde con la torre che lo
    regge (la torre si apre come un calice) e di sotto sale verso l'orlo, che resta un velo."""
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
    d = np.maximum((q - 1.0) * 0.3, np.abs(Y - quota - (0.06 if attacco == 0 else 0.10) * q) - meta)
    d = np.maximum(d, np.hypot(X, Z) - 0.78)
    if attacco == 0:
        np.minimum(sdf, d, out=sdf)
        return
    h = np.clip(0.5 + 0.5 * (sdf - d) / attacco, 0, 1)
    sdf[:] = sdf + (d - sdf) * h - attacco * h * (1 - h)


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
        incudine(sdf, assi, quota=1.09, spessa=0.17, mezza=(0.70, 0.54), avanti=0.16 if i % 2 == 0 else 0.26, attacco=0.20)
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


def densita_nuvola(s_tex, R, h, x, y, z, base_n, fine_n, piega=None, fine=FINE, cima=0.0, grana=1.0, largo=1.0):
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
        return campiona(tab, [((a / (scala * largo)) % 1.0) * n - 0.5 for a in (z, qy, x)], "grid-wrap")

    n1 = rumore(base_n, SCALA_GOBBE)
    sdf += (0.52 - n1) * min(GOBBE_MAX * largo, GOBBE_R * R) * grana
    f = rumore(fine_n, SCALA_FINE)
    t = np.clip(ly * 3.0, 0, 1)
    sdf += (f + (1 - 2 * f) * t - 0.5) * fine * largo
    if cima > 0:                                                # solo nell'atlante: il cavolfiore in cima
        cavoli = rumore(base_n, (2.1 * R + 250.0) / largo)
        sdf -= (cavoli - 0.5) * cima * R * np.clip((ly - 0.22) * 2.5, 0, 1)
    morbido = (MORBIDO_BASSO + (MORBIDO_ALTO - MORBIDO_BASSO) * np.clip(ly * 2.5, 0, 1)) * largo
    b = np.clip((y - n1 * 110.0 + 75.0) / 80.0, 0, 1)          # base piatta ma non tagliata col righello
    d[k] = np.clip(-sdf / morbido, 0, 1) * b * b * (3 - 2 * b)
    if piega is not None:                                       # pieghe fra le bugne: come g_piega in marcia.comp
        p = np.clip((n1 + (f - 0.5) * 0.5 - 0.32) / 0.40, 0, 1)
        piega[k] = p * p * (3 - 2 * p)
    return d


# ogni cella dell'atlante è ritagliata sulla nuvola: più punti sul disegno e cartelli senza angoli vuoti
PADDING = 7                      # punti di cella vuoti attorno al disegno, perché i livelli ridotti non si mischino
CELLA_GRANA = 20.0               # metri del rumore fine che restano nell'atlante (46 nella marcia: qui farebbe grumi)
GRUMI = 0.45                     # quanto restano le bugne piccole del rumore grande: troppe, fanno il batuffolo
LISCIA = 1.6                     # voxel: la forma si leviga un poco, i riccioli più piccoli spariscono (restano le masse)
CAVOLFIORE = 0.11                # gobbe in più in cima, in raggi
MASSE = 0.11                     # sfocatura che lascia le grandi masse, in raggi
EST = 0.05                       # estinzione per metro
# il cumulonembo è tre volte e mezza un congesto: con le stesse bugne in metri nell'atlante sembrava un ceppo coperto di ghiaia, e
# con la stessa estinzione usciva quasi nero. Da questo raggio in su bugne, orli ed estinzione crescono con la nuvola
RAGGIO_PIENO = 1050.0
# gli angoli del poligono: pendenze provate per ogni taglio
PENDENZE = (0.4, 0.7, 1.0, 1.5, 2.5)
# come stanno le direzioni nei quattro canali delle due tavole (le legge sagoma.gdshader)
# A = destra, sinistra, sopra, copertura      B = davanti, dietro, cielo visibile, sotto


def griglia(R, h, gradi, rx, ry, larghezza, altezza, fondo):
    """i punti di una vista: rx e ry sono il riquadro in coordinate della vista (-1..1 = tutta la nuvola)."""
    e = np.radians(gradi)
    se, ce = np.float32(np.sin(e)), np.float32(np.cos(e))
    H = h * ce + 2 * R * se
    D = R * ce + h * 0.5 * se
    g = lambda a, b, n: (a + (b - a) * (np.arange(n, dtype=np.float32) + 0.5) / n).astype(np.float32)
    W, V, U = np.meshgrid(g(-1, 1, fondo) * D, g(ry[1], ry[0], altezza) * H * 0.5, g(rx[0], rx[1], larghezza) * R, indexing="ij")
    return U, h * 0.5 + V * ce + W * se, -V * se + W * ce, (2 * D / fondo, (ry[1] - ry[0]) * H * 0.5 / altezza, (rx[1] - rx[0]) * R / larghezza)


def riquadro(s_tex, R, h, gradi, base_n, fine_n):
    """dove sta davvero il disegno in quella vista (prima passata, piccola)."""
    X, Y, Z, passi = griglia(R, h, gradi, (-1.0, 1.0), (-1.0, 1.0), 128, 96, 56)
    largo = max(R / RAGGIO_PIENO, 1.0)
    d = densita_nuvola(s_tex, R, h, X, Y, Z, base_n, fine_n, fine=CELLA_GRANA, cima=CAVOLFIORE, grana=GRUMI, largo=largo)
    alfa = 1 - np.exp(-d.sum(0) * np.float32(EST / largo * passi[0]))
    righe, colonne = np.nonzero(alfa > 0.03)
    return ((colonne.min() - 0.5) / 128 * 2 - 1, (colonne.max() + 1.5) / 128 * 2 - 1,
            1 - (righe.max() + 1.5) / 96 * 2, 1 - (righe.min() - 0.5) / 96 * 2)


def vista(s_tex, cielo_tex, R, h, gradi, larghezza, altezza, base_n, fine_n, fondo=60):
    """la nuvola vista con una camera alzata di `gradi`: x destra, y su, z verso chi guarda (proiezione parallela).
    Restituisce le due tavole e il riquadro coperto dalla cella. La luce viene soprattutto dalle grandi masse (la densità
    sfocata): ombra di una massa sull'altra e fianco voltato dall'altra parte; i particolari fini contano poco."""
    x0, x1, y0, y1 = riquadro(s_tex, R, h, gradi, base_n, fine_n)
    # il riquadro della cella, con il margine vuoto attorno
    mx = (x1 - x0) * PADDING / (larghezza - 2 * PADDING)
    my = (y1 - y0) * PADDING / (altezza - 2 * PADDING)
    rx, ry = (x0 - mx, x1 + mx), (y0 - my, y1 + my)
    X, Y, Z, passi = griglia(R, h, gradi, rx, ry, larghezza, altezza, fondo)
    piega = np.ones_like(X, np.float32)
    largo = max(R / RAGGIO_PIENO, 1.0)
    est = EST / largo
    d = densita_nuvola(s_tex, R, h, X, Y, Z, base_n, fine_n, piega, fine=CELLA_GRANA, cima=CAVOLFIORE, grana=GRUMI, largo=largo)
    ao = campiona(cielo_tex, [np.clip((Z / R * 0.5 + 0.5) * NZ - 0.5, 0, NZ - 1), np.clip(Y / h * NY - 0.5, 0, NY - 1),
                              np.clip((X / R * 0.5 + 0.5) * NX - 0.5, 0, NX - 1)], "nearest")
    piega = 0.62 + 0.38 * piega                                      # NUV_PIEGA
    # un po' di luce rimbalza dentro: la stessa curva di luce_sole() in volume/marcia.comp, stessa estinzione
    luce = lambda od: np.exp(-od * 0.34) * 0.84 + np.exp(-od * 0.05) * 0.16
    # le sfocature grandi si fanno a metà risoluzione: stesso risultato, un quarto del tempo
    def sfocata(metri):
        piccola = d[::2, ::2, ::2]
        g = gaussian_filter(piccola, [min(metri / (p * 2), n / 4) for p, n in zip(passi, piccola.shape)], mode="constant")
        return zoom(g, [n / m for n, m in zip(d.shape, g.shape)], order=1)

    grosso = sfocata(MASSE * R * 0.8)
    liscio = sfocata(MASSE * R)
    # la normale delle grandi masse, in componenti (verso chi guarda, giù, destra) come gli assi della griglia
    pend = [np.gradient(liscio, axis=a) / np.float32(passi[a]) for a in range(3)]
    lungo = np.sqrt(pend[0] ** 2 + pend[1] ** 2 + pend[2] ** 2) + 1e-6
    normale = [-p / lungo for p in pend]

    def attraverso(v, asse, da_fine):
        if da_fine:                          # la luce entra dalla fine dell'asse
            return np.flip(np.cumsum(np.flip(v, asse), asse), asse) - v * 0.5
        return np.cumsum(v, asse) - v * 0.5

    opaco = 1 - np.exp(-d * np.float32(est * passi[0]))
    prima = np.cumprod(np.flip(1 - opaco, 0), 0)
    visto = np.flip(np.concatenate([np.ones((1, altezza, larghezza), np.float32), prima[:-1]]), 0)
    peso = visto * opaco
    alfa = peso.sum(0)
    # asse 0 = verso chi guarda, asse 1 = righe (cresce verso il basso), asse 2 = destra
    # (asse, la luce entra dalla fine, segno della normale)
    luci = {"destra": (2, True, 1), "sinistra": (2, False, -1), "sopra": (1, False, -1), "sotto": (1, True, 1),
            "davanti": (0, True, 1), "dietro": (0, False, -1)}
    col = {}
    for k, (asse, da_fine, segno) in luci.items():
        ombra = luce(attraverso(grosso * np.float32(est * passi[asse]), asse, da_fine) * 0.95)
        fianco = np.clip((normale[asse] * segno + 0.45) / 1.45, 0, 1)
        fino = luce(attraverso(d * np.float32(est * passi[asse]), asse, da_fine))
        tot = ombra * (0.12 + 1.10 * fianco) * 0.86 + fino * 0.14
        if k == "davanti":          # col sole alle spalle tutto è illuminato: il rilievo lo fanno normali e pieghe
            tot = ombra * (-0.10 + 1.40 * fianco) * 0.80 + fino * 0.20
        col[k] = (tot * (0.50 + 0.50 * piega) * peso).sum(0)
    # il piede vede meno cielo: la base si legge più scura anche da lontano
    piede = np.clip(Y / h / 0.42, 0, 1)
    col["cielo"] = (ao * (0.50 + 0.50 * piega) * (0.50 + 0.50 * piede * piede * (3 - 2 * piede)) * peso).sum(0)
    a = np.stack([col["destra"], col["sinistra"], col["sopra"]], -1)
    b = np.stack([col["davanti"], col["dietro"], col["cielo"], col["sotto"]], -1)
    # dove non c'è nuvola il colore è quello dei vicini: i livelli ridotti non scuriscono l'orlo
    sfoca = lambda t: gaussian_filter(t, (3, 3, 0))
    pa, pb, pp = sfoca(a), sfoca(b), np.maximum(gaussian_filter(alfa, 3), 1e-4)[..., None]
    m = alfa[..., None] > 0.02
    lontano = (pp < 2e-3)
    A = np.where(m, a / np.maximum(alfa, 1e-4)[..., None], np.where(lontano, 0.5, pa / pp))
    B = np.where(m, b / np.maximum(alfa, 1e-4)[..., None], np.where(lontano, 0.5, pb / pp))
    return np.concatenate([A, alfa[..., None]], -1), B, (rx[0], rx[1], ry[0], ry[1])


def contorno(alfa, r):
    """il poligono di otto punti che chiude il disegno di una vista, in coordinate della vista: riquadro stretto e i
    quattro angoli tagliati. Restituisce (sinistra, destra, sotto, sopra, sotto x2, destra y2, sopra x2, sinistra y2)."""
    alto, largo = alfa.shape
    pieno = binary_dilation(alfa > 0.035, iterations=3)
    righe, colonne = np.nonzero(pieno)
    c0, c1, r0, r1 = colonne.min(), colonne.max() + 1, righe.min(), righe.max() + 1
    # punti del disegno (gli spigoli dei pixel) in frazioni del riquadro stretto, y in su
    u = np.concatenate([colonne + i for i in (0, 1, 0, 1)])
    v = np.concatenate([righe + j for j in (0, 0, 1, 1)])
    u = (u - c0) / (c1 - c0)
    v = (r1 - v) / (r1 - r0)

    def taglio(su, sv):
        """angolo (su, sv) = da che parte: la retta che lascia fuori più vuoto. Restituisce (tratto in x, tratto in y)."""
        a = u if su > 0 else 1 - u
        b = v if sv > 0 else 1 - v
        meglio = (0.0, 0.0)
        for k in PENDENZE:
            h = max(float((a * k + b).max()), max(k, 1.0))      # retta a*k + b = h
            tx = np.clip(1 - (h - 1) / k, 0, 1)                  # quanto si taglia sul lato orizzontale
            ty = np.clip(1 - (h - k), 0, 1)                      # e su quello verticale
            if tx * ty > meglio[0] * meglio[1]:
                meglio = (float(tx), float(ty))
        return meglio

    nx = lambda f: r[0] + (c0 + f * (c1 - c0)) / largo * (r[1] - r[0])
    ny = lambda f: r[3] - (r1 - f * (r1 - r0)) / alto * (r[3] - r[2])
    bd, bs, ad, as_ = taglio(1, -1), taglio(-1, -1), taglio(1, 1), taglio(-1, 1)
    out = [nx(0), nx(1), ny(0), ny(1),
           nx(bs[0]), nx(1 - bd[0]), ny(bd[1]), ny(1 - ad[1]),
           nx(as_[0]), nx(1 - ad[0]), ny(bs[1]), ny(1 - as_[1])]
    # parte del rettangolo che resta
    resta = 1 - 0.5 * sum(t[0] * t[1] for t in (bd, bs, ad, as_))
    return [round(float(x), 4) for x in out], resta


# media e valore alto (nove decimi) a cui portare ogni luce: gli stessi di prima, così telefono e computer si somigliano
LIVELLI = {"destra": (0.36, 0.80), "sinistra": (0.38, 0.80), "sopra": (0.45, 0.83), "davanti": (0.62, 0.90),
           "dietro": (0.20, 0.54), "cielo": (0.78, 0.99), "sotto": (0.36, 0.76)}
CANALI = {"destra": (0, 0), "sinistra": (0, 1), "sopra": (0, 2), "davanti": (1, 0), "dietro": (1, 1), "cielo": (1, 2), "sotto": (1, 3)}


def pareggia(tavole):
    """porta ogni canale alla media e al valore alto voluti (una retta per canale, uguale per tutte le celle)."""
    for nome, (media, alto) in LIVELLI.items():
        t, k = CANALI[nome]
        v = np.concatenate([c[t][..., k][c[0][..., 3] > 0.5] for c in tavole])
        g = (alto - media) / max(np.percentile(v, 90) - v.mean(), 0.05)
        o = media - g * v.mean()
        for c in tavole:
            c[t][..., k] = np.clip(c[t][..., k] * g + o, 0, 1)


# (inclinazione, riga nel blocco, altezza della cella)
VISTE = [(0.0, 0, 176), (32.0, 176, 176), (90.0, 352, 160)]


def cuoci_atlante():
    from PIL import Image
    base_n, fine_n = leggi_rumori()
    info = json.loads((QUI / "forme.json").read_text())
    tex = np.frombuffer(gzip.decompress((QUI / "forme.bin").read_bytes()), np.uint8).reshape(NZ * RIGHE, NY, NX * COLONNE, 2)
    A = np.zeros((1024, 2048, 4), np.uint8)
    B = np.zeros_like(A)
    A[..., :3] = B[..., :] = 128
    viste, resta, campioni, tavole, posti = [], [], [], [], []
    for i, f in enumerate(info["forme"]):
        r, c = divmod(i, COLONNE)
        fetta = tex[r * NZ:(r + 1) * NZ, :, c * NX:(c + 1) * NX].astype(np.float32) / 255.0
        forma_s = gaussian_filter(fetta[..., 0], LISCIA, mode="constant")
        R, h = f["raggio"], f["raggio"] * f["aspetto"]
        for gradi, y0, alto in VISTE:
            a, b, q = vista(forma_s, np.ascontiguousarray(fetta[..., 1]), R, h, gradi, 256, alto, base_n, fine_n)
            tavole.append((a.astype(np.float32), b.astype(np.float32)))
            posti.append(((i % 8) * 256, (i // 8) * 512 + y0, alto, q))
        print(f"atlante {i}", flush=True)
    pareggia(tavole)
    for (a, b), (x0, yy, alto, q) in zip(tavole, posti):
        A[yy:yy + alto, x0:x0 + 256] = byte(a)
        B[yy:yy + alto, x0:x0 + 256] = byte(b)
        poligono, quanto = contorno(a[..., 3], q)
        viste.append([round(float(x), 4) for x in q] + poligono)
        resta.append(quanto)
        m = a[..., 3] > 0.3
        alt = np.broadcast_to(np.linspace(1, 0, alto, dtype=np.float32)[:, None], m.shape)
        campioni.append(np.stack([a[..., 0][m], a[..., 1][m], a[..., 2][m], b[..., 0][m], b[..., 1][m], b[..., 2][m], b[..., 3][m], alt[m]], 1)[::7])
    for nome, v in (("atlante_a.png", A), ("atlante_b.png", B)):
        Image.fromarray(v, "RGBA").save(QUI / nome, optimize=True)
        print(f"{nome}: {(QUI / nome).stat().st_size / 1048576:.2f} MB")
    # lontano si legge una sola tavola: davanti, dietro, cielo e sotto si indovinano dalle tre luci della prima
    c = np.concatenate(campioni)
    base = np.stack([(c[:, 0] + c[:, 1]) * 0.5, c[:, 2], np.ones(len(c))], 1)
    lontano = {}
    for nome, k, x in (("dietro", 4, base), ("sotto", 6, base),
                       ("cielo", 5, np.stack([c[:, 2], c[:, 7], np.ones(len(c))], 1))):
        coef = np.linalg.lstsq(x, c[:, k], rcond=None)[0]
        lontano[nome] = [round(float(v), 4) for v in coef]
        print(f"lontano {nome}: {lontano[nome]} errore {np.abs(x @ coef - c[:, k]).mean():.3f}")
    (QUI / "atlante_contorni.json").write_text(json.dumps({"cella": [256, 176, 176, 160], "viste": viste, "lontano": lontano},
                                                          separators=(",", ":")) + "\n")
    print(f"poligoni: in media {np.mean(resta) * 100:.0f}% del riquadro stretto")
    # anteprima da guardare: sole da sopra a destra, su azzurro
    a, b = A.astype(np.float32) / 255, B.astype(np.float32) / 255
    col = (a[..., 0] * 0.35 + a[..., 2] * 0.45 + b[..., 0] * 0.2)[..., None] * np.array([1.0, 0.96, 0.9]) * 0.95 \
        + b[..., 2:3] * np.array([0.16, 0.22, 0.32])
    img = np.array([0.22, 0.42, 0.72]) * (1 - a[..., 3:]) + col * a[..., 3:]
    Image.fromarray(byte(img)).save("/tmp/nuvole_atlante.png")


if __name__ == "__main__":
    QUI.mkdir(exist_ok=True)
    cosa = sys.argv[1:] or ["rumori", "forme", "atlante"]
    for nome, fa in (("rumori", cuoci_rumori), ("forme", cuoci_forme), ("atlante", cuoci_atlante)):
        if nome in cosa:
            fa()
