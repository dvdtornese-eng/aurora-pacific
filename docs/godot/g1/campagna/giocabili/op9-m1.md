# op9-m1 · L'incursione da Luzon

*SHIELD THE FLEET. Mare delle Filippine, a est di Luzon, 24 ottobre 1944. Le 8:20 del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Spezza la formazione prima che arrivi alla Essex.** Non sparare: quando i nemici si chiudono in cerchio si resta sopra ad aspettare, il tempo di una sigaretta, finché il cerchio si rompe da solo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | giocatore | Da dietro e dall'alto: due Hellcat soli sopra un mare di nuvole. Suono: due motori, vento sottile di quota. |
| 3.8-7.4 | nemico_6 | In mezzo alle file degli Zero: ce ne sono davanti, di lato, dietro. Suono: tanti motori insieme, bassi. |
| 7.4-10.8 | gregario_1 | Il Due di faccia mentre conta quanti sono rimasti. Suono: la radio. |
| 10.8-15.0 | giocatore | Dietro al giocatore: sotto, piccole, le file. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | -3300, -5600 | 4150 | 238 | 120 | il giocatore |
| due | 1 f6f | -70, +85, +8 da giocatore |  |  | 120 | segui giocatore |
| cinque | 4 f6f | -3600, -3300 | 3300 | 235 | 130 | attacca bombe |
| bombe | 5 d3a | -5600, -2500 | 2700 | 113 | 82 | rotta |
| cer_a | 4 a6m | -7000, -3350 | 3200 | 113 | 88 | rotta |
| cer_b | 4 a6m | -7350, -3150 | 3200 | 113 | 88 | rotta |
| cer_c | 4 a6m | -7250, -3700 | 3200 | 113 | 88 | rotta |
| isolati | 3 d3a | -4000, 4600 | 2300 | 77 | 80 | picchiata essex |
| solitario | 1 a6m | -7600, 2600 | 3100 | 90 | 110 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| essex | portaerei | 9200, 1500 | 80 | 22 |
| reno | incrociatore | 8900, 0 | 80 | 22 |
| nord | cacciatorpediniere | 10700, 600 | 80 | 22 |
| sud | cacciatorpediniere | 10100, 3000 | 80 | 22 |
| ovest | cacciatorpediniere | 7500, 2000 | 80 | 22 |

Finché manca il modello giusto: `d3a` usa `b5n`, `essex` usa `yorktown`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase in_due |  |
| 0:00 | nuovo obiettivo: flotta |  |
| 0:01 |  | controllo: «Hellcat, grossa formazione a ventidue miglia, una sessantina. Quanti siete?» |
| 0:07 |  | due: «Sette. Cinque sono scesi sui bombardieri. Ci mandate qualcuno?» |
| 0:12 |  | controllo: «Non c'è nessuno.» |
| 0:15 |  | io: «Mezzo serbatoio. Mi hanno fatto partire prima di finire il pieno.» |
| 0:21 | comincia la fase dall_alto |  |
| 0:21 |  | due: «Sono sotto di noi e nessuno guarda in su. Uno a testa, poi subito su!» |
| 0:41 | cade cer_a (giocatore) |  |
| 0:41 |  | due: «Uno! Adesso su, su, non restare là sotto!» |
| 0:43 | comincia la fase cerchio |  |
| 0:45 |  | due: «Guarda: si mettono in cerchio. Ognuno copre la coda di chi ha davanti.» |
| 0:51 |  | due: «Se scendi su uno, ce n'è sempre un altro dietro di te.» |
| 0:58 | nuovo obiettivo: sopra |  |
| 0:58 |  | due: «Allora restiamo quassù e aspettiamo. Casa loro è più lontana della nostra.» |
| 1:04 |  | due: «Mi accendo una sigaretta. Dura otto minuti, se nessuno mi disturba.» |
| 1:11 |  | controllo: «Hellcat, vi vedo girare in tondo. Che state facendo?» |
| 1:17 |  | due: «Fumiamo, controllo.» |
| 1:21 |  | io: «Da quassù sembra una giostra. Nessuno vuole scendere per primo.» |
| 1:29 |  | due: «Ecco! Il primo si è stancato. Si rompe: vanno a casa, uno dietro l'altro!» |
| 1:29 | fa un segno (ali): due |  |
| 1:29 | punto di ripresa |  |
| 1:29 | comincia la fase in_fila |  |
| 1:29 | obiettivo riuscito: sopra |  |
| 1:35 |  | due: «Io scendo sulla prima fila, tu sulle altre. E poi di nuovo su, sempre!» |
| 1:43 | cade cer_c (giocatore) |  |
| 1:57 |  | due: «Quella fila è rotta. Vanno a casa: lasciali andare.» |
| 1:57 | cade cer_c (giocatore) |  |
| 2:09 |  | controllo: «Tre bombardieri sono tornati indietro! Vengono da noi, a sud di voi, bassi!» |
| 2:09 | comincia la fase le_navi |  |
| 2:09 | entra isolati |  |
| 2:11 | cade cer_b (giocatore) |  |
| 2:15 |  | due: «Lascia perdere chi scappa. Contano quei tre.» |
| 2:24 |  | due: «Capo, ho finito le munizioni.» |
| 2:28 |  | controllo: «Allora torna a casa, Due.» |
| 2:32 |  | due: «E perdermi la fine? Resto a guardare.» |
| 2:39 | entra solitario |  |
| 2:45 |  | controllo: «Hellcat, quei tre vengono ancora avanti, e dietro non hanno nessuno!» |
| 3:19 |  | due: «Non si voltano neanche a guardarci. Guardano solo la nave.» |
| 3:25 |  | controllo: «Dieci chilometri. Non si voltano.» |
| 3:26 | cade isolati (giocatore) |  |
| 3:28 |  | due: «Uno in meno. Dietro di te non c'è nessuno: guardo io.» |
| 3:40 | cade isolati (giocatore) |  |
| 3:47 |  | due: «Uno torna indietro, proprio dietro di te. Mi metto in mezzo.» |
| 3:54 |  | due: «Non ho più niente da sparargli. Ma lui non lo sa.» |
| 3:54 | cade isolati (giocatore) |  |
| 3:54 | comincia la fase a_casa |  |
| 3:55 | obiettivo riuscito: flotta |  |
| 3:55 | esito: vittoria |  |
| 4:00 |  | controllo: «Lo schermo è pulito. Erano sessanta e qui non è arrivato nessuno. Tornate a casa.» |
| 4:05 |  | controllo: «Però il ponte è pieno di aerei. Quanto potete restare su?» |
| 4:11 |  | due: «Lui? Il tempo di una sigaretta.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 7:04 | 0 | 100% | 0 |
| se_ne_va | sconfitta | 7:04 | 0 | 100% | 0 |
| medio | vittoria | 4:12 | 7 | 100% | 3 |
| bravo | vittoria | 4:04 | 8 | 100% | 3 |
| asso | vittoria | 3:44 | 9 | 100% | 3 |
| entra_nel_cerchio | vittoria | 4:50 | 7 | 100% | 2 |
| insegue_chi_scappa | sconfitta | 6:12 | 4 | 100% | 0 |
| abbattuto | sconfitta | 1:17 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: Il 24 ottobre 1944 verso le 07:50 il radar vide una grossa formazione; la Essex fece decollare in fretta i caccia rimasti. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-038/h-038-2.html)
- `giocatore`: McCampbell e Rushing restarono soli contro i caccia nemici: gli altri cinque erano scesi sui bombardieri. [F21](https://www.usni.org/magazines/naval-history-magazine/2011/january/hellcat-ace-day-twice)
- `punti.cerchio`: I caccia giapponesi si chiusero in cerchio; i due Hellcat aspettarono circa 900 metri più in alto, il tempo di una sigaretta, finché il cerchio si ruppe. [F21](https://www.usni.org/magazines/naval-history-magazine/2011/january/hellcat-ace-day-twice)

**Inventato per il gioco:**

- La coppia del giocatore: vive ciò che McCampbell raccontò di sé e di Rushing
- I tre picchiatori che si voltano verso la Essex: nella realtà nessuno di quella formazione arrivò alle navi
- Che una fila rinunci dopo due abbattuti
- Quote, distanze e numeri in volo; l'attesa di dieci minuti dura meno di uno
- Le parole alla radio, tranne «ho finito le munizioni», che Rushing disse davvero
