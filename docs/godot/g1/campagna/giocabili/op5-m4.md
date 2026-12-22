# op5-m4 · Pioggia di paracadute su Wewak

*PARAFRAGS OVER WEWAK. Wewak, Nuova Guinea, 17 agosto 1943. Le nove del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op05.md).

**Distruggere quattordici aerei a terra..** Volare bassi e dritti lungo la fila di aerei parcheggiati, lasciando dietro di sé una fila di bombe appese ai paracadute.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Dietro ai B-25, bassi: la riva che arriva, dietro le palme due colonne di fumo. Suono: sei motori, vicini. |
| 3.4-6.4 | gregario_3 | Un P-38 da davanti, dall'alto: sotto, la costa e la schiuma. Suono: motori più acuti, vento. |
| 6.4-9.4 | giocatore | Da terra, fra le palme: gli aerei arrivano dal mare e passano sopra la testa. Suono: il rombo che cresce e strappa. |
| 9.4-11.6 | giocatore | Il muso con le mitragliatrici, le cime delle palme che corrono sotto. Suono: una manetta che sale. |
| 11.6-15.0 | giocatore | Dietro al giocatore: la pista davanti, il capo che si mette in testa. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 b25 | 27807, 7840 | 60 | 283.9 | 105 | il giocatore |
| capo | 1 b25 | +330, -150, +2 da giocatore |  |  |  | bombarda c1 |
| tre | 1 b25 | +90, -105, +5 da giocatore |  |  |  | rotta |
| p38 | 2 p38 | +260, +240, +330 da giocatore |  |  |  | scorta giocatore |
| ki43 | 3 ki43 | 16414, 3510 | 900 | 115 | 120 | attacca giocatore |
| tardi | 2 ki43 | -1400, -300, +450 da giocatore |  |  | 120 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|

Finché manca il modello giusto: `parafrag` usa `bomba_100`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: aerei |  |
| 0:00 |  | ottavo: «Boram brucia, e noi siamo fuori. Quello che resta è vostro, Novantesimo.» |
| 0:06 |  | capo: «Grazie, Ottavo. Novantesimo, giù. A filo delle palme.» |
| 0:12 |  | capo: «Due, la fila a destra è tua. Percorrila tutta, dritto.» |
| 0:18 |  | secondo: «Restano appese al paracadute, e quando toccano terra noi siamo già via. Quindi resta basso.» |
| 0:18 | comincia la fase corsa |  |
| 0:27 |  | secondo: «Ecco quelle del capo. Le vedi, appese?» |
| 0:30 | bersaglio perso: c1 |  |
| 0:32 |  | secondo: «Ora! Lasciale andare!» |
| 0:33 | il giocatore lascia una fila su a1 |  |
| 0:36 | bersaglio perso: a1 |  |
| 0:36 | bersaglio perso: a2 |  |
| 0:36 |  | mitragliere: «Saltano in aria dietro di noi! Uno dopo l'altro!» |
| 0:36 | comincia la fase wewak |  |
| 0:36 | bersaglio perso: a3 |  |
| 0:40 |  | capo: «Wewak, dritto davanti. Come prima. Due, la fila di destra.» |
| 0:53 |  | tre: «Laggiù si sono svegliati! Traccianti dalla spiaggia!» |
| 1:02 |  | secondo: «Siamo sulla fila. Ora!» |
| 1:03 | il giocatore lascia una fila su b1 |  |
| 1:04 | bersaglio perso: s1 |  |
| 1:05 | il giocatore lascia una fila su b5 |  |
| 1:05 |  | secondo: «Ancora! Ce ne sono altri!» |
| 1:06 | bersaglio perso: b1 |  |
| 1:06 | bersaglio perso: b2 |  |
| 1:07 | bersaglio perso: b3 |  |
| 1:07 | bersaglio perso: b5 |  |
| 1:08 | bersaglio perso: b6 |  |
| 1:08 |  | mitragliere: «Il fuoco corre lungo la fila! Come una miccia!» |
| 1:09 | bersaglio perso: b7 |  |
| 1:10 | comincia la fase giro |  |
| 1:10 | bersaglio perso: b8 |  |
| 1:12 |  | capo: «Gira a destra, sulla baia. C'è un'altra fila, in fondo alla pista.» |
| 1:16 | entra ki43 |  |
| 1:19 |  | mitragliere: «Caccia! Tre, in alto, vengono giù!» |
| 1:22 | punto di ripresa |  |
| 1:22 |  | p38: «Mitchell, ci pensiamo noi. Voi restate giù e lavorate.» |
| 1:31 |  | secondo: «Ecco la pista. Mettiti in fondo alla fila, poi raddrizza.» |
| 1:31 | comincia la fase corsa |  |
| 1:40 | cade ki43 (p38) |  |
| 1:47 |  | secondo: «Ora! Dritto, così!» |
| 1:48 | il giocatore lascia una fila su d1 |  |
| 1:51 | bersaglio perso: d1 |  |
| 1:51 | bersaglio perso: d2 |  |
| 1:51 | bersaglio perso: d3 |  |
| 1:51 |  | tre: «Guarda là! Il Due ha bruciato tutta la fila!» |
| 1:51 | bersaglio perso: d4 |  |
| 1:51 | comincia la fase fatto |  |
| 1:52 | comincia la fase senza_bombe |  |
| 1:55 | entra tardi |  |
| 1:55 |  | mitragliere: «Altri due, proprio dietro! Ci penso io!» |
| 1:59 |  | capo: «Dritto su Boram, Due. Ancora una fila, alla tua sinistra. Bombe o armi.» |
| 2:06 |  | tre: «E sono quattordici! No, di più. Ho perso il conto!» |
| 2:11 | cade tardi (giocatore) |  |
| 2:24 | bersaglio perso: e1 (giocatore) |  |
| 2:24 | il giocatore mitraglia e1 |  |
| 2:24 | bersaglio perso: e2 (giocatore) |  |
| 2:24 | il giocatore mitraglia e2 |  |
| 2:24 | bersaglio perso: e3 (giocatore) |  |
| 2:24 | il giocatore mitraglia e3 |  |
| 2:29 |  | capo: «Novantesimo, basta così. Verso il mare, bassi, si torna a casa.» |
| 2:29 | comincia la fase si_torna |  |
| 2:29 | obiettivo riuscito: aerei |  |
| 2:29 | esito: vittoria |  |
| 2:35 |  | mitragliere: «Si vedono ancora i paracadute. In mezzo a tutto quel fumo.» |
| 2:39 |  | secondo: «Domani in aria ce ne saranno di meno.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:58 | 1 | 87% | 0 |
| medio | vittoria | 2:44 | 1 | 84% | 2 |
| bravo | vittoria | 2:44 | 1 | 94% | 3 |
| di_traverso | sconfitta | 4:58 | 1 | 73% | 0 |
| con_le_armi | vittoria | 3:38 | 1 | 82% | 2 |
| troppo_alto | sconfitta | 4:58 | 1 | 67% | 0 |
| solo_bombe | vittoria | 2:44 | 1 | 91% | 2 |
| abbattuto | sconfitta | 1:38 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: I B-25 arrivarono sui campi di Wewak verso le nove del mattino. [F15](https://img.pacificwrecks.com/date/1943/08/17.html) [F31](https://media.defense.gov/2017/Dec/29/2001861960/-1/-1/0/T_GANN_FIFTH_AIR_FORCE.PDF)
- `giocatore.carico`: Ogni B-25 portava 35 piccole bombe a frammentazione da 23 libbre con paracadute. [F14](https://apps.dtic.mil/sti/pdfs/ADA425693.pdf)
- `giocatore.pos[1]`: Il primo passaggio su Boram fu fatto da cento piedi di quota, trenta metri. [F31](https://media.defense.gov/2017/Dec/29/2001861960/-1/-1/0/T_GANN_FIFTH_AIR_FORCE.PDF)
- `inneschi.boram_brucia`: L'8° e il 13° squadrone colpirono Boram; al 90° toccò Wewak. [F31](https://media.defense.gov/2017/Dec/29/2001861960/-1/-1/0/T_GANN_FIFTH_AIR_FORCE.PDF)
- `bersagli.b1`: Gli aerei erano allineati ala contro ala, a decine. [F31](https://media.defense.gov/2017/Dec/29/2001861960/-1/-1/0/T_GANN_FIFTH_AIR_FORCE.PDF)
- `inneschi.miccia`: Il fuoco corse lungo la fila di aerei parcheggiati «come una striscia di polvere». [F31](https://media.defense.gov/2017/Dec/29/2001861960/-1/-1/0/T_GANN_FIFTH_AIR_FORCE.PDF)
- `bersagli.munizioni`: Quella mattina saltò in aria un deposito di munizioni e bruciarono due depositi di carburante. [F31](https://media.defense.gov/2017/Dec/29/2001861960/-1/-1/0/T_GANN_FIFTH_AIR_FORCE.PDF)
- `gruppi.p38`: Oltre 80 P-38 coprivano i bombardieri. [F15](https://img.pacificwrecks.com/date/1943/08/17.html)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario del 90th. Che lui passi prima su un angolo di Boram e poi su Wewak, e torni su Boram, è una compressione; Dagua e But restano fuori.
- L'arrivo è dal mare: quella mattina gli squadroni sbucarono dalle colline.
- Che cosa era parcheggiato su ogni campo non è scritto: ci sono file di Betty, perché di Ki-21, Ki-48, Ki-43 e Ki-61 a terra manca il modello.
- I caccia sono aggiunti per tensione: le fonti parlano di resistenza leggera il 17. La scorta dei P-38 è del computer.
- I paracadute sono più grandi e più lenti del vero, e ogni bomba prende un cerchio più largo: su un telefono si devono vedere.
