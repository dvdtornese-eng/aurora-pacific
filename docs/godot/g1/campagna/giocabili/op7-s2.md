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
| giocatore | 1 tbf | 27600, -12550 | 130 | 246 | 88 | il giocatore |
| capo | 1 tbf | +420, +150, +25 da giocatore |  |  | 96 | rotta |
| tre | 1 tbf | +130, +330, +45 da giocatore |  |  | 96 | segui capo |
| quarto | 2 tbf | 27000, -2600 | 130 | 268 | 92 | bombarda rada_5, rada_4 |
| quinto | 2 tbf | 15800, 5200 | 150 | 350 | 92 | bombarda rada_7, rada_6 |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| rada_1 | trasporto | 21600, -5600 | 195 | 0 |
| rada_2 | trasporto | 17200, -6100 | 160 | 0 |
| rada_3 | trasporto | 20100, -2100 | 210 | 0 |
| a | trasporto | 23500, -11270 | 75 | 8 |
| b | trasporto | 20260, -7100 | 195 | 0 |
| c | trasporto | 18700, -3900 | 195 | 0 |
| d | trasporto | 16300, -760 | 215 | 0 |
| bruciata | trasporto | 18400, -3380 | 300 | 0 |
| rada_4 | trasporto | 22700, -900 | 200 | 0 |
| rada_5 | trasporto | 24400, -2700 | 170 | 0 |
| rada_6 | trasporto | 14900, -5600 | 215 | 0 |
| rada_7 | trasporto | 14400, -2500 | 190 | 0 |

Finché manca il modello giusto: `mercantile` usa `trasporto`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase barriera |  |
| 0:00 | strumenti spenti: mappa |  |
| 0:00 | nuovo obiettivo: bombe |  |
| 0:00 |  | capo: «Ecco la barriera. Spegnete tutto, anche la carta. Uno per volta.» |
| 0:06 |  | radar: «Due echi davanti, sulla barriera. Sul mio schermo sono uguali.» |
| 0:13 |  | radar: «Un momento. Il più vicino si muove. Le isole non si muovono.» |
| 0:20 |  | capo: «Una bomba per nave. Bassi e dritti.» |
| 0:28 |  | mitragliere: «Vedo gli alberi! È una nave. Vai!» |
| 0:40 | il giocatore sgancia su a |  |
| 0:40 |  | mitragliere: «Bomba fuori!» |
| 0:41 | comincia la fase altra_eco |  |
| 0:41 | punto di ripresa |  |
| 0:42 | strumenti spenti: mappa |  |
| 0:44 | nave colpita a (giocatore) |  |
| 0:44 | bersaglio perso: a |  |
| 0:44 | nuovo obiettivo: quale |  |
| 0:44 |  | mitragliere: «Presa! Brucia! Adesso ci si vede. Anche noi.» |
| 0:48 |  | radar: «Resta l'altra eco. Grande uguale, ferma. Mi servono i tuoi occhi.» |
| 0:50 | nave colpita rada_5 (quarto) |  |
| 0:50 | bersaglio perso: rada_5 |  |
| 0:50 | nave colpita rada_4 (quarto) |  |
| 0:50 | bersaglio perso: rada_4 |  |
| 0:55 |  | mitragliere: «Guarda l'acqua che ha intorno, prima di sganciare.» |
| 1:02 |  | radar: «Allora? Che cos'è?» |
| 1:13 | comincia la fase laguna |  |
| 1:13 | obiettivo riuscito: quale |  |
| 1:13 |  | mitragliere: «Sabbia! È un isolotto! Hai fatto bene a guardare.» |
| 1:18 |  | mitragliere: «Acqua chiara e schiuma tutt'intorno. Ricordatela: così è un isolotto.» |
| 1:24 |  | radar: «Una nuova eco, a sud. Ferma anche questa. Che cos'è, non te lo so dire.» |
| 1:33 |  | mitragliere: «Niente schiuma. Intorno l'acqua è nera.» |
| 1:46 |  | mitragliere: «Andata!» |
| 1:46 | il giocatore sgancia su b |  |
| 1:47 | comincia la fase fuoco |  |
| 1:47 | nave colpita bruciata (copione) |  |
| 1:47 | nave colpita bruciata (copione) |  |
| 1:47 | nave colpita bruciata (copione) |  |
| 1:47 | punto di ripresa |  |
| 1:48 | strumenti spenti: mappa |  |
| 1:48 |  | capo: «La mia brucia. Guardate che cosa c'è davanti al fuoco.» |
| 1:53 |  | mitragliere: «Acqua. La prossima volta aspetta un attimo di più.» |
| 1:57 |  | tre: «Su Moen si sono svegliati! Mirano alle fiamme dei nostri scarichi!» |
| 1:57 | nave colpita rada_7 (quinto) |  |
| 1:57 | bersaglio perso: rada_7 |  |
| 1:57 | nave colpita rada_6 (quinto) |  |
| 2:10 |  | mitragliere: «Una sagoma nera contro il fuoco. Alberi. Un fumaiolo.» |
| 2:23 |  | mitragliere: «Bomba fuori!» |
| 2:24 | il giocatore sgancia su c |  |
| 2:25 | comincia la fase ultima_eco |  |
| 2:25 |  | radar: «Ci resta una bomba.» |
| 2:28 |  | mitragliere: «Colpita! Adesso i fuochi sono due.» |
| 2:28 | nave colpita c (giocatore) |  |
| 2:28 | bersaglio perso: c |  |
| 2:31 |  | tre: «Ma chi è che le prende tutte? Lasciatemene una.» |
| 2:35 |  | radar: «Ancora una, davanti a Dublon. Ferma anche questa.» |
| 2:53 |  | mitragliere: «Acqua nera. Alberi. Questa è vera.» |
| 3:05 |  | mitragliere: «Bomba fuori!» |
| 3:05 | il giocatore sgancia su d |  |
| 3:07 | comincia la fase ultimo_giro |  |
| 3:09 |  | mitragliere: «Una petroliera! Guarda! Si vede tutta la laguna!» |
| 3:09 | nave colpita d (giocatore) |  |
| 3:09 | nave colpita d (copione) |  |
| 3:09 | nave colpita d (copione) |  |
| 3:09 | nave colpita d (copione) |  |
| 3:09 | bersaglio perso: d |  |
| 3:09 | comincia la fase vuoti |  |
| 3:12 | obiettivo riuscito: bombe |  |
| 3:12 | esito: vittoria |  |
| 3:12 | comincia la fase fuori |  |
| 3:14 |  | capo: «Può bastare. Tutti fuori, a est, oltre la barriera.» |
| 3:19 |  | radar: «Il chiarore arriva fin qui dentro. Per una volta il radar non serve.» |
| 3:26 |  | capo: «Contiamoci. Eravamo dodici.» |
| 3:30 |  | tre: «Undici. Ho contato due volte.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:58 | 0 | 97% | 0 |
| scarso | vittoria | 3:37 | 0 | 89% | 2 |
| medio | vittoria | 3:37 | 0 | 92% | 3 |
| bravo | vittoria | 3:37 | 0 | 96% | 3 |
| distratto | vittoria | 2:57 | 0 | 97% | 1 |
| cieco | sconfitta | 2:40 | 0 | 97% | 0 |
| prudente | vittoria | 3:37 | 0 | 94% | 3 |
| avaro | vittoria | 4:29 | 0 | 90% | 2 |
| abbattuto | sconfitta | 2:10 | 0 | 0% | 0 |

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
- Le navi, i loro posti e che una stesse uscendo dal passo. L'isolotto è al suo posto vero, sulla mappa di oggi.
- Che ogni nave affondi con una bomba, e che la petroliera esploda subito: le bombe avevano la spoletta ritardata.
- Tutto in meno di quattro minuti: quella notte ne passarono circa quaranta.
