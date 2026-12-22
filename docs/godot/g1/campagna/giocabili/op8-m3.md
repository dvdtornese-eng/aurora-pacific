# op8-m3 · Dove sono le portaerei

*FIND OZAWA. Mare delle Filippine, 20 giugno 1944. Le 15:35.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op08.md).

**Trova le portaerei e copri l'Avenger finché il rapporto non arriva.** Seguire un ricognitore nemico da lontano perché ti porti a casa sua, o abbatterlo prima che parli.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Da dietro e dall'alto: un caccia solo e, sotto, due Avenger; intorno soltanto mare. Suono: tre motori, vento. |
| 3.4-6.8 | gregario_1 | Il primo Avenger di faccia: fra poco parla lui. Suono: la radio, un fruscio lungo. |
| 6.8-10.2 | giocatore | Chi vola: guarda l'orizzonte, strizza gli occhi, torna a guardare. Suono: il motore vicino. |
| 10.2-15.0 | giocatore | Dietro al giocatore, verso ovest: solo mare. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | 4500, 150 | 640 | 270 | 95 | il giocatore |
| capo | 1 tbf | -230, -55, -30 da giocatore |  |  | 92 | segui giocatore |
| due | 1 tbf | -300, +55, -40 da giocatore |  |  | 92 | segui giocatore |
| kate | 1 b5n | 300, 650 | 430 | 270 | 74 | pattuglia sulla_petroliera |
| a1 | 1 a6m | -5600, -7300 | 1100 | 150 | 112 | attacca capo |
| a2 | 1 a6m | -5900, -7100 | 1150 | 150 | 112 | attacca giocatore |
| b1 | 1 a6m | -7600, -1500 | 1700 | 110 | 112 | attacca capo |
| b2 | 1 a6m | -7800, -1900 | 1750 | 110 | 112 | attacca giocatore |
| c1 | 1 a6m | -2600, -9000 | 1900 | 180 | 112 | attacca capo |
| c2 | 1 a6m | -2900, -8800 | 1950 | 180 | 112 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| cisterna | petroliera | 300, 0 | 315 | 12 |
| guardia | cacciatorpediniere | -250, 750 | 315 | 12 |
| zuikaku | portaerei | -4900, -5500 | 270 | 20 |
| haguro | incrociatore | -5900, -4600 | 270 | 20 |
| scorta_est | cacciatorpediniere | -3700, -5000 | 270 | 20 |
| scorta_nord | cacciatorpediniere | -5300, -6800 | 270 | 20 |
| junyo | portaerei | -6500, -3200 | 270 | 20 |
| hiyo | portaerei | -7700, -5200 | 270 | 20 |
| nagato | corazzata | -7300, -4100 | 270 | 20 |
| scorta_sud | cacciatorpediniere | -6000, -2100 | 270 | 20 |

Finché manca il modello giusto: `genyomaru` usa `petroliera`, `zuikaku` usa `shokaku`, `junyo` usa `hiryu`, `hiyo` usa `hiryu`, `nagato` usa `haruna`, `haguro` usa `mogami`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase ricerca |  |
| 0:00 | nuovo obiettivo: rapporto |  |
| 0:01 |  | capo: «Due ore di mare. Neanche una cassa che galleggia.» |
| 0:06 |  | marconista: «Altri dieci minuti su questa rotta, poi si torna.» |
| 0:12 |  | io: «Un'increspatura sull'orizzonte. L'ho fissata un po', per essere sicuro.» |
| 0:18 | comincia la fase ricognitore |  |
| 0:18 | riconosciuto kate |  |
| 0:18 |  | capo: «È una petroliera! E c'è un aereo che le gira sopra!» |
| 0:24 |  | marconista: «Un Kate. Una petroliera quaggiù aspetta qualcuno che ha sete.» |
| 0:29 |  | capo: «Se ne va. Lui sa dov'è casa.» |
| 0:35 | nuovo obiettivo: ricognitore |  |
| 0:35 |  | io: «Se lo abbatto, non parla. Se lo seguo, mi porta da loro.» |
| 1:22 |  | capo: «Là! Una scia in tondo! È una portaerei che vira!» |
| 1:22 | comincia la fase flotta |  |
| 1:22 | punto di ripresa |  |
| 1:22 | riconosciuto zuikaku |  |
| 1:22 | riconosciuto haguro |  |
| 1:22 | riconosciuto scorta_est |  |
| 1:22 | riconosciuto scorta_nord |  |
| 1:22 | riconosciuto junyo |  |
| 1:22 | riconosciuto hiyo |  |
| 1:22 | riconosciuto nagato |  |
| 1:22 | riconosciuto scorta_sud |  |
| 1:23 | obiettivo riuscito: ricognitore |  |
| 1:26 |  | io: «Ci ha portati fino a casa. Non si è mai voltato.» |
| 1:31 |  | marconista: «Una.» |
| 1:33 |  | capo: «Noi giriamo qui fuori. Aiutaci a contarle, servono tutte.» |
| 1:37 | entra a1 |  |
| 1:37 | entra a2 |  |
| 1:38 |  | marconista: «Due. Ce n'è un'altra più a sinistra.» |
| 1:41 |  | marconista: «Tre. Mi trema la mano, e devo scrivere.» |
| 1:45 | comincia la fase rapporto |  |
| 1:46 |  | marconista: «Enterprise, qui la squadra di ricerca. Flotta nemica avvistata.» |
| 1:51 |  | capo: «Zero! Salgono dalle navi!» |
| 1:51 | comincia la fase duello |  |
| 1:54 |  | marconista: «Uno cinque, zero zero nord. Uno tre cinque, due cinque est.» |
| 2:00 |  | marconista: «Rotta due sette zero. Velocità venti.» |
| 2:04 | cade a1 (giocatore) |  |
| 2:04 |  | capo: «Brucia! Avanti così!» |
| 2:07 |  | nave: «...flotta... dove? Ripetete... non si capisce...» |
| 2:07 | entra b1 |  |
| 2:07 | entra b2 |  |
| 2:14 |  | capo: «Siamo bassi, ci sentono a metà. Salgo. Stammi vicino.» |
| 2:18 | cade a2 (giocatore) |  |
| 2:23 |  | capo: «Altri due! Da sinistra, in alto!» |
| 2:28 |  | capo: «Mille metri. È un camion, non un aereo. Dammi tempo.» |
| 2:32 | cade b1 (giocatore) |  |
| 2:36 |  | marconista: «Ripeto. Uno cinque, zero zero nord. Uno tre cinque, due cinque est.» |
| 2:44 |  | marconista: «Due sette zero. Venti nodi. Ditemi che l'avete scritto.» |
| 2:46 | cade b2 (giocatore) |  |
| 2:50 |  | nave: «Ricevuto. La posizione c'è. Venite via.» |
| 2:50 | entra c1 |  |
| 2:50 | entra c2 |  |
| 2:50 | obiettivo riuscito: rapporto |  |
| 2:56 |  | marconista: «No. No, aspetta. Ho letto male la carta. Sono sessanta miglia più a ovest.» |
| 3:04 |  | capo: «Mi serve ancora mezzo minuto quassù. Se li tieni lontani, resto.» |
| 3:04 | nuovo obiettivo: correzione |  |
| 3:13 |  | marconista: «Correggo. Correggo. Non uno tre cinque.» |
| 3:20 |  | capo: «Altri due, dietro! Non finiscono più!» |
| 3:24 |  | marconista: «Sessanta miglia più a ovest. Sei zero. Più a ovest.» |
| 3:26 | obiettivo riuscito: correzione |  |
| 3:28 |  | nave: «Sessanta miglia più a ovest. ...Ricevuto.» |
| 3:33 |  | capo: «Tutti nelle nuvole. E poi dritti a casa.» |
| 3:33 | comincia la fase casa |  |
| 4:13 |  | capo: «Non li vedo più. Mi sa che erano gli ultimi.» |
| 4:19 |  | nave: «A tutti i piloti. Agli aerei.» |
| 4:25 |  | io: «Sono quasi le quattro. Torneranno col buio. Ho rifatto il conto due volte.» |
| 4:25 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:50 | 0 | 100% | 0 |
| guarda | sconfitta | 5:00 | 0 | 100% | 0 |
| medio | vittoria | 4:32 | 4 | 100% | 3 |
| bravo | vittoria | 4:45 | 5 | 100% | 3 |
| asso | vittoria | 3:50 | 5 | 100% | 2 |
| abbattuto | sconfitta | 2:37 | 5 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: Alle 15:39 del 20 giugno 1944 due Avenger e un Hellcat della Enterprise avvistarono le portaerei giapponesi. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html)
- `navi.zuikaku`: Dal secondo gruppo di ricerca si vide una portaerei che virava e lasciava una scia in tondo. [F21](https://warfarehistorynetwork.com/article/the-turkey-shoot/)
- `ambiente.lat`: La posizione trasmessa alle 15:42 fu 15° 00' nord, 135° 25' est. [F16](https://www.cv6.us/history/1944/marianas)
- `inneschi.sbagliato`: La flotta era circa 60 miglia più a ovest di quanto diceva il primo rapporto, confuso e ripetuto male. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html)

**Inventato per il gioco:**

- Chi vola, le parole alla radio, la petroliera e il Kate che fanno da guida: quel giorno le petroliere erano una trentina di miglia a est delle portaerei
- Gli Zero contro la squadra di ricerca: le fonti lette non ne parlano
- Che lo sbaglio di sessanta miglia sia del marconista e che la correzione parta subito
- Le distanze fra i gruppi di navi, molto accorciate
