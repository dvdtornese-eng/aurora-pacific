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
| betty_a | 9 g4m | -9471, 29514 | 3700 | 20 | 88 | bombarda fila_1, benzina, scorte |
| zero_a | 5 a6m | -9104, 29967 | 4250 | 20 | 95 | attacca altri, capo, giocatore |
| betty_b | 8 g4m | -13715, 7750 | 3800 | 140 | 88 | bombarda officina, pagoda, radio, fila_2 |
| zero_b | 3 a6m | -14315, 7250 | 4300 | 140 | 95 | attacca capo, giocatore, altri |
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
| 2:02 |  | tre: «Eccoli! Nove, come in parata! E quelli piccoli sopra!» |
| 2:16 |  | capo: «Siamo sopra! Giù dritti, sparate, e fuori da sotto!» |
| 2:16 | comincia la fase sopra |  |
| 2:16 | obiettivo riuscito: sopra |  |
| 2:23 |  | quattro: «Gli Zero li teniamo noi! Voi prendete quelli grossi!» |
| 2:37 |  | tre: «Brucia! Gli hai solo toccato l'ala, e brucia!» |
| 2:37 | cade betty_a (giocatore) |  |
| 2:43 | cade zero_a (altri) |  |
| 2:51 | cade betty_a (giocatore) |  |
| 3:01 |  | controllo: «Sganciano! Nelle buche, tutti! Nelle buche!» |
| 3:01 | comincia la fase bombe |  |
| 3:08 |  | quattro: «Hanno sganciato. Girano sopra il Lunga, vanno a casa.» |
| 3:15 |  | controllo: «Altri otto! Da nord-ovest! E questi le bombe le hanno ancora!» |
| 3:15 | entra betty_b |  |
| 3:15 | entra zero_b |  |
| 3:15 | comincia la fase altri_otto |  |
| 3:15 | nuovo obiettivo: risali |  |
| 3:22 |  | capo: «Gli altri lasciateli andare, sono vuoti. Su! Si ricomincia da capo!» |
| 3:28 | cade betty_a (capo) |  |
| 3:28 |  | controllo: «La benzina! Hanno preso la benzina! Brucia tutto!» |
| 3:28 | bersaglio perso: benzina |  |
| 3:28 | bersaglio perso: scorte |  |
| 3:28 | punto di ripresa |  |
| 3:39 |  | capo: «Bene. Adesso lasciamo che vengano loro.» |
| 3:49 |  | tre: «Il motore tossisce. Io scendo, se c'è ancora una pista.» |
| 3:55 |  | capo: «Vai, Tre. Fai il giro largo, e guardati dietro.» |
| 4:14 |  | capo: «Ancora sopra! Come prima, dritti in mezzo!» |
| 4:14 | comincia la fase sopra |  |
| 4:14 | obiettivo riuscito: risali |  |
| 4:32 | cade betty_b (giocatore) |  |
| 4:43 | cade betty_b (capo) |  |
| 4:46 |  | controllo: «Si mettono in fila sul campo! Qualcuno li fermi!» |
| 4:46 | cade betty_b (giocatore) |  |
| 5:00 | cade betty_b (giocatore) |  |
| 5:14 | comincia la fase bombe |  |
| 5:14 |  | controllo: «Eccole di nuovo! Giù la testa!» |
| 5:41 |  | controllo: «Le bombe attraversano il campo! State giù! Ce ne sono altre!» |
| 5:42 | bersaglio perso: radio |  |
| 5:42 | bersaglio perso: fila_2 |  |
| 5:46 |  | controllo: «Tre colpi buoni sul campo. Altri due così e qui si chiude.» |
| 6:08 |  | controllo: «Ci siamo ancora. Pieni di polvere, ma la pista è ancora una pista.» |
| 6:13 | entra zero_solo |  |
| 6:13 | comincia la fase finale |  |
| 6:13 | nuovo obiettivo: tre |  |
| 6:13 |  | tre: «Ruote giù. Vedo la pista. Sento quasi odore di pranzo.» |
| 6:26 |  | controllo: «Wildcat in atterraggio! Hai uno Zero proprio dietro!» |
| 6:32 |  | capo: «Vai giù! La quota ce l'hai, adesso spendila! Tutta!» |
| 6:33 | cade zero_solo (giocatore) |  |
| 6:33 | obiettivo riuscito: tre |  |
| 6:38 |  | tre: «Non c'è più. Non c'è più. Fatemi respirare.» |
| 6:40 | comincia la fase silenzio |  |
| 6:40 | obiettivo riuscito: campo |  |
| 6:40 | esito: vittoria |  |
| 6:41 |  | controllo: «Cactus a tutti. Nessuna bandiera. Scendete, uno alla volta.» |
| 6:48 |  | tre: «Che c'è per pranzo?» |
| 6:53 |  | capo: «Come ieri. E domani, gli stessi ospiti.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 5:51 | 0 | 1 su 7 | 100% | 0 |
| scarso | vittoria | 7:02 | 4 | 3 su 7 | 39% | 2 |
| medio | vittoria | 7:02 | 6 | 3 su 7 | 62% | 3 |
| bravo | vittoria | 7:02 | 9 | 4 su 7 | 77% | 3 |
| distratto | vittoria | 7:51 | 5 | 3 su 7 | 70% | 2 |
| cacciatore | vittoria | 7:02 | 4 | 3 su 7 | 62% | 3 |
| muro | vittoria | 5:12 | 18 | 7 su 7 | 83% | 2 |
| abbattuto | sconfitta | 3:44 | 1 | 5 su 7 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Verso le 11:24 la formazione era sopra Henderson; i Wildcat erano decollati circa mezz'ora prima. [F38](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.betty_a`: Diciassette G4M arrivarono dalle montagne a sud e sganciarono prima di essere attaccati. Qui le due ondate, nove e poi otto da nord-ovest, sono una scelta del gioco: quel giorno era una formazione sola. [F38](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.zero_a`: Nove Zero di scorta. Qui sono cinque, tre e uno. [F38](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.altri`: I Wildcat erano fra dodici e quattordici: quattro andarono sui bombardieri, circa dieci sugli Zero. Qui sono sette in tutto. [F38](http://angelof.web.fc2.com/sub52.htm)
- `inneschi.bandiera`: Alla Pagoda una bandiera bianca voleva dire bombardieri in arrivo, una nera nemico sopra il campo o a due minuti, nessuna bandiera niente in vista. [F18](https://www.usni.org/magazines/naval-history/2017/august/flying-eye-guadalcanal-storm)
- `inneschi.muso_giu`: Dall'avviso degli avvistatori all'arrivo passavano circa quaranta minuti, e il Wildcat ne impiegava quasi altrettanti a salire a trentamila piedi. Le quote del gioco sono molto più basse. [F40](https://www.usni.org/magazines/naval-history/1992/september/oral-history-first-marine-ace) [F10](https://gutenberg.org/cache/epub/48807/pg48807-images.html)
- `inneschi.sopra_a`: La regola della squadriglia: attaccare i bombardieri dall'alto o di lato dall'alto, lontano dal cannone di coda, e con gli Zero una raffica o due e via. [F39](https://www.usni.org/magazines/naval-history/2012/july/no-ordinary-john-smith) [F20](https://www.usmcu.edu/Portals/218/A%20History%20of%20Marine%20Attack%20Squadron%20223%20PCN%2019000413900.pdf)
- `inneschi.la_benzina`: Una bomba diede fuoco al carburante e agli aerei a terra. [F20](https://www.usmcu.edu/Portals/218/A%20History%20of%20Marine%20Attack%20Squadron%20223%20PCN%2019000413900.pdf) [F10](https://gutenberg.org/cache/epub/48807/pg48807-images.html)
- `inneschi.uno_dietro`: Un capitano dei Marines fu attaccato da uno Zero mentre entrava nel circuito di atterraggio: la contraerea lo coprì, lui diede motore, tirò su le ruote a mano e andò a prenderlo sopra Lunga. [F37](https://historynet.com/the-natural-marion-carl/) [F38](http://angelof.web.fc2.com/sub52.htm)
- `esito`: Dei bombardieri due caddero, uno finì in mare e uno scese a Buka; non tornarono tre Zero; i Marines persero un Wildcat. [F38](http://angelof.web.fc2.com/sub52.htm)

**Inventato per il gioco:**

- Il pilota del giocatore, il capo, i compagni e le voci sono immaginari.
- Due ondate, da due parti diverse: quel giorno fu una formazione sola, dalle montagne.
- Le quote sono circa la metà di quelle vere, e la salita dura un minuto invece di mezz'ora.
- I bersagli sul campo e il modo di contarli sono del gioco.
