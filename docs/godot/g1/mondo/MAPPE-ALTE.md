# Le mappe montuose della campagna

Una libreria sola (`isole/cuoci/alta.py`) e un file corto per mappa (`isole/cuoci/cuoci_<id>.py`). Oahu, fatta prima, ha la sua
(`OAHU.md`). Coordinate: x est, z sud, metri dallo zero della mappa; la missione sta entro 30 km dallo zero.

| Mappa | Zero | Lato e passo | Aree fitte | Missioni |
|---|---|---|---|---|
| `guadalcanal` | in mezzo allo stretto, 9,2665 S 160,1024 E | 82 km, 40 m | Lunga e Henderson, Tulagi, Tassafaronga | op2-m2, op4-m2, op4-m4, op4-s1, op4-g2, op6-g1 |
| `luzon` | Clark Field, 15,186 N 120,56 E, suolo a 148 m | 197 km, 96 m | Clark (8 m), la piana attorno (24 m, solo colori) | op1-g1, op9-g2 |
| `truk` | centro della laguna, 7,42 N 151,78 E | 82 km, 40 m | Moen, Dublon con Eten e Fefan, Param | op7-m4, op7-s1, op7-s2, op7-g2 |
| `saipan` | Aslito, 15,119 N 145,729 E, suolo a 65 m | 49 km, 24 m | Aslito e Charan Kanoa, Marpi, Ushi, Gurguan e Tinian | op8-m1, op8-s1, op8-s2 |
| `rabaul` | Simpson Harbor, 4,22 S 152,18 E | 82 km, 40 m | Simpson e i vulcani, Vunakanau, Kokopo con Rapopo e Tobera, Keravat | op6-m3, op6-g2 |
| `buin` | Buin, 6,83 S 155,65 E | 82 km, 40 m | Kahili, Ballale, Faisi, costa di sud-ovest | op6-m1, op6-m2 |
| `torokina` | Baia dell'Imperatrice Augusta, 6,25 S 155,04 E | 82 km, 40 m | spiagge dello sbarco, resto della baia | op6-s2 |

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
- **Truk**: le quote pubbliche non hanno la scogliera, quindi l'anello (`BARRIERE`) è una linea a mano che passa per gli isolotti veri, con sette
  passaggi; piste di Eten, Moen 1, Moen 2 e Param con le misure del 1944, verso e posto esatto da confermare.
- **Saipan e Tinian**: le tessere fingono terra al largo dove il radar non ha misure; la riva vera si trova allagando dai due lati di una sagoma a
  mano (`SAGOME`). Lagune (`LAGUNE`), scogliera e canale del porto, campi di canna con filari frangivento, posto e verso di Marpi, Charan Kanoa,
  Ushi 3 e Gurguan sono ricostruiti; la quarta pista di Tinian, mai finita, non c'è.
- **Rabaul**: vulcani dalle misure del 2000 (il cono di Tavurvur nel 1943 era un poco diverso); coste a nord rifinite con le sagome; posto esatto di Vunakanau,
  verso di Vunakanau e Lakunai, piantagioni, strade e pianta della città ricostruiti. A sud, a ovest e verso la Nuova Irlanda la costa è inventata.
- **Sud di Bougainville**: Kahili parallela alla costa, con il piazzale a sud, è una scelta nostra [DA VERIFICARE]; Kara non c'è perché nasce a settembre 1943; il punto `schianto` (18 aprile) è a meno di qualche centinaio di metri [DA VERIFICARE]; la costa a nord è inventata.
- **Torokina**: nessuna pista, perché il primo novembre 1943 non c'era ancora; paludi, sentieri e palmeto del capo disegnati a mano [DA VERIFICARE]; il Bagana è quello delle misure del 2000; le coste a nord e a est sono inventate.
