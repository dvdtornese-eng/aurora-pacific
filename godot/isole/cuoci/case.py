"""Dove stanno le case vere (Meshy) sulle mappe del Giappone: isolati interi, una riga di 20 byte l'uno, sopra la città e i paesi
già dipinti da giappone.py e alta.py (stesse scacchiere, stesse vie). Le case di ogni isolato le mette il gioco, `case_alte.gd`.
Dove le missioni hanno un bersaglio a terra non ce ne sono: cambiata una missione su queste mappe, si rifanno.
Rifare solo questo file, senza ricuocere i colori:   /opt/venv-mondo/bin/python isole/cuoci/case.py tokyo"""
import importlib
import json
import sys
from pathlib import Path

import numpy as np

MISSIONI = Path(__file__).resolve().parents[2] / "dati" / "campagna" / "missioni"
CELLA = 128.0                                    # la stessa di case_alte.gd
CITTA, PAESE, OFFICINE, VILLAGGIO_FILE, CASERME, PALAZZI = 0, 1, 2, 3, 4, 5      # villaggi in fila e caserme li usa solo paesi.py
# scacchiera degli isolati (metri) e posti dentro ognuno: colonne, righe, passo fra le case
ISOLATO, OFFICINA, VILLAGGIO, UFFICIO = (118.0, 66.0), (150.0, 74.0), (24.0 * 5, 19.0 * 7), (88.0, 62.0)
POSTI = {CITTA: (8, 5, 13.6, 11.7), PAESE: (4, 6, 24.0, 19.0), OFFICINE: (4, 1, 33.0, 40.0),
         VILLAGGIO_FILE: (8, 6, 17.0, 22.0), CASERME: (4, 4, 34.0, 27.0), PALAZZI: (2, 2, 37.0, 25.0)}
RIGA = np.dtype([("x", "<f4"), ("z", "<f4"), ("giro", "u1"), ("tipo", "u1"), ("quante", "<u2"), ("posti", "<u8")])


def _posti(tipo):
    colonne, righe, a, b = POSTI[tipo]
    c, r = np.meshgrid(np.arange(colonne), np.arange(righe))
    return ((c - (colonne - 1) / 2.0) * a).ravel(), ((r - (righe - 1) / 2.0) * b).ravel()


def _stato(m, x, z):
    """Lo stato del suolo in punti sparsi. Gli strati misurano il passo fra i primi due punti di una riga: gliene si danno due a 4 m."""
    finti = np.array([x.flat[0], x.flat[0] + 4.0], np.float64), np.array([z.flat[0]] * 2, np.float64)
    s = m.stato(np.concatenate([finti[0], x.ravel()])[None], np.concatenate([finti[1], z.ravel()])[None])
    vuoto = np.zeros(x.size + 2, np.float32)[None]
    return {k: np.asarray(getattr(s, k, vuoto))[0, 2:].reshape(x.shape) for k in
            ("citta", "officine", "centro", "giardino", "parco", "prati", "paese", "strada", "acqua", "d", "fine", "minuto")}


def _scacchiera(m, lati, zone, gradi, storto):
    """I centri degli isolati di una scacchiera girata che cadono vicino alle zone. `storto`: di quanto le vie dipinte seguono i rumori."""
    c, s = np.cos(np.radians(gradi)), np.sin(np.radians(gradi))
    tutti = []
    for x0, z0, x1, z1 in zone:
        angoli = np.array([(x, z) for x in (x0, x1) for z in (z0, z1)])
        u, v = angoli[:, 0] * c + angoli[:, 1] * s, -angoli[:, 0] * s + angoli[:, 1] * c
        i, j = np.meshgrid(np.arange(np.floor(u.min() / lati[0]), np.ceil(u.max() / lati[0])), np.arange(np.floor(v.min() / lati[1]), np.ceil(v.max() / lati[1])))
        tutti.append(np.stack([i.ravel(), j.ravel()], 1))
    ij = np.unique(np.concatenate(tutti), axis=0)
    u, v = (ij[:, 0] + 0.5) * lati[0], (ij[:, 1] + 0.5) * lati[1]
    x, z = u * c - v * s, u * s + v * c
    for _ in range(5):                           # la via dipinta è alla (u, v) spostata dai rumori: si cerca il punto che ci cade
        a, b = u - storto * m.macchie("fine", x, z), v - storto * m.macchie("minuto", x, z)
        x, z = a * c - b * s, a * s + b * c
    return ij[:, 0], ij[:, 1], x, z


def _righe(m, tipo, gradi, x, z, vero):
    """Isolati → righe del file: un bit per posto, acceso dove `vero(stato, x, z)` dice che ci sta una casa e nessuna missione ha un bersaglio."""
    du, dv = _posti(tipo)
    c, s = np.cos(np.radians(gradi)), np.sin(np.radians(gradi))
    px, pz = x[:, None] + du * c - dv * s, z[:, None] + du * s + dv * c
    si = np.concatenate([vero(_stato(m, px[k:k + 4096], pz[k:k + 4096]), px[k:k + 4096], pz[k:k + 4096]) for k in range(0, len(x), 4096)]) if len(x) else np.zeros((0, du.size), bool)
    for bx, bz, raggio in bersagli(m.ID):
        si &= np.hypot(px - bx, pz - bz) > raggio
    ok = si.any(axis=1)
    r = np.zeros(int(ok.sum()), RIGA)
    r["x"], r["z"], r["tipo"] = x[ok], z[ok], tipo
    r["giro"] = np.uint8(np.round(np.mod(gradi, 360.0) / 360.0 * 256.0) % 256)
    r["quante"] = si[ok].sum(axis=1)
    r["posti"] = (si[ok] * (np.uint64(1) << np.arange(du.size, dtype=np.uint64))).sum(axis=1)
    return r


def bersagli(nome):
    """Dove le missioni su questa mappa hanno qualcosa a terra (x, z, raggio da lasciare libero): lì niente case."""
    tutti = []
    for via in sorted(MISSIONI.glob("*.json")):
        missione = json.loads(via.read_text())
        if missione.get("ambiente", {}).get("mappa") == nome:
            tutti += [(b["pos"][0], b["pos"][-1], b.get("raggio_m", 25.0) + 35.0) for b in missione.get("bersagli", []) + missione.get("contraerea", [])
                      if isinstance(b.get("pos"), list)]
    return np.array(tutti, np.float64).reshape(-1, 3)


def _riquadri(m, nome, largo):
    punti = [np.array(z, float) for z in m.ZONE.get(nome, [])]
    return [(*(p.min(0) - largo), *(p.max(0) + largo)) for p in punti]


def semina(m):
    sorte = lambda i, j, seme: m.sorte[np.mod(i.astype(np.int64) * 7919 + j.astype(np.int64) * 104729 + seme, 4096)]
    libero = lambda s: (s["d"] > 18.0) & (s["acqua"] < 0.1) & (s["prati"] < 0.15) & (s["strada"] < -7.0) & (s["parco"] < 0.25)
    tutte = []
    for gradi in (27.0, 6.0, -18.0):
        c, sn = np.cos(np.radians(gradi)), np.sin(np.radians(gradi))
        i, j, x, z = _scacchiera(m, ISOLATO, _riquadri(m, "citta", 300.0), gradi, 5.0)
        qui = m.giro_citta(x, z) == gradi

        def casa(s, px, pz):
            u, v = px * c + pz * sn + 5.0 * s["fine"], -px * sn + pz * c + 5.0 * s["minuto"]
            viale = np.minimum(np.abs(np.mod(u, ISOLATO[0] * 7) - ISOLATO[0] * 3.5), np.abs(np.mod(v, ISOLATO[1] * 11) - ISOLATO[1] * 5.5))
            # dove due scacchiere girate diversamente si toccano, una casa sta tutta da una parte
            suo = np.all([m.giro_citta(px + a, pz + b) == gradi for a, b in ((9.0, 0.0), (-9.0, 0.0), (0.0, 9.0), (0.0, -9.0))], axis=0)
            vuoto = sorte(np.floor(px / 9.0), np.floor(pz / 9.0), 57)[..., 0] < 0.08
            return libero(s) & (s["citta"] > 0.5) & (s["officine"] < 0.12) & (s["centro"] < 0.5) & (s["giardino"] < 0.5) & (viale > 19.0) & suo & ~vuoto
        tutte.append(_righe(m, CITTA, gradi, x[qui], z[qui], casa))
        i, j, x, z = _scacchiera(m, OFFICINA, _riquadri(m, "officine", 80.0), gradi, 5.0)
        qui = (m.giro_citta(x, z) == gradi) & (sorte(i, j, 733)[..., 1] < 0.7)
        tutte.append(_righe(m, OFFICINE, gradi, x[qui], z[qui], lambda s, px, pz: libero(s) & (s["officine"] > 0.8) & (s["d"] > 30.0) & np.all([m.giro_citta(px + a, pz + b) == gradi for a, b in ((28.0, 0.0), (-28.0, 0.0), (0.0, 28.0), (0.0, -28.0))], axis=0)))
        # il centro di pietra e mattoni, sugli stessi isolati grandi dipinti da giappone.py: quattro palazzi l'uno
        if getattr(m, "CENTRO", ""):
            i, j, x, z = _scacchiera(m, UFFICIO, _riquadri(m, "uffici", 160.0), gradi, 5.0)
            qui = m.giro_citta(x, z) == gradi

            def palazzo(s, px, pz):
                suo = np.all([m.giro_citta(px + a, pz + b) == gradi for a, b in ((20.0, 0.0), (-20.0, 0.0), (0.0, 20.0), (0.0, -20.0))], axis=0)
                vuoto = sorte(np.floor(px / 20.0), np.floor(pz / 20.0), 91)[..., 2] < 0.06
                return libero(s) & (s["d"] > 32.0) & (s["parco"] < 0.02) & (s["centro"] > 0.75) & suo & ~vuoto
            tutte.append(_righe(m, PALAZZI, gradi, x[qui], z[qui], palazzo))
    gradi = float(np.degrees(np.arctan2(0.34, 0.94)))
    cerchi = [(x - r * 1.3, z - r * 1.3, x + r * 1.3, z + r * 1.3) for x, z, r, _p in m.PAESI]
    if cerchi:
        c, sn = 0.94, 0.34
        i, j, x, z = _scacchiera(m, VILLAGGIO, cerchi, gradi, 9.0)
        # la via dipinta occupa la colonna 0 di ogni cinque e la riga 0 di ogni sette: il centro delle case sta mezzo lotto più in là
        x, z = x + 12.0 * c - 9.5 * sn, z + 12.0 * sn + 9.5 * c

        def dipinta(s, px, pz):
            u, v = px * c + pz * sn + 9.0 * s["fine"], -px * sn + pz * c + 9.0 * s["minuto"]
            a, b = np.floor(u / 24.0), np.floor(v / 19.0)
            return libero(s) & (np.mod(a, 5) > 0) & (np.mod(b, 7) > 0) & (s["citta"] < 0.15) & (sorte(a, b, 0)[..., 0] < 0.55 * np.clip(s["paese"] * 1.6, 0.0, 1.0)) & (s["paese"] > 0.12)
        tutte.append(_righe(m, PAESE, gradi, x, z, dipinta))
    return np.concatenate(tutte)


def cuoci(m):
    centro = {"centro": m.CENTRO} if getattr(m, "CENTRO", "") else {}
    return {"cella": CELLA, "file": "case.bin", "modelli": m.CASE, **centro, **scrivi_case(m.dati, semina(m))}


def scrivi_case(dati, r):
    """Gli isolati, ordinati per cella e con l'indice davanti, in `case.bin`. Ritorna quante case per tipo."""
    from alta import scrivi
    cx, cz = np.floor(r["x"] / CELLA).astype(np.int32), np.floor(r["z"] / CELLA).astype(np.int32)
    ordine = np.lexsort((r["x"], cx, cz))
    r, cx, cz = r[ordine], cx[ordine], cz[ordine]
    celle, primo, quanti = np.unique(np.stack([cz, cx], 1), axis=0, return_index=True, return_counts=True)
    indice = np.stack([celle[:, 1], celle[:, 0], primo, quanti], 1).astype("<i4")
    testa = np.array([len(celle), len(r)], "<i4")
    scrivi(dati / "case.bin", np.frombuffer(testa.tobytes() + indice.tobytes() + r.tobytes(), np.uint8))
    conti = {n: int(r["quante"][r["tipo"] == t].sum()) for n, t in (("citta", CITTA), ("paesi", PAESE), ("officine", OFFICINE), ("villaggi", VILLAGGIO_FILE), ("caserme", CASERME), ("palazzi", PALAZZI)) if t < 3 or (r["tipo"] == t).any()}
    print("case:", conti, "isolati", len(r), "celle", len(celle), "KB", (dati / "case.bin").stat().st_size // 1024)
    return conti


if __name__ == "__main__":
    from alta import MAPPE, QUI
    modulo = importlib.import_module("cuoci_" + sys.argv[1])
    m = next(c for c in vars(modulo).values() if isinstance(c, type) and getattr(c, "ID", None) == sys.argv[1])()
    m.dati = QUI.parent / "dati" / m.ID
    m.prepara()
    m._legge_quote()
    m.prepara_suolo()
    via = m.dati / "isole.json"
    info = json.loads(via.read_text())
    info["case"] = cuoci(m)
    via.write_text(json.dumps(info, indent=1) + "\n")
    via = MAPPE / (m.ID + ".json")
    mappa = json.loads(via.read_text())
    mappa["case"] = [m.CASE] + ([m.CENTRO] if getattr(m, "CENTRO", "") else [])
    via.write_text(json.dumps(mappa, indent=1, ensure_ascii=False) + "\n")
