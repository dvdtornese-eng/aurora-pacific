# op2-g1 · Ultima pattuglia sulla Shoho

*LAST PATROL. A nord dell'isola Misima, 7 maggio 1942. Verso le 11:10.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Copri il ponte finché decollano gli ultimi tre caccia; all'ordine, vai via vivo.** Tenere libero il ponte finché decollano gli ultimi tre, poi obbedire all'ordine e portarli via battendo le ali.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | La portaerei da poppa, bassa, senza torre: la scia bianca comincia a piegare. Suono: turbine, vento, una campana d'allarme sotto coperta. |
| 3.8-6.8 | gregario_2 | Un vecchio A5M con il carrello fisso, da davanti: sale. Suono: un motore più roco, il vento nelle gambe del carrello. |
| 6.8-9.6 | nemico_1 | I tre bombardieri davanti, che vengono verso di noi; dietro, piccoli, tutti gli altri. Suono: motori regolari, sempre più forti. |
| 9.6-12.2 | giocatore | Chi vola, da vicino, dietro il tettuccio. Suono: il motore attutito e il respiro. |
| 12.2-15.0 | giocatore | Dalla coda del giocatore la camera si ferma dove comincia il gioco: il capo a destra, i tre bombardieri che passano davanti. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | 5600, -1700 | 4050 | 170 | 92 | il giocatore |
| capo | 1 a6m | +70, +50, +8 da giocatore |  |  | 92 | attacca vs2 |
| claude | 2 a5m | 3900, -300 | 3700 | 100 | 90 | attacca vs2 |
| tardi | 3 a6m | 200, -2300 | 130 | 330 | 80 | attacca siluria, silurib |
| comandante | 3 sbd | 7250, 2640 | 3760 | 290 | 85 | picchiata shoho |
| vs2 | 4 sbd | 11600, 4220 | 3810 | 290 | 82 | picchiata shoho |
| bomba2 | 4 sbd | 13200, 5500 | 3700 | 288 | 80 | pattuglia in_attesa |
| siluria | 2 tbd | -8700, -900 | 90 | 90 | 57 | silura shoho |
| silurib | 2 tbd | -5600, -8700 | 90 | 142 | 57 | silura shoho |
| scorta | 2 f4f | -9000, -1500 | 1300 | 90 | 95 | attacca claude, tardi |
| yorktown | 4 sbd | 2900, -800 | 3900 | 280 | 90 | picchiata shoho |
| wildcat | 3 f4f | 4200, -3600 | 1900 | 250 | 110 | attacca tardi, giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| shoho | portaerei | 0, 0 | 355 | 21 |
| aoba | incrociatore | 2900, -1700 | 355 | 18 |
| kinugasa | incrociatore | -2700, -1900 | 355 | 18 |
| furutaka | incrociatore | 2700, 2300 | 355 | 18 |
| kako | incrociatore | -2900, 2100 | 355 | 18 |
| sazanami | cacciatorpediniere | 900, 1200 | 355 | 20 |

Finché manca il modello giusto: `a5m` usa `a6m`, `f4f` usa `f6f`, `tbd` usa `tbf`, `shoho` usa `soryu`, `aoba` usa `fubuki`, `kinugasa` usa `fubuki`, `furutaka` usa `fubuki`, `kako` usa `fubuki`, `sazanami` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase pattuglia |  |
| 0:00 | nuovo obiettivo: ponte |  |
| 0:01 |  | nave: «Aerei nemici, est-sud-est, alti. Tre davanti, molti dietro.» |
| 0:08 |  | io: «Molti. Noi siamo in quattro. E due hanno ancora il carrello fisso.» |
| 0:15 |  | nave: «I primi tre lasciateli a noi, li schiviamo. Rompete il gruppo dietro.» |
| 0:24 |  | nave: «Tre caccia sul ponte, motori accesi. Ci servono due minuti.» |
| 0:38 |  | io: «C'è un mitragliere girato all'indietro. Dal basso non mi vede.» |
| 0:49 | cade vs2 (giocatore) |  |
| 0:49 |  | io: «Uno è giù. Gli altri si stringono e vanno avanti.» |
| 0:56 |  | nave: «Manichette staccate. Ancora un minuto. Teneteli lontani.» |
| 1:06 | cade vs2 (giocatore) |  |
| 1:06 |  | io: «Due in meno. Gli altri non tengono più la formazione.» |
| 1:18 | cade vs2 (capo) |  |
| 1:24 | cade vs2 (giocatore) |  |
| 1:24 | entra siluria |  |
| 1:24 | entra silurib |  |
| 1:24 | entra scorta |  |
| 1:48 |  | nave: «Il ponte è intero. Via, via! Gli ultimi tre decollano adesso.» |
| 1:48 | comincia la fase siluranti |  |
| 1:48 | entra tardi |  |
| 1:55 |  | nave: «Aerosiluranti, a pelo d'acqua, dai due lati della prua. Venite giù!» |
| 1:55 | punto di ripresa |  |
| 1:55 | nuovo obiettivo: siluri |  |
| 2:01 |  | nave: «Tre bombe, tutte in mare. Stiamo ancora virando.» |
| 2:08 |  | io: «Eccoli: uno, due, tre. Si sono staccati tutti.» |
| 2:33 |  | io: «Come sono lenti. Vanno dritti, e non si girano.» |
| 2:50 | cade siluria (giocatore) |  |
| 2:53 |  | nave: «Altri bombardieri sopra, si buttano! Tutti insieme, tutti insieme!» |
| 3:07 |  | io: «Due siluri in meno. È tutto quello che posso darle.» |
| 3:07 | cade siluria (giocatore) |  |
| 3:07 | obiettivo riuscito: siluri |  |
| 3:24 | cade silurib (giocatore) |  |
| 3:38 |  | io: «Il ponte. Due bombe, una dopo l'altra. Il ponte non c'è più.» |
| 3:38 | comincia la fase colpita |  |
| 3:38 | nave colpita shoho (copione) |  |
| 3:38 | nave colpita shoho (copione) |  |
| 3:38 | entra yorktown |  |
| 3:44 |  | nave: «A tutti i caccia. Qui non si può più atterrare. Non tornate.» |
| 3:44 | comincia la fase ordine |  |
| 3:44 | entra wildcat |  |
| 3:50 |  | nave: «Andate a Deboyne, ovest-sud-ovest. Vi vogliamo vivi. È un ordine.» |
| 3:56 |  | io: «I tre appena decollati le girano sopra. Non se ne vanno.» |
| 3:56 | nuovo obiettivo: raduno |  |
| 4:16 |  | io: «Ovest-sud-ovest. Mi ha detto di andare. Vai.» |
| 4:28 |  | io: «Uno dei nostri cade, proprio sopra la nave. Non se n'è mai andato.» |
| 4:28 | cade tardi (copione) |  |
| 4:30 | nave colpita shoho (copione) |  |
| 4:30 | nave colpita shoho (copione) |  |
| 4:33 |  | io: «Chiamo la nave. Solo fruscio. La chiamo ancora.» |
| 4:34 | nave colpita shoho (copione) |  |
| 4:34 | nave colpita shoho (copione) |  |
| 4:34 | nave colpita shoho (copione) |  |
| 4:39 | nave colpita shoho (copione) |  |
| 4:39 | nave colpita shoho (copione) |  |
| 4:39 | nave colpita shoho (copione) |  |
| 4:44 | nave colpita shoho (copione) |  |
| 4:44 | nave colpita shoho (copione) |  |
| 4:44 | nave colpita shoho (copione) |  |
| 4:46 | cade tardi (copione) |  |
| 4:48 |  | io: «Mi ha preso. Niente corazza, niente seconda volta. Via, stretto.» |
| 4:49 | nave colpita shoho (copione) |  |
| 4:49 | nave colpita shoho (copione) |  |
| 4:49 | nave colpita shoho (copione) |  |
| 4:54 |  | io: «Là dietro adesso c'è solo fumo. Erano ottocento uomini.» |
| 4:54 | nave colpita shoho (copione) |  |
| 4:54 | nave colpita shoho (copione) |  |
| 4:54 | nave colpita shoho (copione) |  |
| 4:57 | comincia la fase fuori |  |
| 4:58 | obiettivo riuscito: ponte |  |
| 4:58 | esito: vittoria |  |
| 4:58 |  | io: «Non ci seguono più. Adesso sento solo il motore.» |
| 4:59 | nave colpita shoho (copione) |  |
| 4:59 | nave colpita shoho (copione) |  |
| 4:59 | nave colpita shoho (copione) |  |
| 5:03 |  | io: «Dietro di me nessuno. A Deboyne scenderò sull'acqua.» |
| 5:04 | nave colpita shoho (copione) |  |
| 5:04 | nave colpita shoho (copione) |  |
| 5:04 | bersaglio perso: shoho |  |
| 5:04 | nave colpita shoho (copione) |  |
| 5:04 | cade tardi (copione) |  |
| 5:04 | obiettivo fallito: raduno |  |
| 5:09 | nave colpita shoho (copione) |  |
| 5:09 | nave colpita shoho (copione) |  |
| 5:09 | nave colpita shoho (copione) |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 1:56 | 0 | 100% | 0 |
| scarso | vittoria | 5:13 | 3 | 39% | 2 |
| medio | vittoria | 5:13 | 6 | 56% | 2 |
| bravo | vittoria | 5:26 | 7 | 71% | 3 |
| lento | vittoria | 5:49 | 6 | 54% | 3 |
| testardo | sconfitta | 6:14 | 6 | 58% | 0 |
| sprecone | sconfitta | 3:13 | 0 | 71% | 0 |
| abbattuto | sconfitta | 2:28 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il gruppo del comandante della Lexington si buttò alle 11:10; alle 11:31 arrivò l'ordine di abbandonare la nave, alle 11:35 la Shoho affondò. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F21](http://www.combinedfleet.com/shoho.htm)
- `gruppi.claude`: In volo sopra la nave c'erano due vecchi A5M con il carrello fisso e uno Zero. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F21](http://www.combinedfleet.com/shoho.htm)
- `gruppi.tardi`: Altri tre Zero decollarono durante l'attacco. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F21](http://www.combinedfleet.com/shoho.htm)
- `gruppi.comandante.compito.errore_m`: I tre SBD del comandante mancarono tutti: la nave aveva cominciato una virata strettissima. [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.vs2.compito.errore_m`: Subito dopo si buttarono i dieci del VS-2: secondo i giapponesi mancarono anche loro. Qui sono quattro. [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `inneschi.insieme`: I bombardieri del VB-2 aspettarono in tondo gli aerosiluranti e attaccarono insieme a loro: due bombe da 1.000 libbre a segno. [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.siluria.compito`: Dodici TBD, divisi in due gruppi, attaccarono dai due lati della prua a circa 100 piedi (30 m). Qui sono quattro. [F8](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-005/h-005-3.html) [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.scorta`: I Wildcat che accompagnavano gli aerosiluranti tennero lontani gli A5M. [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.yorktown`: Gli SBD della Yorktown la finirono quando era già ferma e in fiamme. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)
- `punti.deboyne`: Tre caccia della Shoho caddero. Gli altri tre, senza più un ponte, ammararono all'isola di Deboyne, dove c'era una base di idrovolanti. [F21](http://www.combinedfleet.com/shoho.htm)

**Inventato per il gioco:**

- Il giocatore è un settimo pilota immaginario della Shoho
- La regola del ponte: nella realtà i tre Zero decollarono comunque, e le bombe del VS-2 finirono in mare
- Il messaggio della nave ai caccia e gli ultimi tre che non vogliono andarsene
- Il numero di aerei è ridotto e venticinque minuti stanno in cinque
