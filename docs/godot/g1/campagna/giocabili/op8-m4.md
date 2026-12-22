# op8-m4 · Accendete le luci

*TURN ON THE LIGHTS. Mare delle Filippine, 20 giugno 1944. Tramonto.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op08.md).

**Lancia il siluro, poi apponta al buio su una portaerei.** Appontare di notte su una flotta illuminata, senza scambiare un cacciatorpediniere per un ponte.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.0 | nave_1 | La Hiyo di fianco contro il sole che scende: una sagoma nera sul mare di rame. Suono: solo il mare, poi motori lontani. |
| 4.0-7.4 | giocatore | L'Avenger da davanti, illuminato in faccia dal tramonto; dietro il cielo è già blu scuro. Suono: il motore. |
| 7.4-10.0 | gregario_1 | Dietro al Due: davanti a lui, piccole, le navi nel riflesso del sole. Suono: due motori. |
| 10.0-12.0 | nave_3 | L'incrociatore di scorta, controluce. Suono: un allarme a bordo, lontano. |
| 12.0-15.0 | giocatore | Dietro al giocatore, dritti dentro il tramonto. La camera si ferma dove comincia il gioco. Suono: il vento. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 tbf | -19600, -250 | 330 | 271 | 84 | il giocatore |
| due | 1 tbf | -30, +60, +4 da giocatore |  |  |  | segui giocatore |
| due_buio | 1 tbf | -5500, 320 | 440 | 90 | 84 | segui giocatore |
| capo | 1 tbf | +230, -190, -20 da giocatore |  |  |  | silura hiyo |
| hellcat | 2 f6f | -20500, 300 | 1000 | 270 | 125 | attacca zero |
| zero | 4 a6m | -24900, 500 | 900 | 90 | 120 | attacca hellcat, giocatore |
| zero_bassi | 3 a6m | -24500, -2600 | 300 | 90 | 120 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hiyo | portaerei | -24300, -500 | 348 | 21 |
| junyo | portaerei | -27600, -3300 | 340 | 22 |
| mogami | incrociatore | -25500, 1500 | 345 | 21 |
| caccia_1 | cacciatorpediniere | -23300, 1100 | 350 | 22 |
| caccia_2 | cacciatorpediniere | -23900, -2300 | 345 | 22 |
| belleau | portaerei | 0, 0 | 90 | 0 |
| lexington | portaerei | 6600, 900 | 90 | 0 |
| primo_lume | cacciatorpediniere | -2300, -330 | 90 | 0 |
| guardia | cacciatorpediniere | 5000, 1750 | 90 | 0 |
| terzo_lume | cacciatorpediniere | 2600, -1700 | 90 | 0 |
| incrociatore | incrociatore | 3900, 2700 | 90 | 0 |
| lontana_1 | cacciatorpediniere | -300, 3300 | 90 | 0 |
| lontana_2 | cacciatorpediniere | 900, -4200 | 90 | 0 |
| lontana_3 | incrociatore | 7600, -2900 | 90 | 0 |
| lontana_4 | cacciatorpediniere | 9800, 2600 | 90 | 0 |

Finché manca il modello giusto: `hiyo` usa `soryu`, `junyo` usa `soryu`, `independence` usa `yorktown`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: casa |  |
| 0:00 |  | capo: «Eccoli. Proprio dentro il sole.» |
| 0:05 |  | mitragliere: «Venti minuti di luce, capo. Forse meno.» |
| 0:10 |  | capo: «La portaerei più vicina. Un passaggio, bassi. Poi tutti a casa.» |
| 0:15 |  | mitragliere: «Zero in alto! E le navi sparano! Tutte!» |
| 0:15 | comincia la fase attacco |  |
| 0:36 |  | mitragliere: «Ali pari. Più vicino. Più vicino.» |
| 0:46 | il giocatore sgancia su hiyo |  |
| 0:46 | comincia la fase uscita |  |
| 0:46 | entra zero_bassi |  |
| 0:46 |  | mitragliere: «Corre! Portaci via!» |
| 0:54 |  | mitragliere: «Due dietro, a pelo d'acqua! Gira, gira!» |
| 1:03 |  | capo: «Tutti verso est. Bassi, e insieme.» |
| 1:20 |  | mitragliere: «Corre ancora dritto. Dai. Dai, prendila.» |
| 1:36 |  | mitragliere: «Presa! Guarda! Proprio sotto la plancia!» |
| 1:36 | nave colpita hiyo (giocatore) |  |
| 1:45 | salto: op8-m4.scritta.ritorno |  |
| 1:45 | comincia la fase ritorno |  |
| 1:46 | entra due_buio |  |
| 1:48 | punto di ripresa |  |
| 1:49 |  | mitragliere: «Non vedo niente. Non vedo nemmeno le nostre ali.» |
| 1:54 |  | altri: «C'è qualcuno? Dove siete? Non ho più niente. Vado giù.» |
| 2:00 |  | lexington: «A tutte le navi. Accendete le luci. Tutte.» |
| 2:04 | comincia la fase luci |  |
| 2:06 |  | mitragliere: «Oh, guarda. Guarda! Hanno acceso tutto il mare!» |
| 2:12 |  | mitragliere: «Una lampada è un caccia. Due file sono un ponte. Trovami due file.» |
| 2:20 |  | lexington: «Quello non è un ponte! È un cacciatorpediniere! Risali!» |
| 2:23 | comincia la fase ponte |  |
| 2:24 |  | mitragliere: «Eccole. Due file. È la Belleau Wood. È casa.» |
| 2:41 |  | belleau: «Via! Via! Ho un relitto sul ponte! Riattacca!» |
| 2:42 | comincia la fase riattacca |  |
| 2:47 |  | lexington: «Avenger, vai avanti dritto. Il prossimo ponte è il mio, ed è libero.» |
| 2:54 |  | due: «Era il mio motore. Va tutto bene. La poso in acqua.» |
| 2:59 |  | lexington: «È giù, dritto davanti a te. Passaci sopra basso, facci vedere dove.» |
| 3:04 | nuovo obiettivo: canotto |  |
| 3:17 |  | guardia: «Ti vediamo. Vediamo anche loro. Tre uomini, salutano tutti.» |
| 3:17 | obiettivo riuscito: canotto |  |
| 3:18 | comincia la fase casa |  |
| 3:25 |  | mitragliere: «Due file di luci, più avanti. Dritto a est.» |
| 3:42 |  | mitragliere: «È quella grande. Ruote giù, capo.» |
| 3:42 | comincia la fase appontaggio |  |
| 4:01 |  | mitragliere: «Lo vedo. Ha una luce per mano. Io leggo, tu vola.» |
| 4:15 |  | mitragliere: «Le due luci pari. Tienilo così.» |
| 4:19 |  | mitragliere: «Luci in alto. Siamo alti.» |
| 4:24 |  | mitragliere: «Luci in alto. Siamo alti.» |
| 4:29 |  | mitragliere: «In mezzo alle due file. Proprio così.» |
| 4:35 |  | mitragliere: «Vieni a destra. Poco.» |
| 4:40 |  | mitragliere: «Vieni a destra. Poco.» |
| 4:43 |  | mitragliere: «Quasi. Quasi. Non respirare.» |
| 4:53 |  | mitragliere: «Il cavo! Siamo giù! Siamo giù!» |
| 4:53 | prende il cavo: lexington |  |
| 4:53 | comincia la fase a_bordo |  |
| 4:55 | obiettivo riuscito: casa |  |
| 4:55 | esito: vittoria |  |
| 4:56 |  | mitragliere: «Che nave è? Sai che ti dico? Non mi importa.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 7:58 | 0 | 100% | 0 |
| scarso | vittoria | 7:24 | 0 | 56% | 1 |
| medio | vittoria | 5:04 | 0 | 76% | 2 |
| bravo | vittoria | 5:02 | 3 | 87% | 3 |
| lento | vittoria | 7:16 | 0 | 69% | 1 |
| avaro | vittoria | 5:05 | 0 | 78% | 1 |
| testardo | sconfitta | 7:55 | 0 | 74% | 0 |
| abbattuto | sconfitta | 1:05 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il decollo cominciò verso le 16:24-16:30 e l'attacco avvenne poco prima del tramonto. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F10](https://www.usni.org/magazines/proceedings/1945/september/battle-philippine-sea)
- `navi.hiyo`: La Hiyo fu colpita da un siluro del VT-24 della Belleau Wood e affondò. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html)
- `inneschi.ordine`: Alle 20:30 il contrammiraglio Clark accese le luci del suo gruppo, poi Mitscher fece illuminare tutta la flotta. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-032/h-032-1.html) [F14](https://www.historynet.com/let-there-be-light-admiral-mitchers-decision/)
- `inneschi.altro_ponte`: Si atterrava su qualunque nave: circa metà di chi appontò scese sulla portaerei sbagliata. [F11](https://www.patriotspoint.org/news/uss-yorktown-great-marianas-turkey-shoot-part-3)
- `inneschi.in_acqua`: Molti aerei finirono in mare e le navi raccolsero gran parte degli equipaggi. [F2](https://history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1944/battle-philippine-sea/turkey-shoot.html)
- `inneschi.non_un_ponte`: Qualcuno cercò di atterrare perfino su un cacciatorpediniere, e dovettero fargli segno di andare via. [F14](https://www.historynet.com/let-there-be-light-admiral-mitchers-decision/)

**Inventato per il gioco:**

- Il pilota, il suo equipaggio e il gregario in difficoltà
- Il siluro del giocatore non è indicato come quello che affondò la Hiyo: il merito resta al VT-24
- Distanze e tempi molto accorciati
- Che la portaerei di riserva sia la Lexington, e che il ponte della Belleau Wood sia occupato proprio adesso
- L'allarme sommergibile che fa spegnere le luci: quella notte restarono accese finché serviva. Sta al posto della benzina, che non fa perdere
