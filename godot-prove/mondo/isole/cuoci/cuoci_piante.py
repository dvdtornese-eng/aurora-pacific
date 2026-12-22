"""Sparge alberi, cespugli, palme, rocce e ciuffi d'erba su giungla, spiagge e rive, leggendo quote e maschere già
cotte. Scrive ../dati/piante.bin.gz: per ogni gruppo [specie, cella_x, cella_z, quante] (int32) seguito da quante*16
float (la riga del MultiMesh: trasformata 3x4 relativa al centro della cella, poi il colore). Seme fisso."""
import gzip
import json
import pathlib

import numpy as np
from scipy import ndimage

from rumore import Campo, liscio

DATI = pathlib.Path(__file__).resolve().parent.parent / "dati"
CELLA = 192.0
ALBERO, CESPUGLIO, PALMA, ROCCIA, ERBA = range(5)
r = np.random.default_rng(1943)


def leggi(nome, n, tipo, canali):
    return np.frombuffer(gzip.open(DATI / nome).read(), tipo).reshape(n, n, canali)


def griglia_sparsa(x0, z0, lato, passo):
    k = int(lato / passo)
    i, j = np.meshgrid(np.arange(k), np.arange(k))
    x = x0 + (i + 0.1 + 0.8 * r.random((k, k))) * passo
    z = z0 + (j + 0.1 + 0.8 * r.random((k, k))) * passo
    return x.ravel(), z.ravel()


def sulla_base(pista, x, z, mezzo_largo, da, a):
    """Vero dove c'è la base: |lungo la pista| < mezzo_largo e distanza verso monte tra da e a."""
    px, pz = x - pista["centro"][0], z - pista["centro"][2]
    lungo = px * pista["direzione"][0] + pz * pista["direzione"][1]
    monte = px * pista["verso_monte"][0] + pz * pista["verso_monte"][1]
    return (np.abs(lungo) < mezzo_largo) & (monte > da) & (monte < a)


def area(nome, info, gruppi, pista):
    n, x0, z0, lato = info["n"], info["x0"], info["z0"], info["lato"]
    passo = lato / n
    h = leggi(nome + "_quote.bin.gz", n, np.float16, 1)[..., 0].astype(np.float32)
    m = leggi(nome + "_maschere.bin.gz", n, np.uint8, 4).astype(np.float32) / 255.0
    gz, gx = np.gradient(h, passo)
    pend = np.hypot(gx, gz)
    d_in = ndimage.distance_transform_edt(h > 0.0).astype(np.float32) * passo
    gdz, gdx = np.gradient(ndimage.gaussian_filter(d_in, 8))
    macchia = Campo(1950, 700, n=512, beta=1.8, minimo=3)

    def punti(x, z):
        c = np.stack([(z - z0) / passo - 0.5, (x - x0) / passo - 0.5])
        return lambda a: ndimage.map_coordinates(a, c, order=1, mode="nearest")

    def metti(specie, x, z, scala_min, scala_max, giro=None, piega=None, affonda=0.0, tinta=0.16, scala=None):
        # niente piante dentro la base (hangar, piazzole, raccordi); l'erba mai sulla pista
        fuori = ~sulla_base(pista, x, z, 660.0, -55.0, 170.0) if specie != ERBA else ~sulla_base(pista, x, z, 600.0, -38.0, 38.0)
        x, z = x[fuori], z[fuori]
        giro, scala = (None if v is None else v[fuori] for v in (giro, scala))
        piega = None if piega is None else tuple(v[fuori] for v in piega)
        if len(x) == 0:
            return
        s = punti(x, z)
        y = s(h) - affonda
        q = len(x)
        k = scala if scala is not None else scala_min + (scala_max - scala_min) * r.random(q)
        a = r.random(q) * 2 * np.pi if giro is None else giro
        c, sn = np.cos(a), np.sin(a)
        b = np.zeros((q, 3, 3))
        b[:, 0, 0], b[:, 0, 2], b[:, 1, 1], b[:, 2, 0], b[:, 2, 2] = c * k, sn * k, k, -sn * k, c * k
        if piega is not None:
            # piega la cima di `ang` radianti verso (dx, dz)
            dx, dz, ang = piega
            asse = np.stack([dz, np.zeros(q), -dx], -1)
            asse /= np.linalg.norm(asse, axis=1, keepdims=True) + 1e-9
            kx = np.zeros((q, 3, 3))
            kx[:, 0, 1], kx[:, 0, 2], kx[:, 1, 0], kx[:, 1, 2], kx[:, 2, 0], kx[:, 2, 1] = -asse[:, 2], asse[:, 1], asse[:, 2], -asse[:, 0], -asse[:, 1], asse[:, 0]
            rot = np.eye(3) + np.sin(ang)[:, None, None] * kx + (1 - np.cos(ang))[:, None, None] * (kx @ kx)
            b = rot @ b
        cx, cz = np.floor(x / CELLA).astype(int), np.floor(z / CELLA).astype(int)
        rig = np.zeros((q, 16), np.float32)
        rig[:, 0:3], rig[:, 4:7], rig[:, 8:11] = b[:, 0], b[:, 1], b[:, 2]
        rig[:, 3] = x - (cx + 0.5) * CELLA
        rig[:, 7] = y
        rig[:, 11] = z - (cz + 0.5) * CELLA
        chiaro = 1.0 + tinta * (r.random(q) - 0.5) * 2 + 0.5 * tinta * macchia(x, z)
        verde = tinta * 0.6 * macchia(x * 1.7 + 300, z * 1.7)
        rig[:, 12], rig[:, 13], rig[:, 14], rig[:, 15] = chiaro * (1 + verde), chiaro, chiaro * (1 - verde), r.random(q)
        for chiave in set(zip(cx.tolist(), cz.tolist())):
            sel = (cx == chiave[0]) & (cz == chiave[1])
            gruppi.setdefault((specie, chiave[0], chiave[1]), []).append(rig[sel])

    # giungla: alberi fitti, con radure e chiome più basse sui pendii
    x, z = griglia_sparsa(x0, z0, lato, 8.6)
    s = punti(x, z)
    g, p, y = s(m[..., 0]), s(pend), s(h)
    tieni = (g > 0.35 + 0.4 * r.random(len(x))) & (y > 1.7) & (p < 1.5) & (s(m[..., 3]) < 0.1)
    x, z, p, y = x[tieni], z[tieni], p[tieni], y[tieni]
    k = (0.68 + 0.42 * r.random(len(x))) * (1.0 - 0.35 * liscio(0.6, 1.5, p)) * (1.0 - 0.3 * liscio(350.0, 620.0, y))
    metti(ALBERO, x, z, 0, 0, affonda=0.4, scala=k)
    # cespugli: sottobosco, bordi della giungla, radure
    x, z = griglia_sparsa(x0, z0, lato, 13.0)
    s = punti(x, z)
    g, p, y = s(m[..., 0]), s(pend), s(h)
    tieni = (y > 1.4) & (p < 1.3) & (s(m[..., 3]) < 0.05) & (s(m[..., 1]) < 0.6) & (r.random(len(x)) < 0.1 + 0.55 * g * (1 - g) * 4)
    metti(CESPUGLIO, x[tieni], z[tieni], 0.7, 1.7, affonda=0.25)
    # palme lungo la riva, a gruppi, inclinate verso il mare
    x, z = griglia_sparsa(x0, z0, lato, 7.0)
    s = punti(x, z)
    di, y = s(d_in), s(h)
    fila = liscio(2.0, 8.0, di) * liscio(110.0, 16.0, di)
    gruppo = liscio(0.0, 1.1, macchia(x * 5.0, z * 5.0))
    tieni = (y > 0.7) & (y < 9.0) & (s(m[..., 3]) < 0.05) & (r.random(len(x)) < fila * (0.04 + 0.95 * gruppo))
    x, z = x[tieni], z[tieni]
    s = punti(x, z)
    dx, dz = -s(gdx), -s(gdz)
    l = np.hypot(dx, dz) + 1e-9
    ang = np.radians(3 + 17 * r.random(len(x)) ** 1.5) * liscio(60.0, 10.0, s(d_in)) + np.radians(2)
    metti(PALMA, x, z, 0.74, 1.1, piega=(dx / l, dz / l, ang), affonda=0.25, tinta=0.14)
    # la macchia bassa sotto le palme, dove finisce la sabbia
    x, z = griglia_sparsa(x0, z0, lato, 4.2)
    s = punti(x, z)
    di, y = s(d_in), s(h)
    tieni = (y > 1.3) & (y < 8.0) & (s(m[..., 1]) < 0.55) & (s(m[..., 3]) < 0.05) & (r.random(len(x)) < liscio(10.0, 22.0, di) * liscio(110.0, 60.0, di) * 0.8 * liscio(-1.0, 0.3, macchia(x * 4, z * 4)))
    metti(CESPUGLIO, x[tieni], z[tieni], 1.2, 2.8, affonda=0.4)
    # rocce: rive ripide e pendii
    x, z = griglia_sparsa(x0, z0, lato, 17.0)
    s = punti(x, z)
    p, y, di = s(pend), s(h), s(d_in)
    riva = liscio(-1.2, 0.0, y) * liscio(3.0, 1.5, y) * liscio(0.05, 0.22, p)
    scogli = (y < 0.3) & (y > -1.5) & (s(m[..., 2]) > 0.8) & (r.random(len(x)) < 0.012)
    tieni = ((r.random(len(x)) < riva * 0.45 + 0.05 * liscio(0.9, 1.4, p) * (y > 3)) | scogli) & (s(m[..., 3]) < 0.05)
    metti(ROCCIA, x[tieni], z[tieni], 0.25, 1.0, affonda=0.9, tinta=0.12)
    # ciuffi d'erba alta (cespuglio piccolo, al massimo 1,2 m) nelle radure
    x, z = griglia_sparsa(x0, z0, lato, 5.0)
    s = punti(x, z)
    tieni = (s(h) > 2.2) & (s(m[..., 0]) < 0.3) & (s(m[..., 1]) < 0.25) & (s(m[..., 3]) < 0.02) & (s(pend) < 0.7) & (r.random(len(x)) < 0.3) & (s(d_in) < 700)
    metti(ERBA, x[tieni], z[tieni], 0.3, 0.68, affonda=0.12, tinta=0.2)


def controlla(gruppi, luoghi):
    """Si ferma se una pianta finisce in mare o sulla pista, o se l'erba supera 1,3 m."""
    for (specie, cx, cz), pezzi in gruppi.items():
        v = np.concatenate(pezzi)
        x, y, z = v[:, 3] + (cx + 0.5) * CELLA, v[:, 7], v[:, 11] + (cz + 0.5) * CELLA
        assert not sulla_base(luoghi["pista"], x, z, 575.0, -30.0, 30.0).any(), "piante sulla pista (specie %d)" % specie
        if specie != ROCCIA:
            assert y.min() > 0.1, "piante in mare (specie %d, quota %.2f)" % (specie, y.min())
        if specie == ERBA:
            alta = np.linalg.norm(v[:, [1, 5, 9]], axis=1).max() * 1.77     # cesp-media è alto 1,77 m
            assert alta <= 1.3, "erba alta %.2f m" % alta


def main():
    luoghi = json.loads((DATI / "luoghi.json").read_text())
    gruppi = {}
    area("isola", luoghi["isola"], gruppi, luoghi["pista"])
    area("atollo", luoghi["atollo"], gruppi, luoghi["pista"])
    controlla(gruppi, luoghi)
    conta = [0] * 5
    with gzip.GzipFile(DATI / "piante.bin.gz", "wb", compresslevel=6, mtime=0) as f:
        for (specie, cx, cz), pezzi in sorted(gruppi.items()):
            v = np.concatenate(pezzi).astype(np.float32)
            v = v[r.permutation(len(v))]          # così tagliare la coda (densità) dirada in modo uniforme
            f.write(np.array([specie, cx, cz, len(v)], np.int32).tobytes())
            f.write(v.tobytes())
            conta[specie] += len(v)
    print("alberi %d, cespugli %d, palme %d, rocce %d, erba %d" % tuple(conta))


if __name__ == "__main__":
    main()
