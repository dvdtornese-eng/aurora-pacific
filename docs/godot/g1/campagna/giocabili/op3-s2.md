# op3-s2 · Gli incrociatori in fuga

*CRIPPLED CRUISERS. A ovest di Midway, 6 giugno 1942. Ore 11:50.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Ferma l'incrociatore ferito.** Riconoscere l'incrociatore ferito dal fumo, scendere solo quando la contraerea tace, e smettere di colpire quando si ferma: l'ultimo passaggio è una fotografia.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | In alto, nella luce piena, i Dauntless in formazione; più in basso i quattro caccia che li accompagnano. Suono: motori regolari, aria sottile, la voce del capo. |
| 3.4-6.4 | giocatore | Il mitragliere guarda giù, fuori dal tettuccio aperto. Accanto a lui, sotto la cinghia, c'è una macchina fotografica che ancora non serve. Suono: il vento che entra, la sua voce. |
| 6.4-8.6 | nave_1 | Dall'alto: due scie grosse e due sottili, tutte dalla stessa parte. Una sola brucia, e il suo fumo se ne va di lato. Suono: quasi niente. |
| 8.6-12.0 | nave_1 | Da prua e di lato, l'incrociatore ferito viene avanti: dietro si lascia una striscia di nafta che brucia, e il fumo nero sale altissimo. Suono: vento, macchine lontane. |
| 12.0-15.0 | giocatore | La camera scivola dietro al giocatore e si ferma dove comincia il gioco: due navi grosse davanti, una a destra e una a sinistra. Suono: una nota tenuta, molto bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 9890, -4224 | 3050 | 341 | 82 | il giocatore |
| capo | 1 sbd | +75, -50, +8 da giocatore |  |  |  | picchiata mikuma |
| gregari | 2 sbd | -60, +45, -4 da giocatore |  |  |  | picchiata mikuma |
| coda | 2 sbd | -700, +120, +60 da giocatore |  |  |  | rotta |
| caccia_a | 2 f4f | 10200, -4800 | 1500 | 338 | 105 | rotta |
| caccia_b | 2 f4f | 9820, -4920 | 1450 | 334 | 105 | rotta |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| mikuma | incrociatore | 8500, -10500 | 290 | 10 |
| mogami | incrociatore | 6920, -10540 | 290 | 10 |
| arashio | cacciatorpediniere | 9140, -10055 | 290 | 10 |
| asashio | cacciatorpediniere | 5900, -11300 | 290 | 10 |

Finché manca il modello giusto: `f4f` usa `f6f`, `mikuma` usa `haruna`, `mogami` usa `haruna`, `arashio` usa `fubuki`, `asashio` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nave colpita mikuma (copione) |  |
| 0:00 | nave colpita mikuma (copione) |  |
| 0:00 | nave colpita mikuma (copione) |  |
| 0:00 | nave colpita mikuma (copione) |  |
| 0:00 | nave colpita mikuma (copione) |  |
| 0:00 | nave colpita mikuma (copione) |  |
| 0:00 | nuovo obiettivo: ferma |  |
| 0:01 |  | capo: «Quattro navi, vanno a ovest. Due grosse e due cacciatorpediniere.» |
| 0:07 |  | mitragliere: «Per radio continuano a dire corazzata. A me sembrano due incrociatori.» |
| 0:15 |  | capo: «Nove, abbassa il muso e guarda bene. Quale è ferita? Puntala.» |
| 0:15 | nuovo obiettivo: quale |  |
| 0:21 | obiettivo riuscito: quale |  |
| 0:22 |  | capo: «La vedo. Quella a destra, con il fumo. È la nostra.» |
| 0:32 |  | mitragliere: «Ecco la contraerea. Lei zoppica, i suoi cannoni no.» |
| 0:38 |  | mitragliere: «Neanche uno Zero. Non hanno più un ponte da cui farli partire.» |
| 0:43 |  | caccia: «Noi caccia scendiamo sulla scorta. Quando la contraerea tace, quella è la vostra porta.» |
| 0:53 | comincia la fase picchiata |  |
| 0:53 | punto di ripresa |  |
| 0:53 |  | capo: «Hanno smesso di sparare! Uno alla volta, dietro di me. Giù!» |
| 1:01 | mitragliata da caccia_a arashio |  |
| 1:13 | mitragliata da caccia_a arashio |  |
| 1:13 |  | mitragliere: «Scendono tutti. Noi che cosa aspettiamo?» |
| 1:20 | mitragliata da caccia_b asashio |  |
| 1:25 | mitragliata da caccia_a arashio |  |
| 1:32 | mitragliata da caccia_b asashio |  |
| 1:34 |  | mitragliere: «Novecento metri! Sgancia, sgancia adesso!» |
| 1:36 | il giocatore sgancia su mikuma |  |
| 1:37 | mitragliata da caccia_a arashio |  |
| 1:38 |  | mitragliere: «Bomba fuori! Richiama, resta basso!» |
| 1:41 | nave colpita mikuma (giocatore) |  |
| 1:41 |  | mitragliere: «Presa! Proprio nel mezzo!» |
| 1:44 | mitragliata da caccia_b asashio |  |
| 1:47 |  | mitragliere: «Ricominciano a sparare! La porta è chiusa, portaci via di qui!» |
| 1:49 | mitragliata da caccia_a arashio |  |
| 1:52 |  | capo: «Brucia, ma cammina ancora. Risalite. Torniamo giù.» |
| 1:56 | mitragliata da caccia_b asashio |  |
| 1:58 |  | caccia: «Tornate sopra gli ottocento metri, e noi li facciamo tacere un'altra volta.» |
| 2:01 | mitragliata da caccia_a arashio |  |
| 2:08 | mitragliata da caccia_b asashio |  |
| 2:09 |  | caccia: «Vi vediamo, lassù. Noi torniamo giù. Andate, andate!» |
| 2:09 | punto di ripresa |  |
| 2:13 | mitragliata da caccia_a arashio |  |
| 2:20 | mitragliata da caccia_b asashio |  |
| 2:23 |  | mitragliere: «Pende un po' da una parte. Ma va ancora.» |
| 2:25 | mitragliata da caccia_a arashio |  |
| 2:32 | mitragliata da caccia_b asashio |  |
| 2:33 | il giocatore sgancia su mikuma |  |
| 2:37 |  | mitragliere: «Un'altra! Sta rallentando!» |
| 2:37 | mitragliata da caccia_a arashio |  |
| 2:37 | nave colpita mikuma (giocatore) |  |
| 2:44 | mitragliata da caccia_b asashio |  |
| 2:49 | mitragliata da caccia_a arashio |  |
| 2:49 |  | mitragliere: «Guarda. Le scoppia qualcosa dentro.» |
| 2:50 | nave colpita mikuma (copione) |  |
| 2:51 | nave colpita mikuma (copione) |  |
| 2:52 | nave colpita mikuma (copione) |  |
| 2:52 | bersaglio perso: mikuma |  |
| 2:52 | comincia la fase ferma |  |
| 2:52 | punto di ripresa |  |
| 2:53 |  | capo: «Basta! È ferma. Nessuno sganci più niente.» |
| 2:59 |  | mitragliere: «Si buttano. Ci sono uomini in acqua, tutto intorno.» |
| 3:06 |  | capo: «Vogliono una sua fotografia. Nove, la macchina ce l'hai tu. Un passaggio, senza sparare.» |
| 3:06 | comincia la fase fotografia |  |
| 3:06 | nave colpita mogami (copione) |  |
| 3:06 | nuovo obiettivo: foto |  |
| 3:15 |  | mitragliere: «La macchina è pronta. Passale accanto, sotto i trecento metri.» |
| 3:20 |  | mitragliere: «Eccola. Tienilo fermo, questa voglio farla una volta sola.» |
| 3:20 | obiettivo riuscito: foto |  |
| 3:26 |  | mitragliere: «Fatta.» |
| 3:28 |  | mitragliere: «Te ne sei accorto? Non spara nessuno. Né loro, né noi.» |
| 3:29 | obiettivo riuscito: ferma |  |
| 3:29 | esito: vittoria |  |
| 3:29 | comincia la fase casa |  |
| 3:32 |  | capo: «Riunitevi su di me, rotta nord-est. Credo che fosse l'ultima.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:57 | 0 | 94% | 0 |
| scarso | vittoria | 5:29 | 0 | 33% | 1 |
| medio | vittoria | 3:41 | 0 | 83% | 3 |
| bravo | vittoria | 2:51 | 0 | 93% | 3 |
| asso | vittoria | 2:49 | 0 | 97% | 3 |
| distratto | sconfitta | 4:15 | 0 | 79% | 0 |
| crudele | vittoria | 3:31 | 0 | 89% | 2 |
| di_corsa | vittoria | 5:34 | 0 | 40% | 1 |
| sprecone | sconfitta | 3:47 | 0 | 34% | 0 |
| riparatore | vittoria | 4:50 | 0 | 37% | 2 |
| abbattuto | sconfitta | 1:58 | 0 | 0% | 0 |

## Che cosa è storico

- `giocatore.carico`: I trentuno ricognitori-bombardieri della Enterprise portavano una bomba da mille libbre ciascuno; qui il giocatore ne ha una da cinquecento e due da cento, per poter tornare giù. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `giocatore.pos`: L'attacco vero cominciò da 21.000 piedi, uscendo dal sole; qui si parte da 10.000. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `ambiente.ora`: Il gruppo della Enterprise attaccò fra le 11:50 e le 13:00. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `ambiente.livello`: Mattina serena, pochi cumuli leggeri, mare liscio, visibilità ottima, vento leggero da sud-ovest. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `navi`: Due incrociatori pesanti e due cacciatorpediniere; quasi tutti gli aerei scelsero l'incrociatore pesante, che secondo il racconto della Marina era probabilmente la Mikuma. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `gruppi.caccia_a.compito`: Dodici caccia partirono con i bombardieri per mitragliare, e tirarono circa quattromila colpi da mezzo pollice su ciascun cacciatorpediniere. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `contraerea`: La contraerea fu pesante, ma diminuì dopo la prima bomba a segno; nessun caccia nemico in volo. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `navi.mikuma.resiste`: Cinque bombe a segno e due vicine sull'incrociatore pesante, che rimase fermo e in fiamme. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html)
- `inneschi.uomini`: Un cacciatorpediniere, l'Asashio o l'Arashio, cercò di prendere a bordo l'equipaggio della Mikuma ferma e in fiamme. [F35](https://www.history.navy.mil/our-collections/photography/wars-and-events/world-war-ii/midway/80-G-17055.html)
- `inneschi.foto_chiesta`: Alle 15:53 la Enterprise mandò due bombardieri a fotografare la nave danneggiata; la fotografia della Mikuma fu presa da un suo SBD quel pomeriggio. [F17](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-12.html) [F34](https://www.history.navy.mil/our-collections/photography/wars-and-events/world-war-ii/midway/80-G-414422.html)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario
- Il fumo che indica il bersaglio: due ricognitori videro solo una lieve perdita di nafta
- La contraerea che tace del tutto quando i caccia mitragliano, e le due finestre
- La nave affonda in due minuti, e la fotografia si fa subito: in realtà passarono ore
- L'ordine di non sparare più sugli uomini in mare e tutte le parole
- Le distanze fra le navi sono ridotte
