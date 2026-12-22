# op6-s2 · Ombrello su Torokina

*TOROKINA COVER. Baia dell'Imperatrice Augusta, Bougainville, 1 novembre 1943. Le otto del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op06.md).

**Proteggi lo sbarco: al massimo un trasporto colpito e almeno due cataste in piedi.** Lasciare la quota, da solo, per scendere a cacciare gli Zero che mitragliano la spiaggia, e poi risalire.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | Un trasporto che viene avanti, da pelo d'acqua; dietro la costa verde e bassa. Suono: turbine, risacca lontana, e una voce stonata alla radio. |
| 3.8-7.2 | gregario_3 | Quattro da vicino, che canta. Suono: la canzone, il motore dietro. |
| 7.2-10.0 | giocatore | Da dietro e dall'alto: i quattro Corsair e, sotto il muso, le scie bianche delle navi. |
| 10.0-14.0 | giocatore | Dietro al giocatore, il capo davanti a destra, il sole di fronte. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4u | -5000, 1900 | 560 | 90 | 105 | il giocatore |
| capo | 1 f4u | +105, +34, +8 da giocatore |  |  |  | rotta |
| due | 1 f4u | -38, -34, +5 da giocatore |  |  |  | segui giocatore |
| quattro | 1 f4u | +62, +78, +12 da giocatore |  |  |  | segui capo |
| val | 6 d3a | 4500, 2300 | 615 | 272 | 78 | picchiata trasporto_1, trasporto_2, trasporto_3 |
| zero | 3 a6m | 4600, 2300 | 170 | 300 | 90 | mitraglia casse_1, casse_2, casse_3, casse_4 |
| kate_a | 3 b5n | -10300, 300 | 430 | 104 | 74 | bombarda trasporto_2, trasporto_3, trasporto_4 |
| kate_b | 3 b5n | -10360, -20 | 450 | 104 | 74 | rotta |
| scorta | 2 a6m | -10600, 400 | 560 | 104 | 95 | attacca capo |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| trasporto_1 | trasporto | -1500, 700 | 232 | 11 |
| trasporto_2 | trasporto | -2050, 1350 | 232 | 11 |
| trasporto_3 | trasporto | -2250, 350 | 232 | 11 |
| trasporto_4 | trasporto | -2850, 1000 | 232 | 11 |
| sigourney | cacciatorpediniere | -1150, 1700 | 232 | 14 |
| wadsworth | cacciatorpediniere | -3350, 350 | 232 | 14 |

Finché manca il modello giusto: `d3a` usa `b5n`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase pattuglia |  |
| 0:00 | nuovo obiettivo: sbarco |  |
| 0:01 |  | quattro: «Due uova e un caffè, dolcezza... per mezzogiorno son da te...» |
| 0:06 |  | capo: «Quattro, hai la radio aperta.» |
| 0:09 |  | quattro: «Lo so, capo. È perché non si addormenti nessuno.» |
| 0:16 |  | spiaggia: «Qui spiaggia. Scarichiamo munizioni, bende e il caffè di tutta la divisione.» |
| 0:20 | entra val |  |
| 0:27 | comincia la fase val |  |
| 0:27 | nuovo obiettivo: val |  |
| 0:27 |  | due: «Puntini nel sole! Sei, vanno verso le navi!» |
| 0:32 |  | capo: «Loro sei, noi quattro. Uno per uno, poi si vede.» |
| 0:49 |  | sigourney: «Qui Sigourney. Andiamo tutti a zigzag. Per quel che serve.» |
| 1:02 | cade val (giocatore) |  |
| 1:02 |  | io: «Guardava le navi. Non me.» |
| 1:05 | cade val (quattro) |  |
| 1:06 |  | quattro: «Uno! E il burro sul pane, dolcezza...» |
| 1:15 | cade val (capo) |  |
| 1:28 | cade val (giocatore) |  |
| 1:35 |  | sigourney: «Ci vengono addosso! Timone a destra, tutti!» |
| 1:35 | entra zero |  |
| 1:52 | comincia la fase pausa |  |
| 1:54 |  | sigourney: «Un trasporto è colpito! Non possiamo perderne un altro!» |
| 1:54 | nave colpita trasporto_3 (val) |  |
| 1:54 | obiettivo fallito: val |  |
| 1:58 |  | capo: «Basta così. Tornate su. Sopra questa baia non voglio buchi.» |
| 2:05 |  | spiaggia: «Zero sulla spiaggia! Noi siamo nelle buche, le casse no!» |
| 2:06 | comincia la fase spiaggia |  |
| 2:06 | nuovo obiettivo: spiaggia |  |
| 2:11 |  | capo: «Scendi tu. Se scendiamo tutti, i prossimi passano dritti.» |
| 2:24 |  | spiaggia: «Uno in meno! Nelle buche ti applaudono!» |
| 2:24 | cade zero (giocatore) |  |
| 2:50 |  | quattro: «Altri sei, dal mare! Il più vicino sono io. Vado.» |
| 2:50 | cade zero (giocatore) |  |
| 2:50 | comincia la fase seconda |  |
| 2:50 | punto di ripresa |  |
| 2:50 | entra kate_a |  |
| 2:50 | entra kate_b |  |
| 2:50 | entra scorta |  |
| 2:55 |  | capo: «Quattro, aspettaci!» |
| 3:01 |  | quattro: «Due uova e un caffè, dolcezza...» |
| 3:16 |  | spiaggia: «Se ne vanno. Quando qui ci sarà una pista, ti dobbiamo un caffè.» |
| 3:16 | cade zero (giocatore) |  |
| 3:16 | obiettivo riuscito: spiaggia |  |
| 3:21 |  | quattro: «Buttano le bombe in mare! Tre scappano!» |
| 3:27 |  | quattro: «Ahi. Quel mitragliere sa sparare. Perdo benzina. Scendo sull'acqua.» |
| 3:27 | perde carburante quattro |  |
| 3:33 |  | capo: «Tre vanno dritti sui trasporti! A noi gli Zero, a te i bombardieri!» |
| 3:33 | nuovo obiettivo: seconda |  |
| 3:43 |  | io: «La radio tace. Non credevo che quella canzone mi sarebbe mancata.» |
| 4:00 | cade kate_a (giocatore) |  |
| 4:25 | obiettivo fallito: seconda |  |
| 4:28 | comincia la fase fine |  |
| 4:28 | obiettivo riuscito: sbarco |  |
| 4:28 | esito: vittoria |  |
| 4:28 |  | capo: «Era l'ultimo. I trasporti sono al largo.» |
| 4:33 |  | due: «Capo, qui sotto c'è un canotto giallo. Qualcuno rema.» |
| 4:38 |  | capo: «È lui?» |
| 4:40 |  | due: «Rema fuori tempo. È lui.» |
| 4:44 |  | sigourney: «Qui Sigourney. Lo vediamo anche noi. Lo prendiamo al ritorno.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 2:02 | 0 | 4 su 4 | 100% | 0 |
| scarso | vittoria | 5:06 | 5 | 4 su 4 | 68% | 2 |
| medio | vittoria | 4:49 | 6 | 4 su 4 | 85% | 2 |
| bravo | vittoria | 4:04 | 10 | 4 su 4 | 94% | 3 |
| asso | vittoria | 4:05 | 7 | 4 su 4 | 97% | 3 |
| in_alto | sconfitta | 4:43 | 5 | 1 su 4 | 92% | 0 |
| abbattuto | sconfitta | 2:44 | 3 | 4 su 4 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 1 novembre 1943: sbarco dei Marine a capo Torokina, nella baia dell'Imperatrice Augusta; gli attacchi aerei cominciano poco dopo le 07:30. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-024/h-024-1.html) [F30](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/s/solomon-islands-campaign-xii-the-bougainville-landing-and-the-battle-of-empress-augusta-bay-27oct-2nov-1943.html)
- `gruppi.val`: Sei Val scesero in planata dal sole e bombardarono in picchiata Sigourney e Wadsworth, senza affondare nessuno. [F30](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/s/solomon-islands-campaign-xii-the-bougainville-landing-and-the-battle-of-empress-augusta-bay-27oct-2nov-1943.html)
- `gruppi.quattro`: Quattro Corsair del VMF-215 saltarono addosso a sei aerei nemici, uno per ciascuno; Robert Hanson attaccò da solo sei aerosiluranti, che gettarono le bombe, e finì in mare. [F31](https://www.usmcu.edu/Portals/218/Rentz_Bougainville%20and%20the%20Northern%20Solomons.pdf) [F32](https://navylog.navymemorial.org/hanson-robert-8) [F34](https://www.thisdayinaviation.com/3-february-1944)
- `gruppi.zero`: I caccia giapponesi mitragliarono le spiagge con poco effetto: chi scaricava si era scavato delle buche. [F31](https://www.usmcu.edu/Portals/218/Rentz_Bougainville%20and%20the%20Northern%20Solomons.pdf)

**Inventato per il gioco:**

- I piloti sono immaginari: Quattro ricorda Hanson ma non è lui, e la canzone che canta è scritta per il gioco.
- I fatti del mattino e del primo pomeriggio (l'attacco di Hanson) stanno nella stessa mezz'ora.
- Le cataste di rifornimenti, il loro numero, il caffè e il sergente sulla spiaggia.
- I trasporti sono quattro invece di dodici e stanno più vicini alla costa.
- I due bombardamenti possono colpire un trasporto: quel giorno nessuno fu colpito.
