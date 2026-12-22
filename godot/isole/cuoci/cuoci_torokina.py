"""Cuoce la baia dell'Imperatrice Augusta com'era il primo novembre 1943, il giorno dello sbarco: capo Torokina, le isolette di
Puruata e Torokina, la palude e la giungla dietro le spiagge, il vulcano Bagana. Nessuna pista: quella dei Marines nascerà a
dicembre. La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_torokina.py"""
from alta import Alta, ovale


class Torokina(Alta):
    ID, NOME = "torokina", "Baia dell'Imperatrice Augusta, novembre 1943"
    LAT, LON = -6.25, 155.04
    X0, Z0 = -40960.0, -40960.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 2800.0
    SOGLIA = 1.8
    SEME = 4406
    SOLE_AZIMUT = 103.0                          # il primo novembre alle 8
    FONDALE_N = 1024
    AREE = {"torokina": (-7680.0, -7680.0, 1280, 8.0), "baia": (2560.0, -8960.0, 1280, 12.0)}
    PUNTI = {
        "torokina": (420.0, -480.0), "puruata": (-1250.0, -650.0), "koromokina": (-3420.0, -4050.0), "laruma": (-8400.0, -9000.0), "piva": (2600.0, -700.0), "mutupina": (13600.0, 29700.0),
        "bagana": (17250.0, -12500.0), "missione": (1800.0, -3000.0), "trasporti": (-3300.0, 1800.0), "baia": (8000.0, 9000.0), "mare_aperto": (-18000.0, 8000.0), "bocca_nord": (-15000.0, -8000.0),
    }
    ZONE = {
        "mangrovia": [ovale(-2500, -2600, 3200, 700, 30), ovale(4200, -200, 3200, 700, 14), ovale(14500, 2500, 3200, 900, 30), ovale(20000, 13500, 1700, 5200, 0), ovale(20500, 24000, 1200, 4200, 0),
                      ovale(-8500, -11500, 700, 3200, 0)],
        "palmeto": [[(-250, -600), (250, -900), (900, -350), (800, 0), (150, 0)], [(-1450, -850), (-1050, -850), (-1000, -450), (-1400, -400)]],
        "palmeto_riva": [ovale(300, -500, 1500, 1100, 0), ovale(-1250, -650, 500, 700, 0), ovale(13800, 29500, 1500, 1300, 0)],
        "nuda": [ovale(17250, -12500, 2100, 1900, 0)],
        "kunai": [ovale(15500, -7500, 1800, 1300, 20), ovale(-1500, -36500, 3500, 2500, 0)],
        "radura": [ovale(1900, -3300, 500, 300, 0), ovale(-5200, -7500, 700, 400, 40), ovale(9500, -3600, 800, 450, 0)],
    }
    RADURA_MOSSA = (200.0, 380.0)
    GALLERIA = 60.0
    FIUMI_DA, FIUMI_LARGHI = 14.0, 5.0
    SPIAGGIA = 24.0
    TERRA_STRADE = (0.200, 0.160, 0.120)
    TINTE = {"sabbia": (128, 118, 100), "sabbia2": (92, 84, 74), "nuda": (104, 96, 88), "nuda2": (66, 60, 56)}       # sabbia nera di vulcano
    DA_VERIFICARE = ["paludi, sentieri e palmeto di capo Torokina disegnati a mano", "il Bagana è quello delle misure del 2000: la cupola cambia di anno in anno",
                     "la costa inventata a est e a nord: il sud di Bougainville ha la sua mappa"]


if __name__ == "__main__":
    Torokina().cuoci()
