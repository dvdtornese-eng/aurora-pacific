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
| `wewak` | Wewak, 3,52 S 143,45 E | 82 km, 40 m | Boram e Wewak con le punte, Dagua e But, la costa fra i due | op5-m4, op5-s2 |
| `buna` | Buna, 8,72 S 148,38 E | 82 km, 40 m | le due piste di Buna, Dobodura, Sanananda e Gona | op5-m1 |
| `huon` | Stretto di Vitiaz e golfo di Huon, 7,0 S 148,2 E | 164 km, 80 m | Finschhafen; il resto è mare aperto con i monti lontani | op5-m3, op5-g1 |
| `moresby` | Port Moresby, 9,44 S 147,20 E | 82 km, 40 m | Jackson, Wards e Kila; Berry, Schwimmer e Durand; la rada | op5-s1, op5-g2 |
| `wau` | Wau, 7,35 S 146,72 E | 82 km, 40 m | la conca di Wau, Bulolo, il passo verso Salamaua | op5-m2 |
| `leyte` | Golfo di Leyte, 11,00 N 125,20 E | 164 km, 80 m | Tacloban con la rada; la piana di Dulag e Burauen | op9-s1, op9-s2 |
| `munda` | Munda, 8,33 S 157,30 E | 82 km, 40 m | la pista e Bibilo Hill; Kolombangara, la laguna di Roviana, Rendova | op6-s1 |
| `kanoya` | Kanoya, 31,37 N 130,85 E | 82 km, 40 m | le basi sulla terrazza (Kanoya, Kasanohara, Kushira); Sakurajima, Kaimon, baia di Kagoshima | op10-s2 |
| `tokyo` | Baia di Tokyo, 35,55 N 140,05 E | 164 km, 80 m | Tokyo, Yokohama, i campi di Chiba e Kujukuri, il Fuji | op2-m1, op10-m2, op10-g1 |
| `iwo` | Iwo Jima, 24,78 N 141,32 E | 20 km, 10 m | il Suribachi, le spiagge dello sbarco, i tre campi di Motoyama | op10-m1 |
| `tarawa` | Tarawa, 1,36 N 172,93 E | 41 km, 20 m | Betio con la pista e il molo; il resto dell'atollo e la laguna | op7-m1 |
| `kwajalein` | Kwajalein, 8,72 N 167,73 E | 20 km, 10 m | l'isola il 4/12/1943 con la pista finita a metà (`pista_ovest`, `pista_pronta`, `pista_est`), i pontili, Ebeye ed Enubuj, la laguna | op7-s1 |

I punti con un nome (piste, villaggi, monti, rade) stanno in `dati/mappe/<id>.json` → `punti`.

## Rifare o aggiungere una mappa (da `godot/`, seme fisso, meno di un minuto l'una)

    /opt/venv-mondo/bin/python isole/cuoci/cuoci_guadalcanal.py      # serve numpy, scipy, pillow; le tessere vanno in QUOTE_DEM (/tmp/dem)
    godot --headless --path . --import
    godot --headless --path . res://prove/esegui.tscn -- --filtro=isole_alte

1. Si guarda il rilievo vero e si sceglie lo zero: tutto ciò che una missione tocca entro 30 km.
2. Nel file della mappa: piste (al massimo 10), spianate, punti, zone (`kunai` erba alta, `palmeto`, `palmeto_riva`, `mangrovia`, `campi`,
   `nuda`, `porto`), strade, paesi. Le aree fitte e le loro misure sono multipli di lato/64.
   Le piste d'erba hanno anche `usura` (0..0,95: quanto le ruote hanno consumato il centro; senza, da lontano non si trovano) e, se il
   campo è in salita, `pendenza` (metri per metro lungo la rotta; la `quota` è quella del centro). Le torri false delle quote pubbliche
   si tolgono da sole (`senza_guglie`) e la prova `_guglie` controlla che non ce ne siano.
   Ogni mappa nuova mette `SENZA_RIPETERE = True` (senza, da lontano la giungla mostra macchie uguali a intervalli regolari).
   Altri attrezzi: `CORSI` fiumi a mano dove la pianura non li guida, `FIUMI_SOPRA` spegne quelli trovati dalle quote sotto una quota,
   zone `crateri` con `CRATERI` (quanto è fitto il bombardamento), `RIPIDO` per le scogliere a picco, `TOGLI` e `TERRE` per la costa del 1942.
   `ALBERI_ALMENO` = fin dove si vedono almeno gli alberi lontani (metri): per un'isola piccola che si guarda tutta da fuori, come Kwajalein.
   `ORLO` (5% del lato) è la striscia in cui un'area fitta sfuma nei colori attorno: senza, città e campi finivano con un taglio dritto.
   `CRATERI_SPOGLIANO` = quanta vegetazione tolgono i bombardamenti; `striscia()` in `TERRE` mette la terra sotto una pista in riva al mare.
   Il Giappone parte da `giappone.py` (campi, boschetti allineati, città, officine, parchi) e non da `alta.py`.
   Sopra i 3.270 m l'albero delle quote passa da 10 a 20 cm per gradino da solo (`unita` in `isole.json`): prima il terreno intero spariva.
3. Si legge ciò che il cuocitore stampa (quota e distanza dalla riva di ogni punto): un punto in acqua o a quota sbagliata si corregge lì.
4. Prova nuova in `prove/mondo/prova_isole_alte.gd`, inquadrature in `prove/mondo/inquadrature.json`, foto guardate con i profili `high` e
   `mobile`, voce in `isole/RISORSE.json`.

La terra che nella realtà continua oltre la mappa finisce in una costa inventata, lontano dalla zona di gioco: è scritto in `da_verificare`.

## Le case vere (Tokyo, Kanoya, Oahu, Clark)

`isole/case_alte.gd` (`CaseAlte`) mette attorno alla camera i modelli di `mezzi/citta/tokyo` (Meshy, CC0): Tokyo e Yokohama 949 mila case,
paesi 35 mila, 6.354 fra fabbriche e ciminiere; Kanoya e Kagoshima 95 mila. Oltre il raggio resta la città dipinta sul terreno.

- **Dove**: `isole/cuoci/case.py` legge le zone della mappa (città, officine, paesi, parchi, piste, acqua) e scrive `isole/dati/<id>/case.bin`,
  un isolato per riga e un bit per casa, sulla stessa griglia di vie dipinta sul terreno (`giappone.py`, `ISOLATO`). Solo le case, in meno di
  un minuto: `isole/cuoci/case.py tokyo` (o `kanoya`). Attorno ai bersagli a terra delle missioni non ne
  mette: cambiata una missione su queste mappe, si rifà (`prova_bersagli_liberi` lo dice). Una mappa nuova le ha se il suo file dichiara `CASE` e `case()`.
- **Come**: vicino il modello intero, poi la copia leggera casa per casa (nel .glb si chiama `<nome>_lontana` o `_lontano`), nei quartieri
  lontani un tetto solo per ogni fila di quattro. Distanze per profilo in `SCELTE` (browser: 120 m, 220 m, 1.500 m).
- **Peso nel browser**: al peggio 529 mila triangoli e 71 ordini di disegno tutto attorno alla camera, circa un terzo sullo schermo; i tetti stanno in
  `prove/mondo/prova_case_alte.gd`. Primo giro 29 ms, in volo 0,1 ms a fotogramma. Nel browser il sole non fa ombre:
  quelle a terra le mette `isole/ombre_terra.gd` (sotto).
- **Oahu e Clark** (`isole/cuoci/paesi.py oahu luzon`, pochi secondi, sempre dopo `filari.py`): 13 fra paesi e campi di caserme a Oahu, 7 a Clark,
  scritti a mano in cima al file; modelli `mezzi/citta/pacifico`. Toglie gli alberi da sotto le case. Dove ci sono solo
  paesi le case si vedono 1,7 volte più lontano (`PIU_IN_LA`). Le case piccole: capanne di foglie a Clark, la casa grande rimpicciolita a Oahu
  (`piccole` in `isole.json`). La pianta delle vie è ricostruita [DA VERIFICARE].
- **Scarico**: pacchetto `citta-tokyo` o `citta-pacifico`, chiesto da `Pacchetti.della_missione` perché la mappa dichiara `case` nel suo json.
- **Centro di Tokyo**: 2.281 palazzi in muratura (`mezzi/citta/tokyo_centro`, quattro forme) nella zona «uffici»: Marunouchi, Ginza, Nihonbashi. Le copie
  leggere restano a quartieri anche da vicino (`Quartiere.palazzi`): quattro forme per ogni cella sarebbero 337 ordini di disegno, così sono 133.

## Alberi lontani, savana e bordi netti (22/12)

- **Alberi lontani** (`vegetazione_alta.gd`, `LONTANI`): oltre il raggio dei modelli veri ogni quartiere di 512 m ha le sue fotografie, due
  triangoli l'una e un ordine di disegno per specie, fino a 1.700 m nel browser (prima il bosco finiva a 600 m). In volo si costruiscono
  al massimo 1,8 ms a fotogramma; quando la camera salta (`SALTO`) 9 ms, finché hanno finito. Dove una cella ha i modelli veri le sue
  fotografie si chiudono (`celle_da` in `pianta.gdshader`): i due conti usano lo stesso centro di cella e la quota dell'albero.
- **Alberi isolati** (`ISOLATI`: paesi, erba alta, filari): li decide il posto, quindi da vicino e da lontano sono lo stesso albero.
- **Il tono degli alberi** di una mappa è `foresta` in `isole.json` (`TONO_FORESTA`): senza, su un prato chiaro diventano neri.
- **`KUNAI_VIVO`** (0..1, in `alta.py`; acceso a Luzon e Guadalcanal): l'erba alta ha ruscelli alberati, macchie, bruciature, sentieri e orli
  frastagliati, e la giungla radure. Va acceso nelle altre mappe quando si ricuociono.
- **Terreno** (`oahu.gdshader`, per tutte le mappe alte): 5 letture di texture lontano, 7 sotto i 1.500 m circa, 8 a terra. Le altre stanno dietro
  una distanza (lo controlla `prova_oahu`). Il bordo dei boschi lo fanno le chiome, non la maschera sfocata.
- Le prove stanno in `prove/mondo/prova_alberi_lontani.gd`. Nelle foto (`foto.gd`) piante e case si costruiscono tutte prima dello scatto.

## Alberi e paesi su tutta la mappa (22/12)

Fuori dalle aree fitte la giungla era un tappeto liscio e i paesi una macchia sfocata (Garapan, l'interno di Bougainville).
- `piante_largo.bin` (lo scrive `cuoci()`; Oahu: `cuoci_oahu.py largo`): un codice per punto della mappa, 60-300 KB compressi, 4 MB in
  memoria. `VegetazioneAlta.aggiungi_mappa` lo infittisce a una pianta ogni 8 m prendendo a caso fra i quattro punti vicini, così gli
  orli dei boschi sono sfrangiati. Un'area fitta vale solo per i quartieri che contiene per intero; un quartiere di solo mare non si fa.
- Bosco da lontano: un albero ogni quattro punti, dovunque fra loro (prima si vedeva la griglia), chioma più larga. Palmeto: in fila, con
  l'ombra a terra, che dall'alto è ciò che lo fa riconoscere. Giungla fitta tutto attorno: 31 mila fotografie nel browser, tetto 32 mila.
- Paesi di Saipan, Rabaul, Leyte e Buin: `paesi.py` li ricava dalla ricetta (`PAESI` e `STRADE`), girati come la strada più vicina;
  a meno di 1.500 m da una pista sono baracche. Dove non c'è una città vera le case si vedono 1,7 volte più lontano (`_solo_paesi`).
- `KUNAI_VIVO = 0.8` ora è acceso su tutte le mappe di giungla.
- Ordine: `cuoci_<id>.py`, poi `paesi.py <id>` (rifà le case e toglie gli alberi da sotto), poi `--import`.

## Ombre a terra nel browser (22/12)

`isole/ombre_terra.gd` + `ombra_terra.gdshader`, solo dove il sole non fa ombre (Compatibility): una macchia sfumata per ogni albero
isolato e per ogni casa o palazzo, distesa sulle quote della mappa dalla parte opposta al sole, lunga quanto vuole la sua altezza. Un
ordine di disegno per quartiere, nessuna lettura per punto; sfuma prima di 1.100 m (alberi) e 800 m (case), sbiadisce sotto le
nuvole, con la foschia e di notte. Nel bosco e fra le case basse in fila di Tokyo non ci sono: lì il suolo è già scuro.
Prove: `prova_alberi_lontani.gd` (un'ombra per albero isolato, al suo posto) e `prova_case_alte.gd` (una per casa, ordini in più).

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
- **Wewak**: misure delle quattro piste dalle fonti, verso letto dal posto delle spiagge; Boram e Wewak in sabbia battuta, Dagua e But in erba consumata; palmeti, strade e paesi disegnati a mano; a sud e a ovest la costa è inventata.
- **Buna**: posto e verso delle due piste di Buna e delle strisce di Dobodura (dicembre 1942) dalle descrizioni; palmeto di Duropa, paludi, sentieri e kunai disegnati a mano; Popondetta sta al posto giusto con una striscia sola.
- **Golfo di Huon**: mappa larga (164 km) perché il convoglio passa in mare aperto; Finschhafen nel marzo 1943 non ha ancora una pista; Umboi e la Nuova Britannia sono tagliate dal bordo con una costa inventata.
- **Port Moresby**: sei campi con le misure del 1943; Wards e Durand stanno sulla parte piana più vicina alle coordinate, che cadono su un fianco di collina; verso di Kila, Schwimmer, Berry e Durand, barriera corallina e passaggio Basilisk, strade e savana disegnati a mano.
- **Wau**: **le quote sono abbassate**. La valle vera sta a 1.090 m, più in alto della base delle nuvole del gioco (650 m): i primi 900 m sono schiacciati in 110 e da lì in su le montagne sono alte quanto le vere sopra la valle. Il centro della pista sta a 300 m e la pista scende verso nord-est dell'8,5 per cento (`pendenza` nel JSON). Misure e pendenza da confermare: le fonti dicono dal 5 al 12 per cento.
- **Leyte**: Tacloban sulla penisola di Cataisan (quella di oggi, un poco più larga); Dulag, San Pablo, Buri e Bayug al loro posto con piste d'erba consumata, verso e misure da confermare; risaie verdi della stagione delle piogge, palmeti, villaggi e strade disegnati a mano.
- **Munda**: la pista di fine luglio 1943 (1.000 m più un allungamento), Kokengolo e le tre cime di Bibilo rialzate a mano sul rilievo vero, radure e crateri dei bombardamenti (zona `crateri`), posto delle linee americane; la Nuova Georgia a est e Rendova a sud finiscono in una costa inventata.
- **Kanoya**: due piste di cemento quasi parallele a Kanoya, due incrociate in terra a Kasanohara, due a V a Kushira, tutte con posto e verso da confermare; la costa di Kagoshima ha qualche terrapieno venuto dopo; campi di maggio (orzo maturo, patate dolci), boschi, paesi e strade disegnati a mano; a nord e a ovest il Kyushu finisce in una costa inventata.
- **Tokyo**: la baia com'era prima dei terrapieni del dopoguerra (costa rifatta a mano da Chiba a Yokohama), città di legno (case vere vicino, dipinta lontano) con i viali, i parchi e i fossati del palazzo imperiale, Haneda del 1942; dieci piste con posto e verso da confermare; il Fuji sta 20 km più vicino del vero perché la mappa finisce prima, più stretto di un quinto ma alto 3.776 m.
- **Iwo Jima**: il Suribachi riportato a 169 m con il cratere aperto, sabbia nera a gradoni, tre campi in terra e cenere sull'altopiano, crateri e boschetti bruciati; la costa è quella di oggi, che si è alzata di qualche metro e allargata dal 1945.
- **Tarawa**: Betio con il contorno del novembre 1943 (stretta, senza i terrapieni di oggi), il molo lungo, la pista di corallo e i crateri dello sbarramento; Bairiki, Bonriki e Buariki senza le strade rialzate venute dopo; la barriera è disegnata a mano. I bunker e le palizzate mancano: aspettano i modelli.
