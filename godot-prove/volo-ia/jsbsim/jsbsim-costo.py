#!/usr/bin/env python3
"""Costo del P-51D di JSBSim: caricamento, memoria, tempo per passo a 120 Hz, ripetibilità.

Uso:  python3 strumenti/jsbsim-costo.py [cartella_con_il_pacchetto]
Stampa un JSON. Il tempo include la sola chiamata run() da Python (pochi centesimi di microsecondo in più).
"""
import gc, hashlib, json, os, platform, statistics, struct, subprocess, sys, time

PKG = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] != "--impronta" else "/tmp/jsb/pkg"
sys.path.insert(0, PKG)
os.environ["JSBSIM_DEBUG"] = "0"
import jsbsim  # noqa: E402

QUI = os.path.dirname(os.path.abspath(__file__))


def rss_kb():
    with open("/proc/self/status") as f:
        for riga in f:
            if riga.startswith("VmRSS"):
                return int(riga.split()[1])


def crea():
    """Un P-51D in volo a 3000 m, motore acceso, carrello dentro."""
    f = jsbsim.FGFDMExec(os.path.join(PKG, "jsbsim"))
    f.set_debug_level(0)
    f.load_model("p51d")
    f.set_dt(1 / 120)
    f["ic/h-sl-ft"] = 9843
    f["ic/vc-kts"] = 250
    f.run_ic()
    for k, v in (("gear/gear-cmd-norm", 0), ("gear/gear-pos-norm", 0), ("fcs/mixture-cmd-norm", 0.5),
                 ("fcs/advance-cmd-norm", 1), ("ap/throttle-cmd-norm", 0.8), ("fcs/throttle-cmd-norm", 0.8),
                 ("/controls/engines/engine/throttle", 0.9), ("propulsion/magneto_cmd", 3),
                 ("propulsion/starter_cmd", 1), ("fcs/elevator-cmd-norm", -0.05)):
        f[k] = v
    for _ in range(360):
        f.run()
    f["propulsion/starter_cmd"] = 0
    return f


def impronta():
    f = crea()
    for i in range(3600):  # 30 s con comandi che cambiano
        f["fcs/aileron-cmd-norm"] = 0.05 if (i // 240) % 2 else -0.05
        f.run()
    nomi = ("position/h-sl-ft", "position/lat-gc-rad", "position/long-gc-rad", "attitude/phi-rad",
            "attitude/theta-rad", "attitude/psi-rad", "velocities/vt-fps")
    valori = [f[n] for n in nomi]
    return hashlib.sha256(struct.pack("7d", *valori)).hexdigest()[:16], valori


def misura():
    r = {"macchina": {"processore": next((l.split(":")[1].strip() for l in open("/proc/cpuinfo")
                                          if l.startswith("model name")), platform.processor()),
                      "nuclei": os.cpu_count(), "jsbsim": jsbsim.__version__}}
    primo = crea()  # carica le librerie prima di misurare la memoria
    gc.collect()
    m0 = rss_kb()
    tempi, flotta = [], []
    for _ in range(24):
        t = time.perf_counter()
        f = jsbsim.FGFDMExec(os.path.join(PKG, "jsbsim"))
        f.set_debug_level(0)
        f.load_model("p51d")
        tempi.append(time.perf_counter() - t)
        del f
    gc.collect()
    m0 = rss_kb()
    flotta = [crea() for _ in range(24)]
    r["caricamento_ms_per_aereo"] = round(statistics.median(tempi) * 1000, 2)
    r["memoria_kb_per_aereo"] = round((rss_kb() - m0) / 24)
    del primo
    prove = []
    for _ in range(5):
        t = time.perf_counter()
        for _ in range(240):  # 2 s di volo
            for f in flotta:
                f.run()
        prove.append((time.perf_counter() - t) / (240 * 24) * 1e6)
    us = statistics.median(prove)
    r["microsecondi_per_passo_24_aerei_intercalati"] = round(us, 2)
    r["millisecondi_al_secondo_di_gioco_24_aerei"] = round(us * 24 * 120 / 1000, 1)
    r["millisecondi_per_fotogramma_60hz_24_aerei"] = round(us * 24 * 2 / 1000, 3)
    a, va = impronta()
    b, vb = impronta()
    c = subprocess.run([sys.executable, os.path.abspath(__file__), "--impronta", PKG], capture_output=True,
                       text=True).stdout.strip().splitlines()[-1]
    r["ripetibilita"] = {"stesso_processo": a == b, "altro_processo": a == c, "impronta": a}
    return r


if __name__ == "__main__":
    figlio = "--impronta" in sys.argv
    if figlio:
        PKG = sys.argv[-1]
    salva = os.dup(1)
    with open(os.devnull, "w") as nulla:
        sys.stdout.flush()
        os.dup2(nulla.fileno(), 1)
        ris = impronta()[0] if figlio else misura()
        sys.stdout.flush()
        os.dup2(salva, 1)
    print(ris if figlio else json.dumps(ris, indent=1, ensure_ascii=False))
