# Modelli che servono alle missioni scritte

> Pagina generata da `godot/strumenti/campagna/genera-schede.mjs` leggendo le missioni e `dati/modelli-mancanti.json`: non correggerla a mano.

**Senza spendere niente.** SBD, TBF, G4M e B-25 hanno già l'originale Meshy: basta passarli nella catena di Blender. Con quei quattro, mettendo il TBF al posto del TBD e il B-25 al posto del B-26, si sbloccano cinque delle sei missioni ferme (`op1-m3`, `op1-s1`, `op1-m4`, `op3-m2`, `op3-m3`). La sesta, `op1-s2`, vuole ancora il periscopio, che si taglia dal sommergibile I-15 già generato, con il G4M al posto del G3M. Nessun credito Meshy.

## In ordine di quante missioni sbloccano

| Modello | Missioni che ferma | Missioni dove oggi c'è una riserva | Si pilota in (su 80) | Originale | Nota |
|---|---|---|---|---|---|
| G3M Nell | `op1-g1`, `op1-s2` |  | 1 | manca; il G4M può farne le veci | in op1-g1 se ne scortano nove, da vicino; in op1-g2 si pilota |
| G4M Betty | `op1-m4` |  | 1 | c'è: `aereo-g3m.glb` (Meshy), che nonostante il nome è un G4M | nove in formazione: serve anche leggero da lontano; poi fa le veci del G3M |
| Ki-21 Sally | `op1-g1` |  |  | manca; il G4M può farne le veci | tre bimotori dell'Esercito, visti da lontano: contano i dischi rossi sulle ali, che dicono al giocatore di non sparare |
| F4F Wildcat |  | `op1-m2`, `op1-m4`, `op1-s2`, `op3-m1`, `op4-m1` | 8 | manca: il più importante da generare | oggi al suo posto vola l'Hellcat, che nel 1942 non c'era |
| SBD Dauntless |  | `op1-m3`, `op1-s1`, `op3-m3`, `op4-m1` | 13 | c'è: `giocatore-sbd.glb` (Meshy, «Dauntless Scout») | il giocatore lo pilota: nessuna riserva accettabile |
| D3A Val |  | `op1-m1`, `op1-s1`, `op3-m1`, `op4-m1` |  | manca: quello che abbiamo è un relitto; candidato gratuito CC BY di helijah su Sketchfab | carrello fisso, si riconosce da lontano; oggi al suo posto vola il B5N |
| Incrociatore pesante USA |  | `op1-m4`, `op1-s2`, `op4-m1` |  | manca; c'è un Indianapolis di Sketchfab, licenza [DA VERIFICARE] | uno solo basta per tutti e quattro |
| Cacciatorpediniere USA d'anteguerra |  | `op1-m4`, `op1-s2`, `op4-m1` |  | il Fletcher va bene | entrò in servizio a metà 1942: differenza che si nota solo da vicino |
| P-40 Warhawk |  | `op1-g1`, `op1-m1` | 1 | manca | prima missione della campagna; serve anche come nemico a op1-g1 |
| Incrociatore leggero giapponese |  | `op1-m2`, `op3-m2` |  | manca | uno solo basta: il Nagara a tre fumaioli |
| Portaerei Enterprise |  | `op1-s2`, `op4-m1` |  | non serve: è la gemella della Yorktown | basta il numero 6 sul ponte |
| Cacciatorpediniere giapponesi |  | `op1-m2`, `op3-m3` |  | il Fubuki va bene | classi diverse, stessa sagoma da lontano |
| TBF Avenger |  | `op3-m2` | 8 | c'è: `giocatore-tbf.glb` (Meshy) | il giocatore lo pilota; poi fa anche le veci del TBD |
| B-26 Marauder |  | `op3-m2` |  | manca; il B-25 Meshy c'è (`giocatore-b25`) e può farne le veci | due soli, lontani dal giocatore: conviene preparare il B-25, che si pilota in altre missioni |
| TBD Devastator |  | `op3-m3` |  | manca; il TBF può farne le veci | si vedono da lontano, bassi sull'acqua |
| Periscopio con la scia |  | `op1-s2` |  | si taglia da `sommergibile-i15-b1.glb` (Meshy) | un palo alto un metro e venti metri di scia: conta più la scia, che è un effetto |
| A5M Claude |  | `op1-m3` |  | manca | la radio dice «carrello fisso»: lo Zero che ne fa le veci ce l'ha chiuso |
| Nave da trasporto |  | `op1-m2` |  | manca | è un obiettivo facoltativo e ha i fusti sul ponte; serve a molte missioni della campagna |
| Petroliera |  | `op1-s1` |  | manca | passa e basta |
| Portaerei classe Lexington |  | `op1-m4` |  | manca | il suo fumaiolo enorme si riconosce da lontano |
| Corazzata classe Kongo |  | `op3-m3` |  | manca; la corazzata Meshy che abbiamo è americana | fa da sfondo alle portaerei |
| Corazzata North Carolina |  | `op4-m1` |  | da controllare: la corazzata Meshy americana che abbiamo può andare bene | in op4-m1 sta a due chilometri dalla Enterprise e la radio ne parla: oggi al suo posto c'è la Haruna, che è giapponese |
| Incrociatore antiaereo Atlanta |  | `op4-m1` |  | manca; va bene anche l'incrociatore pesante USA | otto torri piccole: si nota solo da vicino |

## Che cosa ferma ogni missione

| Missione | Mezzi che non si vedrebbero | Mappa |
|---|---|---|
| `op1-g1` | g3m, ki21 | **luzon: manca** |
| `op1-m1` | nessuno | oahu |
| `op1-m2` | nessuno | wake |
| `op1-m3` | nessuno | roi |
| `op1-m4` | g4m | mare |
| `op1-s1` | nessuno | oahu |
| `op1-s2` | g3m | mare |
| `op3-m1` | nessuno | midway |
| `op3-m2` | nessuno | midway |
| `op3-m3` | nessuno | mare |
| `op4-m1` | nessuno | mare |
