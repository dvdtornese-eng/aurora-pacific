#!/usr/bin/env python3
"""La maschera del casco di chi gioca: dove, nella texture del pilota, c'è il casco (vedi personaggi/pilota_in_cabina.gd).

Prende i triangoli della testa (osso «Testa») sopra la fronte, di lato e dietro, li stende sulla UV e scrive
personaggi/pilota-cabina/casco_<usa|giap>.png (bianco = casco). Si rifà solo se cambia il modello del pilota:
  python3 strumenti/interfaccia/maschera_casco.py [--prova cartella]
"""
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "personaggi", "pilota-cabina")
LATO = 256
FRONTE = {"usa": 0.040, "giap": 0.052}   # m sopra l'origine del modello: davanti il casco comincia qui (gli occhi stanno a 0,01)
DIETRO = {"usa": -0.035, "giap": 0.0}   # m: più indietro di così (+z) il casco scende fino alle orecchie (il volto giapponese sta più indietro)
ORECCHIE = -0.050


def leggi(via):
    b = open(via, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[20 + n + 8:]


def accessore(j, dati, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    tipo = {5121: "u1", 5123: "u2", 5125: "u4", 5126: "f4"}[a["componentType"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride") or np.dtype(tipo).itemsize * n
    crudo = np.frombuffer(dati, "u1", passo * (a["count"] - 1) + np.dtype(tipo).itemsize * n, off)
    r = np.stack([np.frombuffer(crudo, tipo, n, k * passo) for k in range(a["count"])])
    if a.get("normalized"):
        r = r / np.iinfo(tipo).max
    return r


def fai(nome, prova):
    j, dati = leggi(os.path.join(QUI, nome + ".glb"))
    p = j["meshes"][0]["primitives"][0]
    pos = accessore(j, dati, p["attributes"]["POSITION"])
    uv = accessore(j, dati, p["attributes"]["TEXCOORD_0"])
    ossa = accessore(j, dati, p["attributes"]["JOINTS_0"])
    pesi = accessore(j, dati, p["attributes"]["WEIGHTS_0"])
    tri = accessore(j, dati, p["indices"]).reshape(-1, 3)
    testa = [j["nodes"][k]["name"] for k in j["skins"][0]["joints"]].index("Testa")
    di_testa = ((ossa == testa) * pesi).sum(1) >= 0.5
    casco = di_testa & ((pos[:, 1] > FRONTE[nome]) | ((pos[:, 2] > DIETRO[nome]) & (pos[:, 1] > ORECCHIE)))
    scelti = tri[casco[tri].sum(1) >= 2]
    m = Image.new("L", (LATO, LATO), 0)
    d = ImageDraw.Draw(m)
    for t in scelti:
        d.polygon([tuple((uv[k] % 1.0) * LATO) for k in t], fill=255, outline=255)
    m = m.filter(ImageFilter.MaxFilter(3))
    via = os.path.join(QUI, "casco_%s.png" % nome)
    m.save(via)
    print(via, "triangoli:", len(scelti), "di", len(tri))
    if prova:
        foto(j, dati, p, pos, uv, tri, casco[tri].sum(1) >= 2, os.path.join(prova, "casco_%s.png" % nome))


def foto(j, dati, p, pos, uv, tri, scelti, via):
    """davanti, di lato e dietro, a colori piatti dalla texture, col casco in rosso: per guardarlo"""
    img = j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    t = j["textures"][img]
    sorgente = t.get("source", t.get("extensions", {}).get("EXT_texture_webp", {}).get("source"))
    v = j["bufferViews"][j["images"][sorgente]["bufferView"]]
    tex = np.asarray(Image.open(io.BytesIO(dati[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB"))
    h, w = tex.shape[:2]
    tela = Image.new("RGB", (900, 320), (60, 60, 60))
    d = ImageDraw.Draw(tela)
    centro = pos[tri].mean(1)
    for k, (ax, verso, prof, pv) in enumerate([(0, 1, 2, -1), (2, -1, 0, 1), (0, -1, 2, 1)]):
        ordine = np.argsort(centro[:, prof] * pv)
        for i in ordine:
            tr = tri[i]
            if centro[i, 1] < -0.2:
                continue
            punti = [(150 + 300 * k + verso * pos[a, ax] * 800, 120 - pos[a, 1] * 800) for a in tr]
            c = uv[tr].mean(0) % 1.0
            col = tex[int(c[1] * (h - 1)), int(c[0] * (w - 1))]
            if scelti[i]:
                col = (int(col[0]) // 2 + 120, int(col[1]) // 3, int(col[2]) // 3)
            d.polygon(punti, fill=tuple(int(x) for x in col))
    tela.save(via)


if __name__ == "__main__":
    prova = sys.argv[sys.argv.index("--prova") + 1] if "--prova" in sys.argv else ""
    for n in ["usa", "giap"]:
        fai(n, prova)
