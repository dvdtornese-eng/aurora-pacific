# op3-m1 · Sopra l'atollo

*OVER THE ATOLL. Midway, 4 giugno 1942. Ore 06:16.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Ferma i bombardieri: almeno tre bersagli su sei devono restare in piedi.** Un passaggio veloce sui bombardieri al largo, poi scegliere: salvare un gregario o risalire.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | gregario_1 | I quattro Wildcat salgono verso il nemico; dietro e sotto di loro l'atollo all'alba, laguna turchese e barriera bianca. Suono: quattro motori, vento, tasto della radio. |
| 3.6-6.4 | giocatore | Il giocatore da vicino, dal lato del sole: pilota, elica, luce radente sul muso. Suono: un motore solo, vicino. |
| 6.4-9.6 | nemico_1 | Nove Kate in V di V vengono avanti e riempiono l'inquadratura. Suono: ronzio basso e pieno, un colpo di tamburo. |
| 9.6-12.2 | nemico_16, guardando nemico_1 | Da sotto uno Zero: la pancia chiara vicina, e in alto contro il cielo la formazione che protegge. Suono: il motore dello Zero, più acuto. |
| 12.2-15.0 | giocatore | Dalla spalla del giocatore la camera scivola dietro e si ferma dove comincia il gioco. Davanti, più in basso, i puntini dei bombardieri. Suono: la musica si apre. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -5354, -7158 | 4300 | 320 | 105 | il giocatore |
| rosso1 | 1 f4f | +35, -30, +4 da giocatore |  |  |  | rotta |
| rosso3 | 1 f4f | -25, -95, +6 da giocatore |  |  |  | segui rosso1 |
| rosso4 | 1 f4f | -60, -130, +9 da giocatore |  |  |  | segui rosso3 |
| kate | 9 b5n | -11821, -14322 | 3660 | 148 | 72 | bombarda hangar, serbatoi, deposito_nord |
| val | 6 d3a | -10723, -18316 | 3900 | 144 | 82 | picchiata centrale, mensa, comando |
| zero_a | 4 a6m | -600, +80, -600 da kate |  | 148 | 80 | scorta kate |
| zero_b | 2 a6m | -1100, -350, -500 da kate |  | 148 | 80 | scorta kate |
| zero_c | 2 a6m | -300, +150, +350 da val |  | 144 | 82 | scorta val |

Finché manca il modello giusto: `f4f` usa `f6f`, `b5n` usa `a6m`, `d3a` usa `b5n`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: difendi |  |
| 0:00 |  | controllo: «Molti aerei. Ottantanove miglia, rilevamento tre-due-zero.» |
| 0:12 |  | capo: «Li vedo! Bombardieri, dodicimila piedi!» |
| 0:17 |  | capo: «Rossi, bombardieri davanti, più bassi. Un passaggio veloce, poi su.» |
| 0:27 |  | controllo: «A tutti i caccia, qui Midway. Puntate i bombardieri. Lasciate stare la scorta.» |
| 0:38 |  | capo: «Non sparate finché non riempie il mirino.» |
| 0:43 | comincia la fase passaggio |  |
| 0:43 |  | capo: «Ci siamo. Giù, adesso!» |
| 0:54 | cade kate (giocatore) |  |
| 0:54 |  | quattro: «Brucia! L'hai preso, Due!» |
| 0:55 | comincia la fase scorta |  |
| 0:57 |  | quattro: «Zero! Salgono da sotto, e in fretta!» |
| 1:01 | cade kate (rosso1) |  |
| 1:03 |  | capo: «Non girate con loro! Giù, prendete velocità e tornate.» |
| 1:19 |  | tre: «Qui Rosso Tre! Ne ho due in coda, non me li tolgo!» |
| 1:19 | nuovo obiettivo: salva_tre |  |
| 1:26 | cade kate (giocatore) |  |
| 1:41 | cade zero_b (giocatore) |  |
| 1:41 | obiettivo riuscito: salva_tre |  |
| 1:41 |  | tre: «Mi hanno mollato. Ti devo un favore, Due.» |
| 1:58 | cade kate (giocatore) |  |
| 2:13 |  | controllo: «Vengono ancora, dritti su di noi. Tornate sui bombardieri!» |
| 2:30 |  | capo: «Più della metà è andata. Continuate così.» |
| 2:30 | cade kate (giocatore) |  |
| 2:35 |  | quattro: «Con questo sono quattro, Due! Quattro!» |
| 2:44 |  | controllo: «A tutte le batterie, fuoco appena sono a tiro. Caccia, alla larga dalla contraerea.» |
| 2:44 | comincia la fase atollo |  |
| 2:44 | punto di ripresa |  |
| 3:02 | cade kate (giocatore) |  |
| 3:04 |  | capo: «Qualcuno ha ancora le bombe. Restiamogli addosso.» |
| 3:09 |  | controllo: «Seconda ondata da nord. Picchiatori a tredicimila piedi, vanno su Eastern Island.» |
| 3:34 | cade kate (giocatore) |  |
| 3:36 |  | controllo: «La prima ondata è finita. Salite e prendete i picchiatori!» |
| 3:36 | comincia la fase seconda_ondata |  |
| 3:41 |  | capo: «Eccoli. Prendiamoli prima che si buttino giù.» |
| 4:04 |  | controllo: «Ci hanno colpito. Incendio sull'isola.» |
| 4:04 | bersaglio perso: deposito_nord |  |
| 4:07 |  | controllo: «Picchiatori sopra Eastern Island! Fermateli!» |
| 4:22 |  | quattro: «Si buttano! Vanno giù!» |
| 4:27 | cade val (giocatore) |  |
| 4:48 | bersaglio perso: mensa |  |
| 4:48 | bersaglio perso: comando |  |
| 4:48 | obiettivo riuscito: difendi |  |
| 4:48 | esito: vittoria |  |
| 4:48 |  | controllo: «Se ne vanno. Cessato allarme su Midway.» |
| 4:48 | comincia la fase cessato_allarme |  |
| 4:51 |  | capo: «Bel lavoro, Due. Il campo c'è ancora.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 4:55 | 0 | 0 su 6 | 100% | 0 |
| scarso | sconfitta | 4:55 | 3 | 1 su 6 | 13% | 0 |
| medio | vittoria | 5:04 | 8 | 3 su 6 | 34% | 2 |
| bravo | vittoria | 4:59 | 14 | 6 su 6 | 71% | 3 |
| asso | vittoria | 3:20 | 15 | 6 su 6 | 92% | 3 |
| abbattuto | sconfitta | 2:12 | 2 | 6 su 6 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Contatto fra i caccia e la formazione alle 06:16 circa. [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html) [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `ambiente.livello`: Tempo buono e visibilità ottima su Midway; il vento di quella mattina è [DA VERIFICARE] e qui vale zero. [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `gruppi.kate.pos[1]`: Bombardieri a circa 12.000 piedi (3.660 m). [F4](https://www.ibiblio.org/hyperwar/USMC/Midway/USMC-M-Midway-4.html) [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `giocatore.pos[1]`: I caccia americani attaccarono dall'alto, da 14.000 piedi (circa 4.300 m) in su. [F4](https://www.ibiblio.org/hyperwar/USMC/Midway/USMC-M-Midway-4.html)
- `gruppi.kate.formazione`: Bombardieri in V di V da nove; qui una sola su quattro. [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `gruppi.zero_a.accanto`: Gli Zero stavano sotto e dietro i bombardieri e salirono ripidi sui caccia. [F4](https://www.ibiblio.org/hyperwar/USMC/Midway/USMC-M-Midway-4.html)
- `gruppi.kate.pos`: Arrivo da nord-ovest: il radar dava rilevamento 320 gradi. La distanza di partenza (17,5 km invece di circa 50) è accorciata per il gioco. [F4](https://www.ibiblio.org/hyperwar/USMC/Midway/USMC-M-Midway-4.html) [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `bersagli`: Colpiti davvero: hangar idrovolanti e depositi di carburante a Sand, centrale elettrica, mensa e posto di comando a Eastern. Le posizioni esatte sono [DA VERIFICARE]. [F4](https://www.ibiblio.org/hyperwar/USMC/Midway/USMC-M-Midway-4.html)
- `punti.uscita`: Gli attaccanti si allontanarono verso i 300 gradi. [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)

**Inventato per il gioco:**

- Il giocatore è un sottotenente immaginario, gregario in più nella squadriglia
- Si vola l'F4F anche se la maggior parte del reparto volava l'F2A
- I danni alla base nel gioco dipendono da quanti bombardieri passano; la storia vera è nel debriefing
