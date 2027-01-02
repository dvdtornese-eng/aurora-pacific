# op2-s2 · L'occhio sopra la flotta

*SNOOPER PATROL. Sopra la Yorktown, Mar dei Coralli, 7 maggio 1942. Ore 10:44.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Abbatti l'idrovolante prima che se ne vada.** Mettersi accanto a un contatto senza nome e riconoscerlo prima di sparare, mentre il compagno ha fretta.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | La portaerei da sola, quasi vuota, con la pioggia dietro. Suono: vento sul ponte, un altoparlante lontano. |
| 3.8-7.2 | gregario_1 | Il Due, giovane, che non sta fermo sul posto. Suono: motore, una voce che canticchia. |
| 7.2-10.4 | giocatore | Il pilota guarda in basso, verso le nuvole. Suono: il motore da vicino. |
| 10.4-14.0 | giocatore | Dietro al giocatore: una tenda di pioggia davanti, e dentro qualcosa che si muove. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -900, 1200 | 600 | 60 | 95 | il giocatore |
| osservatori | 2 b5n | -2600, -7600 | 650 | 130 | 72 | rotta |
| due | 1 f4f | +55, +40, +6 da giocatore |  |  |  | segui giocatore |
| amico | 1 sbd | 150, -2700 | 400 | 165 | 66 | rotta |
| affamato | 1 sbd | 3400, -2700 | 430 | 265 | 70 | rotta |
| idro | 1 g4m | 4000, -3900 | 580 | 265 | 75 | rotta |
| ombrello | 2 f4f | -2200, -1400 | 1700 | 70 | 95 | pattuglia yorktown |
| ombrello_2 | 2 f4f | 400, 2800 | 2100 | 250 | 95 | pattuglia lexington |
| rientrati | 3 sbd | -3000, -600 | 320 | 90 | 66 | pattuglia yorktown |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| yorktown | portaerei | 0, 0 | 25 | 20 |
| lexington | portaerei | -1900, 900 | 25 | 20 |
| portland | incrociatore | 1100, -700 | 25 | 20 |
| morris | cacciatorpediniere | -700, -1300 | 25 | 20 |
| chester | incrociatore | -2800, -300 | 25 | 20 |
| russell | cacciatorpediniere | 700, 1500 | 25 | 20 |
| hammann | cacciatorpediniere | -2600, 2200 | 25 | 20 |
| anderson | cacciatorpediniere | 1600, 700 | 25 | 20 |

Finché manca il modello giusto: `portland` usa `northampton`, `morris` usa `sims`, `chester` usa `northampton`, `russell` usa `sims`, `hammann` usa `sims`, `anderson` usa `sims`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase pattuglia |  |
| 0:02 |  | nave: «Caccia, un contatto. Nord-est, quattro miglia, viene verso di noi. Non parla.» |
| 0:07 |  | io: «Nostro o loro?» |
| 0:09 | comincia la fase contatto |  |
| 0:09 | nuovo obiettivo: amico |  |
| 0:09 |  | nave: «Un puntino è un puntino. Vai a vedere.» |
| 0:13 |  | nave: «Vieni a sinistra. Ancora. Ce l'hai a sinistra.» |
| 0:16 |  | due: «Lo vedo! Basso, un motore! Un bel bersaglio. Sparo?» |
| 0:22 |  | io: «Non spara nessuno. Mi metto accanto a lui.» |
| 0:27 | riconosciuto amico |  |
| 0:27 | fa un segno (ali): amico |  |
| 0:27 | obiettivo riuscito: amico |  |
| 0:27 |  | io: «Stella sull'ala! È dei nostri! Giù le dita dal grilletto!» |
| 0:32 |  | due: «Non ha più l'antenna. Ecco perché non parlava.» |
| 0:36 |  | io: «Ci saluta. Non sa niente.» |
| 0:36 | comincia la fase secondo |  |
| 0:36 | punto di ripresa |  |
| 0:36 | entra idro |  |
| 0:36 | entra affamato |  |
| 0:40 |  | nave: «Altri due puntini, a est, vicini fra loro.» |
| 0:44 |  | nave: «Uno dice che è un ricognitore e vuole il pranzo. L'altro non dice una parola.» |
| 0:51 |  | nave: «Vieni a sinistra. Ancora. Ce l'hai a sinistra.» |
| 0:55 |  | nave: «È sparito dallo schermo. No, eccolo. Gioca con la pioggia.» |
| 1:02 |  | nave: «Due miglia. Ormai dovresti vederlo.» |
| 1:09 | riconosciuto affamato |  |
| 1:09 | fa un segno (ali): affamato |  |
| 1:09 |  | io: «Quello piccolo è nostro, muove le ali. Quello grosso dov'è?» |
| 1:20 |  | due: «Andiamo, o gli mandiamo una cartolina?» |
| 1:25 | entra osservatori |  |
| 1:25 | riconosciuto idro |  |
| 1:25 | riconosciuto affamato |  |
| 1:25 | comincia la fase attacco |  |
| 1:25 | nuovo obiettivo: idro |  |
| 1:25 |  | io: «Grosso. Grosso davvero. E tondi rossi sulle ali. Questo non è dei nostri.» |
| 1:31 |  | nave: «Allora ci sta contando. Buttalo giù prima che si metta a parlare!» |
| 1:36 |  | due: «Ha un cannone in coda! Non stargli dietro!» |
| 1:45 |  | due: «Va giù! Va giù a pezzi!» |
| 1:45 | cade idro (giocatore) |  |
| 1:45 | comincia la fase giu |  |
| 1:51 |  | nave: «Vi abbiamo messi sugli altoparlanti. Tutta la nave sta urlando.» |
| 1:57 |  | io: «Bene. Che cos'altro c'è sullo schermo?» |
| 2:01 |  | nave: «Dieci puntini, da nord. I nostri ricognitori, spero. Vai a vedere.» |
| 2:02 | obiettivo riuscito: idro |  |
| 2:02 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:01 | 0 | 100% | 0 |
| scarso | vittoria | 3:26 | 1 | 96% | 1 |
| medio | vittoria | 2:09 | 1 | 95% | 3 |
| bravo | vittoria | 1:39 | 1 | 98% | 3 |
| spettatore | sconfitta | 3:27 | 0 | 53% | 0 |
| abbattuto | sconfitta | 1:21 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Alle 10:44 il radar della Yorktown vide un contatto a nord-est, a 41 miglia, in avvicinamento; verso le 11:00 una sezione di caccia abbatté un idrovolante Kawanishi. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F30](http://ibiblio.org/hyperwar/USN/CoralSeaAAR/CoralSeaAAR20.pdf)
- `gruppi.idro`: Le fonti non concordano su quanto fosse vicino alle navi: sei miglia, quindici o quaranta. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F18](https://www.ibiblio.org/hyperwar/USN/ships/logs/CV/CV2-Coral.html) [F30](http://ibiblio.org/hyperwar/USN/CoralSeaAAR/CoralSeaAAR20.pdf)
- `gruppi.affamato`: Verso le undici tornavano alla Yorktown i suoi dieci ricognitori. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html)
- `gruppi.amico`: I caccia della Yorktown non avevano apparecchi per farsi riconoscere dal radar, e per questo molta fatica andò sprecata. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html)
- `inneschi.sparito`: Quella mattina i caccia della Lexington, guidati verso altri contatti, non trovarono nessuno. Il giorno prima un H6K si nascose nelle nuvole e restò in contatto per circa quattro ore. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `ambiente.rovesci`: Le portaerei erano dentro un fronte: rovesci, vento da 12 a 22 nodi con raffiche fino a 30, visibilità da 10 a 15 miglia e meno di un miglio sotto la pioggia. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F30](http://ibiblio.org/hyperwar/USN/CoralSeaAAR/CoralSeaAAR20.pdf)

**Inventato per il gioco:**

- Il giocatore e il compagno sono immaginari, e così le loro parole
- Il ricognitore americano con l'antenna spezzata e quello che ha fame: quella mattina i ricognitori tornavano davvero, ma nessuna fonte racconta uno scambio
- Le distanze sono compresse: si vola a poche miglia dalle navi
