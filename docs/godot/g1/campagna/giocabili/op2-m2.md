# op2-m2 · La rada di Tulagi

*TULAGI STRIKE. Rada di Tulagi, isole Salomone, 4 maggio 1942. Verso le 9:00.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Non lasciare uscire il cacciatorpediniere dalla rada.** Tornare indietro bassi, dopo la bomba, a guardare che cosa è stato colpito davvero: da quello che si riferisce dipende dove vanno i siluranti.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | Le tre navi legate, ferme, con le colline di Florida dietro. Suono: gabbiani, una campana di bordo, nessun motore. |
| 3.8-7.2 | gregario_1 | I quattro esploratori davanti, visti da dietro; sotto, la rada. Suono: motori regolari, aria sottile. |
| 7.2-9.8 | giocatore | Sotto la pancia: una bomba sola, grande. Suono: il vento sulla bomba. |
| 9.8-12.2 | giocatore | Pilota e mitragliere, schiena contro schiena. Suono: il motore da vicino. |
| 12.2-15.0 | giocatore | Dalla coda del giocatore la camera si ferma dove comincia il gioco: il capo a destra, la rada davanti e sotto. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 11250, -14250 | 3050 | 314 | 85 | il giocatore |
| esploratori | 4 sbd | 9250, -16250 | 3000 | 314 | 88 | picchiata okinoshima |
| capo | 1 sbd | +75, -50, +8 da giocatore |  |  |  | picchiata okinoshima |
| compagni | 2 sbd | -60, +45, -4 da giocatore |  |  |  | picchiata okinoshima |
| siluria | 3 tbd | 3300, -12600 | 110 | 45 | 64 | silura kikuzuki |
| silurib | 3 tbd | 13000, -12200 | 110 | 318 | 64 | silura kikuzuki |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| okinoshima | incrociatore | 7000, -18400 | 140 | 0 |
| kikuzuki | cacciatorpediniere | 6985, -18387 | 140 | 0 |
| yuzuki | cacciatorpediniere | 7015, -18413 | 140 | 0 |
| azumasan | trasporto | 8700, -18500 | 20 | 0 |

Finché manca il modello giusto: `tbd` usa `tbf`, `okinoshima` usa `fubuki`, `kikuzuki` usa `fubuki`, `yuzuki` usa `fubuki`, `azumasan` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: nave |  |
| 0:01 |  | capo: «Ecco la rada. Tulagi a sinistra, Gavutu a destra.» |
| 0:08 |  | capo: «Prima gli esploratori. Poi noi, con il vento alle spalle.» |
| 0:17 |  | mitragliere: «Tre navi, legate insieme. Sembra che dormano.» |
| 0:49 | comincia la fase picchiata |  |
| 0:49 | punto di ripresa |  |
| 0:49 |  | capo: «Tocca a noi. Freni aperti. Dietro di me!» |
| 0:59 |  | esploratori: «A segno! Un'altra! Fanno quattro sull'incrociatore!» |
| 1:04 |  | io: «Il mirino si appanna. È l'aria calda. Non vedo più niente.» |
| 1:09 |  | capo: «Lasciate stare il mirino! Puntate il muso e sganciate più bassi!» |
| 1:21 |  | mitragliere: «Bomba fuori! Su il muso!» |
| 1:21 | il giocatore sgancia su okinoshima |  |
| 1:26 |  | mitragliere: «In acqua. Vicino, ma in acqua.» |
| 1:30 |  | capo: «Gli esploratori dicono quattro a segno, noi due. Due, scendi. Che cosa vedi?» |
| 1:30 | comincia la fase guarda |  |
| 1:30 | punto di ripresa |  |
| 1:30 | nuovo obiettivo: guarda |  |
| 1:33 | comincia la fase visto |  |
| 1:33 | obiettivo riuscito: guarda |  |
| 1:36 |  | io: «Qui Due. A galla tutte e tre, nemmeno un buco. Il cacciatorpediniere sta salpando!» |
| 1:38 | entra siluria |  |
| 1:38 | entra silurib |  |
| 1:41 |  | capo: «Bene. Siluranti, tutti e sei: lasciate le altre, prendete il cacciatorpediniere.» |
| 1:45 | comincia la fase cannoni |  |
| 1:46 |  | silurante: «Qui il capo dei siluranti. Siamo bassi e lenti, e i suoi cannoni ci vedono.» |
| 1:51 | nuovo obiettivo: cannoni |  |
| 1:52 | il giocatore mitraglia kikuzuki |  |
| 1:52 |  | capo: «Due, hai ancora le armi di prua. Spazzale il ponte!» |
| 1:56 |  | mitragliere: «Si buttano a terra! Ancora, prima che si rialzino!» |
| 2:07 |  | silurante: «Un minuto al lancio. Spara ancora.» |
| 2:10 | il giocatore mitraglia kikuzuki |  |
| 2:28 |  | mitragliere: «Non spara più. Lassù non c'è nessuno in piedi.» |
| 2:28 | il giocatore mitraglia kikuzuki |  |
| 2:28 | obiettivo riuscito: cannoni |  |
| 2:40 |  | silurante: «Così va bene. Ci servono trenta secondi, dritti e in linea.» |
| 2:46 | il giocatore mitraglia kikuzuki |  |
| 3:07 |  | silurante: «Siluri in acqua! Adesso via di qui!» |
| 3:07 | comincia la fase siluri |  |
| 3:13 |  | silurante: «Il mio non si stacca. Non vuole scendere!» |
| 3:22 |  | capo: «Qui dentro non può virare. È troppo lunga per questa rada.» |
| 3:38 |  | mitragliere: «Dai. Dai!» |
| 4:05 |  | mitragliere: «Un siluro a segno! È già inclinata!» |
| 4:05 | nave colpita kikuzuki (siluria) |  |
| 4:05 | comincia la fase a_segno |  |
| 4:05 | punto di ripresa |  |
| 4:12 |  | mitragliere: «Si è fermata. Da questa rada non esce più.» |
| 4:19 |  | silurante: «Tre dei nostri hanno lanciato sulla nave da carico. I siluri le sono passati sotto.» |
| 4:27 |  | capo: «A tutte le squadriglie: che cosa abbiamo affondato?» |
| 4:27 | comincia la fase conta |  |
| 4:31 |  | esploratori: «Un incrociatore, due cacciatorpediniere, e almeno altre quattro!» |
| 4:37 |  | capo: «E tu, Due? Tu che cosa hai visto?» |
| 4:41 |  | io: «Una, signore. Una sola.» |
| 4:42 | obiettivo riuscito: nave |  |
| 4:42 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:53 | 0 | 80% | 0 |
| scarso | vittoria | 5:09 | 0 | 50% | 1 |
| medio | vittoria | 4:49 | 0 | 70% | 2 |
| bravo | vittoria | 4:49 | 0 | 83% | 3 |
| credulone | sconfitta | 4:46 | 0 | 64% | 0 |
| spettatore | sconfitta | 4:46 | 0 | 61% | 0 |
| abbattuto | sconfitta | 2:09 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Gli esploratori attaccarono alle 8:45, gli aerosiluranti dopo le 8:50, i bombardieri del VB-5 alle 9:00. Qui i siluranti arrivano per ultimi. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html) [F29](https://pacificeagles.net/the-tulagi-raid/)
- `ambiente.vento`: Le picchiate si facevano con il vento alle spalle, da circa 10.000 piedi (3.050 m), sganciando a 2.500 (760 m). [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html)
- `ambiente.rovesci`: Un fronte copriva Guadalcanal e il mare a sud: rovesci al mattino, raffiche da 17 a 35 nodi. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html)
- `giocatore.carico`: Tutti gli SBD portavano una bomba da 1.000 libbre. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html)
- `navi`: Il posamine Okinoshima era ormeggiato con i cacciatorpediniere Kikuzuki e Yuzuki al fianco; i piloti lo presero per un incrociatore leggero. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html) [F29](https://pacificeagles.net/the-tulagi-raid/)
- `inneschi.quattro`: Gli esploratori dichiararono quattro bombe a segno: nessuna aveva colpito. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html) [F29](https://pacificeagles.net/the-tulagi-raid/)
- `inneschi.appanna`: Passando dall'aria fredda a quella calda i mirini a cannocchiale si appannavano. Si rimediava attaccando da quote più basse. [F29](https://pacificeagles.net/the-tulagi-raid/)
- `inneschi.non_si_stacca`: Sette TBD attaccarono le tre navi ormeggiate; uno non riuscì a sganciare. Un siluro colpì il Kikuzuki, che aveva acceso le caldaie e cominciava a muoversi. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html) [F29](https://pacificeagles.net/the-tulagi-raid/)
- `inneschi.sotto`: Tre TBD attaccarono la nave da carico Azumasan Maru: i siluri passarono sotto la chiglia e scoppiarono sulla spiaggia. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html) [F29](https://pacificeagles.net/the-tulagi-raid/)
- `inneschi.due_e_quattro`: I piloti riferirono affondati due cacciatorpediniere, una nave da carico e quattro cannoniere, più un incrociatore leggero sul fondo fino al ponte. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-2.html)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario in più nella formazione del VB-5
- I siluranti qui arrivano dopo i bombardieri, e aspettano di sapere che cosa è stato colpito
- Il ritorno a guardare, le raffiche sul ponte e il tentativo di uscire dalla rada sono costruiti per il gioco
- Distanze e tempi compressi, contraerea dosata per la difficoltà; le frasi alla radio
