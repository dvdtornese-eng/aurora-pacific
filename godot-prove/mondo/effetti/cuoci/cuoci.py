#!/usr/bin/env python3
"""Cuoce i flipbook degli effetti con una piccola simulazione di fluidi 3D in numpy (niente Blender).

Uso: /opt/venv-mondo/bin/python cuoci.py scoppio|fumo|acqua|tutto [CARTELLA_USCITA]

Per ogni flipbook (8x8 = 64 fotogrammi):
  NOME_a.png  R luce da destra, G dall'alto, B da sinistra, A copertura     (tutto premoltiplicato)
  NOME_b.png  R luce dal basso, G di fronte, B da dietro, A fuoco (emissione)
  NOME_m.png  RG vettori di moto (spostamento verso il fotogramma dopo, 0.5 = fermo), 64 px a fotogramma
La «luce da 6 direzioni» fa sì che il sole del gioco illumini il fumo nel verso giusto a ogni ora.
Seme fisso: stessi file a ogni cottura.
"""
import sys, time
from pathlib import Path
import numpy as np
from scipy import fft, ndimage
from PIL import Image

N = 72                      # lato della griglia della simulazione
HI = 128                    # lato del fotogramma (e della griglia fine di disegno)
ZHI = 96                    # fette in profondità della griglia fine
COLONNE = 8                 # atlante 8x8
MOTO_MAX = 8.0              # pixel del fotogramma: deve essere uguale a MOTO_MAX in sbuffo.gdshader
f32 = np.float32


def rumore(shape, sigma, rng):
    """rumore liscio a media zero e deviazione 1"""
    r = ndimage.gaussian_filter(rng.standard_normal(shape).astype(f32), sigma, mode="wrap")
    return r / (r.std() + 1e-6)


def rotore(sigma, rng):
    """campo di velocità a divergenza nulla (curl noise)"""
    a = [rumore((N, N, N), sigma, rng) for _ in range(3)]
    g = lambda c, ax: (np.roll(a[c], -1, ax) - np.roll(a[c], 1, ax)) * 0.5
    v = np.stack([g(2, 1) - g(1, 2), g(0, 2) - g(2, 0), g(1, 0) - g(0, 1)])
    return v / (np.sqrt((v ** 2).sum(0)).mean() + 1e-6)


class Fluido:
    def __init__(self):
        self.u = np.zeros((3, N, N, N), f32)
        self.d = np.zeros((N, N, N), f32)   # fuliggine / vapore
        self.t = np.zeros((N, N, N), f32)   # temperatura
        self.idx = np.indices((N, N, N)).astype(f32)
        k = [2 * np.pi * np.fft.fftfreq(N), 2 * np.pi * np.fft.fftfreq(N), 2 * np.pi * np.fft.rfftfreq(N)]
        kx, ky, kz = np.meshgrid(*k, indexing="ij")
        self.kk = [np.sin(kx).astype(f32), np.sin(ky).astype(f32), np.sin(kz).astype(f32)]
        k2 = sum(s ** 2 for s in self.kk)
        k2[k2 < 1e-6] = 1e9
        self.k2 = k2

    def avvezione(self):
        c = self.idx - self.u                        # passo di tempo = 1
        muovi = lambda q: ndimage.map_coordinates(q, c, order=1, mode="nearest", prefilter=False)
        self.u = np.stack([muovi(self.u[i]) for i in range(3)])
        self.d, self.t = muovi(self.d), muovi(self.t)

    def proietta(self, div_voluta):
        """toglie la divergenza, lasciando quella voluta (l'espansione dello scoppio)"""
        u = [fft.rfftn(self.u[i]) for i in range(3)]
        s = fft.rfftn(div_voluta)
        div = sum(1j * self.kk[i] * u[i] for i in range(3)) - s
        p = div / (-self.k2)
        for i in range(3):
            self.u[i] = fft.irfftn(u[i] - 1j * self.kk[i] * p, s=(N, N, N)).astype(f32)

    def vortici(self, forza):
        g = lambda c, ax: (np.roll(self.u[c], -1, ax) - np.roll(self.u[c], 1, ax)) * 0.5
        w = np.stack([g(2, 1) - g(1, 2), g(0, 2) - g(2, 0), g(1, 0) - g(0, 1)])
        m = np.sqrt((w ** 2).sum(0))
        gr = np.stack(np.gradient(m))
        gr /= np.sqrt((gr ** 2).sum(0)) + 1e-5
        self.u += forza * np.cross(gr, w, axis=0).astype(f32)


def palla(centro, raggio, idx, rugoso):
    r = np.sqrt(sum((idx[i] - centro[i]) ** 2 for i in range(3)))
    return np.clip((raggio * (1.0 + 0.35 * rugoso) - r) / 2.5 + 0.5, 0, 1).astype(f32), r


class Disegno:
    """dalla griglia alla foto: vista ortografica lungo z (z grande = verso chi guarda)"""

    def __init__(self, seme, sposta_fine, lato=N):
        rng = np.random.default_rng(seme)
        xs = np.linspace(0, lato - 1, HI, dtype=f32)
        zs = np.linspace(0, lato - 1, ZHI, dtype=f32)
        c = np.stack(np.meshgrid(xs, xs, zs, indexing="ij"))
        # dettaglio fine: si sposta il punto di lettura con un rumore (turbolenza sotto la maglia)
        for i in range(3):
            a = rumore((48, 48, 48), 1.6, rng)
            b = rumore((64, 64, 64), 1.1, rng)
            p = c * (47.0 / (lato - 1))
            q = c * (150.0 / (lato - 1))
            c[i] += sposta_fine * (ndimage.map_coordinates(a, p, order=1, mode="wrap")
                                   + 0.55 * ndimage.map_coordinates(b, q, order=1, mode="wrap"))
        self.c = c.astype(f32)
        self.grana = rumore((HI, HI, ZHI), 0.9, rng)

    def fine(self, q):
        return ndimage.map_coordinates(q, self.c, order=1, mode="constant", prefilter=False)

    def foto(self, d, t, sigma, forza_fuoco):
        d = np.clip(self.fine(d) * (1.0 + 0.45 * self.grana), 0, None)
        ext = d * sigma
        a_vox = 1.0 - np.exp(-ext)
        # copertura vista dalla camera: somma da z grande
        davanti = np.cumsum(ext[:, :, ::-1], axis=2)[:, :, ::-1] - ext
        peso = np.exp(-davanti) * a_vox
        alfa = peso.sum(2)
        luci = []
        for asse, verso in ((0, 1), (1, 1), (0, -1), (1, -1), (2, 1), (2, -1)):
            if verso > 0:
                tau = np.flip(np.cumsum(np.flip(ext, asse), axis=asse), asse) - ext * 0.5
            else:
                tau = np.cumsum(ext, axis=asse) - ext * 0.5
            tau *= 0.55 * HI / ext.shape[asse] if asse == 2 else 0.55
            luce = 0.72 * np.exp(-tau) + 0.28 * np.exp(-tau * 0.14)
            luci.append((peso * luce).sum(2))
        if t is None:
            fuoco = np.zeros_like(alfa)
        else:
            th = self.fine(t) * (1.0 + 0.25 * self.grana)
            e = np.clip((th - 0.16) / 0.95, 0, 1) ** 1.7
            fuoco = 1.0 - np.exp(-(np.exp(-davanti * 0.75) * e).sum(2) * forza_fuoco)
        return alfa, luci, fuoco, peso


def immagine(q):
    """da [x, y] a immagine [riga, colonna] con l'alto in alto"""
    return q.T[::-1]


class Atlante:
    def __init__(self, largo=HI, alto=HI):
        self.w, self.h = largo, alto
        n = (COLONNE, COLONNE) if largo == alto else (COLONNE // 2, COLONNE)  # righe, colonne
        self.righe, self.col = n
        self.a = np.zeros((self.righe * alto, self.col * largo, 4), f32)
        self.b = np.zeros_like(self.a)
        self.m = np.full((self.righe * alto // 2, self.col * largo // 2, 2), 0.5, f32)

    def metti(self, i, alfa, luci, fuoco, moto):
        r, c = divmod(i, self.col)
        # sfuma i bordi del fotogramma: niente tagli dritti
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        bordo = np.clip(np.minimum(np.minimum(xx, self.w - 1 - xx), np.minimum(yy, self.h - 1 - yy)) / 7.0, 0, 1)
        fx = lambda q: immagine(q) * bordo
        sl = (slice(r * self.h, (r + 1) * self.h), slice(c * self.w, (c + 1) * self.w))
        self.a[sl] = np.stack([fx(luci[0]), fx(luci[1]), fx(luci[2]), fx(alfa)], 2)
        self.b[sl] = np.stack([fx(luci[3]), fx(luci[4]), fx(luci[5]), fx(fuoco)], 2)
        if moto is not None:
            mx, my = moto
            mm = np.stack([immagine(mx), -immagine(my)], 2)  # nell'immagine la y va in giù
            mm = np.clip(mm / MOTO_MAX, -1, 1) * 0.5 + 0.5
            sm = (slice(r * self.h // 2, (r + 1) * self.h // 2), slice(c * self.w // 2, (c + 1) * self.w // 2))
            self.m[sm] = mm[::2, ::2]

    def salva(self, cartella, nome):
        for suff, q, modo in (("a", self.a, "RGBA"), ("b", self.b, "RGBA")):
            Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8), modo).save(cartella / f"{nome}_{suff}.png", optimize=True)
        m = np.dstack([self.m, np.zeros(self.m.shape[:2], f32)])
        Image.fromarray((m * 255 + 0.5).astype(np.uint8), "RGB").save(cartella / f"{nome}_m.png", optimize=True)


def moto_schermo(dis, f, peso, passi):
    """spostamento in pixel del fotogramma fino al fotogramma dopo, pesato su ciò che si vede"""
    s = peso.sum(2) + 1e-4
    k = HI / N * passi
    out = []
    for i in (0, 1):
        v = (dis.fine(f.u[i]) * peso).sum(2) / s * k
        out.append(ndimage.gaussian_filter(v * np.clip(s * 4, 0, 1), 3.0))
    return out


def simula(nome, uscita):
    scoppio = nome == "scoppio"
    rng = np.random.default_rng(1942 if scoppio else 77)
    f = Fluido()
    turbo = [rotore(2.2, rng), rotore(4.5, rng)]
    rug = rumore((N, N, N), 2.6, rng)
    fine_rug = rumore((N, N, N), 1.3, rng)
    cx = (N / 2, N * (0.45 if scoppio else 0.48), N / 2)
    # nucleo più qualche lobo attorno: lo scoppio non è mai una sfera
    n_lobi = 7 if scoppio else 9
    lobi = [(cx, N * (0.105 if scoppio else 0.12))]
    for _ in range(n_lobi):
        v = rng.standard_normal(3)
        v /= np.linalg.norm(v)
        lobi.append((tuple(cx[i] + v[i] * N * rng.uniform(0.07, 0.12) for i in range(3)), N * rng.uniform(0.045, 0.075)))
    seme_forma = np.zeros((N, N, N), f32)
    raggio = None
    for c, r in lobi:
        p, rr = palla(c, r, f.idx, rug * 0.6 + fine_rug * 0.3)
        seme_forma = np.maximum(seme_forma, p)
        raggio = rr if raggio is None else raggio
    fuori = np.stack([f.idx[i] - cx[i] for i in range(3)]) / (raggio + 1.0)
    passi = 96
    tempi = [int(round((i / 63.0) ** (1.45 if scoppio else 1.3) * (passi - 1))) for i in range(64)]
    tempi = [max(t, i) for i, t in enumerate(tempi)]   # i primi fotogrammi: un passo l'uno
    passi = tempi[-1] + 1
    dis = Disegno(5, 1.5)
    atl = Atlante()
    fatti = 0
    for s in range(passi):
        if s < 3:
            f.t += seme_forma * ((0.9 + 0.55 * np.clip(fine_rug, -1, 1)) if scoppio else 0.0)
            f.d += seme_forma * ((0.22 if scoppio else 0.75) * (1.0 + 0.8 * np.clip(rug, -1, 1)))
            spinta = 1.5 if scoppio else 1.15
            f.u += fuori * seme_forma[None] * spinta * (1.0 + 0.6 * rug)[None] * 0.55
        f.avvezione()
        # turbolenza dove c'è materia, forte all'inizio e poi a morire
        forza = (0.75 if scoppio else 0.55) * np.exp(-s / 26.0) + 0.07
        massa = np.clip(f.d * 2.0 + f.t, 0, 1)[None]
        sc = int(s * 0.7)
        f.u += forza * 0.45 * massa * (np.roll(turbo[0], sc, 1) + 0.8 * np.roll(turbo[1], -sc, 2))
        f.u[1] += (0.075 * f.t - 0.004 * f.d) if scoppio else 0.006 * f.d
        f.vortici(0.22)
        f.u *= 0.93
        if scoppio:
            brucia = np.clip(f.t - 0.35, 0, None) * np.exp(-s / 9.0)
            div = 0.20 * brucia + 0.004 * np.clip(f.d, 0, 1) * np.exp(-s / 40.0)
            f.d += 0.16 * brucia                      # il fuoco fa fuliggine
            f.t *= 0.955
            f.t -= 0.016 * f.t ** 3
            f.d *= 0.997
        else:
            div = 0.02 * np.clip(f.d, 0, 1) * np.exp(-s / 30.0)
            f.d *= 0.996
        f.proietta(np.clip(div, 0, 0.3).astype(f32))
        f.d = np.clip(f.d, 0, 3)
        while fatti < 64 and tempi[fatti] == s:
            alfa, luci, fuoco, peso = dis.foto(f.d, f.t if scoppio else None,
                                               0.34 if scoppio else 0.30 * (1.0 + 2.6 * s / passi), 0.26)
            dt = (tempi[fatti + 1] - s) if fatti < 63 else 1
            atl.metti(fatti, alfa, luci, fuoco, moto_schermo(dis, f, peso, dt))
            fatti += 1
    atl.salva(uscita, nome)


def acqua(uscita):
    """getto d'acqua: goccioline lanciate (balistica con attrito), ricadono a velo. Fotogrammi 128x256."""
    rng = np.random.default_rng(1917)
    n = 420000
    gx, gy, gz = 96, 192, 48
    # tre famiglie: il fusto alto e stretto, la corona larga e bassa, la nube di goccioline al piede
    fam = rng.choice(3, n, p=[0.62, 0.23, 0.15])
    # la velocità è per «ciuffi»: il getto si sfrangia in dita e non è un cono liscio
    nc = 70
    ciuffo = rng.integers(0, nc, n)
    cv = rng.standard_normal((nc, 3))
    cu = rng.random(nc)
    jit = rng.standard_normal((n, 3))
    sparso = rng.random(n)
    vel = np.zeros((n, 3))
    nasce = np.zeros(n)
    g = 1.0
    for k, (su, lato, scarto) in enumerate(((1.0, 0.085, 0.014), (0.62, 0.22, 0.026), (0.25, 0.20, 0.06))):
        m = fam == k
        h = (0.35 + 0.65 * cu[ciuffo[m]] ** 0.6) * su * (0.55 + 0.45 * sparso[m] ** 0.45)
        vel[m, 1] = np.sqrt(2 * g * np.clip(h * 0.98, 0.01, None))
        vel[m, 0] = cv[ciuffo[m], 0] * lato + jit[m, 0] * scarto
        vel[m, 2] = cv[ciuffo[m], 2] * lato + jit[m, 2] * scarto
        nasce[m] = rng.random(m.sum()) ** 1.6 * (0.55 if k == 0 else 0.2)
    base = rng.standard_normal((n, 3)) * np.array([0.028, 0.004, 0.028])
    taglia = rng.random(n) ** 2
    att = 0.30 + 0.9 * (1.0 - taglia) * np.where(fam == 2, 1.6, 0.7)   # le gocce piccole si fermano prima
    atl = Atlante(128, 256)
    ys = np.linspace(0, gy - 1, 256, dtype=f32)
    xs = np.linspace(0, gx - 1, 128, dtype=f32)
    zs = np.linspace(0, gz - 1, gz, dtype=f32)
    c0 = np.stack(np.meshgrid(xs, ys, zs, indexing="ij")).astype(f32)
    for i in range(3):
        a = rumore((48, 48, 48), 1.3, rng)
        c0[i] += 1.7 * ndimage.map_coordinates(a, c0 * (np.array([0.5, 0.5, 0.9], f32)[:, None, None, None]), order=1, mode="wrap")
    grana = rumore((128, 256, gz), 0.7, rng)
    dt_tot = 3.0                                                        # durata in unità della simulazione
    for fr in range(32):
        t = dt_tot * ((fr + 0.6) / 32.0) ** 1.15
        tt = t - nasce
        vivi = tt > 0
        tv, k = tt[vivi], att[vivi]
        e = (1 - np.exp(-k * tv)) / k
        vt = g / k
        p = base[vivi] + vel[vivi] * e[:, None]
        p[:, 1] -= vt * (tv - e)
        su_acqua = p[:, 1] > 0
        p = p[su_acqua]
        # scatola: x in [-0.5, 0.5], y in [0, 1.0], z in [-0.25, 0.25]
        h, _ = np.histogramdd(np.stack([p[:, 0] + 0.5, p[:, 1], p[:, 2] + 0.25], 1), bins=(gx, gy, gz),
                              range=((0, 1), (0, 1.0), (0, 0.5)))
        d = ndimage.gaussian_filter(h.astype(f32), 0.8) * 0.5 + ndimage.gaussian_filter(h.astype(f32), 2.2) * 0.5
        d = ndimage.map_coordinates(d, c0, order=1, mode="constant", prefilter=False)
        d = np.clip(d * (1 + 0.6 * grana), 0, None)
        ext = np.minimum(d * 0.042, 0.42)
        davanti = np.cumsum(ext[:, :, ::-1], axis=2)[:, :, ::-1] - ext
        peso = np.exp(-davanti) * (1 - np.exp(-ext))
        alfa = peso.sum(2)
        luci = []
        for asse, verso in ((0, 1), (1, 1), (0, -1), (1, -1), (2, 1), (2, -1)):
            tau = (np.flip(np.cumsum(np.flip(ext, asse), axis=asse), asse) if verso > 0 else np.cumsum(ext, axis=asse)) - ext * 0.5
            tau *= 0.3
            luci.append((peso * (0.6 * np.exp(-tau) + 0.4 * np.exp(-tau * 0.12))).sum(2))
        atl.metti(fr, alfa, luci, np.zeros_like(alfa), None)
    atl.salva(uscita, "acqua")


if __name__ == "__main__":
    cosa = sys.argv[1] if len(sys.argv) > 1 else "tutto"
    uscita = Path(sys.argv[2] if len(sys.argv) > 2 else Path(__file__).resolve().parent.parent / "tex")
    uscita.mkdir(parents=True, exist_ok=True)
    for nome in (["scoppio", "fumo", "acqua"] if cosa == "tutto" else [cosa]):
        t0 = time.time()
        acqua(uscita) if nome == "acqua" else simula(nome, uscita)
        print(f"{nome}: {time.time() - t0:.0f} s")
