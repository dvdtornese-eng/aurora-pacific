# op1-s2 · La scia del periscopio

*THE PERISCOPE WAKE. Al largo delle Marshall, 1 febbraio 1942. Primo pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op01.md).

**Nessun siluro e nessuna bomba devono fermare la Enterprise.** Passare rasente sopra la scia di un periscopio per mostrarla alle navi: le navi non vedono il sommergibile, vedono te.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | Da poppa, dentro la scia: la strada bianca e larga che la nave si lascia dietro, impossibile da nascondere. In fondo la nave, il ponte pieno di aerei appena rientrati. Suono: l'acqua che ribolle, un altoparlante lontano. |
| 3.8-6.8 | giocatore | Dall'alto sul Wildcat del giocatore: sotto le ali solo mare, righe di schiuma dappertutto, tutte uguali. L'ombra dell'aereo corre sull'acqua. Suono: il motore al minimo della crociera, basso e regolare. |
| 6.8-9.6 | gregario_1 | Il capo di profilo: la testa appoggiata al vetro, gli occhi sull'acqua. Per un attimo si chiudono. Suono: lo sbadiglio nella maschera, poi il tasto della radio. |
| 9.6-12.0 | nave_4 | Il cacciatorpediniere da prua, a pelo d'acqua: il tagliamare che apre l'onda lunga, gli uomini alle cariche di poppa. Suono: il colpo secco dell'acqua sullo scafo, un campanello. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti la flotta piccola nel mare enorme, sopra un soffitto di nubi rotte. La camera si ferma dove comincia il gioco. Suono: il vento, e nient'altro. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -2600, 1500 | 300 | 90 | 90 | il giocatore |
| capo | 1 f4f | +45, -38, +5 da giocatore |  |  |  | rotta |
| nell | 4 g3m | 6628, 5965 | 1200 | 333 | 98 | bombarda enterprise |
| capofila | 1 g3m | +45, 0, +5 da nell |  | 333 | 98 | segui nell |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| enterprise | portaerei | 0, 0 | 90 | 25 |
| northampton | incrociatore | -300, -1500 | 90 | 25 |
| saltlake | incrociatore | -300, 1200 | 90 | 25 |
| mccall | cacciatorpediniere | 1500, -1500 | 90 | 25 |
| blue | cacciatorpediniere | 2200, 900 | 90 | 25 |
| periscopio | sommergibile | 3400, -1900 | 100 | 5 |
| ritorno | sommergibile | 6700, 1150 | 80 | 4 |

Finché manca il modello giusto: `f4f` usa `f6f`, `g3m` usa `g4m`, `enterprise` usa `yorktown`, `northampton` usa `minneapolis`, `saltlake` usa `minneapolis`, `mccall` usa `fletcher`, `blue` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase pattuglia |  |
| 0:00 | nuovo obiettivo: nave |  |
| 0:00 |  | capo: «Gli altri stanno in alto con il radar. Noi due guardiamo l'acqua.» |
| 0:07 |  | capo: «Quinto volo da stamattina. Se mi addormento, svegliami.» |
| 0:16 |  | enterprise: «Periscopio! Periscopio a dritta di prua, due miglia!» |
| 0:16 | comincia la fase allarme |  |
| 0:21 |  | capo: «Due, vai a vedere. Sotto i duecento metri, o non vedi niente.» |
| 0:46 |  | capo: «Più basso. Da lassù sembra tutto un periscopio.» |
| 0:50 |  | capo: «È un'onda. Una bella onda, con la schiuma in cima.» |
| 0:55 |  | enterprise: «La vedetta giura che si muoveva.» |
| 0:58 |  | capo: «È quello che fanno le onde.» |
| 1:05 | comincia la fase scia |  |
| 1:05 | nuovo obiettivo: scia |  |
| 1:05 |  | mccall: «Qui McCall. Scia davanti a noi, un miglio. Questa va dritta.» |
| 1:11 |  | capo: «Dritta contro vento. Un'onda non lo fa. Corri, Due!» |
| 1:20 |  | capo: «Passaci sopra, basso. Il McCall guarda te, non l'acqua.» |
| 1:43 |  | capo: «Troppo alto! Così indichi mezzo oceano!» |
| 1:47 |  | mccall: «Visto! Ancora una volta, per prendere la mira!» |
| 1:53 | comincia la fase seconda_passata |  |
| 2:07 |  | mccall: «Segnata! Allargati, buttiamo le cariche!» |
| 2:07 | obiettivo riuscito: scia |  |
| 2:16 | nave colpita periscopio (copione) |  |
| 2:16 | bersaglio perso: periscopio |  |
| 2:22 |  | mccall: «È andata sotto. Non si vede altro.» |
| 2:25 |  | capo: «Quella non era un'onda.» |
| 2:32 |  | enterprise: «Radar: cinque apparecchi, quindici miglia, nelle nubi. Quattro Wildcat gli vanno incontro.» |
| 2:32 | comincia la fase attesa |  |
| 2:32 | punto di ripresa |  |
| 2:38 |  | capo: «Due, sali a mille metri, a dritta della nave. Noi li aspettiamo qui.» |
| 2:43 |  | alto: «Armi inceppate! Tutte! Sono rientrati nelle nubi!» |
| 2:48 |  | capo: «Per colpirci devono uscire. Tieni d'occhio il bordo delle nubi.» |
| 2:52 | comincia la fase bombardieri |  |
| 2:52 | entra nell |  |
| 2:52 | entra capofila |  |
| 2:54 |  | enterprise: «Fuori dalle nubi, a dritta di prua! Cinque, e vengono forte!» |
| 3:04 |  | capo: «Le nostre granate scoppiano dietro di loro. Non stargli in coda!» |
| 3:20 |  | capo: «Uno in mare! Gli altri non si spostano!» |
| 3:20 | cade nell (giocatore) |  |
| 3:28 | cade nell (capo) |  |
| 3:28 |  | capo: «Non rompono la formazione. Dobbiamo rompergliela noi.» |
| 3:44 |  | capo: «Tre! Adesso sono sveglio!» |
| 3:44 | cade nell (giocatore) |  |
| 3:48 |  | enterprise: «Bombe in aria! Barra tutta a sinistra!» |
| 4:05 |  | enterprise: «Trenta metri a sinistra. Fuoco a una mitragliera, lo spengono.» |
| 4:08 | comincia la fase tutto_insieme |  |
| 4:08 | punto di ripresa |  |
| 4:11 |  | enterprise: «Uno torna indietro! Punta il ponte, da poppa!» |
| 4:13 | nuovo obiettivo: seconda |  |
| 4:15 |  | blue: «Blue a tutti! Periscopio davanti a noi! Guardavamo tutti in aria!» |
| 4:21 |  | capo: «Il bombardiere è mio. Tu vai sulla scia. Subito!» |
| 4:34 |  | enterprise: «Ha tagliato la coda a un aereo parcheggiato! È finito in mare!» |
| 4:34 | cade capofila (copione) |  |
| 4:42 |  | enterprise: «In quell'aereo c'era un mitragliere. Non ha mai smesso di sparare. È vivo!» |
| 4:48 |  | blue: «Giù! Rasente all'acqua, o non capiamo dov'è!» |
| 4:57 |  | enterprise: «Qualcuno ci mostri quel periscopio! Non possiamo virare alla cieca!» |
| 5:00 | obiettivo riuscito: seconda |  |
| 5:02 |  | blue: «Segnata! Togliti di lì!» |
| 5:05 | nave colpita ritorno (copione) |  |
| 5:05 | bersaglio perso: ritorno |  |
| 5:07 | obiettivo riuscito: nave |  |
| 5:07 | esito: vittoria |  |
| 5:07 | comincia la fase cessato_allarme |  |
| 5:11 |  | blue: «Sparito. Né nafta né rottami.» |
| 5:15 |  | capo: «Ma qualcuno l'ha visto, questo sommergibile?» |
| 5:18 |  | mccall: «Nessuno. Solo la scia.» |
| 5:21 |  | capo: «Allora chiedete scusa alla vedetta, da parte mia.» |
| 5:25 |  | enterprise: «Riferito. Dice che ormai vede solo onde.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:57 | 0 | 100% | 0 |
| scarso | vittoria | 6:45 | 1 | 27% | 1 |
| medio | vittoria | 5:29 | 2 | 87% | 2 |
| bravo | vittoria | 4:51 | 3 | 92% | 3 |
| asso | vittoria | 4:47 | 3 | 97% | 3 |
| distratto | vittoria | 6:13 | 2 | 86% | 2 |
| alto | vittoria | 5:29 | 2 | 86% | 2 |
| cacciatore | vittoria | 5:20 | 4 | 87% | 3 |
| ostinato | sconfitta | 6:00 | 3 | 87% | 0 |
| abbattuto | sconfitta | 3:05 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: 1 febbraio 1942: gli ultimi aerei rientrano alle 13:22, i cinque bimotori arrivano verso le 13:40. Con l'orologio a +12 il tramonto cade alle 18:35, come scrive il rapporto della nave. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F41](http://ibiblio.org/hyperwar/NHC/WarDamageReports/WarHistoryEnterpriseCV6/WarHistoryEnterpriseCV6.html)
- `navi`: Con la Enterprise c'erano i cacciatorpediniere Ralph Talbot, Blue e McCall; gli incrociatori Northampton e Salt Lake City avevano bombardato Wotje, e qualcuno vide bombe cadere vicino alla Salt Lake City. Qui cinque navi, in posti scelti per il gioco. [F9](https://www.history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1942/early-raids.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `navi.enterprise.nodi`: 25 nodi, portati a 30 all'arrivo dei bombardieri. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `ambiente.vento`: Vento da est: ventidue volte quel giorno la nave si mise controvento per lanciare o riprendere gli aerei. La missione la coglie in uno di quei tratti, poi si ritirò verso nord. La forza del vento è una scelta di gioco. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm)
- `navi.periscopio`: Halsey scrive che in quelle nove ore davanti a Wotje avevano già schivato un periscopio; il giorno dopo, alle 17:15, un cacciatorpediniere segnalò un sommergibile, le vedette dissero di vedere il periscopio e la nave sparò con tutto quello che aveva. Nessuno trovò altro. Ora, posto e caccia di questa missione sono inventati. [F44](https://penelope.uchicago.edu/Thayer/E/Gazetteer/People/William_Halsey/HALAHS/6*.html) [F45](http://cns74238.hostwindsdns.com/news/42-01.htm)
- `inneschi.onda`: Halsey: le nostre vedette vedevano un periscopio in ogni cresta d'onda e un siluro in ogni delfino. Il manuale delle vedette e una rivista della Marina del 1941 dicono perché: la scia di un periscopio somiglia a una cresta. [F44](https://penelope.uchicago.edu/Thayer/E/Gazetteer/People/William_Halsey/HALAHS/6*.html) [F46](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/l/lookout-manual-1943.html) [F47](https://www.usni.org/magazines/proceedings/1941/april/modern-submarine-versus-major-warship)
- `inneschi.passa_1`: Un aereo indicava il sommergibile alle navi picchiandoci sopra più volte e lasciando un segnale fumogeno; qui il Wildcat non ha fumogeni e basta il passaggio. [F48](https://ia903200.us.archive.org/11/items/TheCambridgeHistoryOfTheColdWarVolume1_201811/US.Navy.PT-Boat.Tactical.Doctrine.WW.pdf)
- `inneschi.quinto_volo`: Prima di sera alcuni piloti della squadriglia erano al quinto volo della giornata. [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm)
- `gruppi.nell.quanti`: Cinque bimotori G3M (quattro più il capofila), guidati dal tenente Nakai. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm) [F43](https://www.history.navy.mil/content/history/nhhc/about-us/leadership/director/directors-corner/h-grams/h-gram-068/h-068-2.html)
- `gruppi.nell.pos`: Partiti da Taroa, un centinaio di miglia a sud-est della nave; visti a 60 gradi a dritta di prua, poi a 45. Il rilevamento vero non è nelle fonti: con la nave verso est vuol dire sud-sud-est. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F41](http://ibiblio.org/hyperwar/NHC/WarDamageReports/WarHistoryEnterpriseCV6/WarHistoryEnterpriseCV6.html) [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm)
- `gruppi.nell.pos[1]`: Scesi da 10.000 piedi, uscirono dalle nubi a 6.000 e sganciarono fra 3.000 e 4.000 piedi (900-1.200 m), in una discesa di venti gradi; qui restano a 1.200 metri fra i cumuli. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F41](http://ibiblio.org/hyperwar/NHC/WarDamageReports/WarHistoryEnterpriseCV6/WarHistoryEnterpriseCV6.html)
- `inneschi.inceppate`: Quattro Wildcat li incontrarono a quindici miglia, ma le armi si incepparono e le nubi li coprirono. [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm) [F43](https://www.history.navy.mil/content/history/nhhc/about-us/leadership/director/directors-corner/h-grams/h-gram-068/h-068-2.html)
- `inneschi.granate`: Le granate della nave scoppiavano dietro ai bombardieri, dove erano più pericolose per i Wildcat che per loro. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm)
- `inneschi.trenta_metri`: La bomba più vicina cadde a trenta iarde a sinistra: un incendio a una mitragliera, un morto e due feriti. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F43](https://www.history.navy.mil/content/history/nhhc/about-us/leadership/director/directors-corner/h-grams/h-gram-068/h-068-2.html)
- `inneschi.torna_indietro`: Il capofila, già colpito, tornò indietro da poppa per buttarsi sul ponte; la nave virò, la sua ala tagliò la coda di un Dauntless parcheggiato e l'aereo cadde in mare. Accadde circa due minuti dopo le bombe. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F42](http://cns74238.hostwindsdns.com/1942/marshalls/marshalls_2.htm) [F43](https://www.history.navy.mil/content/history/nhhc/about-us/leadership/director/directors-corner/h-grams/h-gram-068/h-068-2.html)
- `inneschi.aereo_fermo`: Un mitragliere saltò sull'aereo parcheggiato e sparò al bombardiere fino all'ultimo: era Bruno Gaido. [F43](https://www.history.navy.mil/content/history/nhhc/about-us/leadership/director/directors-corner/h-grams/h-gram-068/h-068-2.html)

**Inventato per il gioco:**

- La caccia al sommergibile: ora, posto, i due avvistamenti, le cariche di profondità, i siluri. Di vero c'è solo che un periscopio fu schivato.
- Il giocatore, il capo e tutte le parole. Le voci sono anonime.
- Che il periscopio torni proprio mentre il capofila punta il ponte.
- Che bastino due passaggi bassi: un aereo di pattuglia avrebbe lasciato un fumogeno.
- La rotta verso est per tutta la missione: è quella contro vento, ma quel giorno la nave poi corse verso nord.
- Il posto delle navi intorno alla Enterprise; il terzo cacciatorpediniere, il Ralph Talbot, non c'è.
- I bimotori sganciano a 1.200 metri in volo piano: quelli veri scendevano in leggera picchiata.
- Che un pilota possa abbatterne tre: quel giorno la formazione arrivò intera sulla nave.
