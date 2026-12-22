# op6-m4 · Armistice Day

*JOLLY ROGERS OVERHEAD. Mare delle Salomone, a sud-est di Rabaul, 11 novembre 1943. Le due meno cinque del pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op06.md).

**Tieni in azione tutte e tre le portaerei.** Coprire tre portaerei insieme mentre gli Hellcat decollano sotto attacco: si sceglie quale aiutare.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | giocatore | Tre Corsair in quota, nel sole del pomeriggio, sul mare vuoto. Suono: motori regolari, la voce della Independence. |
| 3.6-7.2 | nave_2 | Le tre portaerei nella stessa inquadratura: la Bunker Hill vicina, la Essex davanti, la Independence più in là. Suono: vento, macchine, un motore che si scalda sul ponte. |
| 7.2-10.4 | nemico_4 | I picchiatori di fronte, le ruote fisse sotto le ali, tre e poi altri tre dietro. Suono: motori diversi, più bassi. |
| 10.4-14.0 | giocatore | Dietro al giocatore. La camera si ferma dove comincia il gioco. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4u | 8213, 6839 | 3000 | 340 | 115 | il giocatore |
| capo | 1 f4u | +45, -40, +6 da giocatore |  |  |  | rotta |
| tre | 1 f4u | -35, +60, +8 da giocatore |  |  |  | segui capo |
| val_a | 3 d3a | 6746, 30 | 2700 | 160 | 85 | picchiata essex |
| val_b | 3 d3a | 4960, 680 | 2700 | 160 | 85 | picchiata bunker_hill |
| val_c | 3 d3a | 5853, 355 | 2700 | 160 | 85 | picchiata independence |
| zeri | 4 a6m | -600, +150, +500 da val_c |  | 160 | 95 | scorta val_c |
| hellcat | 1 f6f | sul ponte di bunker_hill, posto 0 |  |  | 100 | attacca val_b |
| coppia | 2 f6f | sul ponte di bunker_hill, posto 1 |  |  | 110 | attacca kate_2 |
| kate_1 | 3 b5n | 2400, 12950 | 320 | 70 | 88 | silura bunker_hill |
| kate_2 | 3 b5n | 19200, 6870 | 320 | 250 | 88 | silura bunker_hill |
| zero_bassi | 3 a6m | -300, -150, +350 da kate_1 |  | 70 | 95 | scorta kate_1 |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| essex | portaerei | 9973, 9816 | 130 | 27 |
| bunker_hill | portaerei | 7807, 9434 | 130 | 27 |
| independence | portaerei | 9221, 7749 | 130 | 27 |
| bullard | cacciatorpediniere | 10928, 6702 | 130 | 27 |
| kidd | cacciatorpediniere | 11298, 10928 | 130 | 27 |
| murray | cacciatorpediniere | 7072, 11298 | 130 | 27 |
| chauncey | cacciatorpediniere | 6702, 7072 | 130 | 27 |

Finché manca il modello giusto: `d3a` usa `b5n`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: portaerei |  |
| 0:01 |  | indip: «A tutti i caccia, qui Independence. Grossa formazione da nord-ovest, dritta su di noi.» |
| 0:05 |  | capo: «Undici novembre. Venticinque anni fa oggi dissero che era finita. Per sempre.» |
| 0:11 |  | tre: «Dovevamo essere già a casa. Io di benzina ne ho pochina. Così, per dire.» |
| 0:19 |  | capo: «Eccoli, un po' sotto di noi. Tre gruppi. Uno per portaerei.» |
| 0:25 | comincia la fase scelta |  |
| 0:25 |  | capo: «A sinistra vanno sulla Bunker Hill. In mezzo, sulla Independence. A destra, sulla Essex.» |
| 0:28 | comincia la fase prima_ondata |  |
| 0:28 | nuovo obiettivo: salva_b |  |
| 0:30 |  | capo: «Due, scegline uno e buttati. Agli altri due diamo fastidio noi.» |
| 0:36 |  | bunker: «Quel Corsair è per noi? Bunker Hill a Corsair: grazie. E adesso muoviti.» |
| 0:37 | cade val_b (giocatore) |  |
| 0:41 |  | tre: «Uno giù, Due! Quella bomba non va da nessuna parte!» |
| 0:45 |  | capo: «Zero, dall'alto! Non girarci insieme! Resta sui bombardieri!» |
| 0:52 |  | essex: «A tutte le navi, aprite il fuoco. Corsair, gli scoppi sono nostri. Occhio alla testa.» |
| 0:57 | cade val_b (giocatore) |  |
| 0:57 | entra hellcat |  |
| 0:57 |  | bunker: «Abbiamo ancora un Hellcat sul ponte! Fatelo partire! Via, via, via!» |
| 1:17 |  | bunker: «Erano tutti e tre! Il ponte è libero, Corsair. Ti dobbiamo un favore.» |
| 1:17 | cade val_b (giocatore) |  |
| 1:17 | obiettivo riuscito: salva_b |  |
| 1:24 |  | capo: «Bravo, Due. Adesso dacci una mano. Ne arrivano ancora.» |
| 1:34 |  | bunker: «Si buttano! Timone tutto a dritta! Tutti giù!» |
| 2:03 |  | indip: «Vicina. Molto vicina. Siamo ancora qui.» |
| 2:32 |  | essex: «Vicina. È saltata tutta la nave. Stiamo bene.» |
| 2:43 | comincia la fase tregua |  |
| 2:47 |  | capo: «Due, ho il serbatoio vuoto. Io vado. Finché non trovo un ponte, sono tue.» |
| 2:52 | comincia la fase seconda_ondata |  |
| 2:52 | entra kate_1 |  |
| 2:52 | entra kate_2 |  |
| 2:52 | entra zero_bassi |  |
| 2:52 | punto di ripresa |  |
| 2:55 |  | bunker: «Due Hellcat in partenza dal nostro ponte, Corsair. Sono tutti per te.» |
| 2:55 | entra coppia |  |
| 3:03 |  | bunker: «Aerosiluranti! A ovest, a filo d'acqua! Sono già vicini!» |
| 3:03 | nuovo obiettivo: siluranti |  |
| 3:16 |  | tre: «Altri tre, dall'altra parte! A est! La vogliono prendere in mezzo!» |
| 3:23 |  | tre: «È finito in acqua! Continua, Due, resta basso!» |
| 3:23 | cade kate_1 (giocatore) |  |
| 3:43 | cade kate_1 (giocatore) |  |
| 3:52 |  | bunker: «Hanno passato i cacciatorpediniere! Corsair, sono dentro!» |
| 4:03 |  | bunker: «Da quel lato è libero! Adesso possiamo virare verso gli altri! Tenetevi!» |
| 4:03 | cade kate_1 (giocatore) |  |
| 4:25 | cade kate_2 (giocatore) |  |
| 4:25 | obiettivo riuscito: siluranti |  |
| 4:33 |  | bunker: «Siluro in acqua! Girate la nave! Giratela!» |
| 4:33 | comincia la fase scie_in_acqua |  |
| 4:42 |  | bunker: «Vedo la scia. Dritta come un righello. Continua a girare, bella.» |
| 4:53 |  | bunker: «Passa… passa dietro la poppa…» |
| 5:18 | obiettivo riuscito: portaerei |  |
| 5:18 | esito: vittoria |  |
| 5:18 | comincia la fase cessato_allarme |  |
| 5:19 |  | bunker: «Bunker Hill a Corsair. Quanta benzina hai? … Allora scendi da noi. C'è il caffè.» |
| 5:27 |  | tre: «Lo sai che a casa è ancora il dieci? La festa devono ancora cominciarla.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:17 | 0 | 94% | 0 |
| scarso | vittoria | 5:36 | 4 | 68% | 1 |
| medio | vittoria | 5:36 | 7 | 80% | 3 |
| bravo | vittoria | 5:36 | 8 | 88% | 3 |
| asso | vittoria | 4:32 | 8 | 97% | 3 |
| tardi_sull_essex | vittoria | 5:27 | 3 | 78% | 1 |
| nessuna_scelta | sconfitta | 2:17 | 0 | 90% | 0 |
| in_alto | sconfitta | 5:09 | 3 | 88% | 0 |
| abbattuto | sconfitta | 3:20 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il primo attacco cominciò alle 13:55, i siluranti arrivarono verso le 14:04 e l'ultimo se ne andò verso le 14:45. Qui tutto sta in cinque minuti. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `gruppi.giocatore`: I 24 Corsair del VF-17 e i 12 Hellcat del VF-33, basati a terra, dovevano rientrare alle 13:15: ebbero l'ordine di restare sopra le navi, e undici se ne andarono lo stesso, probabilmente senza più carburante. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `inneschi.radar`: La grossa formazione fu presa dai radar della squadra a più di cento miglia (119 per la Bunker Hill, 115 per la Independence) e arrivava da nord-ovest, 340 gradi. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf) [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf) [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `gruppi.val_a.quanti`: I picchiatori erano una trentina: 27 secondo i Marines, 33 contati dai piloti. Qui nove. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf) [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `gruppi.zeri.quanti`: Con loro 67 Zero. Qui sei in tutto. [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `gruppi.val_a.compito.intervallo_s`: Si buttavano uno ogni quattro o cinque secondi. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `inneschi.finiti`: Nessuna delle tre portaerei fu colpita in pieno: le bombe più vicine furono cinque alla Bunker Hill, quattro alla Independence, una alla Essex. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-024/h-024-1.html) [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `inneschi.ruote`: L'ultimo Hellcat si era appena staccato dal ponte della Bunker Hill quando un picchiatore gli uscì dalla picchiata proprio davanti: lo abbatté prima ancora di prendere quota. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `gruppi.kate_1.quanti`: Gli aerosiluranti: 14 secondo i Marines, una ventina e qualche Betty secondo le navi. Nessun siluro andò a segno. Qui sei. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf) [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `inneschi.invito_b`: I Corsair del VF-17, di base a terra, quel giorno atterrarono sulle portaerei per fare il pieno; dopo la battaglia qualcuno ci restò per la notte. Uno scese sulla Bunker Hill con quindici galloni nel serbatoio e il comandante gli fece portare un caffè. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf) [F6](https://acepilots.com/usn_blackburn.html) [F50](https://magazine.northwestern.edu/people/ike-kepford-world-war-ii-jolly-rogers-rabaul-corsair-vf-17)
- `inneschi.ieri`: Alle 13:55 dell'11 novembre nelle Salomone negli Stati Uniti era ancora il 10. L'11 novembre era l'Armistice Day, la festa per la fine della guerra del 1918. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)

**Inventato per il gioco:**

- Il pilota è immaginario, aggiunto al VF-17 fra i Corsair rimasti sopra le navi.
- Un gruppo di tre picchiatori per ogni portaerei, la scelta e il favore che ogni nave ricambia: il gioco le riduce a pochi aerei e a cinque minuti.
- I sei siluranti vanno tutti sulla Bunker Hill, dai due lati.
