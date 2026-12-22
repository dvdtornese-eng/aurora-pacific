#!/usr/bin/env python3
"""I paesi e le caserme veri delle mappe americane e filippine: isolati scritti a mano qui sotto, tenuti solo dove il terreno li regge.
Scrive `case.bin` nel formato di `case.py` (lo legge `case_alte.gd`) e toglie gli alberi da sotto le case. Legge solo i file già cotti,
quindi si rilancia in pochi secondi:   /opt/venv-mondo/bin/python isole/cuoci/paesi.py oahu
Le posizioni dei paesi sono quelle dei colori dipinti (sulle mappe di DIPINTI si leggono dalla ricetta: `PAESI` e `STRADE` di
cuoci_<mappa>.py); la pianta delle vie è ricostruita [DA VERIFICARE]."""
import gzip
import importlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import case
from alta import scrivi
from filari import distanza_piste
from rumore import Campo

DATI = Path(__file__).resolve().parents[1] / "dati"
MAPPE = Path(__file__).resolve().parents[2] / "dati" / "mappe"
MODELLI = "res://mezzi/citta/pacifico/pacifico.glb"
# le capanne col tetto di foglie: a Clark sì, anche da lontano; a Oahu i lavoratori delle piantagioni stavano in case di legno e lamiera
PICCOLE = {"oahu": "MAI", "luzon": "SEMPRE", "saipan": "MAI", "rabaul": "VICINO", "leyte": "SEMPRE", "buin": "SEMPRE", "kwajalein": "MAI"}
# mappe dove ogni paese dipinto ha le sue case, girate come la strada più vicina; a meno di CAMPO metri da una pista sono baracche
DIPINTI = ("saipan", "rabaul", "leyte", "buin")
CAMPO = 1500.0
FORESTA, BOSCAGLIA = 2, 3
V, C, O = case.VILLAGGIO_FILE, case.CASERME, case.OFFICINE
VIA = {V: 16.0, C: 30.0, O: 30.0}              # metri di strada fra un isolato e l'altro
# tipo, centro (x, z), giro in gradi, isolati in largo e in lungo, raggio oltre il quale non si costruisce più
PAESI = {
    "oahu": [
        (V, (1750, -2250), 60, 5, 5, 560), (V, (2400, 9900), 12, 4, 3, 420), (V, (6900, 9100), -20, 3, 3, 340),
        (V, (9700, 9900), 30, 3, 3, 340), (V, (-1500, 14700), 0, 4, 3, 360), (V, (-5750, -12950), 35, 4, 3, 400),
        (C, (-2100, 350), 60, 4, 4, 480), (C, (-620, -300), 60, 2, 1, 260), (C, (330, -850), 60, 2, 1, 260),
        (C, (9950, 16420), 60, 3, 1, 330),
        (O, (2030, 10330), 12, 2, 2, 150), (O, (-1050, 14330), 0, 2, 1, 150), (O, (-5330, -12700), 35, 1, 2, 150),
    ],
    # Clark: le caserme di Fort Stotsenburg, le baracche del campo, Angeles, Mabalacat e due villaggi fra le risaie
    "luzon": [
        (C, (-1900, 300), 45, 4, 3, 480), (C, (-690, 640), 20, 2, 1, 200), (V, (3000, 4540), 38, 6, 6, 720), (V, (1400, -3980), 12, 4, 4, 380),
        (V, (2350, 900), -8, 2, 1, 170), (V, (700, 2900), 27, 2, 1, 170), (O, (3350, 3650), 38, 2, 1, 160),
    ],
    # Kwajalein: più di cento edifici fra i pontili e la punta nord, il comando in mezzo alla curva; a Ebeye le rimesse degli idrovolanti
    "kwajalein": [
        (O, (110, -345), -20, 1, 1, 120), (C, (330, -440), -45, 2, 1, 150), (C, (545, -700), -62, 2, 1, 150), (C, (815, -880), -72, 2, 2, 190),
        (C, (690, -1080), -78, 2, 1, 130), (O, (760, -1240), -82, 1, 1, 100), (C, (795, -1480), 88, 2, 1, 150), (C, (780, -1750), 86, 2, 1, 150), (C, (755, -1990), 84, 1, 1, 100),
        (O, (510, -7080), 74, 1, 1, 90), (C, (430, -7380), 72, 2, 1, 130), (C, (600, -6700), 74, 3, 1, 170), (C, (-5000, -3040), 36, 2, 1, 110),
    ],
}


class Terreno:
    """Quello che serve sapere di un punto, letto dai file cotti della mappa."""

    def __init__(self, nome):
        self.mappa = json.loads((MAPPE / f"{nome}.json").read_text())
        self.info = json.loads((DATI / nome / "isole.json").read_text())
        n = self.mappa["lati"][0]
        grezzi = (MAPPE / self.mappa["file"]).read_bytes()
        grezzi = gzip.decompress(grezzi) if grezzi[:2] == b"\x1f\x8b" else grezzi
        scala = (self.mappa["quota_max"] - self.mappa["quota_min"]) / 65535.0
        self.h = self.mappa["quota_min"] + np.frombuffer(grezzi, "<u2").reshape(n, n).astype(np.float32) * scala
        self.piante, self.strade = {}, {}
        # tutta la mappa per prima: dove c'è un'area fitta vale quella
        self.aree = {"largo": {"x0": self.mappa["rettangolo"][0], "z0": self.mappa["rettangolo"][1], "lati": [n, n], "passo": self.mappa["passo"]}}
        self.aree |= self.info["aree"]
        for area, a in self.aree.items():
            via = DATI / nome / f"piante_{area}.bin"
            if via.exists():
                lato = a["lati"][0]
                self.piante[area] = np.frombuffer(gzip.decompress(via.read_bytes()), np.uint8).reshape(lato, lato).copy()
                if area == "largo":
                    continue
                rosso = np.asarray(Image.open(DATI / nome / f"maschera_{area}.webp").convert("RGBA"))[..., 0]
                self.strade[area] = (rosso.astype(np.float32) / 255.0 - 0.5) * 32.0

    def quota(self, x, z):
        """Come la legge il gioco (griglia_quote.gd): fra i quattro punti vicini, non il più vicino, se no a 80 m di passo una casa finisce in mare."""
        x0, z0 = self.mappa["rettangolo"][:2]
        u = np.clip((x - x0) / self.mappa["passo"] - 0.5, 0.0, self.h.shape[0] - 1.001)
        v = np.clip((z - z0) / self.mappa["passo"] - 0.5, 0.0, self.h.shape[0] - 1.001)
        i, j = u.astype(int), v.astype(int)
        fu, fv = u - i, v - j
        return (self.h[j, i] * (1 - fu) + self.h[j, i + 1] * fu) * (1 - fv) + (self.h[j + 1, i] * (1 - fu) + self.h[j + 1, i + 1] * fu) * fv

    def indici(self, area, x, z):
        a = self.aree[area]
        i, j = np.floor((x - a["x0"]) / a["passo"]).astype(int), np.floor((z - a["z0"]) / a["passo"]).astype(int)
        return np.clip(i, 0, a["lati"][0] - 1), np.clip(j, 0, a["lati"][0] - 1), (i >= 0) & (j >= 0) & (i < a["lati"][0]) & (j < a["lati"][0])

    def leggi(self, x, z):
        """(codice della pianta, distanza dalla strada) — fuori dalle aree fitte: niente e lontano."""
        cosa, strada = np.zeros(x.shape, np.uint8), np.full(x.shape, -16.0, np.float32)
        for area in self.piante:
            i, j, dentro = self.indici(area, x, z)
            cosa = np.where(dentro, self.piante[area][j, i], cosa)
            strada = np.where(dentro, self.strade[area][j, i], strada) if area in self.strade else strada
        return cosa, strada


def dai_colori(nome):
    """L'elenco dei paesi come quello scritto a mano, ricavato dalla ricetta della mappa."""
    modulo = importlib.import_module(f"cuoci_{nome}")
    m = next(v for v in vars(modulo).values() if isinstance(v, type) and getattr(v, "ID", None) == nome)
    tratti = np.array([(*a, *b) for _, punti in m.STRADE.values() for a, b in zip(punti, punti[1:])], float)
    paesi = []
    for x, z, raggio, _ in m.PAESI:
        a, v = tratti[:, :2], tratti[:, 2:] - tratti[:, :2]
        k = np.clip(((np.array([x, z]) - a) * v).sum(1) / np.maximum((v * v).sum(1), 1.0), 0.0, 1.0)
        vicino = v[np.argmin(np.hypot(*(a + v * k[:, None] - [x, z]).T))]
        gradi = (np.degrees(np.arctan2(vicino[1], vicino[0])) + 45.0) % 90.0 - 45.0
        tipo = C if min((np.hypot(p["centro"][0] - x, p["centro"][1] - z) for p in m.PISTE), default=1e9) < CAMPO else V
        colonne, righe, passo_x, passo_z = case.POSTI[tipo]
        via = VIA[tipo]
        paesi.append((tipo, (x, z), gradi, int(np.ceil(2.0 * raggio / (colonne * passo_x + via))), int(np.ceil(2.0 * raggio / (righe * passo_z + via))), raggio))
    return paesi


def fai(nome):
    t = Terreno(nome)
    orlo = Campo(417, 900.0, n=256, beta=1.4, minimo=3.0, massimo=20)
    vuoti = Campo(418, 512.0, n=512, beta=0.2, minimo=10.0, massimo=200)
    bersagli = case.bersagli(nome)
    tutte, posti = [], []
    for tipo, (cx, cz), gradi, largo, lungo, raggio in PAESI.get(nome) or dai_colori(nome):
        colonne, righe, a, b = case.POSTI[tipo]
        via = VIA[tipo]
        du, dv = case._posti(tipo)
        c, s = np.cos(np.radians(gradi)), np.sin(np.radians(gradi))
        i, j = np.meshgrid((np.arange(largo) - (largo - 1) / 2.0) * (colonne * a + via), (np.arange(lungo) - (lungo - 1) / 2.0) * (righe * b + via))
        x, z = cx + i.ravel() * c - j.ravel() * s, cz + i.ravel() * s + j.ravel() * c
        px, pz = x[:, None] + du * c - dv * s, z[:, None] + du * s + dv * c
        si = np.hypot(px - cx, pz - cz) + 0.12 * raggio * orlo(px, pz) < raggio
        quote = np.stack([t.quota(px + dx, pz + dz) for dx in (-9.0, 9.0) for dz in (-9.0, 9.0)])
        si &= (quote.min(0) > 2.2) & (quote.max(0) - quote.min(0) < 3.6)
        # una casa è larga: strada e bosco si guardano anche ai suoi lati
        for dx, dz in ((0, 0), (7, 0), (-7, 0), (0, 7), (0, -7)):
            cosa, strada = t.leggi(px + dx, pz + dz)
            si &= (cosa != FORESTA) & (cosa != BOSCAGLIA) & (strada < -2.0)
        si &= distanza_piste(px, pz, t.mappa.get("piste", []), 60.0, 250.0) < 0.0
        si &= vuoti(px, pz) > (-1.25 if tipo == V else -9.0)
        for bx, bz, quanto in bersagli:
            si &= np.hypot(px - bx, pz - bz) > quanto + (25.0 if tipo != V else 0.0)
        ok = si.any(axis=1)
        r = np.zeros(int(ok.sum()), case.RIGA)
        r["x"], r["z"], r["tipo"] = x[ok], z[ok], tipo
        r["giro"] = np.uint8(np.round(np.mod(gradi, 360.0) / 360.0 * 256.0) % 256)
        r["quante"] = si[ok].sum(axis=1)
        r["posti"] = (si[ok] * (np.uint64(1) << np.arange(du.size, dtype=np.uint64))).sum(axis=1)
        tutte.append(r)
        posti.append((px[si], pz[si], 9.0 if tipo == V else 18.0))
        print(f"{nome} ({cx}, {cz}) tipo {tipo}: {int(si.sum())} edifici su {si.size}")
    conti = case.scrivi_case(DATI / nome, np.concatenate(tutte))
    for area, q in t.piante.items():
        passo = t.aree[area]["passo"]
        for px, pz, raggio in posti:
            quanti = int(np.ceil(raggio / passo))
            for di in range(-quanti, quanti + 1):
                for dj in range(-quanti, quanti + 1):
                    if np.hypot(di, dj) * passo <= raggio:
                        i, j, dentro = t.indici(area, px + di * passo, pz + dj * passo)
                        q[j[dentro], i[dentro]] = 0
        scrivi(DATI / nome / f"piante_{area}.bin", q)
    if not (MAPPE.parents[1] / MODELLI.removeprefix("res://")).exists():
        print("i modelli delle case non ci sono ancora: posti scritti, mappa non toccata")
        (DATI / nome / "case.bin").unlink()
        return
    via = DATI / nome / "isole.json"
    t.info["case"] = {"cella": case.CELLA, "file": "case.bin", "modelli": MODELLI, "piccole": PICCOLE[nome], **conti}
    via.write_text(json.dumps(t.info, indent=1) + "\n")
    via = MAPPE / f"{nome}.json"
    t.mappa["case"] = [MODELLI]
    via.write_text(json.dumps(t.mappa, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    for nome in sys.argv[1:] or [*PAESI, *DIPINTI]:
        fai(nome)
