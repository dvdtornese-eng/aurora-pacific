# op7-m2 · Caccia nel buio

*NIGHT HUNTERS. Cinquanta miglia a ovest di Tarawa, 26 novembre 1943. Niente luna.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op07.md).

**Trova i bombardieri nel buio e fermali prima delle navi.** Trovare i bombardieri nel buio dalle sole fiammelle dei loro scarichi.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_1 | La portaerei senza una luce: una sagoma nera e la schiuma della prua. Suono: l'acqua tagliata, e nient'altro. |
| 3.6-6.8 | gregario_1 | Dietro all'Avenger: due fiammelle azzurre sotto il muso e il resto è nero. Suono: un motore pesante, il ronzio dello schermo. |
| 6.8-10.2 | nemico_1 | Da dietro ai bimotori: coppie di fiammelle ben larghe, una fila davanti all'altra. È quello che si dovrà cercare. Suono: tanti motori bassi, lontani. |
| 10.2-13.0 | giocatore | Dietro al giocatore, e davanti non c'è niente da vedere. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | -10090, -12000 | 330 | 140 | 118 | il giocatore |
| capo | 1 tbf | +170, -70, +12 da giocatore |  |  | 116 | rotta |
| tre | 1 f6f | +40, +75, +8 da giocatore |  |  |  | segui capo |
| quattro | 1 f6f | -2600, -3200 | 450 | 180 | 100 | segui capo |
| fila_c | 2 g4m | -9000, -10700 | 130 | 140 | 90 | rotta |
| fila_b | 2 g4m | -8890, -10570 | 135 | 140 | 90 | rotta |
| fila_a | 2 g4m | -8780, -10440 | 130 | 140 | 90 | rotta |
| assalto | 4 g4m | -9900, -2400 | 60 | 100 | 92 | silura enterprise |
| coda | 1 g4m | -2600, -3900 | 480 | 180 | 100 | segui capo |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| enterprise | portaerei | 0, 0 | 170 | 20 |
| belleauwood | portaerei | 1250, -420 | 170 | 20 |
| fletcher | cacciatorpediniere | -1500, 700 | 170 | 20 |
| boyd | cacciatorpediniere | -1250, -1150 | 170 | 20 |

Finché manca il modello giusto: `enterprise` usa `yorktown`, `belleauwood` usa `yorktown`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase nel_buio |  |
| 0:00 | nuovo obiettivo: navi |  |
| 0:00 |  | controllo: «Contatti a nord-ovest. Tanti, bassi. Vengono da noi.» |
| 0:06 |  | radar: «Li ho. Quattro... no, sei. Dritti davanti. Un miglio.» |
| 0:13 |  | capo: «Io guardo lo schermo, voi guardate fuori. Fiammelle azzurre, a coppie.» |
| 0:13 | comincia la fase fiammelle |  |
| 0:19 |  | radar: «Mezzo miglio. Appena più in basso di noi.» |
| 0:28 |  | tre: «Io vedo solo nero. Nero e altro nero.» |
| 0:33 | riconosciuto fila_c |  |
| 0:33 | comincia la fase addosso |  |
| 0:33 |  | tre: «Fiammelle! Due... quattro... sono loro! Sono lì!» |
| 0:38 |  | capo: «Non ci hanno visti. Vai vicino, Due. Più vicino di quanto ti piace.» |
| 0:39 | riconosciuto fila_b |  |
| 0:42 | cade fila_c (giocatore) |  |
| 0:42 | comincia la fase si_aprono |  |
| 0:43 | riconosciuto fila_a |  |
| 0:43 |  | radar: «Si aprono! Due a sinistra, due a destra, due tirano dritto!» |
| 0:48 |  | tre: «È esploso! Brucia ancora, giù sull'acqua!» |
| 0:53 |  | radar: «Quei due che tirano dritto vanno sulle navi. Si abbassano.» |
| 0:53 | cade fila_a (giocatore) |  |
| 1:16 |  | controllo: «Luci sull'acqua, davanti alla prua! Segnano la strada a qualcuno!» |
| 1:16 | cade fila_a (giocatore) |  |
| 1:16 | comincia la fase luci |  |
| 1:16 | bersaglio perso: luce_1 |  |
| 1:16 | bersaglio perso: luce_2 |  |
| 1:16 | entra assalto |  |
| 1:16 | punto di ripresa |  |
| 1:21 |  | capo: «Tre, Due! E dicevano che di notte non si poteva.» |
| 1:26 |  | radar: «Altri quattro, da ovest! A pelo d'acqua!» |
| 1:31 |  | capo: «Restagli sopra. Dall'alto le fiammelle si vedono, sull'acqua nera.» |
| 1:44 |  | tre: «Eccoli! Tutti in fila, come lampioni!» |
| 1:45 | riconosciuto assalto |  |
| 1:53 | cade assalto (giocatore) |  |
| 2:01 |  | capo: «Vanno ancora dentro. Dritti, bassi, affiancati. Due, mettiti fra loro e la nave!» |
| 2:16 | cade assalto (giocatore) |  |
| 2:27 |  | controllo: «A tutte le navi, fuoco! Hellcat, attenti alle traccianti!» |
| 2:40 | cade assalto (giocatore) |  |
| 2:47 |  | controllo: «Duemilacinquecento metri! Sono quasi a tiro di siluro!» |
| 3:03 |  | capo: «Basta così. Accendo le luci. Venite da me.» |
| 3:03 | cade assalto (giocatore) |  |
| 3:03 | comincia la fase quale |  |
| 3:03 | entra quattro |  |
| 3:03 | entra coda |  |
| 3:03 | obiettivo riuscito: navi |  |
| 3:10 |  | radar: «Dietro di noi ne ho due. Uno è il Quattro, ha la radio rotta. E l'altro?» |
| 3:10 | nuovo obiettivo: quale |  |
| 3:11 | riconosciuto coda |  |
| 3:11 | comincia la fase uno_solo |  |
| 3:16 |  | tre: «Due motori! Quello non è nostro!» |
| 3:20 |  | capo: «Conta le fiammelle prima di sparare, Due. Un motore solo, è nostro.» |
| 3:20 | cade coda (giocatore) |  |
| 3:20 | riconosciuto quattro |  |
| 3:20 | comincia la fase a_casa |  |
| 3:20 | obiettivo riuscito: quale |  |
| 3:22 | esito: vittoria |  |
| 3:25 |  | capo: «Era lì da un pezzo. E noi guardavamo avanti.» |
| 3:30 |  | controllo: «Lo schermo è pulito. Lo ripeto, perché non ci credo. Pulito.» |
| 3:37 |  | controllo: «Tornate a casa. Luci non ve ne possiamo dare. Seguite la scia.» |
| 3:42 |  | tre: «Ah. Adesso viene il difficile.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:26 | 0 | 100% | 0 |
| scarso | vittoria | 4:17 | 7 | 64% | 3 |
| medio | vittoria | 3:44 | 8 | 84% | 3 |
| bravo | vittoria | 4:12 | 4 | 89% | 3 |
| non_cerca | vittoria | 3:37 | 8 | 89% | 3 |
| solo_i_primi | sconfitta | 4:28 | 3 | 83% | 0 |
| non_conta | vittoria | 4:20 | 7 | 85% | 2 |
| abbattuto | sconfitta | 1:53 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 26 novembre 1943: la prima caccia notturna partita da una portaerei che trovò il nemico, attorno al gruppo della Enterprise. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html) [F15](https://www.ibiblio.org/hyperwar/USN/ships/dafs/CV/cv6.html)
- `ambiente.ora`: Tramonto verso le 18:17 (misurato la sera prima), niente luna, notte scura, mare calmo; gli attacchi cominciarono verso le 19:00. Il Fletcher la dice coperta: qui si vede qualche stella, per dare un orizzonte a chi vola. [F25](http://ussfletcher.org/history/tarawa.html) [F26](https://battleshipnc.com/night-air-action)
- `gruppi.capo`: La squadra era un Avenger con il radar e due Hellcat: il radar li portava vicino, poi servivano gli occhi. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html) [F6](https://www.americanheritage.com/ohares-last-flight)
- `gruppi.fila_c.pos`: L'uomo del radar dell'Avenger ne contò dodici, in due file di sei; il pilota li vide a circa duecento metri. Qui sono sei all'inizio, quattro dopo e uno alla fine. [F6](https://www.americanheritage.com/ohares-last-flight)
- `gruppi.fila_a.rotta`: Il primo attacco arrivava da nord-ovest, a circa 180 nodi, fra 100 e 150 metri d'altezza. [F25](http://ussfletcher.org/history/tarawa.html)
- `gruppi.assalto`: Una decina di attacchi da molte direzioni, con trenta o quaranta aerei secondo il Fletcher; almeno due aerei caddero davanti alla sua contraerea. [F25](http://ussfletcher.org/history/tarawa.html)
- `gruppi.coda`: Un bimotore solitario seguì le fiammelle degli Hellcat fino all'Avenger, mentre i tre aerei si riunivano con le luci accese. [F6](https://www.americanheritage.com/ohares-last-flight) [F24](https://www.usni.org/magazines/proceedings/1997/february/what-happened-butch)
- `bersagli`: Gli aerei in ricognizione lasciarono luci galleggianti che bruciavano sull'acqua per segnare la strada, e lanciarono bengala. [F25](http://ussfletcher.org/history/tarawa.html) [F26](https://battleshipnc.com/night-air-action)
- `navi.enterprise.rotta`: Alle 19:00 il gruppo navigava verso 170 gradi a 20 nodi. [F25](http://ussfletcher.org/history/tarawa.html)
- `navi`: Nel gruppo c'erano la Enterprise, la Belleau Wood, le corazzate Indiana e North Carolina e i cacciatorpediniere Fletcher e Boyd. Qui quattro navi, in posti scelti per il gioco. [F6](https://www.americanheritage.com/ohares-last-flight) [F25](http://ussfletcher.org/history/tarawa.html) [F26](https://battleshipnc.com/night-air-action)
- `obiettivi.navi`: Il gruppo respinse l'attacco con la contraerea, le virate e i caccia notturni. [F25](http://ussfletcher.org/history/tarawa.html) [F26](https://battleshipnc.com/night-air-action)
- `inneschi.primo`: Il primo bimotore esplose e continuò a bruciare sull'acqua: una macchia rossa sul mare nero. [F6](https://www.americanheritage.com/ohares-last-flight)
- `inneschi.ponte_buio`: Si tornava su una portaerei senza luci. [F6](https://www.americanheritage.com/ohares-last-flight)

**Inventato per il gioco:**

- La sezione del giocatore è inventata: è una seconda squadra e non prende il posto di O'Hare né di Skon.
- Quanti sono i bombardieri in ogni gruppo, le rotte e i tempi: quella notte durò tre ore, qui quattro minuti e mezzo.
- L'Hellcat con la radio rotta e il bimotore da distinguere: prendono spunto dalla riunione vera, ma non raccontano la fine di O'Hare, di cui si parla solo nel debriefing.
- Le stelle: la notte vera era coperta.
