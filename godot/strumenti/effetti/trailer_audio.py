#!/usr/bin/env python3
"""Monta la colonna sonora del trailer: musica, motori, raffiche, scoppi, ognuno quando e dove succede nella scena.

  trailer_audio.py SUONI.json USCITA.wav

SUONI.json lo scrive la scena (`effetti/trailer/trailer.tscn -- --suoni=FILE`): distanza e lato di ogni motore rispetto alla camera a ogni
fotogramma, e tutti gli eventi. I suoni sono quelli del gioco (audio/suoni, origini in RISORSE.json), la musica è scritta in trailer.json.
Colpi bassi e soffi d'aria sono fatti qui, con seni e rumore. Volume finale: -14 LUFS, picchi veri sotto -1 dB (GDD, capitolo 9).
"""
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

GODOT = Path(__file__).resolve().parents[2]
SUONI = GODOT / "audio" / "suoni"
SR = 48000
ARIA = 340.0                    # m/s
LUFS, PICCO = -14.0, -1.0
MUSICA, EFFETTI, MOTORI = 0.14, 0.5, 1.6     # quanto pesa ogni gruppo nel montaggio
CASO = np.random.default_rng(1942)
MOTORE = {0: "motore_radiale_alto", 1: "motore_radiale_giapponese_alto"}
ARMI = {"m2_50": ("mg50", 1.0), "tipo99_1": ("cannone20", 0.8), "tipo97": ("mg77", 0.5)}
FINE_NERO = 0.45                # s: la musica si spegne col quadro


def leggi(via, da=0.0, quanto=None, canali=1):
    taglio = ["-ss", str(da)] + (["-t", str(quanto)] if quanto else [])
    grezzo = subprocess.run(["ffmpeg", "-v", "error", *taglio, "-i", str(via), "-ac", str(canali), "-ar", str(SR), "-f", "f32le", "-"],
                            capture_output=True, check=True).stdout
    return np.frombuffer(grezzo, np.float32).reshape(-1, canali).astype(np.float32)


_presi = {}


def suono(nome):
    if nome not in _presi:
        _presi[nome] = leggi(SUONI / f"{nome}.ogg")[:, 0]
    return _presi[nome]


def anello(x, quanti, da=0):
    return x[(np.arange(quanti) + da) % len(x)]


def passa_basso(x, hz):
    """Taglio dolce delle frequenze alte, fatto sullo spettro."""
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1.0 + (f / hz) ** 4), len(x)).astype(np.float32)


def bordi(x, entra=0.004, esce=0.02):
    x = x.copy()
    a, b = min(int(entra * SR), len(x) // 2), min(int(esce * SR), len(x) // 2)
    x[:a] *= np.linspace(0, 1, a)
    x[len(x) - b:] *= np.linspace(1, 0, b)
    return x


class Pista:
    """Una traccia stereo lunga quanto il filmato."""

    def __init__(self, durata):
        self.x = np.zeros((int(round(durata * SR)), 2), np.float32)

    def metti(self, x, quando, forza=1.0, lato=0.0):
        """lato: -1 sinistra, 1 destra; mai del tutto da una parte (in cuffia darebbe fastidio)."""
        angolo = (np.clip(lato, -1, 1) * 0.7 + 1.0) * np.pi / 4
        s = np.stack([x * np.cos(angolo), x * np.sin(angolo)], 1) * forza * np.sqrt(2)
        i = int(round(quando * SR))
        if i < 0:
            s, i = s[-i:], 0
        n = min(len(s), len(self.x) - i)
        if n > 0:
            self.x[i:i + n] += s[:n]


def colpo_basso(da=62.0, a=34.0, lungo=0.7):
    """Il pugno nello stomaco sotto uno scoppio o uno stacco: un seno che scende e si spegne."""
    t = np.arange(int(lungo * SR)) / SR
    f = a + (da - a) * np.exp(-t * 14)
    return bordi((np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5.5)).astype(np.float32), 0.002)


def soffio(lungo, centro, largo, hz=1400.0):
    """L'aria smossa da un aereo che passa a pochi metri: rumore che si apre e si chiude attorno a `centro`."""
    t = np.arange(int(lungo * SR)) / SR
    x = passa_basso(CASO.normal(0, 1, len(t)).astype(np.float32), hz)
    return x / np.abs(x).max() * np.exp(-0.5 * ((t - centro) / largo) ** 2).astype(np.float32)


def tuono(lungo=2.4):
    """Un fulmine vicino: lo strappo secco, poi il rotolare basso che va e viene."""
    t = np.arange(int(lungo * SR)) / SR
    rumore = CASO.normal(0, 1, len(t)).astype(np.float32)
    strappo = (rumore - passa_basso(rumore, 900.0)) * np.exp(-t * 16) * (1 + 0.8 * np.sign(np.sin(2 * np.pi * 27 * t)))
    rotola = passa_basso(CASO.normal(0, 1, len(t)).astype(np.float32), 110.0)
    onda = passa_basso(np.abs(CASO.normal(0, 1, len(t))).astype(np.float32), 5.0)
    rotola = rotola / np.abs(rotola).max() * (0.4 + onda / onda.max()) * (1 - np.exp(-t * 40)) * np.exp(-t * 1.5)
    x = 0.35 * strappo / np.abs(strappo).max() + rotola / np.abs(rotola).max()
    return bordi((x / np.abs(x).max()).astype(np.float32), 0.001, 0.3)


def sale(lungo):
    """Il fiato che cresce prima di uno stacco forte."""
    t = np.linspace(0, 1, int(lungo * SR))
    x = passa_basso(CASO.normal(0, 1, len(t)).astype(np.float32), 2600.0)
    return bordi(x / np.abs(x).max() * (t ** 3).astype(np.float32), 0.01, 0.008)


def motore(pista, m, ripresa):
    strada = [s for s in m["strada"] if s]
    if not strada:
        return
    d = np.array([s[0] for s in strada], np.float32)
    lato = np.array([s[1] for s in strada], np.float32)
    carico = np.array([s[2] for s in strada], np.float32)
    n = len(d) * SR // 60
    a_campioni = lambda v: np.interp(np.arange(n) / SR * 60.0, np.arange(len(v)), v).astype(np.float32)
    corre = np.gradient(d) * 60.0                                       # m/s: + si allontana
    corre = np.convolve(np.pad(corre, 3, "edge"), np.ones(7) / 7, "valid")
    passo = a_campioni(ARIA / (ARIA + np.clip(corre, -170, 260)) * (1.0 + 0.012 * (carico - 1.0)) * (1.0 + 0.013 * ((m["id"] * 7) % 5 - 2)))
    x = suono(MOTORE[m["squadra"]])
    dove = (np.cumsum(passo) + m["id"] * 9973) % (len(x) - 1)
    i = dove.astype(int)
    y = x[i] * (1 - (dove - i)) + x[i + 1] * (dove - i)
    quanto = a_campioni(1.0 / (1.0 + np.maximum(d - 4.0, 0.0) / 14.0))
    y = y * quanto
    # si comincia allo stacco e si resta un attimo oltre, così un passaggio non viene tagliato di netto
    inizio, fine = int(0.5 * SR), int((0.5 + ripresa["durata"]) * SR)
    y = y[inizio:min(fine + int(0.12 * SR), len(y))]
    angolo = float(np.average(lato[30:], weights=1.0 / (d[30:] + 5.0))) if len(lato) > 30 else 0.0
    vicino = float(d[30:30 + int(ripresa["durata"] * 60)].min()) if len(d) > 30 else 999.0
    y = bordi(y.astype(np.float32), 0.012, 0.12)
    # chi passa vicino attraversa le orecchie: due metà, ognuna dalla sua parte
    if vicino < 25.0:
        q = 30 + int(np.argmin(d[30:]))
        pesi = 1.0 / (1.0 + np.exp(-(np.arange(len(y)) / SR * 60.0 - (q - 30)) / 5.0)).astype(np.float32)
        pista.metti(y * (1 - pesi), ripresa["da"], 0.62, float(lato[max(q - 14, 0)]))
        pista.metti(y * pesi, ripresa["da"], 0.62, float(lato[min(q + 14, len(lato) - 1)]))
        if np.abs(corre).max() > 60.0:
            pista.metti(soffio(1.0, 0.5, 0.10), ripresa["da"] + (q - 30) / 60.0 - 0.48, 0.55 * min(1.0, 12.0 / max(vicino, 6.0)), 0.0)
    else:
        pista.metti(y, ripresa["da"], 0.62, angolo)


def raffiche(eventi):
    """Gli spari della stessa arma dello stesso aereo, riuniti in raffiche: (arma, da, a, distanza, lato)."""
    gruppi = {}
    for e in eventi:
        if e["evento"] == "SPARO" and e["nome"] in ARMI:
            gruppi.setdefault((e["chi"], e["nome"]), []).append(e)
    for (_, nome), v in gruppi.items():
        inizio = v[0]
        for prima, dopo in zip(v, v[1:] + [None]):
            if dopo is None or dopo["t"] - prima["t"] > 0.35:
                yield nome, inizio["t"], prima["t"] + 0.07, inizio["qui"]
                inizio = dopo


def vicinanza(d, mezzo):
    return 1.0 / (1.0 + max(d - 5.0, 0.0) / mezzo)


def fatti(pista, forti, r):
    """Spari, colpi, fuoco e scoppi di una ripresa. `forti` raccoglie i momenti in cui la musica deve farsi da parte."""
    da = r["da"]
    for nome, inizio, fine, (d, lato) in raffiche(r["eventi"]):
        via, forza = ARMI[nome]
        inizio = max(inizio, 0.0)
        n = int((fine - inizio) * SR)
        g = forza * vicinanza(d, 45.0 if via == "mg50" else 110.0)
        x = suono(via)
        pista.metti(bordi(anello(x, n), 0.001, 0.02), da + inizio, 2.1 * g, lato)
        if via == "mg50":                                               # secche e piene: a ogni colpo un tonfo sotto
            for k in range(int((fine - inizio) / 0.08)):
                pista.metti(colpo_basso(120.0, 62.0, 0.075), da + inizio + k * 0.08, 0.9 * g, 0.0)
            pista.metti(suono("mg50_coda"), da + fine, 1.5 * g, lato)
        forti.append((da + inizio, da + fine, 0.5 * min(1.0, g * 1.4)))
    ultimo = {}
    for k, e in enumerate(r["eventi"]):
        t, (d, lato) = max(e["t"], 0.0) + da, e["qui"]
        cosa = e["evento"]
        dopo = min(d / ARIA, 0.10)
        if cosa == "SCHIANTO_MARE":
            pista.metti(suono("esplosione1"), t + dopo * 0.3, 1.25, lato)
            pista.metti(suono("tuffo_grande"), t + 0.10, 1.0, lato)
            pista.metti(colpo_basso(70, 30, 1.0), t, 1.2)
            forti.append((t, t + 0.8, 0.6))
        elif cosa == "ESPLOSIONE":
            pista.metti(suono("esplosione2"), t - 0.03, 1.3, lato)
            pista.metti(colpo_basso(70, 28, 1.1), t, 1.2)
            forti.append((t, t + 0.7, 0.6))
        elif cosa == "SILURO_A_SEGNO":
            pista.metti(suono("siluro"), t + dopo * 0.3, 1.3, lato)
            pista.metti(suono("esplosione1"), t + dopo * 0.3, 0.9, lato)
            pista.metti(suono("tuffo_grande"), t + 0.25, 0.8, lato)
            pista.metti(colpo_basso(66, 26, 1.3), t, 1.4)
            forti.append((t, t + 1.0, 0.6))
        elif cosa == "SILURO_IN_ACQUA":
            pista.metti(suono("tuffo_grande"), t, 0.6 * vicinanza(d, 60.0), lato)
        elif cosa == "SCOPPIO_FLAK" and t - ultimo.get(cosa, -9) > 0.11 and e["t"] > -0.2:
            pista.metti(suono("flak1" if k % 2 else "flak2"), t + dopo, 0.75 * vicinanza(d, 130.0), lato)
            ultimo[cosa] = t
        elif cosa == "SPARO" and e["nome"].startswith("contraerea") and t - ultimo.get(cosa, -9) > 0.13 and e["t"] >= 0:
            x = suono("cannone_navale")
            pista.metti(bordi(x[::2][:int(0.22 * SR)], 0.001, 0.12), t + dopo, 0.5 * vicinanza(d, 130.0), lato)
            ultimo[cosa] = t
        elif cosa == "COLPO_AEREO" and t - ultimo.get(cosa, -9) > 0.05:
            pista.metti(suono(f"lamiera{k % 3 + 1}"), t, 0.75 * vicinanza(d, 25.0) * (1.0 if e["forza"] < 0.5 else 1.4), lato)
            ultimo[cosa] = t
        elif cosa == "INCENDIO" and t - ultimo.get(cosa, -9) > 0.5:
            quanto = da + r["durata"] - t
            if quanto > 0.05:
                pista.metti(bordi(anello(suono("fuoco"), int(quanto * SR)), 0.05, 0.05), t, 1.1 * vicinanza(d, 30.0), lato)
                if e["t"] >= 0:
                    pista.metti(suono("strappo1"), t, 0.7, lato)
                    pista.metti(soffio(0.9, 0.12, 0.13, 700.0), t, 0.7, lato)
            ultimo[cosa] = t
    for s in r["suoni"]:                                                # quelli scritti a mano nella ripresa
        nome, quando, forza = s["suono"], da + float(s["t"]), float(s.get("forza", 1.0))
        if "file" in s:                                                 # una voce già registrata: da "inizio", per "lungo"
            x = leggi(GODOT / s["file"], float(s["inizio"]), float(s["lungo"]))[:, 0]
            pista.metti(bordi(x, 0.02, 0.05), quando, forza)
        elif nome == "colpo":
            pista.metti(colpo_basso(60, 32, 0.9), quando, forza)
        elif nome == "tuono":
            pista.metti(tuono(), quando, forza)
        elif nome == "sale":
            pista.metti(sale(float(s.get("lungo", 0.8))), quando, forza)
        else:
            x = suono(nome)
            n = int(float(s["lungo"]) * SR) if "lungo" in s else len(x)
            pista.metti(bordi(anello(x, n), 0.03, 0.05), quando, forza, float(s.get("lato", 0.0)))


def misura(via, filtro):
    esce = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(via), "-af", filtro, "-f", "null", "-"], capture_output=True, text=True).stderr
    return esce


def forza_finale(via):
    esce = misura(via, "ebur128=peak=true")
    fine = esce[esce.rindex("Summary:"):]
    return float(re.search(r"I:\s+(-?[\d.]+) LUFS", fine).group(1)), float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", fine).group(1))


def scrivi(x, via):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "pcm_s24le", str(via)],
                   input=x.astype(np.float32).tobytes(), check=True)


def smorza(x, tetto):
    """Limitatore che guarda avanti 4 ms e torna su in 90: i picchi si abbassano senza gracchiare."""
    alto = np.abs(x).max(1)
    blocco = SR // 1000
    n = len(alto) // blocco + 1
    a = np.pad(alto, (0, n * blocco - len(alto))).reshape(n, blocco).max(1)
    serve = np.minimum(1.0, tetto / np.maximum(a, 1e-6))
    serve = np.array([serve[max(i - 1, 0):i + 5].min() for i in range(n)])
    g, ora = np.ones(n), 1.0
    for i in range(n):
        ora = min(serve[i], ora + (1.0 - ora) * (1 - np.exp(-1 / 90)))
        g[i] = ora
    return x * np.interp(np.arange(len(x)) / blocco, np.arange(n) + 0.5, g)[:, None].astype(np.float32)


def main():
    d = json.loads(Path(sys.argv[1]).read_text())
    uscita = Path(sys.argv[2])
    durata = float(d["durata"])
    effetti, motori, forti = Pista(durata), Pista(durata), []
    for r in d["riprese"]:
        for m in r["motori"]:
            motore(motori, m, r)
        fatti(effetti, forti, r)
    musica = leggi(GODOT.parent / d["musica"]["file"], d["musica"]["da"], durata, 2)
    musica = np.pad(musica, ((0, max(len(effetti.x) - len(musica), 0)), (0, 0)))[:len(effetti.x)]
    musica = musica / np.sqrt((musica ** 2).mean()) * MUSICA
    piano = np.ones(len(musica), np.float32)
    for a, b, quanto in forti:
        i, j = int(a * SR), int(b * SR)
        t = np.arange(len(piano))
        dentro = np.clip(1 - np.maximum(i - t, t - j) / (0.12 * SR), 0, 1)
        piano = np.minimum(piano, 1 - quanto * dentro)
    motori.x *= np.minimum(1.0, 0.55 + 0.45 * piano)[:, None]
    tutto = musica * piano[:, None] + effetti.x * EFFETTI + motori.x * MOTORI
    n = int(float(d.get("sfuma", FINE_NERO)) * SR)
    tutto[-n:] *= (np.linspace(1, 0, n) ** 1.5)[:, None]
    # si porta al volume giusto, si smussano i picchi, si rimisura: due giri bastano
    guadagno = 1.0
    for giro in range(4):
        x = smorza(np.tanh(tutto * guadagno * 0.9) / 0.9, 10 ** ((PICCO - 0.6) / 20))
        scrivi(x, uscita)
        volume, picco = forza_finale(uscita)
        if abs(volume - LUFS) < 0.2:
            break
        guadagno *= 10 ** ((LUFS - volume) / 20)
    print(f"{uscita}: {len(x) / SR:.2f} s, {volume:.1f} LUFS, picco {picco:.1f} dBFS")
    if picco > PICCO or abs(volume - LUFS) > 0.7:
        sys.exit("AUDIO: FAIL volume o picchi fuori misura")


if __name__ == "__main__":
    main()
