# op2-m3 · La Shoho

*SINK THE SHOHO. Mar dei Coralli, presso l'isola Misima, 7 maggio 1942. Ore 11:10.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Metti una bomba sul ponte di volo della Shoho.** Alternare due mestieri: bomba sul ponte, poi difesa degli aerosiluranti amici con le armi di bordo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_1 | La portaerei dal basso di prua, piatta, senza torre, la scia dritta. Suono: vento, una sirena lontana, la voce del capo che la conta. |
| 3.6-7.0 | gregario_1 | I tre Dauntless del comandante, visti da dietro: oltre le ali, piccola, la nave. Suono: motori regolari, aria sottile. |
| 7.0-9.8 | nemico_1 | Un A5M sale verso di noi, il carrello fisso sotto la pancia. Suono: un motore più vecchio, più roco. |
| 9.8-12.2 | giocatore | Sotto la pancia del giocatore: la bomba grossa al centro e le due piccole sotto le ali. Suono: il vento sulle bombe. |
| 12.2-15.0 | giocatore | Dalla coda del giocatore la camera si ferma dove comincia il gioco: il capo a destra, due compagni a sinistra, la nave sotto. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 5220, 1900 | 3810 | 290 | 85 | il giocatore |
| comandante | 3 sbd | 1970, 670 | 3760 | 290 | 85 | picchiata shoho |
| capo | 1 sbd | +75, -50, +8 da giocatore |  |  |  | picchiata shoho |
| compagni | 2 sbd | -60, +45, -4 da giocatore |  |  |  | picchiata shoho |
| coda | 3 sbd | -650, +90, +20 da giocatore |  |  |  | picchiata shoho |
| bomba2 | 4 sbd | 4450, -600 | 3700 | 279 | 80 | pattuglia in_attesa |
| siluria | 3 tbd | -8900, 1450 | 90 | 75 | 57 | silura shoho |
| silurib | 3 tbd | -6050, -8050 | 90 | 145 | 57 | silura shoho |
| yorktown | 4 sbd | 1600, 50 | 3900 | 300 | 90 | picchiata shoho |
| claude | 2 a5m | 1160, -1540 | 3100 | 124 | 95 | attacca giocatore, compagni, coda |
| zero | 3 a6m | 900, -1300 | 130 | 270 | 85 | attacca siluria, silurib |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| shoho | portaerei | 0, 0 | 355 | 21 |
| aoba | incrociatore | 2900, -1700 | 355 | 18 |
| kinugasa | incrociatore | -2700, -1900 | 355 | 18 |
| furutaka | incrociatore | 2700, 2300 | 355 | 18 |
| kako | incrociatore | -2900, 2100 | 355 | 18 |
| sazanami | cacciatorpediniere | 900, 1200 | 355 | 20 |

Finché manca il modello giusto: `tbd` usa `tbf`, `a5m` usa `a6m`, `shoho` usa `soryu`, `aoba` usa `fubuki`, `kinugasa` usa `fubuki`, `furutaka` usa `fubuki`, `kako` usa `fubuki`, `sazanami` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: ponte |  |
| 0:01 |  | capo: «Eccola. Una portaerei, con quattro incrociatori intorno.» |
| 0:08 |  | capo: «Prima scende la sezione del comandante. Guardate che cosa fa la nave.» |
| 0:16 |  | mitragliere: «Due caccia vengono su. Vecchi: le ruote non rientrano nemmeno.» |
| 0:23 |  | capo: «Sono veloci. Io apro i freni di picchiata. Lasciamoli passare avanti.» |
| 0:47 |  | capo: «Tre bombe, tutte in acqua. Ha virato forte a sinistra.» |
| 0:48 | comincia la fase picchiata |  |
| 0:48 | punto di ripresa |  |
| 0:48 | entra siluria |  |
| 0:48 | entra silurib |  |
| 0:52 |  | capo: «Tocca a noi. Freni aperti, dietro di me!» |
| 0:56 |  | capo: «Non mirate alla nave. Mirate dove sta andando: davanti alla prua.» |
| 1:02 | entra zero |  |
| 1:06 |  | mitragliere: «Gira ancora. Anticipala un po' di più.» |
| 1:22 |  | mitragliere: «Siamo abbastanza vicini. Sgancia!» |
| 1:24 | il giocatore sgancia su shoho |  |
| 1:26 |  | mitragliere: «Bomba fuori! Su il muso!» |
| 1:29 |  | mitragliere: «A segno! In mezzo al ponte!» |
| 1:29 | nave colpita shoho (giocatore) |  |
| 1:29 | comincia la fase a_segno |  |
| 1:34 |  | capo: «Siluranti davanti alla prua, bassi. I caccia vanno su di loro. Mettetevi in mezzo!» |
| 1:34 | comincia la fase difesa |  |
| 1:34 | punto di ripresa |  |
| 1:34 | nuovo obiettivo: scorta |  |
| 1:41 |  | capo: «Undici, non salire. Resta sull'acqua e usa le armi di prua.» |
| 1:48 |  | silurante: «Qui il capo dei siluranti. Siamo in sei. Molto bassi, molto lenti.» |
| 1:54 |  | silurante: «Caccia dietro di noi. Adesso non possiamo virare. Qualcuno ce li tolga!» |
| 2:00 |  | silurante: «Quello è un bombardiere che insegue i caccia? Mi va benissimo.» |
| 2:17 |  | silurante: «Uno di meno alle spalle. Grazie, Dauntless.» |
| 2:17 | cade zero (giocatore) |  |
| 2:39 |  | capo: «Bombe dall'alto, siluri da due parti. Adesso non può schivare.» |
| 2:51 | cade zero (giocatore) |  |
| 2:59 |  | silurante: «Siluri in acqua! Adesso via di qui!» |
| 2:59 | comincia la fase siluri |  |
| 3:04 | obiettivo riuscito: scorta |  |
| 3:04 |  | capo: «Undici, hai ancora delle bombe. Risali e scendi di nuovo.» |
| 3:05 | nuovo obiettivo: piccole |  |
| 3:07 | nave colpita shoho (copione) |  |
| 3:09 |  | mitragliere: «Due bombe grosse sul ponte. Brucia.» |
| 3:09 | nave colpita shoho (copione) |  |
| 3:23 |  | mitragliere: «I caccia se ne vanno. Chissà dove pensano di atterrare.» |
| 3:49 |  | capo: «Rallenta. Non riesce più a governare.» |
| 3:50 | comincia la fase ferma |  |
| 3:50 | punto di ripresa |  |
| 4:03 |  | mitragliere: «Quattro incrociatori intorno, e nessuno può farci niente.» |
| 4:16 | entra yorktown |  |
| 4:18 |  | capo: «Gli aerei della Yorktown sono a un minuto. Se vuoi un altro passaggio, è adesso.» |
| 4:20 | il giocatore sgancia su shoho |  |
| 4:23 | comincia la fase vuoti |  |
| 4:23 | obiettivo fallito: piccole |  |
| 4:29 |  | capo: «La Yorktown scende. Via tutti dalla nave!» |
| 5:11 | nave colpita shoho (copione) |  |
| 5:11 |  | mitragliere: «Non può più schivare. Non ne sbagliano una.» |
| 5:13 | nave colpita shoho (copione) |  |
| 5:18 | nave colpita shoho (copione) |  |
| 5:23 | nave colpita shoho (copione) |  |
| 5:28 | nave colpita shoho (copione) |  |
| 5:33 | nave colpita shoho (copione) |  |
| 5:38 | nave colpita shoho (copione) |  |
| 5:38 | bersaglio perso: shoho |  |
| 5:38 | comincia la fase affonda |  |
| 5:38 |  | mitragliere: «Va giù. Va ancora avanti, e va giù.» |
| 5:46 |  | mitragliere: «C'è tanta gente in acqua.» |
| 5:53 |  | capo: «Capo esploratori a Lexington. Una portaerei di meno! Ripeto: una portaerei di meno!» |
| 5:56 | obiettivo riuscito: ponte |  |
| 5:56 | esito: vittoria |  |
| 5:59 | comincia la fase casa |  |
| 5:59 |  | nave: «Qui Lexington. Vi abbiamo sentito. Vi ha sentito tutta la nave.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:30 | 0 | 83% | 0 |
| scarso | vittoria | 6:07 | 0 | 61% | 1 |
| medio | vittoria | 6:07 | 2 | 67% | 2 |
| bravo | vittoria | 6:02 | 5 | 83% | 3 |
| sprecone | sconfitta | 4:34 | 2 | 72% | 0 |
| solo_la_grossa | vittoria | 6:07 | 0 | 78% | 1 |
| ne_tiene_una | vittoria | 5:57 | 0 | 78% | 3 |
| lento | sconfitta | 5:30 | 0 | 89% | 0 |
| abbattuto | sconfitta | 2:11 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il gruppo del comandante si buttò alle 11:10, subito dopo toccò al VS-2. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)
- `ambiente.vento`: Vento da est e da est-sud-est, 12-22 nodi. La Shoho era sotto un cielo più aperto della flotta americana. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html)
- `giocatore.pos[1]`: Il VS-2 si preparò alla picchiata a 12.500 piedi (3.810 m), girando a nord della nave per avere il vento a favore. [F19](https://pacificeagles.net/action-off-misima/) [F20](https://www.airforcetimes.com/news/your-air-force/2025/03/07/how-a-dauntless-dive-bomber-became-a-wwii-ace-at-coral-sea/)
- `giocatore.carico`: I dieci SBD del VS-2 portavano una bomba da 500 libbre e due da 100. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F18](https://www.ibiblio.org/hyperwar/USN/ships/logs/CV/CV2-Coral.html)
- `gruppi.comandante.compito.errore_m`: I tre SBD del comandante mancarono tutti: la nave aveva cominciato una virata strettissima. [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.capo.compito.errore_m`: Anche le bombe del VS-2 finirono in mare, secondo i rapporti giapponesi; i piloti ne contarono due o tre a segno. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.claude`: In volo sopra la nave c'erano due vecchi A5M con il carrello fisso e uno Zero; altri tre Zero decollarono durante l'attacco. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F19](https://pacificeagles.net/action-off-misima/) [F21](http://www.combinedfleet.com/shoho.htm)
- `inneschi.freni`: Il capo del VS-2, attaccato prima di buttarsi, aprì i freni di picchiata e i caccia lo superarono. [F20](https://www.airforcetimes.com/news/your-air-force/2025/03/07/how-a-dauntless-dive-bomber-became-a-wwii-ace-at-coral-sea/)
- `inneschi.non_salire`: Il VS-2 provò a risalire per usare le bombe piccole, ma gli A5M abbatterono un SBD. [F19](https://pacificeagles.net/action-off-misima/)
- `inneschi.insieme`: I bombardieri del VB-2 girarono in tondo finché i siluranti del VT-2 non furono pronti, poi attaccarono insieme. Due bombe da 1.000 libbre a segno. [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F19](https://pacificeagles.net/action-off-misima/)
- `gruppi.siluria.compito`: Dodici TBD, divisi in due gruppi, attaccarono dai due lati della prua a circa 100 piedi (30 m): cinque siluri a segno. Qui sono sei. [F8](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-005/h-005-3.html) [F19](https://pacificeagles.net/action-off-misima/)
- `stelle[2]`: Quel giorno nessun TBD del VT-2 andò perduto sulla Shoho: mancavano tre SBD. [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)
- `inneschi.yorktown_arriva`: Gli SBD della Yorktown attaccarono alle 11:25, con la nave già ferma e in fiamme: undici bombe a segno. La Shoho affondò alle 11:35. [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)
- `inneschi.una_di_meno`: Il capo del VS-2 trasmise davvero: «Scratch one flattop». [F14](https://img.pacificwrecks.com/ship/ijn/shoho.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)
- `navi`: Con la Shoho c'erano gli incrociatori pesanti Aoba, Kinugasa, Furutaka e Kako e il cacciatorpediniere Sazanami. I posti sono scelti per il gioco. [F19](https://pacificeagles.net/action-off-misima/) [F21](http://www.combinedfleet.com/shoho.htm)

**Inventato per il gioco:**

- Il giocatore è un undicesimo SBD immaginario del VS-2
- Una bomba del VS-2 a segno: nella realtà le contarono i piloti, non i giapponesi
- I caccia che si gettano sui siluranti e il VS-2 che li difende: quel giorno i caccia attaccarono soprattutto i bombardieri
- Il numero di aerei è ridotto, le navi sono più vicine e mezz'ora sta in cinque minuti
- Le parole alla radio, tranne «Scratch one flattop»
