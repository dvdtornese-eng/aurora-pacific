# op2-g2 · La scorta del mattino

*MORNING ESCORT. Mar dei Coralli, 8 maggio 1942. Verso le 11:10.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Porta al lancio almeno tre aerosiluranti.** Farsi inseguire: colpire una volta chi attacca gli aerosiluranti, tirarselo dietro, poi tornare subito dai propri.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | gregario_1 | Il ricognitore, da solo davanti a tutti; dietro, sfocati, gli altri. Suono: un motore solo, vento. |
| 3.6-6.8 | gregario_2 | Da sotto un aerosilurante: il siluro lungo appeso alla pancia. Suono: motori pesanti, all'unisono. |
| 6.8-9.6 | gregario_2 | Tutta la formazione da dietro e dall'alto: sei aerosiluranti, i caccia ai lati, il ricognitore in testa. Suono: molti motori lontani. |
| 9.6-12.2 | giocatore | Chi vola, da vicino, dietro il tettuccio: guarda verso gli aerosiluranti. Suono: il motore attutito e il respiro. |
| 12.2-15.0 | giocatore | Dalla coda del giocatore la camera si ferma dove comincia il gioco: i siluranti davanti a sinistra. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | 6074, -12447 | 2200 | 200 | 92 | il giocatore |
| guida | 1 b5n | 6134, -11733 | 2065 | 200 | 92 | rotta |
| kate1 | 3 b5n | 6288, -12156 | 2050 | 200 | 92 | rotta |
| kate2 | 3 b5n | 6573, -12180 | 2075 | 200 | 92 | segui kate1 |
| capo | 2 a6m | 6842, -12188 | 2230 | 200 | 92 | scorta kate2 |
| alti | 2 f4f | 2827, -9665 | 3000 | 80 | 115 | segui kate2 |
| bassi | 3 sbd | 2300, -3700 | 620 | 30 | 95 | segui kate1 |
| altri_bassi | 2 sbd | 7400, -2600 | 650 | 320 | 95 | segui kate2 |
| stretti | 2 sbd | 400, -2600 | 1000 | 80 | 105 | segui kate1 |
| inseguitori | 2 f4f | -5200, -3800 | 1300 | 80 | 110 | segui kate1 |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| lexington | portaerei | 0, 0 | 125 | 25 |
| yorktown | portaerei | -3240, 2010 | 125 | 25 |
| minneapolis | incrociatore | 1700, -155 | 125 | 25 |
| neworleans | incrociatore | 435, 1650 | 125 | 25 |
| phelps | cacciatorpediniere | 1720, 1205 | 125 | 25 |
| morris | cacciatorpediniere | -1230, -860 | 125 | 25 |

Finché manca il modello giusto: `f4f` usa `f6f`, `lexington` usa `yorktown`, `minneapolis` usa `fletcher`, `neworleans` usa `fletcher`, `phelps` usa `fletcher`, `morris` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: scorta |  |
| 0:01 |  | io: «Davanti a noi c'è il ricognitore che li ha trovati. Stava tornando a casa.» |
| 0:08 |  | io: «È tornato indietro per farci strada. Adesso la benzina non gli basta più.» |
| 0:16 |  | io: «Batte le ali. Da qui la strada la sappiamo.» |
| 0:16 | fa un segno (ali): guida |  |
| 0:21 | entra alti |  |
| 0:22 | nuovo obiettivo: alto |  |
| 0:22 |  | io: «Due caccia, in alto a destra. Scendono sui nostri.» |
| 0:29 |  | io: «Un colpo basta. Basta che guardino me.» |
| 0:37 | cade alti (giocatore) |  |
| 0:37 | obiettivo riuscito: alto |  |
| 0:37 |  | io: «Ecco. Adesso vogliono me.» |
| 0:49 |  | io: «Le scie. Due portaerei, e intorno tutte le altre.» |
| 0:53 |  | io: «Adesso basta. I nostri sono già lontani. Torna.» |
| 1:07 | comincia la fase pattuglia_bassa |  |
| 1:07 | punto di ripresa |  |
| 1:07 | entra bassi |  |
| 1:07 | entra altri_bassi |  |
| 1:07 |  | io: «Si dividono. Tre vanno dritti alla nave, e quelli sono miei.» |
| 1:14 |  | io: «In basso: bombardieri. Li usano come caccia, e aspettano noi.» |
| 1:21 |  | io: «Sono in coda ai nostri. Se non scendo, li prendono uno alla volta.» |
| 1:34 |  | io: «Si girano contro di me. Questi non scappano.» |
| 1:34 | cade bassi (giocatore) |  |
| 1:42 | entra stretti |  |
| 1:43 |  | io: «Non restare qui a girare. Torna dai nostri.» |
| 1:45 | comincia la fase ultimo_tratto |  |
| 1:46 | cade kate2 (copione) |  |
| 1:48 |  | io: «Altri due, dall'alto. E le navi hanno cominciato a sparare.» |
| 1:52 |  | io: «Dall'altra parte cade uno di quelli del capo. Gliene restano due.» |
| 1:58 | comincia la fase ultimi_secondi |  |
| 2:01 |  | io: «Anche questi. Ancora pochi secondi. Dritti, dritti.» |
| 2:01 | cade stretti (giocatore) |  |
| 2:21 |  | io: «Hanno lanciato! Adesso possono virare.» |
| 2:21 | comincia la fase siluri |  |
| 2:21 | punto di ripresa |  |
| 2:26 |  | io: «Sopra le navi non posso seguirli. Li aspetto dall'altra parte.» |
| 2:42 | entra inseguitori |  |
| 2:45 |  | io: «Escono bassi, e hanno due caccia dietro.» |
| 2:45 | comincia la fase ritorno |  |
| 2:45 | nuovo obiettivo: ritorno |  |
| 2:55 |  | io: «E i nostri bombardieri, dall'alto. Due lampi sul ponte.» |
| 2:56 | nave colpita lexington (copione) |  |
| 2:56 | nave colpita lexington (copione) |  |
| 3:04 |  | io: «Lasciateli stare. Guardate me.» |
| 3:04 | obiettivo riuscito: ritorno |  |
| 3:07 | nave colpita lexington (kate1) |  |
| 3:07 | nave colpita lexington (kate1) |  |
| 3:07 |  | io: «Una colonna d'acqua, più alta della nave.» |
| 3:10 | cade inseguitori (giocatore) |  |
| 3:30 |  | io: «Dietro non c'è più nessuno. Li conto: sono meno di stamattina.» |
| 3:30 | cade inseguitori (giocatore) |  |
| 3:30 | comincia la fase casa |  |
| 3:31 | obiettivo riuscito: scorta |  |
| 3:31 | esito: vittoria |  |
| 3:38 |  | io: «Cerco il ricognitore. Il cielo è vuoto.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:02 | 0 | 100% | 0 |
| scarso | vittoria | 4:10 | 1 | 36% | 2 |
| medio | vittoria | 3:46 | 5 | 57% | 3 |
| bravo | vittoria | 3:34 | 6 | 74% | 3 |
| duellante | sconfitta | 2:30 | 0 | 78% | 0 |
| abbattuto | sconfitta | 1:52 | 2 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: I giapponesi lasciarono la formazione di crociera e scelsero i bersagli alle 11:09; i siluri presero la Lexington alle 11:20 e 11:21. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F26](https://pacificeagles.net/coral-sea-attack-task-force-17)
- `gruppi.guida`: Il ricognitore che aveva trovato la flotta incontrò la formazione in volo e tornò indietro per guidarla, sapendo di non avere benzina per rientrare. Qui resta con loro fin quasi in vista delle navi. [F26](https://pacificeagles.net/coral-sea-attack-task-force-17) [F28](https://warfarehistorynetwork.com/article/the-battle-of-the-coral-sea/)
- `gruppi.kate1`: Diciotto aerosiluranti: quattordici contro la Lexington, quattro contro la Yorktown. Quelli sulla Lexington si divisero in due gruppi, uno per lato della prua. Qui sono sei. [F26](https://pacificeagles.net/coral-sea-attack-task-force-17)
- `gruppi.alti`: Un Wildcat vide gli aerosiluranti dall'alto, ne incendiò uno e fu attaccato da tre Zero. [F26](https://pacificeagles.net/coral-sea-attack-task-force-17)
- `gruppi.bassi`: Otto SBD della Yorktown facevano la pattuglia bassa contro i siluranti. Gli Zero li attaccarono: quattro perduti. Uno girò contro di loro sparando. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F26](https://pacificeagles.net/coral-sea-attack-task-force-17)
- `gruppi.stretti`: Vicino alla nave altri SBD, più alti, presero tre aerosiluranti prima del lancio. [F26](https://pacificeagles.net/coral-sea-attack-task-force-17)
- `gruppi.inseguitori`: Al ritorno, bassi, aerosiluranti e scorta trovarono Wildcat e SBD sulla loro strada. [F26](https://pacificeagles.net/coral-sea-attack-task-force-17)
- `inneschi.dall_alto`: I bombardieri in picchiata attaccarono pochi minuti dopo i siluri: due bombe a segno sulla Lexington. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html)

**Inventato per il gioco:**

- Il giocatore è uno Zero immaginario della scorta
- Il numero di aerei è ridotto, e gli aerosiluranti cadono solo quando il giocatore tarda
- Il ricognitore resta con la formazione fin quasi in vista della flotta
- Quota di arrivo, distanze e tempi compressi; i pensieri di chi vola
