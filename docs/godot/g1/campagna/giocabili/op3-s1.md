# op3-s1 · La quarta portaerei

*THE FOURTH CARRIER. A nord-ovest di Midway, 4 giugno 1942. Ore 14:35.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Trova la quarta portaerei e fai arrivare il rapporto.** Contare le navi nemiche dal bordo delle nuvole senza farsi vedere, poi tenere il muso verso casa mentre il mitragliere trasmette, anche con uno Zero che arriva di fronte.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Dalla coda: il mitragliere seduto all'indietro, il tettuccio aperto, guarda il mare con gli occhi stretti. Ha smesso di aspettarsi qualcosa. Suono: motore regolare, vento. |
| 3.4-7.0 | giocatore | Da lontano, i due aerei piccoli di traverso; dietro di loro, all'orizzonte, tre colonne di fumo nero. Suono: i motori si allontanano, resta quasi solo il vento. |
| 7.0-10.0 | gregario_1 | Il compagno, visto da davanti: tiene il posto, guarda giù anche lui. Suono: il suo motore, più chiaro. |
| 10.0-12.0 | giocatore | Il giocatore gira la testa verso sinistra, dove il cielo si riempie di nuvole. Suono: il motore vicino copre tutto. |
| 12.0-15.0 | giocatore | Dietro al giocatore: mare aperto e nuvole basse, nient'altro. Suono: una nota tenuta, molto bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | -15200, 2900 | 880 | 98 | 80 | il giocatore |
| due | 1 sbd | +70, +45, +8 da giocatore |  |  |  | segui giocatore |
| zero | 1 a6m | 5400, 8300 | 1500 | 318 | 110 | attacca giocatore |
| ombrello | 3 a6m | -1200, 400 | 2300 | 90 | 100 | pattuglia hiryu |
| ombrello_2 | 3 a6m | 2400, 2900 | 2700 | 270 | 100 | pattuglia hiryu |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hiryu | portaerei | 0, 1600 | 0 | 20 |
| haruna | corazzata | -950, 2500 | 0 | 20 |
| kirishima | corazzata | 950, 2650 | 0 | 20 |
| tone | incrociatore | -1500, 800 | 0 | 20 |
| chikuma | incrociatore | 1500, 900 | 0 | 20 |
| nagara | incrociatore | 100, -800 | 0 | 20 |
| scorta_ovest | cacciatorpediniere | -2600, 2000 | 0 | 20 |
| scorta_est | cacciatorpediniere | 2600, 2100 | 0 | 20 |
| scorta_sud | cacciatorpediniere | 500, 3100 | 0 | 20 |
| scorta_nord | cacciatorpediniere | -1500, -1000 | 0 | 20 |

Finché manca il modello giusto: `kirishima` usa `haruna`, `chikuma` usa `tone`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase ricerca |  |
| 0:00 | nuovo obiettivo: rapporto |  |
| 0:01 |  | mitragliere: «Tre ore, e solo acqua. Questo è l'ultimo tratto.» |
| 0:07 |  | mitragliere: «Vedi il fumo laggiù a sud? Sono le tre di stamattina. Bruciano ancora.» |
| 0:16 |  | mitragliere: «E allora chi ha bombardato la Yorktown a mezzogiorno? Ne manca una.» |
| 0:27 |  | mitragliere: «Se oggi dovessi nascondere una portaerei, andrei dove non c'è fumo.» |
| 0:45 | comincia la fase contatto |  |
| 0:45 |  | mitragliere: «Righe bianche sull'acqua. Davanti, a sinistra. Sono tante navi.» |
| 0:52 |  | mitragliere: «Radio spenta. Non ci hanno visti, e vorrei che restasse così.» |
| 0:59 | nuovo obiettivo: conta |  |
| 0:59 |  | mitragliere: «Avvicinati, da una nuvola all'altra. Tu tienile davanti, io le conto.» |
| 1:14 |  | mitragliere: «Tutto bianco. Bene. Se io non vedo loro, loro non vedono me.» |
| 1:36 |  | mitragliere: «Troppo lontano. Vedo solo schiuma. Più vicino.» |
| 1:56 |  | mitragliere: «Quelle piccole, all'esterno. Una, due, tre, quattro. Cacciatorpediniere.» |
| 2:00 |  | mitragliere: «Da qui non distinguo una nave da un'onda. Ancora un po'.» |
| 2:06 |  | mitragliere: «Una luce che lampeggia verso di noi. Chiedono chi siamo. Dentro la nuvola!» |
| 2:12 | comincia la fase visti |  |
| 2:12 |  | mitragliere: «Hanno capito! Contraerea! Nasconditi, a una nuvola non sanno mirare!» |
| 2:17 |  | mitragliere: «Due giganti, con la torre alta come un palazzo. Corazzate.» |
| 2:24 |  | mitragliere: «Un ponte piatto, nel mezzo. Neanche un graffio. È lei, è la quarta!» |
| 2:24 | comincia la fase trovata |  |
| 2:24 | punto di ripresa |  |
| 2:24 | nuovo obiettivo: dritto |  |
| 2:31 |  | mitragliere: «Gira verso casa e trasmetto. Oppure dammi ancora qualche secondo, e conto le altre.» |
| 2:45 |  | mitragliere: «Due incrociatori davanti alle grandi, e un altro in testa a tutti. Tre.» |
| 2:45 | obiettivo riuscito: conta |  |
| 2:48 | comincia la fase rapporto |  |
| 2:48 | entra zero |  |
| 2:51 |  | mitragliere: «Nove a tutte le navi. Una portaerei, due corazzate, tre incrociatori, quattro caccia. Rotta nord.» |
| 2:57 |  | mitragliere: «Posizione: tre uno, uno cinque nord. Uno sette nove, zero cinque ovest. Venti nodi.» |
| 3:05 |  | mitragliere: «Non risponde nessuno. Lo ripeto in Morse. Dritto verso casa, e non ti muovere.» |
| 3:14 |  | due: «Al diavolo il silenzio! Uno Zero, dritto davanti, viene verso di te!» |
| 3:19 |  | mitragliere: «Non girare! Ho una mano sul tasto. Sparagli tu, che ce l'hai davanti!» |
| 3:25 |  | mitragliere: «Sono a metà. Tienilo, tienilo così.» |
| 3:39 |  | nave: «Nove, qui Enterprise. Ricevuto. Abbiamo tutto.» |
| 3:39 | comincia la fase ricevuto |  |
| 3:39 | obiettivo riuscito: dritto |  |
| 3:45 |  | mitragliere: «Bene. Adesso ho tutte e due le mani libere. Gira quanto vuoi!» |
| 4:11 |  | due: «Lo Zero torna indietro. Ne ha abbastanza del tuo mitragliere.» |
| 4:11 | obiettivo riuscito: rapporto |  |
| 4:11 | esito: vittoria |  |
| 4:16 |  | nave: «Ventiquattro bombardieri scaldano i motori sul ponte. Torna a casa, Nove. Bel lavoro.» |
| 4:17 | comincia la fase casa |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:14 | 0 | 100% | 0 |
| scarso | vittoria | 4:18 | 0 | 56% | 1 |
| medio | vittoria | 4:26 | 0 | 64% | 2 |
| bravo | vittoria | 4:31 | 1 | 82% | 3 |
| asso | vittoria | 4:19 | 1 | 90% | 3 |
| di_corsa | vittoria | 4:06 | 1 | 81% | 2 |
| confuso | vittoria | 4:54 | 0 | 58% | 2 |
| muto | sconfitta | 5:42 | 0 | 60% | 0 |
| abbattuto | sconfitta | 3:29 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.lat`: La posizione trasmessa: 31 gradi e 15 primi nord, 179 gradi e 5 primi ovest. [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html) [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `ambiente.ora`: La segnalazione fu mandata alle 14:45, dopo tre ore di volo; qui si arriva dieci minuti prima. [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html) [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `ambiente.fumi`: A sud si vedevano le colonne di fumo delle tre portaerei colpite la mattina. [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html)
- `gruppi.due.quanti`: I dieci ricognitori della Yorktown volavano a coppie, ognuna con il suo spicchio di mare. [F12](https://www.history.navy.mil/research/archives/digital-exhibits-highlights/action-reports/wwii-battle-of-midway/uss-yorktown-action-report.html) [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `navi.hiryu.rotta`: Rotta nord, venti nodi, nel messaggio. [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html) [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `navi.haruna`: Una portaerei, due corazzate, tre incrociatori pesanti, quattro cacciatorpediniere: dieci navi (il rapporto della Yorktown dice cinque incrociatori). [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html) [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf) [F12](https://www.history.navy.mil/research/archives/digital-exhibits-highlights/action-reports/wwii-battle-of-midway/uss-yorktown-action-report.html)
- `gruppi.zero.quanti`: Uno Zero attaccò la coppia; il mitragliere lo costrinse ad allontanarsi. [F32](https://www.history.navy.mil/research/histories/ship-histories/danfs/a/adams-dm-27-iii.html) [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `inneschi.nessuno_risponde`: Il messaggio andò prima a voce, in chiaro, poi con il tasto. [F33](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `inneschi.ventiquattro`: Alle 15:30 l'Enterprise lanciò ventiquattro bombardieri, quattordici della Yorktown. [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario al posto di quello vero
- I ricognitori veri portavano una bomba da mille libbre: qui l'aereo è scarico, perché la missione non è attaccare
- Le nuvole usate come riparo, la luce che chiede il riconoscimento e la contraerea
- Le parole di tutti, e che l'Enterprise risponda subito
- Le distanze sono circa un terzo di quelle vere
