#!/usr/bin/env python3
"""Cuoce le onde dell'oceano: spettro di Fourier ciclico nel tempo, seme fisso.

Uscita: ../dati/onde.bin (gzip: spostamenti, dettagli) e ../dati/onde.json, più ../dati/pend0|1|2.png: le pendenze di
ogni cascata in un atlante 8×8 (32 fotogrammi calmi, poi 32 agitati) che Godot importa come pila compressa (BC7 sul
computer, ASTC sul telefono: un quarto della memoria). Rifare: /opt/venv-mondo/bin/python cuoci_onde.py
Tecnica: J. Tessendorf, «Simulating Ocean Water» (2001); spettro JONSWAP (Hasselmann 1973) con
dispersione cos^2s; pulsazioni arrotondate a multipli di 2π/periodo così il ciclo si chiude senza salti.
"""
import gzip
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

SEME = 1942
G = 9.81
VENTO = np.array([-0.6, 0.8])      # (x, z), come Mondo.vento
N = 128                            # pendenze e schiuma
N_SPOST = 64                       # spostamento (solo cascate lunghe)
FOTOGRAMMI = 32
# lato in metri (rapporti non interi), periodo del ciclo, lunghezze d'onda ammesse
CASCATE = [
    {"lato": 523.0, "periodo": 22.0, "lmin": 23.0, "lmax": 2000.0, "spost": True},
    {"lato": 89.0, "periodo": 11.0, "lmin": 4.2, "lmax": 23.0, "spost": True},
    {"lato": 17.0, "periodo": 7.0, "lmin": 0.55, "lmax": 4.2, "spost": False},
]
# hs: altezza significativa; picchi: (lunghezza d'onda, quota di energia, concentrazione direzionale)
STATI = {
    "calmo": {"hs": 1.05, "picchi": [(58.0, 0.75, 5.0), (170.0, 0.25, 24.0)], "choppy": 1.0,
              "rms_pend": [0.06, 0.095, 0.095], "frazione_frangenti": 0.012, "vita_schiuma": 1.8},
    "agitato": {"hs": 7.6, "picchi": [(125.0, 0.82, 9.0), (64.0, 0.18, 4.0)], "choppy": 1.35,
                "rms_pend": [0.17, 0.21, 0.15], "frazione_frangenti": 0.085, "vita_schiuma": 4.0},
}


def vettori_k(n, lato):
    f = np.fft.fftfreq(n, 1.0 / n) * 2 * np.pi / lato
    kx, kz = np.meshgrid(f, f)
    k = np.hypot(kx, kz)
    return kx, kz, k


def spettro(kx, kz, k, lato, stato):
    """Densità di energia S(kx, kz) a meno di una costante (la forza si tara poi)."""
    kk = np.where(k > 0, k, 1.0)
    w = np.sqrt(G * kk)
    cosv = (kx * VENTO[0] + kz * VENTO[1]) / kk
    tot = np.zeros_like(k)
    for lp, quota, s in stato["picchi"]:
        wp = np.sqrt(G * 2 * np.pi / lp)
        sigma = np.where(w <= wp, 0.07, 0.09)
        r = np.exp(-((w - wp) ** 2) / (2 * sigma ** 2 * wp ** 2))
        sw = w ** -5 * np.exp(-1.25 * (wp / w) ** 4) * 3.3 ** r
        dw_dk = 0.5 * np.sqrt(G / kk)
        # le onde corte si aprono di più attorno al vento
        se = np.maximum(1.0, s * np.clip(wp / w, 0.25, 1.0) ** 1.5)
        dire = np.clip(0.5 * (1 + cosv), 0, 1) ** se
        dire = dire / (dire.mean() + 1e-12)
        parte = sw * dw_dk / kk * dire
        # normalizza il picco sul suo integrale analitico (approssimato) per dividere l'energia come chiesto
        tot += quota * parte * wp ** 4
    tot[k == 0] = 0
    return tot


def cascata(c, stato_nome, stato, h0_rumore, indice):
    kx, kz, k = vettori_k(N, c["lato"])
    lam = 2 * np.pi / np.where(k > 0, k, 1e-9)
    s = spettro(kx, kz, k, c["lato"], stato)
    # transizione morbida tra cascate
    dentro = (lam >= c["lmin"]) & (lam < c["lmax"]) & (k > 0)
    dentro &= (np.abs(np.fft.fftfreq(N, 1.0 / N))[None, :] < N / 2 - 1)
    s = np.where(dentro, s, 0.0)
    dk = 2 * np.pi / c["lato"]
    h0 = h0_rumore * np.sqrt(s / 2) * dk
    return kx, kz, k, h0


def campi(c, kx, kz, k, h0, t, n_uscita):
    """Altezza, spostamento e derivate al tempo t, campionati ai centri dei texel di una griglia n_uscita."""
    passo_w = 2 * np.pi / c["periodo"]
    w = np.round(np.sqrt(G * k) / passo_w)
    w = np.where((k > 0) & (w < 1), 1, w) * passo_w
    meno = np.roll(h0[::-1, ::-1], (1, 1), (0, 1))          # h0(-k)
    h = h0 * np.exp(-1j * w * t) + np.conj(meno) * np.exp(1j * w * t)
    if n_uscita < N:
        idx = np.r_[0:n_uscita // 2, N - n_uscita // 2:N]
        h, kx, kz, k = h[np.ix_(idx, idx)], kx[np.ix_(idx, idx)], kz[np.ix_(idx, idx)], k[np.ix_(idx, idx)]
    mezzo = 0.5 * c["lato"] / n_uscita
    h = h * np.exp(1j * (kx + kz) * mezzo)
    kk = np.where(k > 0, k, 1.0)

    def ift(z):
        return np.fft.ifft2(z).real * n_uscita * n_uscita

    return {
        "h": ift(h),
        "dx": ift(1j * kx / kk * h), "dz": ift(1j * kz / kk * h),
        "sx": ift(1j * kx * h), "sz": ift(1j * kz * h),
        "jxx": ift(-kx * kx / kk * h), "jzz": ift(-kz * kz / kk * h), "jxz": ift(-kx * kz / kk * h),
    }


def cod(c):
    """[-1, 1] -> byte, con lo zero esatto a 128."""
    return np.clip(np.round(c * 127 + 128), 0, 255).astype(np.uint8)


def cuoci_onde():
    rng = np.random.default_rng(SEME)
    # stesso rumore per i due stati: miscelandoli le creste coincidono e non si perde ampiezza
    rumori = [(rng.standard_normal((N, N)) + 1j * rng.standard_normal((N, N))) / np.sqrt(2) for _ in CASCATE]
    dati = {}
    meta = {"n": N, "n_spost": N_SPOST, "fotogrammi": FOTOGRAMMI, "cascate": [], "stati": {}}
    for i, c in enumerate(CASCATE):
        meta["cascate"].append({"lato": c["lato"], "periodo": c["periodo"]})
    for nome, stato in STATI.items():
        parti = [cascata(c, nome, stato, rumori[i], i) for i, c in enumerate(CASCATE)]
        # 1) altezza significativa: scala comune allo spettro; 2) pendenza di ogni cascata tarata a parte
        var = sum(np.var(campi(c, *p, 1.3, N)["h"]) for c, p in zip(CASCATE, parti))
        scala = stato["hs"] / (4 * np.sqrt(var))
        info = {"hs": stato["hs"], "cascate": []}
        for i, (c, (kx, kz, k, h0)) in enumerate(zip(CASCATE, parti)):
            h0 = h0 * scala
            chop = stato["choppy"]
            prova = campi(c, kx, kz, k, h0, 2.1, N)
            rms = np.sqrt((prova["sx"] ** 2 + prova["sz"] ** 2).mean())
            # le cascate corte si tarano sulla pendenza voluta; la lunga resta fedele a Hs
            if i > 0:
                h0 = h0 * stato["rms_pend"][i] / rms
            fotogrammi = [campi(c, kx, kz, k, h0, c["periodo"] * f / FOTOGRAMMI, N) for f in range(FOTOGRAMMI)]
            jac, sx, sz = [], [], []
            for f in fotogrammi:
                jxx, jzz, jxz = 1 + chop * f["jxx"], 1 + chop * f["jzz"], chop * f["jxz"]
                jac.append(jxx * jzz - jxz * jxz)
                sx.append(f["sx"] / np.maximum(jxx, 0.45))
                sz.append(f["sz"] / np.maximum(jzz, 0.45))
            jac, sx, sz = np.array(jac), np.array(sx), np.array(sz)
            smax = float(3.5 * np.sqrt((sx ** 2 + sz ** 2).mean() / 2))
            cx, cz = np.clip(sx / smax, -1, 1), np.clip(sz / smax, -1, 1)
            # schiuma: dove la superficie si ripiega (Jacobiano basso) nasce, poi sbiadisce; due giri per chiudere il ciclo
            schiuma = np.zeros((FOTOGRAMMI, N, N))
            if i < 2:
                soglia = np.quantile(jac, stato["frazione_frangenti"])
                largo = 0.16
                dt = c["periodo"] / FOTOGRAMMI
                tiene = np.exp(-dt / stato["vita_schiuma"])
                acc = np.zeros((N, N))
                for giro in range(3):
                    for f in range(FOTOGRAMMI):
                        nuova = np.clip((soglia - jac[f]) / largo, 0, 1)
                        acc = np.maximum(acc * tiene, nuova)
                        schiuma[f] = acc
            pend = np.stack([cod(cx), cod(cz), np.round((cx * cx + cz * cz) / 2 * 255).astype(np.uint8),
                             np.round(schiuma * 255).astype(np.uint8)], axis=-1)
            dati[f"pend{i}_{nome}"] = pend.astype(np.uint8)
            if i < 2:
                print("   schiuma media", round(float(schiuma.mean()), 4), "coperta", round(float((schiuma > 0.3).mean()), 4))
            voce = {"smax": smax, "m2_medio": float((sx ** 2 + sz ** 2).mean())}
            if c["spost"]:
                ridotti = [campi(c, kx, kz, k, h0, c["periodo"] * f / FOTOGRAMMI, N_SPOST) for f in range(FOTOGRAMMI)]
                sp = np.array([np.stack([chop * r["dx"], r["h"], chop * r["dz"]], axis=-1) for r in ridotti])
                raggio = float(np.abs(sp).max())
                rgba = np.full(sp.shape[:3] + (4,), 255, np.uint8)
                rgba[..., :3] = cod(sp / raggio)
                dati[f"spost{i}_{nome}"] = rgba
                voce["raggio"] = raggio
                voce["hs"] = float(4 * sp[..., 1].std())
            info["cascate"].append(voce)
            print(nome, i, {kk: round(v, 3) for kk, v in voce.items()})
        meta["stati"][nome] = info
    return dati, meta


# ---------------------------------------------------------------- disegni ripetibili per schiuma, fondo, caustiche
def fbm(n, rng, beta=2.0, fmin=2, fmax=64):
    f = np.fft.fftfreq(n, 1.0 / n)
    k = np.hypot(*np.meshgrid(f, f))
    filtro = np.where((k >= fmin) & (k <= fmax), np.maximum(k, 1.0) ** -(beta / 2 + 0.5), 0.0)
    z = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * filtro).real
    z = (z - z.mean()) / z.std()
    return np.clip(0.5 + z * 0.19, 0, 1)


def celle(n, quante, rng, stira=None):
    """Worley periodico: distanze al primo e secondo seme (in unità di cella)."""
    punti = (np.stack(np.meshgrid(np.arange(quante), np.arange(quante)), -1).reshape(-1, 2)
             + rng.random((quante * quante, 2))) / quante
    y, x = np.mgrid[0:n, 0:n] / n
    q = np.stack([x, y], -1).reshape(-1, 2)
    if stira is not None:   # piega le celle perché non sembrino esagoni
        q = (q + stira.reshape(-1, 2)) % 1.0
    d, _ = cKDTree(punti, boxsize=1.0).query(q, k=2)
    return (d[:, 0] * quante).reshape(n, n), (d[:, 1] * quante).reshape(n, n)


def cuoci_dettagli(n=512):
    rng = np.random.default_rng(SEME + 1)
    piega = np.stack([fbm(n, rng, 2.5, 3, 40) - 0.5, fbm(n, rng, 2.5, 3, 40) - 0.5], -1)
    # R: merletto di schiuma (bolle a tre scale, bordi bianchi e buchi)
    merletto = np.zeros((n, n))
    for quante, peso in [(9, 0.45), (21, 0.33), (53, 0.22)]:
        f1, f2 = celle(n, quante, rng, piega * 0.09)
        merletto += peso * (1 - np.clip((f2 - f1) / 0.55, 0, 1))
    merletto = merletto * (0.55 + 0.9 * fbm(n, rng, 2.0, 2, 50))
    merletto = np.argsort(np.argsort(merletto.ravel())).reshape(n, n) / (n * n)   # istogramma piatto
    # G: reticolo delle caustiche (F2 - F1)
    f1, f2 = celle(n, 8, rng, piega * 0.16)
    caus = np.clip(f2 - f1, 0, 1)
    # B e A: rumore morbido largo e fine
    b = fbm(n, rng, 2.2, 2, 24)
    a = fbm(n, rng, 1.2, 4, 160)
    return np.round(np.stack([merletto, caus, b, a], -1) * 255).astype(np.uint8)


IMPORTA_PILA = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[params]

compress/mode=2
compress/high_quality=true
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=8
slices/vertical=8
"""


def salva_pila(via, strati):
    """64 strati in un atlante 8×8, riga per riga: l'ordine che Godot usa per tagliarlo."""
    n = strati.shape[1]
    righe = [np.concatenate(list(strati[r * 8:r * 8 + 8]), axis=1) for r in range(8)]
    Image.fromarray(np.concatenate(righe, axis=0), "RGBA").save(via, optimize=True)
    f = via.with_name(via.name + ".import")
    if not f.exists():
        f.write_text(IMPORTA_PILA)
    print(via.name, n, "px per strato,", via.stat().st_size, "byte")


def main():
    dati, meta = cuoci_onde()
    dati["dettagli"] = cuoci_dettagli()[None]
    via = Path(__file__).resolve().parent.parent / "dati"
    for i in range(3):
        calmo, agitato = dati.pop(f"pend{i}_calmo"), dati.pop(f"pend{i}_agitato")
        salva_pila(via / f"pend{i}.png", np.concatenate([calmo, agitato]))
        if i == 2:
            # il telefono tiene delle increspature un fotogramma solo, piccolo: resta non compresso nel file
            dati["pend2_fermo"] = calmo[:1]
    voci, pezzi, pos = {}, [], 0
    for nome, a in dati.items():
        b = a.tobytes()
        voci[nome] = {"inizio": pos, "strati": a.shape[0], "lato": a.shape[1]}
        pezzi.append(b)
        pos += len(b)
    meta["voci"] = voci
    meta["byte"] = pos
    tutto = b"".join(pezzi)
    (via / "onde.bin").write_bytes(gzip.compress(tutto, 9, mtime=0))
    (via / "onde.json").write_text(json.dumps(meta, indent=1))
    print("byte in memoria (senza mipmap):", pos, "compressi:", (via / "onde.bin").stat().st_size)


if __name__ == "__main__":
    main()
