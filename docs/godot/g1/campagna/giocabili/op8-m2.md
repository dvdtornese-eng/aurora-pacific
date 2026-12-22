# op8-m2 · Il giorno del tiro al bersaglio

*THE LONG MORNING. A ovest delle Marianne, 19 giugno 1944. Metà mattina.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op08.md).

**Non far passare bombardieri e siluranti fino alla flotta.** Scegliere tra attaccanti alti e bassi, e affidare l'altro gruppo ai gregari con un ordine.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | nave_1 | Da poppa, un po' in alto: la portaerei che scappa dal nemico per avere il vento in faccia, la scia larga e bianca, un cacciatorpediniere più avanti. Suono: il vento sul ponte, una sirena lontana, poi la voce veloce del controllo. |
| 3.4-6.3 | gregario_2 | Il Tre: tettuccio chiuso, immobile, il suo gregario dietro. Dietro di lui solo cielo. Suono: un motore grosso e regolare, un respiro lento nella maschera. |
| 6.3-9.8 | nemico_1 | Sotto la pancia di uno Zero che gira in tondo con gli altri: la bomba appesa, le ali che oscillano, chi sbanda e chi rientra in fila. Si capisce che non sono abituati. Suono: tanti motori leggeri, fuori tempo fra loro. |
| 9.8-11.8 | giocatore | Il giocatore di profilo: si volta a contare i suoi, uno a destra e due a sinistra. Oggi tocca a lui. Suono: il motore vicino. |
| 11.8-15.0 | giocatore | Dietro al giocatore: davanti al muso, piccolo, un anello di punti scuri che gira. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | -7000, 600 | 5900 | 264 | 115 | il giocatore |
| due | 1 f6f | -40, +48, +4 da giocatore |  |  |  | segui giocatore |
| tre | 2 f6f | -80, -130, +15 da giocatore |  |  |  | segui giocatore |
| essex | 3 f6f | -7600, -2400 | 6300 | 255 | 115 | attacca scorta |
| bombe | 5 a6m | -12500, 100 | 5500 | 90 | 92 | pattuglia raduno |
| scorta | 3 a6m | -13800, 1200 | 6000 | 0 | 92 | scorta bombe |
| judy | 4 d4y | -15600, 3300 | 4600 | 80 | 106 | picchiata enterprise |
| alti | 2 a6m | -250, 0, +350 da judy |  | 80 | 106 | scorta judy |
| jill | 4 b6n | -14200, -3900 | 1200 | 104 | 98 | silura enterprise |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| enterprise | portaerei | 0, 0 | 101 | 22 |
| nordest | cacciatorpediniere | 1500, -1000 | 101 | 22 |
| sudest | cacciatorpediniere | 1000, 1600 | 101 | 22 |
| nordovest | cacciatorpediniere | -1100, -1500 | 101 | 22 |
| sudovest | cacciatorpediniere | -1600, 1000 | 101 | 22 |

Finché manca il modello giusto: `b6n` usa `b5n`, `d4y` usa `b5n`, `enterprise` usa `yorktown`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: flotta |  |
| 0:00 |  | controllo: «Falco Uno, rotta due sei cinque, quota cinquemilacinque. Nemici. Tanti. Proprio tanti.» |
| 0:08 |  | due: «È la prima volta che comandi tu, Uno. Io dove mi metto?» |
| 0:15 |  | tre: «Guardateli. Girano in tondo. Qualcuno sta cercando di metterli in fila.» |
| 0:22 |  | tre: «Le bombe le hanno quelli in basso. Gli altri servono a tenerci occupati.» |
| 0:35 | comincia la fase prima_ondata |  |
| 0:35 |  | due: «Ci hanno visti! Puntano le navi, tutti quanti!» |
| 0:46 | cade bombe (giocatore) |  |
| 0:46 |  | due: «Brucia! Non ha nemmeno virato! Perché non ha virato?» |
| 1:02 |  | tre: «Nel quarantadue ne avresti già avuto uno in coda. Continua così.» |
| 1:05 | cade scorta (tre) |  |
| 1:10 | cade scorta (essex) |  |
| 1:18 | cade bombe (giocatore) |  |
| 1:27 |  | controllo: «Ho ancora delle bombe che mi vengono addosso, Uno. Più di un aereo.» |
| 1:50 | cade bombe (giocatore) |  |
| 1:53 |  | controllo: «Nuova ondata, due sei zero, più grossa della prima! Lasciate stare i dispersi!» |
| 1:53 | comincia la fase seconda_ondata |  |
| 1:53 | entra judy |  |
| 1:53 | entra alti |  |
| 1:53 | entra jill |  |
| 1:53 | punto di ripresa |  |
| 2:01 |  | due: «Sono due gruppi! I Judy lassù in alto, e i Jill a pelo d'acqua!» |
| 2:12 |  | controllo: «A tutte le navi, fuoco. Caccia, restate fuori dagli scoppi.» |
| 2:17 |  | tre: «Tutti e due non possiamo. Punta il muso sui nostri e dai l'ordine.» |
| 2:21 | ordina MY TARGET jill |  |
| 2:23 |  | tre: «Sono nostri. Non voltarti a guardare, Uno. Vai.» |
| 2:44 |  | due: «Il Judy non c'è più! Niente corazza, niente! Si è aperto in due!» |
| 2:44 | cade judy (giocatore) |  |
| 2:49 |  | controllo: «Non deviano, Uno. Non ce n'è uno che devii.» |
| 3:01 |  | tre: «Uno in meno da questa parte. Tu pensa ai tuoi.» |
| 3:01 | cade jill (tre) |  |
| 3:16 | cade judy (giocatore) |  |
| 3:21 | cade jill (tre) |  |
| 3:21 | cade jill (tre) |  |
| 3:25 |  | tre: «Conta i colpi, Uno. Loro sono più di noi.» |
| 3:40 |  | controllo: «Ci hanno colpiti! Ponte di volo, a poppa! Teneteli lontani!» |
| 3:41 | nave colpita enterprise (bombe) |  |
| 3:43 | nuovo obiettivo: varco |  |
| 3:45 |  | controllo: «Jill a pelo d'acqua, sei chilometri! Sono passati! Uno, torna indietro!» |
| 3:48 | cade judy (giocatore) |  |
| 4:03 |  | controllo: «C'è ancora qualcuno. Due minuti alle navi, non di più.» |
| 4:20 | cade judy (giocatore) |  |
| 4:46 |  | controllo: «Siluri in acqua! Timone tutto a dritta!» |
| 4:47 | obiettivo fallito: varco |  |
| 4:50 |  | controllo: «Falchi, tornate sopra le navi. Non inseguiteli fino a casa.» |
| 5:11 |  | controllo: «Corrono ancora, tutti quanti. Tenetevi a qualcosa.» |
| 5:30 |  | controllo: «È scoppiato nella nostra scia. Ho il caffè sul soffitto.» |
| 5:32 | obiettivo riuscito: flotta |  |
| 5:32 | esito: vittoria |  |
| 5:32 | comincia la fase cessato_allarme |  |
| 5:35 |  | controllo: «Lo schermo è vuoto. Dalle sette di stamattina, la prima volta. È vuoto.» |
| 5:40 |  | due: «Ho smesso di contarli! Era come sparare ai tacchini, a casa!» |
| 5:45 |  | tre: «Non sapevano nemmeno virare, ragazzo. Quelli del quarantadue dove sono finiti?» |
| 5:52 |  | due: «Non lo so, Tre.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:33 | 0 | 100% | 0 |
| medio | vittoria | 5:55 | 7 | 71% | 2 |
| bravo | vittoria | 4:04 | 9 | 87% | 3 |
| asso | vittoria | 3:31 | 11 | 97% | 3 |
| senza_ordine | vittoria | 5:00 | 11 | 72% | 3 |
| richiamato | vittoria | 4:07 | 11 | 82% | 3 |
| dietro_agli_zero | vittoria | 5:57 | 9 | 60% | 2 |
| abbattuto | sconfitta | 2:59 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 19 giugno 1944: il radar vede la prima ondata poco prima delle 10 a circa 150 miglia; i caccia la incontrano verso le 10:30, la seconda fra le 11:07 e le 11:40. Qui sono compresse in pochi minuti. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F16](https://www.cv6.us/history/1944/marianas) [F17](https://warhistory.org/article/hellcats-apogee-i)
- `giocatore.rotta`: I caccia della Enterprise e dell'Essex furono mandati a ovest, fra 250 e 270 gradi. [F16](https://www.cv6.us/history/1944/marianas) [F17](https://warhistory.org/article/hellcats-apogee-i)
- `navi.enterprise.rotta`: Alle 10:23 la Task Force 58 volta nel vento, verso est e un po' a sud, a 22 nodi. [F16](https://www.cv6.us/history/1944/marianas)
- `navi.enterprise`: La Enterprise era nel gruppo 58.3 con Lexington, Princeton e San Jacinto e tredici cacciatorpediniere. Qui quattro, in posti scelti per il gioco e senza nome. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F16](https://www.cv6.us/history/1944/marianas)
- `gruppi.bombe`: La prima ondata aveva 69 aerei, in gran parte Zero con una bomba, e girò in tondo per riordinarsi prima di attaccare. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F17](https://warhistory.org/article/hellcats-apogee-i)
- `gruppi.bombe.pos[1]`: La prima ondata fu incontrata fra 18.000 e 20.000 piedi (5.500-6.100 m). [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F17](https://warhistory.org/article/hellcats-apogee-i)
- `gruppi.bombe.esperienza`: La formazione era disordinata e pochi piloti avevano esperienza. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F16](https://www.cv6.us/history/1944/marianas)
- `gruppi.essex`: Furono gli Hellcat dell'Essex a incontrare per primi tutte e due le ondate; nella seconda metà prese i Judy e metà la scorta di Zero. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F17](https://warhistory.org/article/hellcats-apogee-i)
- `gruppi.judy`: Seconda ondata: i Judy volavano più in alto dei Jill. Ne persero 42 su 53 i primi, 23 su 27 i secondi. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F17](https://warhistory.org/article/hellcats-apogee-i)
- `gruppi.jill`: Alcuni Judy e Jill arrivarono fino alla Enterprise e alla Princeton. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html)
- `inneschi.a_chi`: Chi si legava con gli Zero perdeva i bombardieri, chi inseguiva i bombardieri perdeva i siluranti: lo racconta un pilota della Enterprise. [F16](https://www.cv6.us/history/1944/marianas)
- `inneschi.nella_scia`: Un Jill lanciò contro la Enterprise e il siluro scoppiò nella sua scia; una bomba cadde vicino alla poppa. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html)
- `contraerea`: Le navi facevano un ombrello di scoppi e i caccia avevano l'ordine di restarne fuori. [F16](https://www.cv6.us/history/1944/marianas)

**Inventato per il gioco:**

- La sezione del giocatore e le chiamate di rotta
- Le ondate sono compresse in pochi minuti e ridotte di numero
