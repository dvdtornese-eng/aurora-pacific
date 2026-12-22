#!/usr/bin/env python3
"""Ricava le «parti» della sagoma dei colpi di un aereo dalle sue misure, con l'origine nel baricentro (CONTRATTI.md).

Uso: python3 strumenti/volo/sagoma_da_misure.py <id> [<id> …]   (dalla cartella godot/)
Riscrive solo sagoma.misure e sagoma.parti di dati/aerei/<id>.json, partendo da sagoma.geometria dello stesso file.
La geometria è in metri: x a destra, y in alto, z indietro; z = 0 è il baricentro.
«x» in un tratto di fusoliera, nella deriva o in un radiatore vuol dire uno per lato: le travi e le due derive del P-38.
"""
import json
import math
import pathlib
import re
import sys

CARTELLA = pathlib.Path(__file__).resolve().parents[2] / "dati" / "aerei"


def tondo(v):
    return [round(x, 3) + 0.0 for x in v]


def capsula(parte, lato, p0, p1, r):
    return {"parte": parte, "lato": lato, "forma": "capsula", "p0": tondo(p0), "p1": tondo(p1), "r": r}


def scatola(parte, lato, c, meta, diedro=0.0):
    s = {"parte": parte, "lato": lato, "forma": "scatola", "c": tondo(c), "meta": tondo(meta)}
    if diedro:
        a = math.radians(diedro) * lato
        s["x"] = tondo([math.cos(a), math.sin(a), 0.0])
        s["y"] = tondo([-math.sin(a), math.cos(a), 0.0])
    return s


def doppio(d):
    """lato e x di un pezzo: al centro, oppure uno a sinistra e uno a destra"""
    return [(-1, -d["x"]), (1, d["x"])] if d.get("x") else [(0, 0)]


def sagoma(g):
    """Le parti nell'ordine degli altri aerei: motori, abitacolo, fusoliera, ali, serbatoi, coda, radiatori, munizioni."""
    fuori = []
    for m in g["motori"]:
        fuori.append(capsula("motore", 0 if m["x"] == 0 else int(math.copysign(1, m["x"])),
                             [m["x"], m["y"], m["z"][0]], [m["x"], m["y"], m["z"][1]], m["r"]))
    cab = g["abitacolo"]
    fuori.append(capsula("abitacolo", 0, [0, cab["y"], cab["z"][0]], [0, cab["y"], cab["z"][1]], 0.42))
    for f in g["fusoliera"]:
        for lato, x in doppio(f):
            fuori.append(capsula("fusoliera", lato, [x, f["y"][0], f["z"][0]], [x, f["y"][1], f["z"][1]], f["r"]))

    ala = g["ala"]
    semi = g["misure"]["apertura"] / 2.0
    tan = math.tan(math.radians(ala["diedro"]))

    def corda(x):
        k = (x - ala["da_x"]) / (semi - ala["da_x"])
        davanti = ala["bordo_radice_z"] + (ala["bordo_punta_z"] - ala["bordo_radice_z"]) * k
        return davanti, ala["corda_radice"] + (ala["corda_punta"] - ala["corda_radice"]) * k

    def quota(x):
        return ala["y"] + (x - ala["da_x"]) * tan

    meta_ala = ala["da_x"] + (semi - ala["da_x"]) * 0.48
    for lato in (-1, 1):
        x = (ala["da_x"] + meta_ala) / 2.0
        dav, c = corda(x)
        fuori.append(scatola("ala_radice", lato, [lato * x, quota(x), dav + c * 0.5], [(meta_ala - ala["da_x"]) / 2.0, 0.17, c * 0.5],
                             ala["diedro"]))
        x = (meta_ala + semi) / 2.0
        dav, c = corda(x)
        larga = (semi - meta_ala) / 2.0
        fuori.append(scatola("ala_esterna", lato, [lato * x, quota(x), dav + c * 0.39], [larga, 0.11, c * 0.39], ala["diedro"]))
        fuori.append(scatola("alettone", lato, [lato * x, quota(x), dav + c * 0.89], [larga * 0.78, 0.07, c * 0.11], ala["diedro"]))
    for s in g["serbatoi"]:
        for lato in ((-1, 1) if s["x"] else (0,)):
            y = quota(s["x"]) if s["x"] else s["y"]
            fuori.append(scatola("serbatoio", lato, [lato * s["x"], y, s["z"]], s["meta"], ala["diedro"] if lato else 0.0))

    q, d = g["quota_coda"], g["deriva"]
    for lato in (-1, 1):
        x = 0.1 + q["semi"] / 2.0
        fuori.append(scatola("coda", lato, [lato * x, q["y"], q["z"] + q["corda"] * 0.3], [q["semi"] / 2.0, 0.08, q["corda"] * 0.3]))
        fuori.append(scatola("equilibratore", lato, [lato * x, q["y"], q["z"] + q["corda"] * 0.8], [q["semi"] / 2.0, 0.06, q["corda"] * 0.2]))
    for lato, x in doppio(d):
        fuori.append(scatola("coda", lato, [x, d["y"], d["z"] + d["corda"] * 0.3], [0.07, d["mezza_altezza"], d["corda"] * 0.3]))
        fuori.append(scatola("timone", lato, [x, d["y"], d["z"] + d["corda"] * 0.8], [0.06, d["mezza_altezza"], d["corda"] * 0.2]))
    for r in g.get("radiatori", []):
        for lato, x in doppio(r):
            fuori.append(scatola("radiatore", lato, [x, r["y"], r["z"]], r["meta"]))
    for m in g["munizioni"]:
        for lato in ((-1, 1) if m["x"] else (0,)):
            y = quota(m["x"]) if m["x"] else m["y"]
            fuori.append(scatola("munizioni", lato, [lato * m["x"], y, m["z"]], m["meta"], ala["diedro"] if lato else 0.0))
    return fuori


def scrivi(percorso, dati):
    """JSON leggibile: le strutture corte su una riga, come negli altri file."""
    def testo(v, dentro):
        corto = json.dumps(v, ensure_ascii=False)
        if not isinstance(v, (dict, list)) or len(corto) + dentro <= 150 and dentro > 1:
            return corto
        sp = " " * (dentro + 1)
        if isinstance(v, dict):
            righe = [f"{sp}{json.dumps(k, ensure_ascii=False)}: {testo(x, dentro + 1)}" for k, x in v.items()]
            return "{\n" + ",\n".join(righe) + "\n" + " " * dentro + "}"
        return "[\n" + ",\n".join(sp + testo(x, dentro + 1) for x in v) + "\n" + " " * dentro + "]"
    percorso.write_text(testo(dati, 0) + "\n", encoding="utf-8")


def main():
    for nome in sys.argv[1:]:
        if not re.fullmatch(r"[a-z0-9]+", nome):
            sys.exit(f"nome non valido: {nome}")
        percorso = CARTELLA / f"{nome}.json"
        dati = json.loads(percorso.read_text(encoding="utf-8"))
        s = dati["sagoma"]
        s["parti"] = sagoma(s["geometria"])
        s["misure"] = s["geometria"]["misure"]
        scrivi(percorso, dati)
        print(nome, len(s["parti"]), "parti")


if __name__ == "__main__":
    main()
