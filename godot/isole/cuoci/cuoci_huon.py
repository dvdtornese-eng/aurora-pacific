"""Cuoce il golfo di Huon il 3 marzo 1943, dove finì il convoglio per Lae: quasi tutto mare, con la penisola di Huon e i suoi
monti a nord-ovest, capo Cretin, Finschhafen e le isolette Tami. È larga 164 km perché da 3.000 m si vedano i monti.
La parte comune è in alta.py.
Uso:  /opt/venv-mondo/bin/python isole/cuoci/cuoci_huon.py"""
from alta import Alta, ovale


class Huon(Alta):
    ID, NOME = "huon", "Golfo di Huon e Finschhafen, marzo 1943"
    LAT, LON = -7.0, 148.2
    PASSO = 80.0
    X0, Z0 = -81920.0, -81920.0
    KUNAI_VIVO = 0.8
    QUOTA_MAX = 4200.0
    ZOOM = 11
    SOGLIA = 2.5
    SEME = 4409
    SENZA_RIPETERE = True
    SOLE_AZIMUT = 92.0                           # il 3 marzo alle 10
    FONDALE_N = 1024
    AREE = {"finschhafen": (-46080.0, -48640.0, 1024, 10.0)}
    PUNTI = {
        "convoglio": (7400.0, -7400.0), "cacciatorpediniere": (15000.0, 4000.0), "arrivo_bassi": (2000.0, 26000.0), "arrivo_alti": (-8000.0, 22000.0), "rotta_lae": (-28000.0, -4000.0),
        "tami": (-32100.0, -26900.0), "capo_cretin": (-39500.0, -38500.0), "finschhafen": (-38900.0, -44600.0), "rientro_rabaul": (28000.0, -24000.0),
    }
    ZONE = {
        "palmeto_riva": [ovale(-39000, -42000, 3200, 7000, 0)],
        "kunai": [ovale(-41000, -44500, 1500, 3800, 0), ovale(-52000, -31000, 7000, 1500, 0)],
    }
    PAESI = [(-39500.0, -44700.0, 350.0, 0.5)]
    GALLERIA = 80.0
    FIUMI_DA, FIUMI_LARGHI = 40.0, 3.6
    DA_VERIFICARE = ["punto del convoglio alle 10: qui fra i posti in cui affondarono i trasporti e i cacciatorpediniere", "villaggi, palmeti e prati disegnati a mano",
                     "le coste inventate ai bordi della mappa"]


if __name__ == "__main__":
    Huon().cuoci()
