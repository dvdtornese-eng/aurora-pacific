# Oahu, 7 dicembre 1941 (mappa `oahu`, tipo «alta»)

Mappa 64 x 64 km per le missioni op1-m1 e op1-s1. Zero = centro di Wheeler Field (21,4836 N 158,0397 O), x est, z sud, metri.

## File
| Dove | Che cosa |
|---|---|
| `dati/mappe/oahu.json` + `oahu.bin` | contratto: 2048 x 2048 campioni a 32 m, 16 bit fra -60 e 1300 m; `tipo: alta`, piste, punti |
| `isole/cuoci/oahu_scarica.py`, `oahu_contorni.py`, `cuoci_oahu.py`, `oahu_texture.py` | scarico delle quote, costa e porto a mano, cottura |
| `isole/dati/oahu/` | colori e maschere (tutta l'isola e 5 riquadri fitti: Wheeler, Ewa, porto, Haleiwa e la piana fra Wheeler e Ewa), fondale, piante |
| `isole/oahu.gdshader`, `terreno_alto.gd`, `vegetazione_alta.gd` | terreno a quadtree fino all'orizzonte; canne, alberi e palme veri solo vicino |
| `prove/mondo/prova_oahu.gd` | quote note, punti delle missioni, piste piatte, continuità, piante, triangoli, peso |

Le quote sono una griglia sola (la simulazione vede ciò che si disegna); i riquadri fitti cambiano solo colore, maschere e piante.

## Rifare i dati (da `godot/`, seme fisso, circa 2 minuti)

    /opt/venv-mondo/bin/python isole/cuoci/oahu_texture.py
    OAHU_DEM=<cartella delle tessere> /opt/venv-mondo/bin/python isole/cuoci/cuoci_oahu.py
    godot --headless --path . --import

Una sola area, senza toccare il resto: `… cuoci_oahu.py area piana`. I filari lungo le strade (codice 8 in `piante_*.bin`):
`isole/cuoci/filari.py oahu`, che si può rilanciare quante volte si vuole. I paesi e le caserme: `isole/cuoci/paesi.py oahu`, sempre dopo i filari.

Le tessere (una volta sola, circa 26 MB, fuori da git) vengono da `s3.amazonaws.com/elevation-tiles-prod`, formato terrarium.

## Che cosa è ricostruito `[DA VERIFICARE]`
- Costa attorno a Barbers Point, bracci di Pearl Harbor, West Loch, Ford Island, moli: disegnati a mano.
- Posto, direzione e misure delle piste (Wheeler, Haleiwa, Ewa, Hickam, Ford Island); la posizione di Ewa in particolare.
- Campi di canna e ananas, strade rosse, paesi, gole alberate, barriera e profondità: verosimili, non presi da carte del 1941.
- Autostrade, piste in mare e riempimenti moderni sono tolti dove si vedevano nelle quote; qualche spianata moderna può restare.
