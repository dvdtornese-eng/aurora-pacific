# Le mappe montuose della campagna

Una libreria sola (`isole/cuoci/alta.py`) e un file corto per mappa (`isole/cuoci/cuoci_<id>.py`). Oahu, fatta prima, ha la sua
(`OAHU.md`). Coordinate: x est, z sud, metri dallo zero della mappa; la missione sta entro 30 km dallo zero.

| Mappa | Zero | Lato e passo | Aree fitte | Missioni |
|---|---|---|---|---|
| `guadalcanal` | in mezzo allo stretto, 9,2665 S 160,1024 E | 82 km, 40 m | Lunga e Henderson, Tulagi, Tassafaronga | op2-m2, op4-m2, op4-m4, op4-s1, op4-g2, op6-g1 |
| `luzon` | Clark Field, 15,186 N 120,56 E, suolo a 148 m | 197 km, 96 m | Clark (8 m), la piana attorno (24 m, solo colori) | op1-g1, op9-g2 |

I punti con un nome (piste, villaggi, monti, rade) stanno in `dati/mappe/<id>.json` → `punti`.

## Rifare o aggiungere una mappa (da `godot/`, seme fisso, meno di un minuto l'una)

    /opt/venv-mondo/bin/python isole/cuoci/cuoci_guadalcanal.py      # serve numpy, scipy, pillow; le tessere vanno in QUOTE_DEM (/tmp/dem)
    godot --headless --path . --import
    godot --headless --path . res://prove/esegui.tscn -- --filtro=isole_alte

1. Si guarda il rilievo vero e si sceglie lo zero: tutto ciò che una missione tocca entro 30 km.
2. Nel file della mappa: piste (al massimo 10), spianate, punti, zone (`kunai` erba alta, `palmeto`, `palmeto_riva`, `mangrovia`, `campi`,
   `nuda`, `porto`), strade, paesi. Le aree fitte e le loro misure sono multipli di lato/64.
3. Si legge ciò che il cuocitore stampa (quota e distanza dalla riva di ogni punto): un punto in acqua o a quota sbagliata si corregge lì.
4. Prova nuova in `prove/mondo/prova_isole_alte.gd`, inquadrature in `prove/mondo/inquadrature.json`, foto guardate con i profili `high` e
   `mobile`, voce in `isole/RISORSE.json`.

La terra che nella realtà continua oltre la mappa finisce in una costa inventata, lontano dalla zona di gioco: è scritto in `da_verificare`.

## Che cosa è ricostruito `[DA VERIFICARE]`
- **Guadalcanal**: Henderson è sull'asse della pista di oggi (rotta vera 68) con le misure del settembre 1942 (3.778 x 150 piedi); Fighter One a
  circa un miglio a est; piantagioni, praterie di kunai, strade del perimetro disegnate a mano. Fighter Two (fine 1942) non c'è.
- **Luzon**: il campo in erba di Clark del 1941 (misure, verso, posto degli hangar); il Pinatubo è rifatto com'era prima del 1991 (1.745 m);
  risaie, canna e praterie sono verosimili, le città e le strade principali stanno al posto vero.
