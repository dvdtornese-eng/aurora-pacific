# op6-m3 · Il porto di Rabaul

*SIMPSON HARBOR. Simpson Harbor, Rabaul, 5 novembre 1943. Ore 10:50.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op06.md).

**Colpisci un incrociatore che non brucia ancora, poi esci dal porto con gli altri.** Una bomba per nave: chi brucia è già fatto. Si lascia l'incrociatore colpito, anche se basterebbe un'altra bomba per affondarlo, e se ne cerca uno intero.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | giocatore | Da dietro la formazione: i Dauntless scavalcano l'orlo del vulcano e il porto si apre. Suono: molti motori insieme. |
| 3.6-6.8 | giocatore | Il Dauntless di fianco, il mitragliere seduto all'indietro: è lui che parla dei matrimoni. Suono: vento nella cabina aperta. |
| 6.8-10.0 | giocatore | Da sotto il muso: la bomba appesa. Suono: la voce del comandante, calma. |
| 10.0-14.0 | giocatore | Dietro al giocatore: tutto il porto, le scie bianche delle navi che si muovono. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 3700, -1500 | 1650 | 249 | 82 | il giocatore |
| capo | 1 sbd | +240, -95, -10 da giocatore |  |  |  | rotta |
| primi | 2 sbd | +110, +150, +25 da giocatore |  |  |  | rotta |
| due | 1 sbd | -55, +60, +8 da giocatore |  |  |  | segui giocatore |
| avenger | 3 tbf | 4300, -2300 | 1020 | 245 | 80 | rotta |
| hellcat | 2 f6f | -150, -210, +130 da giocatore |  |  |  | scorta giocatore |
| zero | 3 a6m | 700, 2400 | 2150 | 20 | 95 | rotta |
| altri | 3 a6m | 5200, 2600 | 620 | 230 | 105 | attacca due |
| ultimi | 2 a6m | 5200, 2600 | 620 | 230 | 105 | attacca giocatore |
| caccia | 2 f6f | 7500, 5200 | 1300 | 280 | 130 | attacca altri, ultimi |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| maya | incrociatore | -1650, -950 | 95 | 0 |
| takao | incrociatore | -1350, 350 | 150 | 5 |
| atago | incrociatore | -2150, 1000 | 140 | 4 |
| mogami | incrociatore | -850, 2150 | 152 | 11 |
| chikuma | incrociatore | 1250, 4700 | 118 | 13 |
| noshiro | incrociatore | -1900, 2150 | 125 | 6 |
| fujinami | cacciatorpediniere | -650, 900 | 165 | 9 |
| cisterna | trasporto | -1650, -820 | 95 | 0 |

Finché manca il modello giusto: `maya` usa `mogami`, `takao` usa `mogami`, `atago` usa `mogami`, `chikuma` usa `mogami`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: zoppi |  |
| 0:01 |  | capo: «Ecco il porto. Tutti gli incrociatori che ci avevano promesso, e anche di più.» |
| 0:06 |  | mitragliere: «Tutti fermi. Io fotografavo matrimoni, e in posa così non ci stava mai nessuno.» |
| 0:13 |  | comandante: «Il comandante a tutti. Non ne voglio uno a fondo. Li voglio tutti zoppi.» |
| 0:20 |  | comandante: «Una bomba per nave. Quella che brucia è già fatta. Passate alla prossima.» |
| 0:26 |  | mitragliere: «Zero sopra di noi! Girano, e non scendono!» |
| 0:30 |  | comandante: «Aspettano che ci sparpagliamo. E noi non ci sparpagliamo. Stretti.» |
| 0:32 | comincia la fase picchiata |  |
| 0:36 |  | capo: «Ci siamo! Uno a testa! Giù!» |
| 0:39 |  | due: «Ci sparano anche con i cannoni grossi!» |
| 0:43 |  | mitragliere: «Il nostro è quello davanti! È ancora intero!» |
| 0:59 | nave colpita maya (copione) |  |
| 0:59 |  | capo: «Il primo brucia! Lasciatelo stare, è fatto!» |
| 1:07 | il giocatore sgancia su takao |  |
| 1:13 | nave colpita maya (capo) |  |
| 1:16 | nave colpita maya (capo) |  |
| 1:24 | nave colpita atago (primi) |  |
| 1:25 | il giocatore sgancia su takao |  |
| 1:27 | nave colpita atago (primi) |  |
| 1:27 |  | mitragliere: «Preso! Fermo così... ecco la foto!» |
| 1:27 | nave colpita takao (giocatore) |  |
| 1:27 | comincia la fase uno |  |
| 1:31 |  | mitragliere: «Siamo più bassi dei loro ponti! Vedo i bottoni delle giacche!» |
| 1:34 | nuovo obiettivo: secondo |  |
| 1:37 |  | mitragliere: «Ancora una e va a fondo!» |
| 1:40 |  | comandante: «Lascialo. Uno zoppo tiene occupato un cantiere intero. Il prossimo!» |
| 1:45 |  | mitragliere: «Ce n'è uno che scappa verso l'uscita! Neanche un graffio!» |
| 2:03 | il giocatore sgancia su mogami |  |
| 2:04 |  | comandante: «E due. Questo sì che è lavorare.» |
| 2:04 | nave colpita mogami (giocatore) |  |
| 2:04 | comincia la fase senza_bombe |  |
| 2:04 | comincia la fase due |  |
| 2:04 | obiettivo riuscito: secondo |  |
| 2:07 | comincia la fase uscita |  |
| 2:07 | punto di ripresa |  |
| 2:07 | perde carburante due |  |
| 2:08 |  | due: «Mi hanno preso. Perdo benzina. Voi andate.» |
| 2:12 | nuovo obiettivo: accanto |  |
| 2:12 |  | capo: «Chi resta solo, qui, non torna. Qualcuno gli stia accanto.» |
| 2:16 | entra altri |  |
| 2:19 |  | mitragliere: «Tre Zero! Hanno visto la scia bianca!» |
| 2:20 | comincia la fase zero |  |
| 2:27 |  | mitragliere: «Stringiti a lui! In due spariamo il doppio!» |
| 2:32 |  | due: «Vi vedo. Siete così vicini che vi leggo il numero.» |
| 2:38 |  | mitragliere: «Lo lasciano andare! Così, insieme!» |
| 2:38 | cade altri (copione) |  |
| 2:38 | obiettivo riuscito: accanto |  |
| 2:40 | cade altri (giocatore) |  |
| 2:45 |  | mitragliere: «Altri due, dal vulcano! Questi vogliono noi!» |
| 2:45 | entra ultimi |  |
| 3:04 |  | mitragliere: «Ne ho uno in posa! Vola dritto, solo un secondo!» |
| 3:10 |  | caccia: «Qui Hellcat. Voi andate a casa. A questi pensiamo noi.» |
| 3:10 | cade altri (giocatore) |  |
| 3:10 | entra caccia |  |
| 3:40 |  | comandante: «Facciamo i conti. Quanti ne avete affondati?» |
| 3:40 | comincia la fase fuori |  |
| 3:42 | obiettivo riuscito: zoppi |  |
| 3:42 | esito: vittoria |  |
| 3:45 |  | mitragliere: «Nessuno, signore. Ho le foto.» |
| 3:49 |  | comandante: «Perfetto.» |
| 3:53 |  | due: «E io? Come sono venuto?» |
| 3:57 |  | mitragliere: «Mosso.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:51 | 0 | 88% | 0 |
| scarso | vittoria | 4:07 | 0 | 50% | 2 |
| medio | vittoria | 4:06 | 2 | 71% | 3 |
| bravo | vittoria | 3:10 | 2 | 87% | 3 |
| insistente | vittoria | 3:42 | 2 | 81% | 1 |
| con_le_bombe | sconfitta | 2:51 | 0 | 88% | 0 |
| solitario | sconfitta | 3:41 | 0 | 86% | 0 |
| abbattuto | sconfitta | 3:22 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 5 novembre 1943: 97 aerei di Saratoga e Princeton colpiscono le navi in porto a Rabaul. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-024/h-024-1.html) [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `ambiente.ora`: Il gruppo arrivò sul bersaglio alle 10:50, con cielo quasi sereno e visibilità ottima. [F30](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/s/solomon-islands-campaign-xii-the-bougainville-landing-and-the-battle-of-empress-augusta-bay-27oct-2nov-1943.html)
- `inneschi.una_a_testa`: L'ordine era danneggiare seriamente più navi possibile, soprattutto incrociatori, non affondarne poche. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf) [F5](https://www.usni.org/magazines/naval-history-magazine/2013/july/pearl-harbor-reverse)
- `inneschi.stretti`: Gli Zero aspettavano che la formazione si dividesse; il comandante la tenne unita dentro la contraerea fino all'ultimo. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-024/h-024-1.html)
- `inneschi.cannoni_grossi`: Un incrociatore sparò anche con i cannoni principali contro gli Avenger. [F15](https://ibiblio.org/hyperwar/USMC/II/USMC-II-III-3.html)
- `navi.maya`: La Maya fu colpita da un picchiatore del Bombing 12 e bruciò in sala macchine. [F39](https://www.combinedfleet.com/maya_t.htm) [F40](http://www.ibiblio.org/hyperwar/AAF/USSBS/IJO/IJO-82.html)
- `inneschi.bottoni`: All'uscita i picchiatori passarono bassi fra le navi e sopra di loro, sotto un fuoco fittissimo. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)
- `inneschi.tre_zero`: Usciti dalla contraerea, i bombardieri furono assaliti dai caccia, che li inseguirono fin nel canale di San Giorgio. [F2](https://www.govinfo.gov/content/pkg/GOVPUB-D221-PURL-gpo172671/pdf/GOVPUB-D221-PURL-gpo172671.pdf)

**Inventato per il gioco:**

- Il comandante, il capo, il gregario e il mitragliere fotografo, con tutto ciò che si dicono.
- Le posizioni e le rotte delle navi nel porto.
- Il giocatore porta una bomba da 500 libbre e due da 100, invece di una sola da 1.000, per poter sbagliare e per colpire due navi.
- Che cosa colpisce il giocatore: la Takao e la Mogami furono davvero colpite, ma non da lui.
- Il gregario che perde benzina e gli Zero che seguono la scia: è la nostra versione di «chi resta solo è perduto».
- Maya, Takao, Atago e Chikuma hanno in gioco il modello della Mogami, che è di un'altra classe, finché non c'è il loro.
