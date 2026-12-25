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
| amico | 1 sbd | 4300, -5200 | 420 | 218 | 66 | rotta |
| affamato | 1 sbd | 6200, -2600 | 430 | 265 | 70 | rotta |
| idro | 1 g4m | 9600, -4600 | 580 | 265 | 75 | rotta |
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
| 0:09 |  | io: «Nostro o loro?» |
| 0:12 |  | nave: «Un puntino è un puntino. Vai a vedere.» |
| 0:12 | comincia la fase contatto |  |
| 0:12 | nuovo obiettivo: amico |  |
| 0:34 |  | due: «Lo vedo! Basso, un motore! Un bel bersaglio. Sparo?» |
| 0:39 |  | io: «Non spara nessuno. Mi metto accanto a lui.» |
| 0:46 | riconosciuto amico |  |
| 0:46 | fa un segno (ali): amico |  |
| 0:46 | obiettivo riuscito: amico |  |
| 0:46 |  | io: «Stella sull'ala! È dei nostri! Giù le dita dal grilletto!» |
| 0:52 |  | due: «Non ha più l'antenna. Ecco perché non parlava.» |
| 0:57 |  | io: «Ci saluta. Non sa niente.» |
| 1:02 | comincia la fase secondo |  |
| 1:02 | punto di ripresa |  |
| 1:02 | entra idro |  |
| 1:02 | entra affamato |  |
| 1:02 |  | nave: «Altri due puntini, a est, vicini fra loro.» |
| 1:07 |  | nave: «Uno dice che è un ricognitore e vuole il pranzo. L'altro non dice una parola.» |
| 1:14 |  | nave: «Vieni a sinistra. Ancora. Ce l'hai a sinistra.» |
| 1:19 |  | nave: «È sparito dallo schermo. No, eccolo. Gioca con la pioggia.» |
| 1:46 |  | due: «Andiamo, o gli mandiamo una cartolina?» |
| 1:47 | riconosciuto affamato |  |
| 1:47 | fa un segno (ali): affamato |  |
| 1:51 |  | io: «Quello piccolo è nostro, muove le ali. Quello grosso dov'è?» |
| 1:57 |  | nave: «Due miglia. Ormai dovresti vederlo.» |
| 2:06 |  | io: «Grosso. Grosso davvero. E tondi rossi sulle ali. Questo non è dei nostri.» |
| 2:06 | entra osservatori |  |
| 2:06 | riconosciuto idro |  |
| 2:06 | riconosciuto affamato |  |
| 2:06 | comincia la fase attacco |  |
| 2:06 | nuovo obiettivo: idro |  |
| 2:12 |  | nave: «Allora ci sta contando. Buttalo giù prima che si metta a parlare!» |
| 2:17 |  | due: «Ha un cannone in coda! Non stargli dietro!» |
| 2:25 |  | due: «Va giù! Va giù a pezzi!» |
| 2:25 | cade idro (giocatore) |  |
| 2:25 | comincia la fase giu |  |
| 2:31 |  | nave: «Vi abbiamo messi sugli altoparlanti. Tutta la nave sta urlando.» |
| 2:37 |  | io: «Bene. Che cos'altro c'è sullo schermo?» |
| 2:41 |  | nave: «Dieci puntini, da nord. I nostri ricognitori, spero. Vai a vedere.» |
| 2:42 | obiettivo riuscito: idro |  |
| 2:42 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:30 | 0 | 100% | 0 |
| scarso | vittoria | 3:51 | 1 | 93% | 1 |
| medio | vittoria | 2:49 | 1 | 96% | 3 |
| bravo | vittoria | 2:18 | 1 | 99% | 3 |
| spettatore | sconfitta | 3:52 | 0 | 64% | 0 |
| abbattuto | sconfitta | 2:03 | 1 | 0% | 0 |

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
