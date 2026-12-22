# op9-s1 · Il campo di Tacloban

*MUD AT TACLOBAN. Tacloban, Leyte, 27 ottobre 1944. Tramonto.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Difendi la pista: almeno due file di P-38 devono restare intere.** Trovare nel crepuscolo chi arriva raso terra, guidati solo dalla voce della torre: acqua, fuochino, fuoco.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | giocatore | Da dietro: due P-38 verso il tramonto, la lingua di terra con la pista davanti a loro, i monti neri. Suono: quattro motori, vento. |
| 3.8-7.2 | giocatore | Chi vola: la luce del sole basso sul viso, guarda in giù, dove non si vede niente. Suono: i motori vicini. |
| 7.2-10.6 | gregario_1 | Il Due di faccia, mentre commenta il binocolo. Suono: la radio. |
| 10.6-15.0 | giocatore | Dietro al giocatore, verso la pista e il sole. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 p38 | -14600, -25400 | 620 | 272 | 115 | il giocatore |
| due | 1 p38 | -80, +75, +8 da giocatore |  |  | 120 | segui giocatore |
| raso | 2 a6m | -18650, -17300 | 45 | 358 | 95 | rotta |
| val_a | 2 d3a | -10800, -27200 | 1150 | 255 | 78 | picchiata benzina, fila_4 |
| val_b | 1 d3a | -12600, -29600 | 1250 | 234 | 78 | picchiata fila_3 |
| torre_a | 2 a6m | -24300, -28700 | 150 | 105 | 95 | rotta |
| torre_b | 1 a6m | -19300, -16800 | 60 | 2 | 95 | rotta |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|

Finché manca il modello giusto: `d3a` usa `b5n`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase tramonto |  |
| 0:00 | nuovo obiettivo: pista |  |
| 0:01 |  | torre: «Lightning, qui la torre. I radar vedono chi arriva alto. Chi arriva basso lo vedo io.» |
| 0:09 |  | due: «Lui e un binocolo. Siamo a posto.» |
| 0:16 |  | io: «Il sole è già sui monti. Laggiù è quasi notte.» |
| 0:23 | comincia la fase rasenti |  |
| 0:23 | entra raso |  |
| 0:23 |  | torre: «Eccoli! Due, rasenti all'acqua! A destra! A destra!» |
| 0:29 |  | due: «La nostra destra o la sua?» |
| 0:31 |  | torre: «La mia. Quindi la vostra sinistra. No, aspetta, vi siete girati…» |
| 0:36 |  | torre: «Facciamo come con mia figlia. Acqua, fuochino, fuoco.» |
| 0:42 |  | torre: «Acqua.» |
| 0:43 |  | torre: «Fuoco! Dritto, e più in basso!» |
| 0:49 |  | io: «Quattro fratelli e una cucina al buio. So come si gioca.» |
| 0:54 |  | torre: «Fuoco! Ce l'hai davanti!» |
| 0:57 |  | torre: «Fuoco! Giù, giù sull'acqua!» |
| 1:03 |  | torre: «Fuoco! Dritto, e più in basso!» |
| 1:07 | riconosciuto raso |  |
| 1:07 |  | torre: «È lui! L'hai trovato!» |
| 1:15 | cade raso (giocatore) |  |
| 1:33 |  | torre: «Trovati tutti e due. Mia figlia ci mette di più.» |
| 1:33 | cade raso (giocatore) |  |
| 1:42 |  | torre: «Altri, dal buio, dal mare! Due posti insieme, uno per ciascuno!» |
| 1:42 | comincia la fase lato_buio |  |
| 1:42 | entra val_a |  |
| 1:42 | entra val_b |  |
| 1:49 |  | due: «Va bene. Però di' con chi parli.» |
| 1:53 |  | torre: «Uno, fuoco! Fuoco!» |
| 2:00 |  | torre: «Uno, fuoco! Davanti a te, nel buio!» |
| 2:04 |  | torre: «Due, fuochino. Fuochino!» |
| 2:07 |  | torre: «Uno, fuoco! Fuoco!» |
| 2:14 |  | torre: «Uno, fuoco! Davanti a te, nel buio!» |
| 2:21 |  | torre: «Uno, fuoco! Fuoco!» |
| 2:22 | riconosciuto val_b |  |
| 2:23 |  | due: «Lo vedo. È mio.» |
| 2:25 | riconosciuto val_a |  |
| 2:26 |  | torre: «Uno li ha trovati! Prima che si buttino!» |
| 2:29 | cade val_b (due) |  |
| 2:33 | cade val_a (giocatore) |  |
| 2:51 |  | torre: «Non è finita. Altri caccia, bassi, da due parti!» |
| 2:51 | cade val_a (giocatore) |  |
| 2:51 | punto di ripresa |  |
| 2:51 | comincia la fase torre |  |
| 2:51 | entra torre_a |  |
| 2:51 | entra torre_b |  |
| 2:55 |  | due: «I tuoi sono giù. Ricordami di non nascondermi mai da te.» |
| 3:00 |  | torre: «Fuoco! Ce l'hai davanti!» |
| 3:03 |  | due: «Quello che viene da sud lo prendo io.» |
| 3:07 |  | torre: «Fuoco! Giù, giù sull'acqua!» |
| 3:14 |  | torre: «Fuoco! Ce l'hai davanti!» |
| 3:21 |  | torre: «Fuoco! Giù, giù sull'acqua!» |
| 3:28 |  | due: «Eccoli! Vanno verso la torre!» |
| 3:28 | riconosciuto torre_a |  |
| 3:28 | comincia la fase alla_torre |  |
| 3:36 | cade torre_a (giocatore) |  |
| 3:44 | riconosciuto torre_b |  |
| 3:48 | cade torre_b (due) |  |
| 3:49 |  | torre: «Fuoco. Molto fuoco. Sparano a me!» |
| 3:49 | nuovo obiettivo: torre |  |
| 3:53 |  | due: «Scendi da lì!» |
| 3:54 | cade torre_a (giocatore) |  |
| 3:54 | comincia la fase buio |  |
| 3:54 | obiettivo riuscito: torre |  |
| 3:55 | obiettivo riuscito: pista |  |
| 3:55 | esito: vittoria |  |
| 3:56 |  | torre: «Trovati tutti. Avete vinto.» |
| 3:59 |  | torre: «E poi chi ve lo dice?» |
| 4:02 |  | torre: «Venite giù. Stanotte ritornano, e allora tocca a noi nasconderci.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 4:11 | 0 | 2 su 6 | 100% | 0 |
| se_ne_va | sconfitta | 4:11 | 0 | 2 su 6 | 100% | 0 |
| medio | vittoria | 4:12 | 6 | 6 su 6 | 100% | 3 |
| bravo | vittoria | 3:50 | 6 | 6 su 6 | 100% | 3 |
| asso | vittoria | 3:40 | 6 | 6 su 6 | 100% | 3 |
| tardi | vittoria | 5:47 | 2 | 3 su 6 | 100% | 2 |
| lascia_la_torre | vittoria | 5:21 | 4 | 5 su 6 | 100% | 3 |
| senza_il_due | vittoria | 4:35 | 8 | 6 su 6 | 100% | 3 |
| abbattuto | sconfitta | 2:24 | 2 | 6 su 6 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: Il 27 ottobre 34 P-38 atterrarono a Tacloban per restarvi. [F11](https://ibiblio.org/hyperwar/AAF/V/AAF-V-12.html)
- `gruppi.val_a`: Al crepuscolo dello stesso giorno 12 aerei giapponesi, Oscar e Val, bombardarono la zona e cercarono più volte di mitragliare la pista. [F11](https://ibiblio.org/hyperwar/AAF/V/AAF-V-12.html)
- `bersagli`: I P-38 erano ammassati lungo la pista perché non c'erano piazzole dove disperderli. [F11](https://ibiblio.org/hyperwar/AAF/V/AAF-V-12.html)

**Inventato per il gioco:**

- Il giocatore già in volo al momento dell'attacco
- Le fasi, il numero di ondate e da dove arrivano
- La torre, l'uomo con il binocolo, sua figlia e il gioco
- Che chi arrivava basso sfuggisse ai radar proprio quella sera
- Al posto degli Oscar volano Zero, finché manca il Ki-43
