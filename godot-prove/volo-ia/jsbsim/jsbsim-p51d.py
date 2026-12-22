#!/usr/bin/env python3
"""Misura il P-51D di JSBSim con piloti automatici semplici.

Uso:  python3 strumenti/jsbsim-p51d.py [cartella_con_il_pacchetto]   (predefinita /tmp/jsb/pkg)
Scrive riferimenti/jsbsim-p51d.json. Una misura non affidabile resta null con il motivo.
"""
import contextlib, json, math, os, sys, time

PKG = sys.argv[1] if len(sys.argv) > 1 else "/tmp/jsb/pkg"
sys.path.insert(0, PKG)
os.environ["JSBSIM_DEBUG"] = "0"
import jsbsim  # noqa: E402

ROOT = os.path.join(PKG, "jsbsim")
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "riferimenti", "jsbsim-p51d.json")
DT = 1.0 / 120.0
G = 9.80665
FT = 0.3048
KT = 0.514444
LB = 0.45359237
ALA_M2 = 235 * FT * FT
# comando di potenza del modello: 0,97 = 67 inHg, 1,0 = 75 inHg (tabella in Systems/propulsion.xml)
P67, P75 = 0.97, 1.0

# carico da combattimento scelto da noi: ali piene, serbatoio di fusoliera vuoto, 1880 colpi
CARBURANTE_LB = [607.21, 607.21, 0, 0, 0]
MUNIZIONI_LB = [141, 141, 107, 107, 107, 107]  # 400+400+4x270 colpi a circa 0,16 kg [DA VERIFICARE]


def limita(x, a, b):
    return a if x < a else b if x > b else x


class Volo:
    def __init__(self, h, v, potenza):
        """h in metri, v velocità vera in m/s."""
        self.f = f = jsbsim.FGFDMExec(ROOT)
        f.set_debug_level(0)
        f.load_model("p51d")
        f.set_dt(DT)
        for i, lb in enumerate(MUNIZIONI_LB, start=1):
            f["inertia/pointmass-weight-lbs[%d]" % i] = lb
        self.potenza = potenza
        f["ic/h-sl-ft"] = h / FT
        f["ic/vt-fps"] = v / FT
        f["ic/alpha-deg"] = 2.0
        f["ic/theta-deg"] = 2.0
        f.run_ic()
        for i, lb in enumerate(CARBURANTE_LB):
            f["propulsion/tank[%d]/contents-lbs" % i] = lb
        f["propulsion/fuel_freeze"] = 1
        # il modello parte col carrello giù: lo si ritira subito
        f["gear/gear-cmd-norm"] = 0
        f["gear/gear-pos-norm"] = 0
        self.i_el = 0.0
        self.i_ru = 0.0
        self.t = 0.0
        # accende il motore con l'avviamento (set-running da solo non basta)
        for n in range(int(3 / DT)):
            self.passo(h=h, phi=0.0, avvio=True)
        f["propulsion/starter_cmd"] = 0
        self.t = 0.0

    def stato(self):
        f = self.f
        self.v = f["velocities/vt-fps"] * FT
        self.cas = f["velocities/vc-kts"] * KT
        self.h = f["position/h-sl-ft"] * FT
        self.vs = f["velocities/h-dot-fps"] * FT
        self.phi = f["attitude/phi-rad"]
        self.theta = f["attitude/theta-rad"]
        self.nz = f["accelerations/Nz"]
        self.alfa = f["aero/alpha-deg"]

    def passo(self, h=None, nz=None, phi=0.0, el=None, al=None, avvio=False):
        """Un passo. h: tiene la quota; nz: chiede un fattore di carico; el/al: comandi diretti."""
        f = self.f
        self.stato()
        p = f["velocities/p-rad_sec"]
        q = f["velocities/q-rad_sec"]
        beta = f["aero/beta-rad"]
        qbar = max(f["aero/qbar-psf"], 20.0)
        scala = limita(150.0 / qbar, 0.25, 2.0)
        if el is None:
            if nz is None:
                vs_v = limita(0.3 * (h - self.h), -15.0, 15.0)
                c = max(math.cos(self.phi), 0.12)
                nz = limita((math.cos(self.theta) + 0.6 * (vs_v - self.vs) / G) / c, -0.5, 7.5)
            q_v = G * (nz - math.cos(self.theta) * math.cos(self.phi)) / max(self.v, 40.0)
            self.i_el = limita(self.i_el - (nz - self.nz) * 0.9 * scala * DT, -1.0, 1.0)
            el = limita(self.i_el - 2.0 * scala * (q_v - q), -1.0, 1.0)
        if al is None:
            al = limita(3.0 * scala * (phi - self.phi) - 0.6 * scala * p, -1.0, 1.0)
            self.i_ru = limita(self.i_ru - beta * 2.0 * DT, -1.0, 1.0)
            ru = limita(self.i_ru - 2.0 * beta, -1.0, 1.0)
        else:
            ru = self.i_ru  # nel rollio la pedaliera resta ferma
        f["fcs/elevator-cmd-norm"] = el
        f["fcs/aileron-cmd-norm"] = al
        f["fcs/rudder-cmd-norm"] = ru
        # quello che fa FlightGear: comandi motore e pressione di alimentazione per il limitatore
        f["/controls/engines/engine/throttle"] = self.potenza
        f["/engines/engine/mp-inhg"] = f["propulsion/engine/map-inhg"]
        if self.potenza <= 0:
            f["ap/throttle-cmd-norm"] = 0.0
        f["fcs/throttle-cmd-norm"] = max(self.potenza, 0.2)
        f["fcs/mixture-cmd-norm"] = 0.5
        f["fcs/advance-cmd-norm"] = 1.0
        f["propulsion/magneto_cmd"] = 3
        if avvio:
            f["propulsion/starter_cmd"] = 1
        if not f.run() or f["systems/crash-detect/crashed"] > 0:
            raise RuntimeError("il modello si è fermato (urto o oltre i limiti di carico)")
        self.t += DT

    def vola(self, sec, **k):
        for n in range(int(sec / DT)):
            self.passo(**k)
        self.stato()


def v_massima(quota, prima, potenza):
    h = max(quota, 30.0)
    a = Volo(h, prima, potenza)
    a.vola(40, h=h)
    while a.t < 400:
        v0 = a.v
        a.vola(20, h=h)
        if abs(a.v - v0) < 0.25 and abs(a.h - h) < 15:
            mp = a.f["propulsion/engine/map-inhg"]
            return {"quota_m": quota, "tas_kmh": round(a.v * 3.6), "ias_cas_kmh": round(a.cas * 3.6),
                    "potenza_hp": round(a.f["propulsion/engine/power-hp"]), "pressione_inhg": round(mp, 1)}
    return {"quota_m": quota, "tas_kmh": None, "motivo": "la velocità non si stabilizza in 400 s"}


def salita(potenza):
    """Salita iniziale dalla potenza in eccesso: d(h + v²/2g)/dt in volo a 1 g vicino al suolo."""
    punti = []
    for cas in (240, 270, 300, 330, 360):
        a = Volo(150.0, cas / 3.6, potenza)
        a.vola(3, h=150.0)
        e0, t0, v0 = a.h + a.v ** 2 / (2 * G), a.t, a.v
        a.vola(4, h=150.0)
        ps = (a.h + a.v ** 2 / (2 * G) - e0) / (a.t - t0)
        punti.append({"velocita_kmh": round((v0 + a.v) * 1.8), "salita_ms": round(ps, 1)})
    return punti


def stallo():
    """Motore al minimo, quota costante: la velocità cala finché l'ala non regge più il peso."""
    a = Volo(1000.0, 80.0, 0.0)
    a.vola(2, h=1000.0)
    migliore, alfa = None, 0.0
    peso = a.f["inertia/weight-lbs"]
    while a.t < 120:
        a.passo(h=1000.0)
        n = a.f["forces/load-factor"]
        cl = n * peso * 4.44822 / (a.f["aero/qbar-psf"] * 47.8803 * ALA_M2)
        if a.alfa > 3 and abs(a.nz - 1) < 0.15 and abs(a.phi) < 0.15 and a.vs > -3:
            if migliore is None or a.cas < migliore:
                migliore, alfa, clm = a.cas, a.alfa, cl
        if a.h < 940 or a.vs < -8:
            break
    if migliore is None:
        return {"cas_kmh": None, "motivo": "nessun punto a 1 g prima della caduta"}
    return {"cas_kmh": round(migliore * 3.6), "alfa_gradi": round(alfa, 1), "cl": round(clm, 2)}


def assesta(quota, cas, sec=25.0):
    """Volo livellato alla velocità indicata voluta, regolando la potenza."""
    a = Volo(quota, cas / 3.6 * (1 + quota * 0.000047), P67 * 0.6)
    somma = 0.6
    while a.t < sec:
        errore = (cas / 3.6 - a.cas) if a.t else 0.0
        somma = limita(somma + 0.02 * errore * DT, 0.05, P75)
        a.potenza = limita(somma + 0.05 * errore, 0.05, P75)
        a.passo(h=quota)
    a.stato()
    return a


def rollio(cas):
    a = assesta(1000.0, cas)
    f = a.f
    a.potenza = max(a.potenza, 0.3)
    cas_in, el = a.cas * 3.6, f["fcs/elevator-cmd-norm"]
    massimo, t0 = 0.0, a.t
    while a.t - t0 < 2.5 and abs(a.phi) < 2.8:
        a.passo(el=el, al=limita((a.t - t0) / 0.2, 0.0, 1.0))  # barra tutta di lato in 0,2 s
        massimo = max(massimo, f["velocities/p-rad_sec"])
    return {"cas_richiesta_kmh": cas, "cas_kmh": round(cas_in), "rollio_gradi_s": round(math.degrees(massimo))}


def giro(v, n):
    """Virata a quota costante chiedendo n g: ritorna velocità, g e potenza in eccesso (m/s)."""
    h = 300.0
    a = Volo(h, v, P67)
    a.vola(1, h=h)
    registro = []
    while a.t < 11.0:
        banco = math.acos(1.0 / n) + 0.02 * (a.vs + 0.3 * (a.h - h))
        a.passo(nz=n, phi=limita(banco, 0.0, math.radians(84)))
        if a.t > 5.0:
            registro.append((a.t, a.h + a.v ** 2 / (2 * G), a.v, a.f["forces/load-factor"], a.h, a.alfa,
                             math.atan2(a.f["velocities/v-east-fps"], a.f["velocities/v-north-fps"])))
    durata = registro[-1][0] - registro[0][0]
    rotta = sum((y[6] - x[6] + math.pi) % (2 * math.pi) - math.pi for x, y in zip(registro, registro[1:]))
    medio = lambda i: sum(r[i] for r in registro) / len(registro)
    return {"v": medio(2), "g": medio(3), "w": abs(rotta) / durata, "alfa": medio(5),
            "ps": (registro[-1][1] - registro[0][1]) / durata, "dq": max(abs(r[4] - h) for r in registro)}


def virata(v):
    """Cerca per bisezione il massimo g che non fa perdere energia a questa velocità."""
    basso, alto, buono = 1.5, 6.5, None
    for _ in range(10):
        n = (basso + alto) / 2
        try:
            x = giro(v, n)
        except RuntimeError:
            alto = n
            continue
        if x["ps"] >= 0 and abs(x["g"] - n) < 0.25 and x["dq"] < 100:
            basso, buono = n, x
        else:
            alto = n
    if not buono or abs(buono["ps"]) > 3.0:
        return {"tempo_360_s": None, "velocita_tas_kmh": round(v * 3.6),
                "motivo": "nessun equilibrio stabile (limite di portanza o controllo instabile)"}
    return {"velocita_tas_kmh": round(buono["v"] * 3.6), "tempo_360_s": round(2 * math.pi / buono["w"], 1),
            "raggio_m": round(buono["v"] / buono["w"]), "g": round(buono["g"], 2),
            "incidenza_gradi": round(buono["alfa"], 1), "eccesso_residuo_ms": round(buono["ps"], 1),
            "errore_quota_m": round(buono["dq"])}


def istantanea(cas):
    """Richiamata a tutta barra in volo livellato: massimo fattore di carico (fino a 8 g)."""
    a = assesta(300.0, cas)
    a.potenza = P67
    cas_in = a.cas * 3.6
    t0 = a.t
    nmax, v_n, alfa_n, el = 0.0, a.v, 0.0, a.f["fcs/elevator-cmd-norm"]
    while a.t - t0 < 2.5:
        el = max(el - 1.0 * DT, -1.0)  # barra piena in circa un secondo
        a.passo(el=el)
        n = a.f["forces/load-factor"]
        if n > nmax:
            nmax, v_n, alfa_n = n, a.v, a.alfa
        if n >= 8.0 or a.alfa > 17:
            break
    nu = min(nmax, 8.0)
    r = v_n ** 2 / (G * math.sqrt(nu * nu - 1)) if nu > 1.05 else None
    return {"cas_kmh": round(cas_in), "tas_al_picco_kmh": round(v_n * 3.6), "g_massimo": round(nu, 2),
            "incidenza_gradi": round(alfa_n, 1), "raggio_m": round(r) if r else None}


def prova(funzione, *argomenti):
    try:
        return funzione(*argomenti)
    except (RuntimeError, ZeroDivisionError, KeyError) as e:
        return {"valore": None, "motivo": str(e)}


def misura():
    inizio = time.time()
    a = Volo(300.0, 120.0, P67)
    massa = a.f["inertia/weight-lbs"] * LB
    r = {
        "modello": "p51d di JSBSim %s (file 'P-51D (JSBSim)' 2.0 BETA)" % jsbsim.__version__,
        "massa_kg": round(massa),
        "carico": "ali piene, fusoliera vuota, 1880 colpi (scelto da noi, non è il predefinito di 3673 kg)",
        "condizioni": "atmosfera standard, 120 Hz, carrello e ipersostentatori dentro, miscela e passo automatici",
        "avvertenze": [
            "misure fatte con piloti automatici scritti per questa prova, non con un collaudatore",
            "il modello non limita lo sforzo sulla barra: il rollio ad alta velocità non è storico",
            "a 3000 m il comando 75 inHg dà meno potenza e meno velocità di 67 inHg: comportamento del modello",
            "la virata ammette fino a 100 m di scarto di quota all'ingresso (l'energia è contata nel calcolo)",
            "nessun confronto con prove storiche in questo file",
            "nel file l'ala perde portanza in modo irregolare tra 11 e 15 gradi di incidenza",
        ],
    }
    r["velocita_massima_67inhg"] = [prova(v_massima, q, v, P67) for q, v in ((0, 160), (3000, 175), (7600, 192))]
    r["velocita_massima_75inhg"] = [prova(v_massima, q, v, P75) for q, v in ((0, 165), (3000, 180), (7600, 192))]
    for chiave, pot in (("salita_iniziale_67inhg", P67), ("salita_iniziale_75inhg", P75)):
        punti = prova(salita, pot)
        r[chiave] = ({"migliore": max(punti, key=lambda p: p["salita_ms"]), "punti": punti}
                     if isinstance(punti, list) else punti)
    r["stallo_pulito_1g"] = prova(stallo)
    r["stallo_pulito_1g"]["nota"] = "motore al minimo, 1000 m; CAS"
    r["rollio_massimo_1000m"] = [prova(rollio, c) for c in (250, 350, 450, 600)]
    virate = [prova(virata, v / 3.6) for v in range(240, 461, 10)]
    buone = [v for v in virate if v.get("tempo_360_s")]
    r["virata_sostenuta_300m_67inhg"] = (
        min(buone, key=lambda v: v["tempo_360_s"]) if buone
        else {"tempo_360_s": None, "motivo": "nessuna virata stabile"})
    r["virata_sostenuta_punti"] = virate
    ist = [prova(istantanea, c) for c in (190, 210, 230, 250, 280, 320, 360, 400, 450, 500)]
    validi = [p for p in ist if p.get("raggio_m")]
    r["raggio_minimo_istantaneo_300m"] = (
        min(validi, key=lambda p: p["raggio_m"]) if validi else {"raggio_m": None, "motivo": "nessuna richiamata valida"})
    r["richiamate_punti"] = ist
    vs, ri = r["virata_sostenuta_300m_67inhg"], r["raggio_minimo_istantaneo_300m"]
    r["sintesi"] = {
        "massa_kg": r["massa_kg"],
        "v_max_tas_kmh_0_3000_7600_m_67inhg": [x.get("tas_kmh") for x in r["velocita_massima_67inhg"]],
        "salita_iniziale_ms_67inhg": r["salita_iniziale_67inhg"].get("migliore", {}).get("salita_ms"),
        "stallo_cas_kmh": r["stallo_pulito_1g"].get("cas_kmh"),
        "rollio_gradi_s_250_350_450_600": [x.get("rollio_gradi_s") for x in r["rollio_massimo_1000m"]],
        "virata_sostenuta_s": vs.get("tempo_360_s"), "virata_sostenuta_tas_kmh": vs.get("velocita_tas_kmh"),
        "raggio_minimo_istantaneo_m": ri.get("raggio_m"),
    }
    r["durata_misura_s"] = round(time.time() - inizio, 1)
    return r


if __name__ == "__main__":
    # JSBSim stampa avvisi durante il caricamento: li mandiamo nel nulla
    salva = os.dup(1)
    with open(os.devnull, "w") as nulla:
        sys.stdout.flush()
        os.dup2(nulla.fileno(), 1)
        risultato = misura()
        sys.stdout.flush()
        os.dup2(salva, 1)
    with open(USCITA, "w") as f:
        json.dump(risultato, f, indent=1, ensure_ascii=False)
    print(json.dumps(risultato, ensure_ascii=False))
