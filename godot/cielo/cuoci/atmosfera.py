#!/usr/bin/env python3
"""Cuoce l'atmosfera di Aurora Pacific in due file piccoli (cielo/dati/):
  cielo.bin  tabella 3D RGBA mezza precisione: x = angolo orizzontale dal sole, y = altezza dello sguardo,
             z = altezza del sole (la legge comune/aria.gdshaderinc)
  sole.json  colore e forza della luce diretta del sole per ogni altezza
Metodo: dispersione di Rayleigh, Mie e ozono con trasmittanza tabellata e dispersione multipla approssimata come
serie geometrica, secondo S. Hillaire, «A Scalable and Production Ready Sky and Atmosphere Rendering Technique»,
EGSR 2020; riscritto da zero in numpy. Uso: /opt/venv-mondo/bin/python cielo/cuoci/atmosfera.py
"""
import json, math, os
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
DATI = os.path.join(QUI, "..", "dati")

# --- pianeta e aria (metri, coefficienti per metro a livello del mare) ---
R_TERRA, R_CIMA = 6360e3, 6460e3
RAYLEIGH = np.array([5.802e-6, 13.558e-6, 33.1e-6])
H_RAY, H_MIE = 8000.0, 1200.0
# aria pulita del Pacifico: aerosol di sale marino, che diffonde molto e non assorbe quasi niente (con l'assorbimento di
# prima l'orizzonte usciva grigio-beige, come smog)
MIE_SCATTA = 4.0e-6
MIE_ASSORBE = 0.25e-6
MIE_G = 0.76
OZONO = np.array([0.650e-6, 1.881e-6, 0.085e-6])
ALBEDO_SUOLO = np.array([0.04, 0.09, 0.13])     # il mare
QUOTA = 200.0                                    # quota dell'osservatore per la tabella

# --- forma della tabella (le stesse costanti stanno in aria.gdshaderinc) ---
N_AZ, N_EL, N_SOLE = 64, 64, 32
SOLE_MIN = math.radians(-18.0)
SOLE_K = 4.0
# il sole vale 1: questa è la scala che porta la radianza del cielo nelle unità del gioco (sole a mezzogiorno ≈ 1,35)
SCALA_CIELO = 8.0
FORZA_SOLE = 1.40
BILANCIO_BIANCO = 0.55      # quanto la «pellicola» compensa il giallo del sole alto (0 niente, 1 tutto)


def densita(h):
    h = np.maximum(h, 0.0)
    ray = np.exp(-h / H_RAY)
    mie = np.exp(-h / H_MIE)
    ozo = np.maximum(0.0, 1.0 - np.abs(h - 25e3) / 15e3)
    return ray, mie, ozo


def estinzione(h):
    ray, mie, ozo = densita(h)
    return (ray[..., None] * RAYLEIGH + mie[..., None] * (MIE_SCATTA + MIE_ASSORBE) + ozo[..., None] * OZONO)


def distanza_cima(r, mu):
    return -r * mu + np.sqrt(np.maximum(r * r * (mu * mu - 1.0) + R_CIMA ** 2, 0.0))


def distanza_suolo(r, mu):
    """distanza fino al suolo, o -1 se il raggio non lo tocca"""
    d = r * r * (mu * mu - 1.0) + R_TERRA ** 2
    t = -r * mu - np.sqrt(np.maximum(d, 0.0))
    return np.where((d >= 0.0) & (mu < 0.0), np.maximum(t, 0.0), -1.0)


# ---------------------------------------------------------------- trasmittanza verso il sole
NT_H, NT_MU = 96, 512


def mu_da_u(u):   # fitta vicino all'orizzonte
    s = 2.0 * u - 1.0
    return np.sign(s) * s * s


def cuoci_trasmittanza():
    h = (np.linspace(0, 1, NT_H) ** 2) * (R_CIMA - R_TERRA - 1.0) + 1.0
    mu = mu_da_u(np.linspace(0, 1, NT_MU))
    r = (R_TERRA + h)[:, None] * np.ones((1, NT_MU))
    m = np.ones((NT_H, 1)) * mu[None, :]
    lung = distanza_cima(r, m)
    n = 120
    tau = np.zeros((NT_H, NT_MU, 3))
    prima = 0.0
    for i in range(n):
        fine = ((i + 1) / n) ** 2
        t = lung * (prima + fine) * 0.5
        p = np.sqrt(r * r + t * t + 2 * r * t * m)
        tau += estinzione(p - R_TERRA) * (lung * (fine - prima))[..., None]
        prima = fine
    tr = np.exp(-tau)
    tr[distanza_suolo(r, m) >= 0.0] = 0.0       # ombra della Terra
    return tr


def interp2(tab, x, y):
    """lettura bilineare: x (colonne) e y (righe) in 0..1"""
    ny, nx = tab.shape[:2]
    fx = np.clip(x, 0, 1) * (nx - 1)
    fy = np.clip(y, 0, 1) * (ny - 1)
    x0 = np.minimum(fx.astype(int), nx - 2)
    y0 = np.minimum(fy.astype(int), ny - 2)
    ax, ay = (fx - x0)[..., None], (fy - y0)[..., None]
    return ((tab[y0, x0] * (1 - ax) + tab[y0, x0 + 1] * ax) * (1 - ay)
            + (tab[y0 + 1, x0] * (1 - ax) + tab[y0 + 1, x0 + 1] * ax) * ay)


def trasm(tr, h, mu):
    uh = np.sqrt(np.clip((h - 1.0) / (R_CIMA - R_TERRA - 1.0), 0, 1))
    um = 0.5 + 0.5 * np.sign(mu) * np.sqrt(np.abs(mu))
    return interp2(tr, um, uh)


# ---------------------------------------------------------------- dispersione multipla (Hillaire 2020, cap. 5.5)
NM = 32


def cuoci_multipla(tr):
    hs = (np.linspace(0, 1, NM) ** 2) * 60e3 + 1.0
    mus = np.linspace(-1, 1, NM)
    nd = 64
    i = np.arange(nd) + 0.5
    z = 1 - 2 * i / nd
    ang = i * math.pi * (3 - math.sqrt(5))
    dirs = np.stack([np.sqrt(1 - z * z) * np.cos(ang), z, np.sqrt(1 - z * z) * np.sin(ang)], 1)
    psi = np.zeros((NM, NM, 3))
    iso = 1.0 / (4 * math.pi)
    for a, h in enumerate(hs):
        r = R_TERRA + h
        mu = dirs[:, 1]
        suolo = distanza_suolo(np.full(nd, r), mu)
        lung = np.where(suolo >= 0, suolo, distanza_cima(np.full(nd, r), mu))
        n = 32
        T = np.ones((nd, 3))
        l2 = np.zeros((NM, nd, 3))
        f = np.zeros((nd, 3))
        sole = np.stack([np.sqrt(1 - mus ** 2), mus, np.zeros(NM)], 1)     # (NM,3)
        prima = 0.0
        for k in range(n):
            fine = ((k + 1) / n) ** 1.6
            t = lung * (prima + fine) * 0.5
            dt = lung * (fine - prima)
            prima = fine
            p = dirs * t[:, None] + np.array([0.0, r, 0.0])
            rp = np.linalg.norm(p, axis=1)
            hp = rp - R_TERRA
            ray, mie, _ = densita(hp)
            sc = ray[:, None] * RAYLEIGH + (mie * MIE_SCATTA)[:, None]
            ext = estinzione(hp)
            passo = np.exp(-ext * dt[:, None])
            integ = (1 - passo) / np.maximum(ext, 1e-12)
            mu_s = (p @ sole.T) / rp[:, None]                               # (nd,NM)
            ts = trasm(tr, np.broadcast_to(hp[:, None], mu_s.shape), mu_s)   # (nd,NM,3)
            l2 += np.transpose(T[:, None, :] * sc[:, None, :] * ts * iso * integ[:, None, :], (1, 0, 2))
            f += T * sc * integ
            T = T * passo
        # il suolo rimanda un po' di luce
        colpiti = suolo >= 0
        if colpiti.any():
            p = dirs[colpiti] * suolo[colpiti, None] + np.array([0.0, r, 0.0])
            nrm = p / np.linalg.norm(p, axis=1)[:, None]
            mu_s = nrm @ sole.T
            ts = trasm(tr, np.ones_like(mu_s), mu_s)
            add = np.transpose(T[colpiti][:, None, :] * ts * np.clip(mu_s, 0, 1)[..., None] * ALBEDO_SUOLO / math.pi, (1, 0, 2))
            l2[:, colpiti] += add
        L2 = l2.mean(axis=1)                  # media sulla sfera (fase isotropa: 4π · 1/4π)
        fms = f.mean(axis=0) * 1.0
        psi[a] = L2 / (1 - np.minimum(fms, 0.95))
    return psi


def multipla(psi, h, mu_s):
    uh = np.sqrt(np.clip((h - 1.0) / 60e3, 0, 1))
    return interp2(psi, (mu_s + 1) * 0.5, uh)


# ---------------------------------------------------------------- il cielo visto dall'osservatore
def fase_ray(c):
    return 3 / (16 * math.pi) * (1 + c * c)


def fase_mie(c):
    g = MIE_G
    return 3 / (8 * math.pi) * (1 - g * g) * (1 + c * c) / ((2 + g * g) * (1 + g * g - 2 * g * c) ** 1.5)


def cuoci_cielo(tr, psi):
    az = (np.linspace(0, 1, N_AZ) ** 2) * math.pi
    el = (np.linspace(0, 1, N_EL) ** 2) * (math.pi / 2)
    el = np.maximum(el, math.radians(0.15))
    a0, a1 = math.atan(SOLE_K * math.sin(SOLE_MIN)), math.atan(SOLE_K)
    seni = np.minimum(np.tan(a0 + np.linspace(0, 1, N_SOLE) * (a1 - a0)) / SOLE_K, 1.0)
    AZ, EL = np.meshgrid(az, el)                         # (N_EL, N_AZ)
    d = np.stack([np.cos(EL) * np.cos(AZ), np.sin(EL), np.cos(EL) * np.sin(AZ)], -1)
    r0 = R_TERRA + QUOTA
    lung = distanza_cima(r0, d[..., 1])
    n = 48
    out = np.zeros((N_SOLE, N_EL, N_AZ, 3))
    for s, seno in enumerate(seni):
        sole = np.array([math.sqrt(1 - seno * seno), seno, 0.0])
        c = d @ sole
        pr, pm = fase_ray(c)[..., None], fase_mie(c)[..., None]
        L = np.zeros((N_EL, N_AZ, 3))
        T = np.ones((N_EL, N_AZ, 3))
        prima = 0.0
        for k in range(n):
            fine = ((k + 1) / n) ** 2
            t = lung * (prima + fine) * 0.5
            dt = (lung * (fine - prima))[..., None]
            prima = fine
            p = d * t[..., None] + np.array([0.0, r0, 0.0])
            rp = np.linalg.norm(p, axis=-1)
            hp = rp - R_TERRA
            ray, mie, _ = densita(hp)
            sr = ray[..., None] * RAYLEIGH
            sm = (mie * MIE_SCATTA)[..., None]
            ext = estinzione(hp)
            passo = np.exp(-ext * dt)
            mu_s = (p @ sole) / rp
            fonte = trasm(tr, hp, mu_s) * (sr * pr + sm * pm) + multipla(psi, hp, mu_s) * (sr + sm)
            L += T * fonte * (1 - passo) / np.maximum(ext, 1e-12)
            T *= passo
        out[s] = L
    return out, seni


# ---------------------------------------------------------------- l'orizzonte dalla parte opposta al sole
# Due cose diverse, che prima erano una sola (e a sole alto 15 gradi lasciava una fascia rosa per un quarto di schermo):
# - la «cintura di Venere» c'è solo al crepuscolo e con il sole appena sorto (sotto i 3-4 gradi): un rosa tenue alto fino
#   a 10-15 gradi, con sotto la fascia grigio-azzurra dell'ombra della Terra;
# - a sole alto l'orizzonte opposto è un azzurro chiaro lattiginoso, appena caldo (l'aria del mare), senza verdi né bruni.
ROSA_PESCA = np.array([1.30, 0.91, 0.96])
OMBRA_TERRA = np.array([0.86, 0.98, 1.20])
LATTE = np.array([0.93, 1.0, 1.15])
LUMA = np.array([0.2126, 0.7152, 0.0722])
CINTURA_SOLE = (-7.0, -3.0, 1.5, 4.0)       # gradi di sole: nasce, piena, comincia a svanire, sparita
CINTURA_ALTA = (9.0, 16.0)                  # gradi di altezza: piena fino al primo, sparita al secondo
LATTE_ALTO = 11.0                           # gradi di altezza fino a dove arriva il velo lattiginoso


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def tingi(cielo, tinta, peso):
    """porta il colore verso la tinta data senza cambiarne la luminosità"""
    lum = (cielo @ LUMA)[..., None]
    return cielo * (1.0 - peso) + tinta / (tinta @ LUMA) * lum * peso


def foschia_lattiginosa(cielo, seni, az, el):
    """di fianco e alle spalle del sole, vicino all'orizzonte, con il sole già alto: chiaro e quasi neutro"""
    bassi = 1.0 - liscio(1.0, LATTE_ALTO, el)
    lato = liscio(math.radians(30.0), math.radians(100.0), az)
    for s, seno in enumerate(seni):
        gradi = math.degrees(math.asin(seno))
        quanto = float(liscio(2.0, 6.0, gradi) * (1.0 - 0.6 * liscio(30.0, 55.0, gradi)))
        peso = (0.66 * quanto * bassi[:, None] * lato[None, :])[..., None]
        cielo[s] = tingi(cielo[s], LATTE, peso)


def cintura_di_venere(cielo, seni, az, el):
    """il rosa sopra, l'ombra della Terra sotto: l'ombra è più alta quanto più il sole è sceso"""
    dietro = liscio(math.radians(68.0), math.radians(138.0), az)[None, :]
    for s, seno in enumerate(seni):
        gradi = math.degrees(math.asin(seno))
        a, b, c, d = CINTURA_SOLE
        quanto = float(liscio(a, b, gradi) * (1.0 - liscio(c, d, gradi)))
        if quanto <= 0.0:
            continue
        cima = max(-gradi, 0.0) + 2.6                   # dove finisce l'ombra della Terra
        ombra = (1.0 - liscio(cima - 1.8, cima + 1.8, el))[:, None]
        rosa = (liscio(cima - 1.8, cima + 1.8, el) * (1.0 - liscio(CINTURA_ALTA[0], CINTURA_ALTA[1], el)))[:, None]
        cielo[s] = tingi(cielo[s], ROSA_PESCA, (quanto * rosa * dietro)[..., None])
        peso = (quanto * ombra * dietro)[..., None]
        cielo[s] = tingi(cielo[s], OMBRA_TERRA, peso) * (1.0 - 0.22 * peso)


def mai_piu_scuro_verso_il_basso(cielo, az):
    """dalla parte opposta al sole (e di fianco) il cielo non si scurisce avvicinandosi all'orizzonte: l'aria pulita
    accumula luce, non la sporca"""
    peso = liscio(math.radians(45.0), math.radians(90.0), az)[None, :]
    lum = cielo @ LUMA                                   # (sole, altezza, azimut)
    sopra = lum.copy()
    for e in range(N_EL - 2, -1, -1):
        sopra[:, e] = np.maximum(sopra[:, e], sopra[:, e + 1] * 1.003)
    nuova = lum + (sopra - lum) * peso
    cielo *= (nuova / np.maximum(lum, 1e-9))[..., None]


# ---------------------------------------------------------------- uscita
def main():
    os.makedirs(DATI, exist_ok=True)
    tr = cuoci_trasmittanza()
    psi = cuoci_multipla(tr)
    cielo, seni = cuoci_cielo(tr, psi)

    # bilanciamento del bianco leggero, uguale per sole e cielo
    alto = trasm(tr, np.array(QUOTA), np.array(0.85))
    bianco = (alto.max() / alto) ** BILANCIO_BIANCO
    cielo = cielo * bianco * SCALA_CIELO

    # ritocco d'artista, come l'esposizione che si allunga: l'ora blu resta leggibile (il vero crepuscolo a schermo
    # sarebbe quasi nero). Sotto gli 8° di sole il cielo si rinforza piano.
    for s, seno in enumerate(seni):
        gradi_sole = math.degrees(math.asin(seno))
        cielo[s] *= math.exp(min(max(8.0 - gradi_sole, 0.0), 18.0) * 0.12)

    # tramonti e albe: oro e arancio vicino all'orizzonte dalla parte del sole (l'aria umida della sera), come nei
    # colori del gioco attuale; lo zenit resta azzurro
    az = (np.linspace(0, 1, N_AZ) ** 2) * math.pi
    el = np.degrees((np.linspace(0, 1, N_EL) ** 2) * (math.pi / 2))
    verso = (0.5 + 0.5 * np.cos(az)) ** 1.5
    for s, seno in enumerate(seni):
        basso = min(max((20.0 - math.degrees(math.asin(seno))) / 13.0, 0.0), 1.0)
        peso = basso * np.exp(-el / 22.0)[:, None] * (0.06 + 0.94 * verso)[None, :]
        cielo[s] *= 1.0 + peso[..., None] * (np.array([1.08, 0.68, 0.38]) - 1.0)
        # e dall'altra parte l'orizzonte resta azzurro (la sola atmosfera lo darebbe verdino): foschia dorata verso il
        # sole, azzurra alle spalle. Vale dalle 6 del mattino fino a sole alto una trentina di gradi.
        freddo = min(max((32.0 - math.degrees(math.asin(seno))) / 14.0, 0.0), 1.0)
        peso = freddo * np.exp(-el / 25.0)[:, None] * liscio(math.radians(15.0), math.radians(85.0), az)[None, :]
        cielo[s] *= 1.0 + peso[..., None] * (np.array([0.73, 0.95, 1.18]) - 1.0)

    foschia_lattiginosa(cielo, seni, az, el)
    mai_piu_scuro_verso_il_basso(cielo, az)
    cintura_di_venere(cielo, seni, az, el)      # dopo: l'ombra della Terra deve poter essere più scura del cielo sopra

    # spalla morbida sui chiarori più forti (l'alone attorno al sole basso non deve diventare un muro bianco)
    massimo = cielo.max(axis=-1, keepdims=True)
    spalla = np.where(massimo > 0.75, 0.75 + (massimo - 0.75) / (1.0 + (massimo - 0.75) / 0.85), massimo)
    cielo *= spalla / np.maximum(massimo, 1e-9)

    rgba = np.ones((N_SOLE, N_EL, N_AZ, 4), dtype=np.float16)
    rgba[..., :3] = np.clip(cielo, 0, 60000).astype(np.float16)
    with open(os.path.join(DATI, "cielo.bin"), "wb") as f:
        f.write(rgba.tobytes())

    # luce diretta del sole, per altezza da -4° a 90° (mezzo disco sotto l'orizzonte = metà luce)
    gradi = np.arange(-4.0, 90.5, 0.5)
    mu = np.sin(np.radians(gradi))
    t = trasm(tr, np.full_like(mu, QUOTA), np.maximum(mu, 0.0005))
    vis = np.clip((np.degrees(np.arcsin(mu)) + 1.0) / 3.0, 0, 1)
    caldo = np.clip((22.0 - gradi) / 16.0, 0, 1)[:, None]        # sole basso: più arancio
    luce = t * bianco * FORZA_SOLE * vis[:, None] * (1.0 + caldo * (np.array([1.06, 0.86, 0.66]) - 1.0))
    json.dump({"gradi_da": -4.0, "gradi_passo": 0.5, "luce": [[round(float(x), 4) for x in v] for v in luce]},
              open(os.path.join(DATI, "sole.json"), "w"))

    # controllo a occhio nei numeri: colori (lineari) a qualche ora
    a0, a1 = math.atan(SOLE_K * math.sin(SOLE_MIN)), math.atan(SOLE_K)
    for g in (-8, -4, 0, 8.5, 20, 45, 70):
        s = int(round((math.atan(SOLE_K * math.sin(math.radians(g))) - a0) / (a1 - a0) * (N_SOLE - 1)))
        v = lambda el, az: np.round(cielo[s, int(round(math.sqrt(el / 90) * 63)), int(round(math.sqrt(az / 180) * 63))], 3)
        print(f"sole {g:>5}°  zenit {v(90, 90)}  30° {v(30, 90)}  orizz. {v(0.5, 90)}  verso sole {v(2, 5)}  luce {np.round(luce[int((g + 4) * 2)] if g >= -4 else 0, 3)}")


if __name__ == "__main__":
    main()
