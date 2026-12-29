# Modelli che servono alle missioni scritte

> Pagina generata da `godot/strumenti/campagna/genera-schede.mjs` leggendo le missioni e `dati/modelli-mancanti.json`: non correggerla a mano.

**Senza spendere niente.** SBD, TBF, G4M e B-25 hanno già l'originale Meshy: basta passarli nella catena di Blender. Con quei quattro, mettendo il TBF al posto del TBD e il B-25 al posto del B-26, si sbloccano cinque delle sei missioni ferme (`op1-m3`, `op1-s1`, `op1-m4`, `op3-m2`, `op3-m3`). La sesta, `op1-s2`, vuole ancora il periscopio, che si taglia dal sommergibile I-15 già generato, con il G4M al posto del G3M. Nessun credito Meshy.

## In ordine di quante missioni sbloccano

| Modello | Missioni che ferma | Missioni dove oggi c'è una riserva | Si pilota in (su 80) | Originale | Nota |
|---|---|---|---|---|---|
| SBD Dauntless |  | `op1-m3`, `op1-s1`, `op10-m3`, `op2-g1`, `op2-g2`, `op2-m2`, `op2-m3`, `op2-m4`, `op2-s1`, `op2-s2`, `op3-g2`, `op3-m3`, `op3-s1`, `op3-s2`, `op4-g2`, `op4-m1`, `op4-m3`, `op4-m4`, `op4-s1`, `op4-s2`, `op6-m3`, `op6-s1`, `op7-s1`, `op8-g2`, `op9-m2` | 14 | c'è: `giocatore-sbd.glb` (Meshy, «Dauntless Scout») | il giocatore lo pilota: nessuna riserva accettabile |
| TBF Avenger |  | `op10-m3`, `op10-s1`, `op3-g2`, `op3-m2`, `op4-g2`, `op4-m4`, `op6-m3`, `op6-s1`, `op7-g2`, `op7-m1`, `op7-m2`, `op7-m3`, `op7-s1`, `op7-s2`, `op8-g2`, `op8-m3`, `op8-m4`, `op9-g1`, `op9-g2`, `op9-m2`, `op9-m3`, `op9-m4` | 8 | c'è: `giocatore-tbf.glb` (Meshy) | il giocatore lo pilota; poi fa anche le veci del TBD |
| F4F Wildcat |  | `op1-g2`, `op1-m2`, `op1-m4`, `op1-s2`, `op2-g1`, `op2-g2`, `op2-s1`, `op2-s2`, `op3-g1`, `op3-g2`, `op3-m1`, `op3-m4`, `op3-s2`, `op4-g1`, `op4-g2`, `op4-m1`, `op4-m2`, `op4-m4`, `op4-s1`, `op4-s2`, `op6-g1`, `op9-m4` | 8 | manca: il più importante da generare | oggi al suo posto vola l'Hellcat, che nel 1942 non c'era |
| Cacciatorpediniere giapponesi |  | `op1-m2`, `op10-g2`, `op10-m3`, `op10-s1`, `op2-g1`, `op2-m2`, `op2-m3`, `op3-g2`, `op3-m3`, `op3-s2`, `op4-g2`, `op4-m4`, `op4-s1`, `op4-s2`, `op5-g1`, `op5-m3`, `op6-g2`, `op7-m4`, `op9-m2` |  | il Fubuki va bene | classi diverse, stessa sagoma da lontano |
| Nave da trasporto |  | `op1-m2`, `op10-m1`, `op10-s2`, `op2-m2`, `op4-g1`, `op4-g2`, `op4-m4`, `op4-s1`, `op5-g1`, `op5-m3`, `op6-g1`, `op6-m1`, `op6-m3`, `op6-s2`, `op7-m4`, `op7-s1`, `op7-s2`, `op9-s2` |  | manca | è un obiettivo facoltativo e ha i fusti sul ponte; serve a molte missioni della campagna |
| Incrociatore pesante USA |  | `op1-m4`, `op1-s2`, `op2-g2`, `op2-m1`, `op2-m4`, `op2-s1`, `op2-s2`, `op3-m4`, `op4-g1`, `op4-m1`, `op4-m3`, `op7-g1`, `op7-m1`, `op8-m4`, `op9-m1` |  | manca; c'è un Indianapolis di Sketchfab, licenza [DA VERIFICARE] | uno solo basta per tutti e sette; in op3-m4 tre stanno intorno alla Yorktown e si vedono da vicino |
| D3A Val |  | `op1-m1`, `op1-s1`, `op10-m4`, `op2-m4`, `op3-m1`, `op3-m4`, `op4-m1`, `op5-m1`, `op6-g1`, `op6-m4`, `op6-s2`, `op9-m1`, `op9-s1` |  | manca: quello che abbiamo è un relitto; candidato gratuito CC BY di helijah su Sketchfab | carrello fisso, si riconosce da lontano; oggi al suo posto vola il B5N |
| G4M Betty |  | `op1-m4`, `op2-m1`, `op2-s2`, `op4-g1`, `op4-m2`, `op5-g2`, `op5-s1`, `op6-m2`, `op7-g1`, `op7-m1`, `op7-m2`, `op9-s2` | 1 | c'è: `aereo-g3m.glb` (Meshy), che nonostante il nome è un G4M | nove in formazione: serve anche leggero da lontano; poi fa le veci del G3M |
| Incrociatore leggero giapponese |  | `op1-m2`, `op10-g2`, `op10-m3`, `op2-s1`, `op3-m2`, `op3-s1`, `op4-m3`, `op4-s2`, `op7-s1`, `op9-g1`, `op9-m3` |  | manca | uno solo basta: il Nagara a tre fumaioli |
| Cacciatorpediniere USA d'anteguerra |  | `op1-m4`, `op1-s2`, `op2-g2`, `op2-m1`, `op2-m4`, `op2-s2`, `op3-m4`, `op4-g1`, `op4-m1`, `op4-m3`, `op6-g1` |  | il Fletcher va bene | entrò in servizio a metà 1942: differenza che si nota solo da vicino |
| Incrociatore pesante giapponese |  | `op2-g1`, `op2-m3`, `op2-s1`, `op4-s2`, `op6-g2`, `op6-m3`, `op8-m3`, `op9-m2`, `op9-m4` |  | manca; il Fubuki può farne le veci solo da lontano | quattro intorno alla Shoho in op2-m3: classi Aoba e Furutaka, 185 metri, tre torri doppie, due fumaioli diversi |
| TBD Devastator |  | `op2-g1`, `op2-m2`, `op2-m3`, `op2-s1`, `op3-g2`, `op3-m3` |  | manca; il TBF può farne le veci | si vedono da lontano, bassi sull'acqua |
| Portaerei Enterprise e Hornet |  | `op1-s2`, `op2-m1`, `op4-m1`, `op4-m3`, `op7-m2`, `op8-m2` |  | non serve: è la gemella della Yorktown | basta il numero sul ponte: 6 per la Enterprise, 8 per la Hornet. In op4-m3 si vedono tutte e due, e il giocatore deve capire che non sono la stessa nave |
| Portaerei Enterprise |  | `op1-s2`, `op2-m1`, `op4-m1`, `op4-m3`, `op7-m2`, `op8-m2` |  | non serve: è la gemella della Yorktown | basta il numero 6 sul ponte |
| Portaerei leggera Shoho |  | `op2-g1`, `op2-m3`, `op4-m3`, `op9-g1`, `op9-m3` |  | manca; la Soryu può farne le veci | la Zuiho è la gemella, in op4-m3 fuma lontano. Bersaglio di op2-m3, guardata da vicino in picchiata: ponte tutto piatto, senza isola, 205 metri; la Soryu ha l'isola e si riconosce |
| Portaerei classe Shokaku |  | `op4-m3`, `op8-m3`, `op9-g1`, `op9-m3` |  | manca; la Soryu può farne le veci | bersaglio di op4-m3, guardata da vicino in picchiata: 257 metri, trenta più della Soryu, isola piccola a dritta e due fumaioli piegati verso l'acqua [DA VERIFICARE le misure] |
| Incrociatore pesante classe Tone |  | `op3-s1`, `op6-m3`, `op9-m2`, `op9-m4` |  | manca; la Haruna può farne le veci solo da lontano | due in op3-s1, contate da tre chilometri: 201 metri, quattro torri tutte a prua e la poppa libera per gli idrovolanti, si riconosce subito |
| A5M Claude |  | `op1-m3`, `op2-g1`, `op2-m1`, `op2-m3` |  | manca | la radio dice «carrello fisso»: lo Zero che ne fa le veci ce l'ha chiuso |
| Portaerei classe Lexington |  | `op1-m4`, `op2-g2`, `op2-m4`, `op2-s2` |  | manca | il suo fumaiolo enorme si riconosce da lontano |
| Cacciatorpediniere classe Akizuki |  | `op10-g2`, `op10-m3`, `op9-g1`, `op9-m3` |  | manca; il Fubuki può farne le veci | in op9-g1, vicino alla Zuikaku: più grande del Fubuki, un solo fumaiolo grosso e quattro torri doppie contraeree |
| Corazzata classe Kongo |  | `op3-g2`, `op3-m3`, `op3-s1`, `op9-m4` |  | manca; la corazzata Meshy che abbiamo è americana | fa da sfondo alle portaerei |
| Corazzata Yamato |  | `op10-g2`, `op10-m3`, `op9-m2`, `op9-m4` |  | manca; la Haruna può farne le veci solo da lontano | in op10-g2 si vola accanto a lei a bassa quota, in op10-m3 è il bersaglio: 263 metri, tre torri triple enormi, un solo fumaiolo inclinato, la torre di comando alta e liscia [DA VERIFICARE le misure] |
| Portaerei classe Essex |  | `op6-m4`, `op7-m1`, `op8-m4`, `op9-m1` |  | manca | dal 1943 è la portaerei di quasi tutta la campagna; oggi al suo posto c'è la Yorktown, più corta di venti metri [DA VERIFICARE] |
| Portaerei leggera classe Independence |  | `op6-m4`, `op7-m1`, `op7-m2`, `op8-m4` |  | manca | ponte stretto su uno scafo da incrociatore e quattro fumaioli piccoli a dritta: accanto alla Essex si vede subito che è un'altra nave |
| G3M Nell |  | `op1-g1`, `op1-g2`, `op1-s2` | 1 | fatto: `godot/mezzi/aerei/g3m` (22/12) | in op1-g1 se ne scortano nove, da vicino; in op1-g2 si pilota |
| Incrociatore pesante classe Mogami |  | `op3-s2`, `op6-m3`, `op8-m4` |  | manca; la Haruna può farne le veci solo da lontano | è il bersaglio di op3-s2, guardato da vicino in picchiata e poi fotografato a bassa quota: 201 metri, cinque torri doppie, un solo grande fumaiolo inclinato |
| Portaerei classe Hiyo |  | `op8-g2`, `op8-m3`, `op8-m4` |  | manca; la Hiryu può farne le veci | due in op8-m3, contate da quattro chilometri: 219 metri, nate come transatlantici, isola grande a dritta con il fumaiolo piegato in fuori [DA VERIFICARE le misure] |
| Portaerei classe Hiyo |  | `op8-g2`, `op8-m3`, `op8-m4` |  | manca; la Hiryu può farne le veci | due in op8-m3, contate da quattro chilometri: 219 metri, nate come transatlantici, isola grande a dritta con il fumaiolo piegato in fuori [DA VERIFICARE le misure] |
| Portaerei di scorta classe Casablanca |  | `op7-g1`, `op8-s1`, `op9-m4` |  | c'è: `mezzi/navi/casablanca` (22/12, dallo stesso originale della Yorktown) | sono le navi che scappano a Samar: piccole, ponte piatto e una plancia sola |
| Nakajima B6N2 «Jill» |  | `op8-g1`, `op8-m2`, `op8-s1` |  | manca | aerosilurante del 1944: da lontano il Kate gli somiglia, ma il Jill ha un motore più grosso e la deriva inclinata in avanti |
| Portaerei classe Hiyo |  | `op8-g2`, `op8-m3`, `op8-m4` |  | manca; la Hiryu può farne le veci | due in op8-m3, contate da quattro chilometri: 219 metri, nate come transatlantici, isola grande a dritta con il fumaiolo piegato in fuori [DA VERIFICARE le misure]; in op8-m4 è il bersaglio, controluce al tramonto: lì si mette la Soryu, che ha l'isola dalla parte giusta |
| P-40 Warhawk |  | `op1-g1`, `op1-m1` | 1 | fatto: `godot/mezzi/aerei/p40` (22/12) | prima missione della campagna; serve anche come nemico a op1-g1 |
| B-26 Marauder |  | `op3-g2`, `op3-m2` |  | manca; il B-25 Meshy c'è (`giocatore-b25`) e può farne le veci | due soli, lontani dal giocatore: conviene preparare il B-25, che si pilota in altre missioni |
| Ki-21 Sally |  | `op1-g1`, `op5-m2` |  | fatto: `godot/mezzi/aerei/ki21` (22/12) | tre bimotori dell'Esercito, visti da lontano: contano i dischi rossi sulle ali, che dicono al giocatore di non sparare |
| Incrociatore leggero classe Agano |  | `op6-m3`, `op9-m2` |  | manca; il Nagara può farne le veci da lontano | uno solo in op9-m2, davanti alla squadra: 174 metri, un fumaiolo solo, tre torri doppie |
| Petroliera |  | `op1-s1`, `op8-m3` |  | manca | in op1-s1 passa e basta; in op8-m3 ci si vola sopra e la sua prua indica dove andare: scafo basso, plancia al centro, macchine a poppa |
| Corazzata Nagato |  | `op8-g2`, `op8-m3` |  | manca; la Haruna può farne le veci | in op8-m3 si vede da quattro chilometri, vicino alla Junyo |
| Corazzata portaerei Ise |  | `op9-g1`, `op9-m3` |  | manca; la Haruna può farne le veci solo da lontano | in op9-g1, a due chilometri dalla Zuikaku: davanti è una corazzata, a poppa ha un ponte corto per gli aerei al posto delle ultime torri |
| Corazzata Nagato |  | `op8-g2`, `op8-m3` |  | manca; la Haruna può farne le veci | in op8-m3 si vede da quattro chilometri, vicino alla Junyo |
| Corazzata North Carolina |  | `op4-m1`, `op4-m3` |  | da controllare: la corazzata Meshy americana che abbiamo può andare bene | vale anche per la South Dakota di op4-m3, vista da due chilometri; in op4-m1 sta a due chilometri dalla Enterprise e la radio ne parla: oggi al suo posto c'è la Haruna, che è giapponese |
| B-17 Flying Fortress |  | `op5-g1`, `op5-m3` |  | manca; il B-25 può farne le veci solo da lontano | in op5-m3 sono tre puntini a 2.100 metri sopra il convoglio, visti dal pelo dell'acqua: non serve da vicino. Servirà per le missioni di scorta: 31,6 metri d'apertura, quattro motori, deriva grande |
| Cacciatorpediniere classe Akizuki |  | `op9-g1`, `op9-m3` |  | manca; il Fubuki può farne le veci | in op9-m3 lo si mitraglia da vicino e poi salta in aria: quattro torri doppie da 100, due avanti e due dietro, un solo fumaiolo grosso che si riconosce subito [DA VERIFICARE le misure] |
| Incrociatore leggero Oyodo |  | `op9-g1`, `op9-m3` |  | manca; il Nagara può farne le veci da lontano | in op9-m3 sta oltre la Zuiho: tutte e due le torri triple a prua, a poppa l'hangar degli idrovolanti |
| Corazzata portaerei classe Ise |  | `op9-g1`, `op9-m3` |  | manca; la Haruna può farne le veci da lontano | in op9-m3 sta sullo sfondo: quattro torri doppie, e al posto delle due di poppa un ponte corto per gli aerei |
| Corazzata Nagato |  | `op8-g2`, `op8-m3` |  | manca; la Haruna può farne le veci | in op8-m3 si vede da quattro chilometri, vicino alla Junyo |
| Incrociatore leggero classe Agano |  | `op6-m3`, `op9-m2` |  | manca; il Nagara può farne le veci da lontano | uno solo in op9-m2, davanti alla squadra: 174 metri, un fumaiolo solo, tre torri doppie |
| P-51D Mustang |  | `op10-m2` | 1 | pronto sul ramo claude/project-thread-1tsc7k (originale CC0 di mgg8) | in op10-m2 è l'aereo di chi gioca: metallo nudo, tettuccio a goccia |
| Periscopio con la scia |  | `op1-s2` |  | si taglia da `sommergibile-i15-b1.glb` (Meshy) | un palo alto un metro e venti metri di scia: conta più la scia, che è un effetto |
| Kingfisher OS2U |  | `op7-m4` |  | manca | idrovolante a galleggiante centrale: in op7-m4 naviga sull'acqua e non vola, quindi nella missione è una nave e il modello va in `mezzi/navi/os2u`; si vede da vicino, nessuna riserva accettabile |
| Portaerei leggera classe Chitose |  | `op9-g1` |  | manca; la Soryu può farne le veci | due intorno alla Zuikaku in op9-g1, a più di due chilometri: ponte tutto piatto, senza isola, 192 metri [DA VERIFICARE le misure] |
| Yokosuka D4Y1 «Judy» |  | `op8-m2` |  | manca | picchiatore veloce con il motore in linea e il muso sottile: il Kate che lo sostituisce è quello che si nota di più |
| Incrociatore antiaereo Atlanta |  | `op4-m1` |  | manca; va bene anche l'incrociatore pesante USA | otto torri piccole: si nota solo da vicino |
| Posamine Okinoshima |  | `op2-m2` |  | manca; il Fubuki può farne le veci | bersaglio della prima picchiata di op2-m2, legato fra due cacciatorpediniere: 125 metri, i piloti lo presero per un incrociatore leggero |
| Cacciatorpediniere Hugh W. Hadley (classe Allen M. Sumner) |  | `op10-m4` |  | manca; il Fletcher può farne le veci | in op10-m4 la si difende e la si guarda da vicino: tre torri doppie da 127 invece delle cinque singole del Fletcher |
| Cacciatorpediniere Evans (classe Fletcher) |  | `op10-m4` |  | non serve: è proprio un Fletcher | basta il numero 552 sulla prua |
| PBM Mariner |  | `op10-s1` |  | manca; il PBY Catalina c'è già in `mezzi/aerei/pby` | in op10-s1 sta sull'acqua e non vola: come il Kingfisher il modello va in `mezzi/navi/`. Riserva accettabile, dichiarata: il PBY |
| Cingolato da sbarco LVT |  | `op10-m1` |  | manca; il mezzo da sbarco Higgins c'è in `mezzi/navi/mezzo_da_sbarco` | la prima ondata di op10-m1. Riserva accettabile, dichiarata: l'Higgins con la rampa stretta |
| Incrociatore Tuscaloosa |  | `op10-m1` |  | non serve: è della stessa classe del Minneapolis | in op10-m1 sta al largo e spara sulla spiaggia |
| B-29 Superfortress |  | `op10-m2` |  | originali-mac/b29-mgg8 (CC0), da preparare: livrea del dopoguerra, lastra nera sotto il muso | in op10-m2 se ne scortano nove da vicino e uno solo per due minuti: il B-25 non può farne le veci, la missione resta fuori dal menu finché non c'è il modello. Senza carichi appesi, quattro motori |
| Mezzo da sbarco |  |  |  | c'è: `mezzi/navi/mezzo_da_sbarco` (22/12, il Higgins di Meshy) | a Iwo Jima le prime ondate erano sui cingolati LVT: approssimazione dichiarata |
| Idrovolante di soccorso sull'acqua |  |  |  | c'è: `mezzi/navi/pby_ammarato` (22/12, lo stesso aereo di `mezzi/aerei/pby` con i galleggianti giù) | fa anche il Mariner di op10-s1 finché manca il suo |
| Bomba a frammentazione da 23 libbre col paracadutino (parafrag) |  |  |  | manca; oggi è la bomba da 100 libbre, con la calotta dei piloti rimpicciolita | in op5-m4 se ne vedono nove per volta, da vicino e appese: cilindro corto e tozzo avvolto a spirale, spoletta a stantuffo sul muso, paracadutino bianco. Poche centinaia di triangoli |
| Bimotore Ki-21 «Sally» parcheggiato |  |  |  | manca; il Betty parcheggiato ne fa le veci | in op5-m4 sono sei file viste da trenta metri di quota: a Wewak c'erano aerei dell'Esercito (Ki-21, Ki-48, Ki-43, Ki-61), il Betty era della Marina |

## Che cosa ferma ogni missione

| Missione | Mezzi che non si vedrebbero | Mappa |
|---|---|---|
| `op1-g1` | nessuno | luzon |
| `op1-g2` | nessuno | wake |
| `op1-m1` | nessuno | oahu |
| `op1-m2` | nessuno | wake |
| `op1-m3` | nessuno | roi |
| `op1-m4` | nessuno | mare |
| `op1-s1` | nessuno | oahu |
| `op1-s2` | nessuno | mare |
| `op10-g1` | nessuno | tokyo |
| `op10-g2` | nessuno | mare |
| `op10-m1` | nessuno | iwo |
| `op10-m2` | nessuno | tokyo |
| `op10-m3` | nessuno | mare |
| `op10-m4` | nessuno | mare |
| `op10-s1` | nessuno | mare |
| `op10-s2` | nessuno | kanoya |
| `op2-g1` | nessuno | mare |
| `op2-g2` | nessuno | mare |
| `op2-m1` | nessuno | tokyo |
| `op2-m2` | nessuno | guadalcanal |
| `op2-m3` | nessuno | mare |
| `op2-m4` | nessuno | mare |
| `op2-s1` | nessuno | mare |
| `op2-s2` | nessuno | mare |
| `op3-g1` | nessuno | midway |
| `op3-g2` | nessuno | mare |
| `op3-m1` | nessuno | midway |
| `op3-m2` | nessuno | midway |
| `op3-m3` | nessuno | mare |
| `op3-m4` | nessuno | mare |
| `op3-s1` | nessuno | mare |
| `op3-s2` | nessuno | mare |
| `op4-g1` | nessuno | guadalcanal |
| `op4-g2` | nessuno | mare |
| `op4-m1` | nessuno | mare |
| `op4-m2` | nessuno | guadalcanal |
| `op4-m3` | nessuno | mare |
| `op4-m4` | nessuno | guadalcanal |
| `op4-s1` | nessuno | guadalcanal |
| `op4-s2` | nessuno | mare |
| `op5-g1` | nessuno | huon |
| `op5-g2` | nessuno | moresby |
| `op5-m1` | nessuno | buna |
| `op5-m2` | nessuno | wau |
| `op5-m3` | nessuno | huon |
| `op5-m4` | nessuno | wewak |
| `op5-s1` | nessuno | moresby |
| `op5-s2` | nessuno | wewak |
| `op6-g1` | nessuno | guadalcanal |
| `op6-g2` | nessuno | rabaul |
| `op6-m1` | nessuno | buin |
| `op6-m2` | nessuno | buin |
| `op6-m3` | nessuno | rabaul |
| `op6-m4` | nessuno | mare |
| `op6-s1` | nessuno | munda |
| `op6-s2` | nessuno | torokina |
| `op7-g1` | nessuno | mare |
| `op7-g2` | nessuno | truk |
| `op7-m1` | nessuno | mare |
| `op7-m2` | nessuno | mare |
| `op7-m3` | nessuno | roi |
| `op7-m4` | nessuno | truk |
| `op7-s1` | nessuno | kwajalein |
| `op7-s2` | nessuno | truk |
| `op8-g1` | nessuno | mare |
| `op8-g2` | nessuno | mare |
| `op8-m1` | nessuno | saipan |
| `op8-m2` | nessuno | mare |
| `op8-m3` | nessuno | mare |
| `op8-m4` | nessuno | mare |
| `op8-s1` | nessuno | saipan |
| `op8-s2` | nessuno | saipan |
| `op9-g1` | nessuno | mare |
| `op9-g2` | nessuno | luzon |
| `op9-m1` | nessuno | mare |
| `op9-m2` | nessuno | mare |
| `op9-m3` | nessuno | mare |
| `op9-m4` | nessuno | mare |
| `op9-s1` | nessuno | leyte |
| `op9-s2` | nessuno | leyte |
