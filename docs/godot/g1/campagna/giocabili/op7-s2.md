# op7-s2 · Bombe al buio

*MIDNIGHT AVENGERS. Laguna di Truk, 18 febbraio 1944. Tre ore prima dell'alba.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op07.md).

**Colpisci almeno due navi.** Capire al buio, dalla sagoma, dall'acqua intorno e da ciò che dice l'uomo del radar, quale eco è una nave e quale un isolotto.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | gregario_1 | Dietro al primo Avenger, basso sul mare nero: si vedono solo la sagoma e le due fiammelle azzurre degli scarichi. Suono: un motore solo, cupo; nessuna voce per un secondo. |
| 3.8-7.2 | nave_1 | Un mercantile senza luci, dal pelo dell'acqua, che si muove piano. Non ci ha ancora sentiti. Suono: una macchina lenta, acqua contro il ferro. |
| 7.2-10.0 | giocatore | La pancia dell'Avenger: lì dentro, senza finestrino, c'è l'uomo del radar. Suono: il motore pesante, il ronzio dello schermo. |
| 10.0-13.0 | giocatore | Dietro al giocatore: davanti la riga di schiuma della barriera, il varco, e due macchie scure che non si capisce che cosa siano. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 tbf | 24300, -13000 | 130 | 210 | 88 | il giocatore |
| capo | 1 tbf | +420, +150, +25 da giocatore |  |  | 96 | rotta |
| tre | 1 tbf | +130, +330, +45 da giocatore |  |  | 96 | segui capo |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| a | trasporto | 21950, -9250 | 85 | 8 |
| b | trasporto | 20130, -6130 | 195 | 0 |
| c | trasporto | 18260, -2940 | 195 | 0 |
| d | trasporto | 15600, 3300 | 190 | 0 |
| bruciata | trasporto | 17960, -2420 | 300 | 0 |

Finché manca il modello giusto: `mercantile` usa `trasporto`, `cisterna` usa `trasporto`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase barriera |  |
| 0:00 | strumenti spenti: mappa |  |
| 0:00 | nuovo obiettivo: bombe |  |
| 0:00 |  | capo: «Ecco la barriera. Spegnete tutto, anche la carta. Uno per volta.» |
| 0:06 |  | radar: «Due echi davanti al passaggio. Sul mio schermo sono uguali.» |
| 0:13 |  | radar: «Un momento. Il più vicino si muove. Le isole non si muovono.» |
| 0:20 |  | capo: «Una bomba per nave. Bassi e dritti.» |
| 0:30 |  | mitragliere: «Vedo gli alberi! È una nave. Vai!» |
| 0:42 | il giocatore sgancia su a |  |
| 0:42 |  | mitragliere: «Bomba fuori!» |
| 0:43 | comincia la fase laguna |  |
| 0:43 | punto di ripresa |  |
| 0:44 | strumenti spenti: mappa |  |
| 0:46 | nave colpita a (giocatore) |  |
| 0:46 | bersaglio perso: a |  |
| 0:46 |  | mitragliere: «Presa! Brucia! Adesso ci si vede. Anche noi.» |
| 0:50 |  | mitragliere: «Vedi l'altra eco? Acqua chiara e schiuma tutt'intorno. Quella è un isolotto.» |
| 0:56 |  | radar: «Una nuova eco, davanti. Ferma. Che cos'è, non te lo so dire.» |
| 1:08 |  | mitragliere: «Niente schiuma. Intorno l'acqua è nera.» |
| 1:21 |  | mitragliere: «Andata!» |
| 1:21 | il giocatore sgancia su b |  |
| 1:22 | comincia la fase fuoco |  |
| 1:22 | nave colpita bruciata (copione) |  |
| 1:22 | nave colpita bruciata (copione) |  |
| 1:22 | nave colpita bruciata (copione) |  |
| 1:23 |  | capo: «La mia brucia. Guardate che cosa c'è davanti al fuoco.» |
| 1:28 |  | mitragliere: «Acqua. La prossima volta aspetta un attimo di più.» |
| 1:32 |  | tre: «Su Moen si sono svegliati! Mirano alle fiamme dei nostri scarichi!» |
| 1:46 |  | mitragliere: «Una sagoma nera contro il fuoco. Alberi. Un fumaiolo.» |
| 2:00 |  | mitragliere: «Bomba fuori!» |
| 2:00 | il giocatore sgancia su c |  |
| 2:01 | comincia la fase altra_eco |  |
| 2:01 | punto di ripresa |  |
| 2:01 |  | radar: «Ci resta una bomba.» |
| 2:02 | strumenti spenti: mappa |  |
| 2:04 |  | mitragliere: «Colpita! Adesso i fuochi sono due.» |
| 2:04 | nave colpita c (giocatore) |  |
| 2:04 | bersaglio perso: c |  |
| 2:06 | nuovo obiettivo: quale |  |
| 2:07 |  | radar: «Un'altra eco. Grande come le altre, ferma. Mi servono i tuoi occhi.» |
| 2:21 |  | mitragliere: «Guarda l'acqua che ha intorno, prima di sganciare.» |
| 2:33 |  | radar: «Allora? Che cos'è?» |
| 2:38 |  | mitragliere: «Sabbia! È un isolotto! Hai fatto bene a guardare.» |
| 2:38 | comincia la fase ultima_eco |  |
| 2:38 | obiettivo riuscito: quale |  |
| 2:44 |  | radar: «Ancora una, davanti a Dublon. Ferma anche questa.» |
| 2:59 |  | mitragliere: «Acqua nera. Alberi. Questa è vera.» |
| 3:11 |  | mitragliere: «Bomba fuori!» |
| 3:11 | il giocatore sgancia su d |  |
| 3:13 | comincia la fase ultimo_giro |  |
| 3:15 |  | mitragliere: «Una petroliera! Guarda! Si vede tutta la laguna!» |
| 3:15 | nave colpita d (giocatore) |  |
| 3:15 | nave colpita d (copione) |  |
| 3:15 | nave colpita d (copione) |  |
| 3:15 | nave colpita d (copione) |  |
| 3:15 | bersaglio perso: d |  |
| 3:15 | comincia la fase vuoti |  |
| 3:18 | obiettivo riuscito: bombe |  |
| 3:18 | esito: vittoria |  |
| 3:18 | comincia la fase fuori |  |
| 3:20 |  | capo: «Può bastare. Tutti fuori, a est, oltre la barriera.» |
| 3:25 |  | radar: «Il chiarore arriva fin qui dentro. Per una volta il radar non serve.» |
| 3:32 |  | capo: «Contiamoci. Eravamo dodici.» |
| 3:36 |  | tre: «Undici. Ho contato due volte.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:58 | 0 | 95% | 0 |
| scarso | vittoria | 3:43 | 0 | 84% | 2 |
| medio | vittoria | 3:43 | 0 | 89% | 3 |
| bravo | vittoria | 3:43 | 0 | 95% | 3 |
| distratto | vittoria | 3:18 | 0 | 93% | 1 |
| cieco | sconfitta | 3:01 | 0 | 93% | 0 |
| prudente | vittoria | 3:43 | 0 | 92% | 3 |
| avaro | vittoria | 5:09 | 0 | 85% | 2 |
| abbattuto | sconfitta | 1:44 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Decollo alle 02:07 secondo uno storico della Marina, alle 04:10 secondo la storia della Enterprise: due ore di differenza, come fra l'ora del posto e quella delle navi. Il bersaglio era a circa cento miglia: qui si arriva un'ora dopo. [F22](https://www.usni.org/magazines/naval-history/1994/february/hail-storm-truk) [F23](https://www.cv6.us/history/1944/truk)
- `giocatore`: Dodici TBF-1C della VT-10 della Enterprise con il radar, quattro bombe da 500 libbre ciascuno, guidati dal secondo della squadriglia. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html) [F9](https://www.usni.org/magazines/naval-history-magazine/2014/january/two-birds-one-hailstone) [F22](https://www.usni.org/magazines/naval-history/1994/february/hail-storm-truk) [F23](https://www.cv6.us/history/1944/truk)
- `giocatore.pos`: Passaggi a circa 250 piedi (76 metri) e 180 nodi, bomba decisa dal pilota con l'aiuto del radar. [F22](https://www.usni.org/magazines/naval-history/1994/february/hail-storm-truk) [F23](https://www.cv6.us/history/1944/truk)
- `bersagli`: I tanti isolotti di corallo confondevano il radar; due bombe finirono su isolotti scambiati per navi. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html) [F23](https://www.cv6.us/history/1944/truk)
- `contraerea`: Le batterie di terra spararono molto e male; le navi aspettarono che gli aerei fossero a meno di 400 iarde. [F23](https://www.cv6.us/history/1944/truk)
- `inneschi.svegli`: Li scoprirono mentre passavano la barriera anche per le fiamme degli scarichi, che gli schermi non nascondevano. [F22](https://www.usni.org/magazines/naval-history/1994/february/hail-storm-truk)
- `navi.d`: Tredici bombe su quarantotto affondarono due petroliere e sei mercantili; altri sei furono danneggiati. [F23](https://www.cv6.us/history/1944/truk)
- `inneschi.undici`: Un Avenger non tornò. [F22](https://www.usni.org/magazines/naval-history/1994/february/hail-storm-truk) [F23](https://www.cv6.us/history/1944/truk)

**Inventato per il gioco:**

- Il giocatore, il suo equipaggio, il capo, il Tre e tutte le parole alla radio.
- Le navi, i loro posti e che una stesse uscendo dal passo. Gli isolotti sono al loro posto vero, sulla mappa di oggi.
- Che ogni nave affondi con una bomba, e che la petroliera esploda subito: le bombe avevano la spoletta ritardata.
- Tutto in meno di quattro minuti: quella notte ne passarono circa quaranta.
