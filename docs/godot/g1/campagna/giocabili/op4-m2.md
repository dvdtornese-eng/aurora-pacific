# op4-m2 · Cactus, ora di pranzo

*NOON OVER CACTUS. Henderson Field, Guadalcanal, 26 agosto 1942. Quasi mezzogiorno.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Tieni aperto il campo: almeno due bersagli su sei in piedi.** Guadagnare quota contro il tempo: chi arriva sopra i bombardieri colpisce per primo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | giocatore | Dall'alto e da davanti: i Wildcat con il muso in su, e sotto di loro, piccolo, il campo nella giungla. È la cosa da difendere e si allontana. Suono: motori al massimo, che faticano. |
| 3.8-6.8 | gregario_1 | Il capo di profilo, la testa che gira piano: destra, su, sinistra. Suono: il fiato nella maschera. |
| 6.8-10.0 | gregario_2 | Il Tre visto da sotto, da davanti: pende un po' da una parte, resta indietro, recupera. Dietro di lui solo cielo. Suono: un motore che perde un colpo. |
| 10.0-12.0 | giocatore | Il giocatore di tre quarti, il sole a picco sulla cappottina. Guarda l'altimetro. Suono: il vento. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti lo stretto, Savo, il cielo vuoto da dove dovrebbero venire. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -5400, 18300 | 2400 | 322 | 80 | il giocatore |
| capo | 1 f4f | +60, -45, +12 da giocatore |  |  |  | rotta |
| tre | 1 f4f | -40, +60, -10 da giocatore |  |  |  | segui capo |
| altri | 4 f4f | -160, -230, +40 da giocatore |  |  |  | segui capo |
| betty_a | 9 g4m | -9471, 29514 | 3700 | 20 | 84 | bombarda fila_1, benzina, scorte |
| zero_a | 5 a6m | -9104, 29967 | 4250 | 20 | 95 | attacca altri, capo, giocatore |
| betty_b | 8 g4m | -14229, 7137 | 3800 | 140 | 84 | bombarda officina, pagoda, radio, fila_2 |
| zero_b | 3 a6m | -14829, 6637 | 4300 | 140 | 95 | attacca capo, giocatore, altri |
| zero_solo | 1 a6m | -9500, 11300 | 800 | 180 | 120 | segui tre |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|

Finché manca il modello giusto: `f4f` usa `f6f`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase salita |  |
| 0:00 | nuovo obiettivo: campo |  |
| 0:01 |  | controllo: «Cactus a tutti. La bandiera bianca è su. Bombardieri in arrivo.» |
| 0:09 |  | capo: «Salite. Non cercateli, non parlatene. Salite e basta.» |
| 0:09 | nuovo obiettivo: sopra |  |
| 0:18 |  | tre: «Sbuffa come mia nonna per le scale.» |
| 0:24 |  | capo: «Giù un po' il muso, Tre. Prima si corre, poi si sale.» |
| 0:34 |  | controllo: «Gli avvistatori hanno contato diciassette bombardieri. Il resto sono Zero.» |
| 0:43 |  | capo: «Chi sta sopra spara per primo. L'altro passa il pranzo a guardare in su.» |
| 0:53 |  | tre: «A nord-ovest niente. Magari hanno mangiato prima loro.» |
| 1:00 | entra betty_a |  |
| 1:00 | entra zero_a |  |
| 1:00 | comincia la fase alle_spalle |  |
| 1:00 |  | controllo: «Bandiera nera! Sono dietro di voi! Vengono dalle montagne! Dietro di voi!» |
| 1:05 |  | capo: «Giratevi, tutti! E mentre girate continuate a salire!» |
| 1:13 |  | tre: «Lassù con voi non ci arrivo. Resto quaggiù e li conto.» |
| 1:24 |  | capo: «Ancora troppo bassi. Su. Ancora un minuto, su.» |
| 1:28 |  | capo: «Ecco. Adesso sopra ci siamo noi.» |
| 2:03 |  | tre: «Eccoli! Nove, come in parata! E quelli piccoli sopra!» |
| 2:18 |  | capo: «Siamo sopra! Giù dritti, sparate, e fuori da sotto!» |
| 2:18 | comincia la fase sopra |  |
| 2:18 | obiettivo riuscito: sopra |  |
| 2:25 |  | quattro: «Gli Zero li teniamo noi! Voi prendete quelli grossi!» |
| 2:38 |  | tre: «Brucia! Gli hai solo toccato l'ala, e brucia!» |
| 2:39 | cade betty_a (giocatore) |  |
| 2:45 | cade zero_a (altri) |  |
| 2:53 | cade betty_a (giocatore) |  |
| 3:07 | cade betty_a (giocatore) |  |
| 3:08 |  | controllo: «Sganciano! Nelle buche, tutti! Nelle buche!» |
| 3:08 | comincia la fase bombe |  |
| 3:15 |  | quattro: «Hanno sganciato. Girano sopra il Lunga, vanno a casa.» |
| 3:20 |  | controllo: «Altri otto! Da nord-ovest! E questi le bombe le hanno ancora!» |
| 3:20 | entra betty_b |  |
| 3:20 | entra zero_b |  |
| 3:20 | comincia la fase altri_otto |  |
| 3:20 | nuovo obiettivo: risali |  |
| 3:27 |  | capo: «Gli altri lasciateli andare, sono vuoti. Su! Si ricomincia da capo!» |
| 3:35 | cade betty_a (capo) |  |
| 3:35 |  | controllo: «La benzina! Hanno preso la benzina! Brucia tutto!» |
| 3:36 | bersaglio perso: benzina |  |
| 3:36 | bersaglio perso: scorte |  |
| 3:36 | punto di ripresa |  |
| 3:44 |  | capo: «Bene. Adesso lasciamo che vengano loro.» |
| 3:54 |  | tre: «Il motore tossisce. Io scendo, se c'è ancora una pista.» |
| 4:00 |  | capo: «Vai, Tre. Fai il giro largo, e guardati dietro.» |
| 4:26 |  | capo: «Ancora sopra! Come prima, dritti in mezzo!» |
| 4:26 | comincia la fase sopra |  |
| 4:26 | obiettivo riuscito: risali |  |
| 4:44 | cade betty_b (giocatore) |  |
| 4:55 | cade betty_b (capo) |  |
| 4:58 | cade betty_b (giocatore) |  |
| 5:05 |  | controllo: «Si mettono in fila sul campo! Qualcuno li fermi!» |
| 5:12 | cade betty_b (giocatore) |  |
| 5:26 | cade betty_b (giocatore) |  |
| 5:35 | comincia la fase bombe |  |
| 5:35 |  | controllo: «Eccole di nuovo! Giù la testa!» |
| 6:02 |  | controllo: «Le bombe attraversano il campo! State giù! Ce ne sono altre!» |
| 6:03 | bersaglio perso: fila_2 |  |
| 6:29 |  | controllo: «Ci siamo ancora. Pieni di polvere, ma la pista è ancora una pista.» |
| 6:33 | entra zero_solo |  |
| 6:33 | comincia la fase finale |  |
| 6:33 | nuovo obiettivo: tre |  |
| 6:35 |  | tre: «Ruote giù. Vedo la pista. Sento quasi odore di pranzo.» |
| 6:46 |  | controllo: «Wildcat in atterraggio! Hai uno Zero proprio dietro!» |
| 6:52 |  | capo: «Vai giù! La quota ce l'hai, adesso spendila! Tutta!» |
| 6:55 | cade zero_solo (giocatore) |  |
| 6:55 | obiettivo riuscito: tre |  |
| 6:58 |  | tre: «Non c'è più. Non c'è più. Fatemi respirare.» |
| 7:00 | comincia la fase silenzio |  |
| 7:00 | obiettivo riuscito: campo |  |
| 7:00 | esito: vittoria |  |
| 7:02 |  | controllo: «Cactus a tutti. Nessuna bandiera. Scendete, uno alla volta.» |
| 7:07 |  | tre: «Che c'è per pranzo?» |
| 7:11 |  | capo: «Come ieri. E domani, gli stessi ospiti.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 6:12 | 0 | 1 su 7 | 100% | 0 |
| scarso | vittoria | 7:20 | 4 | 3 su 7 | 34% | 2 |
| medio | vittoria | 7:20 | 8 | 4 su 7 | 59% | 3 |
| bravo | vittoria | 7:20 | 11 | 5 su 7 | 75% | 3 |
| distratto | vittoria | 7:59 | 7 | 4 su 7 | 67% | 2 |
| cacciatore | vittoria | 7:20 | 6 | 3 su 7 | 59% | 3 |
| muro | vittoria | 5:14 | 17 | 7 su 7 | 83% | 2 |
| abbattuto | sconfitta | 3:49 | 1 | 5 su 7 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Verso le 11:24 la formazione era sopra Henderson; i Wildcat erano decollati circa mezz'ora prima. [F42](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.betty_a`: Diciassette G4M arrivarono dalle montagne a sud e sganciarono prima di essere attaccati. Qui le due ondate, nove e poi otto da nord-ovest, sono una scelta del gioco: quel giorno era una formazione sola. [F42](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.zero_a`: Nove Zero di scorta. Qui sono cinque, tre e uno. [F42](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.altri`: I Wildcat erano fra dodici e quattordici: quattro andarono sui bombardieri, circa dieci sugli Zero. Qui sono sette in tutto. [F42](http://angelof.web.fc2.com/sub52.htm)
- `inneschi.bandiera`: Alla Pagoda una bandiera bianca voleva dire bombardieri in arrivo, una nera nemico sopra il campo o a due minuti, nessuna bandiera niente in vista. [F18](https://www.usni.org/magazines/naval-history/2017/august/flying-eye-guadalcanal-storm)
- `inneschi.muso_giu`: Dall'avviso degli avvistatori all'arrivo passavano circa quaranta minuti, e il Wildcat ne impiegava quasi altrettanti a salire a trentamila piedi. Le quote del gioco sono molto più basse. [F44](https://www.usni.org/magazines/naval-history/1992/september/oral-history-first-marine-ace) [F10](https://gutenberg.org/cache/epub/48807/pg48807-images.html)
- `inneschi.sopra_a`: La regola della squadriglia: attaccare i bombardieri dall'alto o di lato dall'alto, lontano dal cannone di coda, e con gli Zero una raffica o due e via. [F43](https://www.usni.org/magazines/naval-history/2012/july/no-ordinary-john-smith) [F20](https://www.usmcu.edu/Portals/218/A%20History%20of%20Marine%20Attack%20Squadron%20223%20PCN%2019000413900.pdf)
- `inneschi.la_benzina`: Una bomba diede fuoco al carburante e agli aerei a terra. [F20](https://www.usmcu.edu/Portals/218/A%20History%20of%20Marine%20Attack%20Squadron%20223%20PCN%2019000413900.pdf) [F10](https://gutenberg.org/cache/epub/48807/pg48807-images.html)
- `inneschi.uno_dietro`: Un capitano dei Marines fu attaccato da uno Zero mentre entrava nel circuito di atterraggio: la contraerea lo coprì, lui diede motore, tirò su le ruote a mano e andò a prenderlo sopra Lunga. [F41](https://historynet.com/the-natural-marion-carl/) [F42](http://angelof.web.fc2.com/sub52.htm)
- `esito`: Dei bombardieri due caddero, uno finì in mare e uno scese a Buka; non tornarono tre Zero; i Marines persero un Wildcat. [F42](http://angelof.web.fc2.com/sub52.htm)

**Inventato per il gioco:**

- Il pilota del giocatore, il capo, i compagni e le voci sono immaginari.
- Due ondate, da due parti diverse: quel giorno fu una formazione sola, dalle montagne.
- Le quote sono circa la metà di quelle vere, e la salita dura un minuto invece di mezz'ora.
- I bersagli sul campo e il modo di contarli sono del gioco.
