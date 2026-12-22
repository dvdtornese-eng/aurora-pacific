# op4-m1 · Picchiata sulla Enterprise

*DEFEND THE BIG E. A est delle isole Salomone, 24 agosto 1942. Tardo pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Tieni la Enterprise in battaglia: con quattro bombe il ponte non serve più.** Buttarsi in picchiata dietro ai bombardieri, dentro il fuoco delle proprie navi, sopra una portaerei che vira e sposta sempre il lato scoperto.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | nave_1 | Dal giardinetto di sinistra, quasi a pelo d'acqua: è il lato da cui arriveranno. Il sole alle spalle accende la fiancata e la scia. Suono: turbine, mare che scorre, una sirena corta. |
| 3.4-6.2 | nave_2 | La corazzata dalla prua: torri, cannoni che si alzano verso il cielo vuoto. Ancora non sparano. Suono: ingranaggi, ordini all'altoparlante. |
| 6.2-9.6 | nemico_1 | Dietro al loro capo, col sole alle spalle: il carrello fisso, la bomba sotto, e laggiù, minuscola sul mare chiaro, una scia. Ci stanno già guardando. Suono: motori all'unisono, basso. |
| 9.6-11.8 | giocatore | Il giocatore di tre quarti, dal basso: strizza gli occhi contro il sole e guarda in su, poi ancora più in su. Suono: il motore a tutto gas, che fatica a salire. |
| 11.8-15.0 | giocatore | Dietro al giocatore: più in alto, accanto al sole, una riga di puntini neri. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -2867, -2008 | 3750 | 303 | 105 | il giocatore |
| capo | 1 f4f | +45, -35, +6 da giocatore |  |  |  | rotta |
| tre | 1 f4f | -35, +65, +8 da giocatore |  |  |  | segui capo |
| altri | 2 f4f | -90, -190, +30 da giocatore |  |  |  | segui capo |
| dauntless | 1 sbd | -900, -2000 | 500 | 60 | 75 | pattuglia attesa |
| val | 7 d3a | -7290, -5105 | 4350 | 120 | 88 | picchiata enterprise |
| zero_uno | 2 a6m | -500, +200, +350 da val |  | 120 | 100 | scorta val |
| val_nord | 6 d3a | -250, -10600 | 2300 | 162 | 88 | picchiata enterprise |
| val_corazzata | 3 d3a | 0, +260, +20 da val_nord |  | 170 | 88 | picchiata northcarolina |
| zero_due | 2 a6m | -500, -250, +400 da val_nord |  | 162 | 100 | scorta val_nord |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| enterprise | portaerei | 0, 0 | 80 | 30 |
| northcarolina | corazzata | -1873, -1311 | 80 | 27 |
| portland | incrociatore | 1186, 1390 | 80 | 27 |
| atlanta | incrociatore | 1498, -1049 | 80 | 27 |
| grayson | cacciatorpediniere | -1350, 946 | 80 | 27 |
| balch | cacciatorpediniere | 2180, 150 | 80 | 27 |

Finché manca il modello giusto: `f4f` usa `f6f`, `d3a` usa `b5n`, `enterprise` usa `yorktown`, `ncarolina` usa `haruna`, `portland` usa `minneapolis`, `atlanta` usa `fletcher`, `grayson` usa `fletcher`, `balch` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: nave |  |
| 0:00 |  | controllo: «Attacco grosso, tre zero zero, si avvicina in fretta. Ho la distanza. La quota no. Salite.» |
| 0:07 |  | capo: «Eccoli. Guardate in su. No, più in su. Siamo troppo bassi. Tutti.» |
| 0:13 |  | capo: «Non c'è tempo di salirgli sopra. Colpiteli da sotto. Se si buttano, vi buttate anche voi.» |
| 0:19 | comincia la fase prima_ondata |  |
| 0:19 |  | capo: «Adesso! Su il muso! Prendete quelli con le bombe!» |
| 0:28 |  | altro: «Guarda quello come va giù!» |
| 0:30 | cade val (giocatore) |  |
| 0:32 |  | tre: «Quello non si butta più, Due!» |
| 0:35 |  | altro: «Ho il compressore al massimo! Bill, dove sei?» |
| 0:39 |  | controllo: «Liberate la frequenza! Tutti! Lasciate stare i caccia. I bombardieri. Solo i bombardieri.» |
| 0:46 |  | tre: «Gli Zero! Si mettono in mezzo! Questi due li tengo occupati io!» |
| 1:04 | cade val (giocatore) |  |
| 1:04 | cade val (capo) |  |
| 1:05 |  | controllo: «Si sono divisi. Gruppetti, su tutto lo schermo. Non riesco più a contarli.» |
| 1:26 |  | controllo: «Ce li abbiamo proprio sopra. Adesso. Qui sotto qualcuno li vede? Qualcuno?» |
| 1:33 |  | controllo: «Spara un pezzo solo. Uno. A tutte le navi, sparate dove spara lui!» |
| 1:38 |  | capo: «Non richiamare! Resta in coda, fino in fondo!» |
| 1:38 | cade val (giocatore) |  |
| 1:46 |  | controllo: «Uno ogni sette secondi. Sempre dallo stesso lato. Da sinistra, verso poppa, col sole dietro.» |
| 1:47 | entra val_nord |  |
| 1:47 | entra val_corazzata |  |
| 1:47 | entra zero_due |  |
| 2:03 |  | capo: «Quegli scoppi sono nostri. Non guardarli. Guarda lui.» |
| 2:11 |  | controllo: «Hanno smesso. Non fidatevi. Secondo gruppo, da nord. Scendono a spirale.» |
| 2:11 | comincia la fase tregua |  |
| 2:11 | punto di ripresa |  |
| 2:11 | nuovo obiettivo: lato |  |
| 2:15 | nave colpita enterprise (val) |  |
| 2:17 |  | controllo: «Colpiti. Ascensore di poppa, tre ponti più sotto. Ancora trenta nodi. Ci siamo ancora.» |
| 2:22 |  | capo: «Lassù in tempo non ci torni. Nessuno ci torna. Aspettali a metà strada.» |
| 2:28 |  | controllo: «Sto virando più stretto che posso. Il lato scoperto gira con me. Restaci sopra.» |
| 2:33 |  | tre: «Tre si staccano! Vanno sulla corazzata!» |
| 2:38 |  | controllo: «Lasciateli andare. La North Carolina ha più cannoni di tutti voi insieme. Restate con me.» |
| 2:44 | comincia la fase seconda_ondata |  |
| 2:45 |  | controllo: «Eccoli di nuovo! Da sinistra, verso poppa! Come prima!» |
| 2:55 | cade val_nord (giocatore) |  |
| 2:57 |  | capo: «Ti sta passando accanto! Rovesciati e va' giù con lui!» |
| 3:04 | cade val_nord (altri) |  |
| 3:11 |  | tre: «La corazzata è in fiamme! È… no. No, aspetta. Sono i suoi cannoni. Sono tutti cannoni!» |
| 3:18 |  | controllo: «Questi sono gli ultimi. Chi ce li ha davanti non molli proprio adesso.» |
| 3:29 | cade val_nord (giocatore) |  |
| 3:29 | obiettivo riuscito: lato |  |
| 4:01 |  | controllo: «La seconda, accanto alla prima. Ai cannoni di dritta… lì non c'è più nessuno.» |
| 4:01 | nave colpita enterprise (val_nord) |  |
| 4:15 | comincia la fase ultime_bombe |  |
| 4:17 | obiettivo riuscito: nave |  |
| 4:17 | esito: vittoria |  |
| 4:17 | comincia la fase cessato_allarme |  |
| 4:19 |  | controllo: «Schermo vuoto. Stiamo spegnendo gli incendi. Dateci un'ora, e atterrate qui.» |
| 4:27 |  | capo: «Uno con un Dauntless li aspettava all'uscita. Da solo. A quello lì offro io da bere.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:10 | 0 | 100% | 0 |
| scarso | sconfitta | 4:17 | 3 | 55% | 0 |
| medio | vittoria | 4:35 | 5 | 70% | 1 |
| bravo | vittoria | 3:50 | 11 | 88% | 3 |
| asso | vittoria | 3:04 | 11 | 97% | 3 |
| risale | vittoria | 4:49 | 4 | 74% | 1 |
| abbattuto | sconfitta | 2:59 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il radar li prende a 88 miglia alle 16:32, li ritrova a 44 miglia alle 16:49; la prima picchiata è fra le 17:09 e le 17:12, col sole a 285 gradi. F1 scrive le stesse cose mezz'ora prima: solo l'ora di F30, contata sul fuso +12, mette il sole dove le navi lo videro. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `ambiente.livello`: Tempo ottimo, nessun limite di visibilità, vento forza due. F1 scrive invece che le nuvole nascondevano l'attacco: qui vale il rapporto di allora. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `giocatore`: Alle 16:53 la Enterprise lanciò gli ultimi sette caccia che aveva sul ponte, con l'ordine di girarle sopra a 15.000 piedi. Quel giorno la VF-6 volava dalla Enterprise. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `gruppi.val.pos`: Visti per 300 gradi; divisi in gruppetti, arrivarono da ogni direzione fra 300 e 0 gradi. Qui la distanza è accorciata. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `gruppi.val.pos[1]`: Il radar dava solo la distanza, non la quota: i caccia erano troppo bassi. Le picchiate cominciarono fra 16.000 e 18.000 piedi (4.900-5.500 m). Qui un po' più in basso, perché il Wildcat ci arrivi. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `gruppi.val.quanti`: Ventisette bombardieri in picchiata; diciotto non tornarono. Qui sedici. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html)
- `gruppi.val.compito.intervallo_s`: Uno ogni sette secondi circa, per quattro minuti, con due sole pause di 20 o 30 secondi; picchiate di 65-70 gradi. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `gruppi.val.compito.sgancio_quota_m`: Sganciarono fra 1.500 e 2.000 piedi (460-610 m). [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `gruppi.dauntless`: Un SBD di pattuglia si mise sulla strada di chi se ne andava dopo aver sganciato, ne attaccò parecchi con le due armi fisse e ne abbatté uno. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `navi`: Ventisette nodi, rotta 80 gradi; gli incrociatori Portland e Atlanta a 2.000 iarde, i cacciatorpediniere a 1.800, la corazzata North Carolina a 2.500 iarde al giardinetto di sinistra. Durante l'attacco la Enterprise salì a 30 nodi. Qui due cacciatorpediniere su sei. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.con_loro`: Una decina di caccia arrivò sui bombardieri prima della picchiata; qualcun altro li seguì giù. Una sezione della VF-6 si buttò con loro e uno solo dei piloti ne abbatté due. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.guarda_quello`: La radio dei caccia si riempì di chiacchiere; le due frasi sono citate nel rapporto. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.silenzio`: Il direttore dei caccia, vedendo che molti attaccavano gli Zero, ordinò a tutti di pensare ai bombardieri. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.si_sparpagliano`: A venti o venticinque miglia dalle navi si divisero in tanti gruppetti. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.sopra`: Alle 17:09 la sala radar disse che gli aerei erano proprio sopra la nave. Nessuno li vedeva: scendevano dalla parte del sole. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.traccianti`: Il primo a vederli fu l'ufficiale di una batteria da 20 mm: aprì il fuoco con un'arma sola, troppo lontano per colpire, e così mostrò a tutti dove guardare. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.sette_secondi`: Tutte le picchiate vennero da sinistra, quasi tutte dal giardinetto di sinistra, anche se la nave virava rapidamente a dritta. [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `inneschi.bomba_1`: La prima bomba entrò dall'angolo dell'ascensore di poppa e scoppiò tre ponti più sotto. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `inneschi.bomba_2`: La seconda cadde a sei metri dalla prima, in una postazione di cannoni a dritta, e uccise tutti quelli che erano ai pezzi. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `inneschi.bomba_3`: La terza, più piccola e scoppiata male, colpì il ponte subito dietro la torre. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)
- `inneschi.sulla_corazzata`: Anche la North Carolina fu attaccata: solo tre bombardieri le arrivarono abbastanza vicini, e nessuna bomba la colpì. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.non_brucia`: Dal Grayson il fuoco della corazzata era così fitto che la nave sembrava in fiamme. [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `inneschi.finita_ferita`: Un'ora dopo l'attacco la nave filava a 24 nodi e faceva atterrare gli aerei. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html)
- `obiettivi.nave.fallisce`: Tre bombe a segno, e la nave riprese a far atterrare gli aerei. La quarta è una scelta di gioco. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-010/h-010-2.html) [F30](https://www.ibiblio.org/hyperwar/USN/USN-CN-ESols/USN-CN-ESolomons-4.html) [F31](http://www.cv6.org/ship/logs/action19420824.htm)

**Inventato per il gioco:**

- Il pilota del giocatore è immaginario, come le parole alla radio, tranne le due frasi di chiacchiere citate nel rapporto.
- Bombardieri, Zero e navi sono circa la metà di quelli veri, e partono più vicini.
- Le picchiate cominciano un po' più in basso; la seconda serie parte da quota ancora più bassa perché il giocatore la possa raggiungere.
- Quante bombe colpiscono la nave dipende dal gioco: il limite di quattro è una scelta.
