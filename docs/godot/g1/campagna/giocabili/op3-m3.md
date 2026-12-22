# op3-m3 · Dieci e ventidue

*OUT OF THE SUN. A nord-ovest di Midway, 4 giugno 1942. Ore 10:22.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Metti a segno una bomba sulla Kaga, poi esci dalla flotta.** La picchiata più lunga del gioco: quattromila metri quasi in verticale, con il mitragliere che conta le quote e la portaerei che riempie il mirino.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | gregario_1 | Dall'alto, i Dauntless in formazione larga nella luce piena; quattromila metri più giù, il mare e le scie bianche delle navi. Suono: motori regolari, aria sottile, la voce del capo. |
| 3.4-6.4 | nave_1 | La Kaga vista da sopra, il ponte chiaro con il grande cerchio rosso a prua, la scia che comincia a piegare. Suono: quasi niente, solo vento. |
| 6.4-9.4 | giocatore | Il mitragliere, seduto all'indietro, tira indietro il tettuccio, gira le due canne e cerca nel cielo vuoto. Suono: lo scatto del tettuccio, il vento che entra, la sua voce. |
| 9.4-12.0 | nemico_1, guardando gregario_16 | La risposta: quattro chilometri più in basso, gli Zero a pelo d'acqua dietro ai siluranti americani. Suono: motori acuti, raffiche lontane. |
| 12.0-15.0 | giocatore | Dalla coda del giocatore la camera scivola dietro e si ferma dove comincia il gioco: i compagni davanti, le navi sotto. Suono: una nota tenuta, molto bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 6050, 2523 | 4570 | 285 | 82 | il giocatore |
| capo | 1 sbd | +75, -50, +8 da giocatore |  |  |  | picchiata kaga |
| testa | 2 sbd | +130, -110, +14 da giocatore |  |  |  | picchiata kaga |
| compagni | 2 sbd | -60, +45, -4 da giocatore |  |  |  | picchiata kaga |
| coda | 3 sbd | -900, +90, +20 da giocatore |  |  |  | picchiata kaga |
| bomba6 | 3 sbd | -160, +480, -60 da giocatore |  |  |  | picchiata akagi |
| yorktown | 4 sbd | 10030, 1500 | 4420 | 321 | 85 | picchiata soryu |
| siluranti | 3 tbd | 6200, -3800 | 60 | 340 | 55 | rotta |
| zero_bassi | 4 a6m | 6900, -2300 | 260 | 335 | 105 | attacca siluranti |
| zero_coda | 2 a6m | 3600, -4200 | 200 | 225 | 100 | pattuglia akagi |
| zero_fronte | 2 a6m | 7500, 16500 | 500 | 325 | 105 | attacca giocatore, compagni |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| kaga | portaerei | 0, 0 | 225 | 26 |
| akagi | portaerei | 900, -3200 | 225 | 26 |
| soryu | portaerei | 5600, -6600 | 225 | 26 |
| haruna | corazzata | -4200, -600 | 225 | 26 |
| scorta_est | cacciatorpediniere | 3500, 2500 | 225 | 26 |
| scorta_sud | cacciatorpediniere | -1500, 4000 | 225 | 26 |

Finché manca il modello giusto: `tbd` usa `tbf`, `kaga` usa `portaereiGiap`, `akagi` usa `portaereiGiap`, `soryu` usa `portaereiGiap`, `haruna` usa `trento`, `hagikaze` usa `fubuki`, `maikaze` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: bomba |  |
| 0:01 |  | capo: «Eccole, proprio sotto di noi. Non ci hanno visti.» |
| 0:06 |  | mitragliere: «Quassù nemmeno un caccia. E allora dove sono?» |
| 0:16 |  | capo: «Noi prendiamo la portaerei a sinistra. Quella a destra è della Sesta bombardieri.» |
| 0:28 |  | mitragliere: «Trovati. Giù sull'acqua, a destra. Danno la caccia ai nostri siluranti.» |
| 0:43 |  | capo: «Aprite i freni. Guardate me: quando scendo, contate fino a tre e venite.» |
| 1:03 | comincia la fase picchiata |  |
| 1:03 | punto di ripresa |  |
| 1:03 |  | capo: «Ci siamo. Giù!» |
| 1:21 |  | mitragliere: «Diecimila.» |
| 1:26 |  | mitragliere: «Ottomila.» |
| 1:32 |  | mitragliere: «Seimila. Tienila lì.» |
| 1:37 |  | mitragliere: «Quattro. Ferma...» |
| 1:41 |  | mitragliere: «Sgancia! Adesso!» |
| 1:42 | il giocatore sgancia su kaga |  |
| 1:43 |  | mitragliere: «Bomba fuori! Tira su!» |
| 1:47 |  | mitragliere: «Presa! Dritta nel ponte di volo!» |
| 1:47 | nave colpita kaga (giocatore) |  |
| 1:47 | comincia la fase uscita |  |
| 1:52 |  | capo: «Bassi, e fuori! C'è un varco a sud, fra i cacciatorpediniere.» |
| 1:52 | punto di ripresa |  |
| 1:52 | cade testa (copione) |  |
| 1:59 |  | mitragliere: «Due colpi a segno, uno dietro l'altro! Brucia da prua a poppa!» |
| 1:59 | nave colpita kaga (copione) |  |
| 1:59 | nave colpita kaga (copione) |  |
| 2:06 |  | mitragliere: «Due Zero, bassi, dietro di noi. Tienilo dritto, a loro ci penso io.» |
| 2:06 | comincia la fase caccia |  |
| 2:07 | nave colpita akagi (copione) |  |
| 2:12 | nuovo obiettivo: stringiti |  |
| 2:13 |  | otto: «Nove, qui Otto. Siamo davanti a te, io e il Dieci. Vieni vicino.» |
| 2:15 | nave colpita soryu (copione) |  |
| 2:15 | nave colpita soryu (copione) |  |
| 2:15 | nave colpita soryu (copione) |  |
| 2:19 |  | capo: «Nove, il varco è alla tua destra.» |
| 2:22 |  | otto: «Eccoti. Resta stretto. Tre mitraglieri valgono più di uno.» |
| 2:32 |  | mitragliere: «Uno dei nostri brucia. Non vedo chi è.» |
| 2:32 | cade testa (copione) |  |
| 2:35 | cade zero_coda (copione) |  |
| 2:35 | obiettivo riuscito: stringiti |  |
| 2:37 |  | mitragliere: «Preso! È finito in mezzo a tutti e tre! L'altro se ne va.» |
| 2:47 |  | mitragliere: «Sono seduto all'indietro e vedo tutto. Tre portaerei. Bruciano tutte e tre.» |
| 2:47 | comincia la fase tre_fuochi |  |
| 2:47 | entra zero_fronte |  |
| 2:56 |  | capo: «Dovevano essere quattro. Qualcuno ha visto la quarta?» |
| 3:22 |  | otto: «Altri due, proprio di fronte! Armi di prua, Nove, tocca a te!» |
| 3:22 | comincia la fase di_fronte |  |
| 3:22 | nuovo obiettivo: davanti |  |
| 3:41 |  | otto: «L'hai preso! Con un bombardiere! Non ci crederà nessuno!» |
| 3:41 | cade zero_fronte (giocatore) |  |
| 3:41 | obiettivo riuscito: davanti |  |
| 4:00 |  | mitragliere: «Dietro nessuno. Davanti nessuno. Mi sa che è finita.» |
| 4:01 | comincia la fase appello |  |
| 4:08 |  | capo: «Sesta esplorante, appello.» |
| 4:12 |  | otto: «Otto e Dieci. Più buchi che aereo, ma voliamo.» |
| 4:17 |  | mitragliere: «Il Nove c'è.» |
| 4:22 |  | capo: «Tre? ... Tre, rispondi.» |
| 4:47 | obiettivo riuscito: bomba |  |
| 4:47 | esito: vittoria |  |
| 4:47 |  | capo: «Va bene. Occhio al carburante, la strada è lunga.» |
| 4:47 | comincia la fase casa |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:45 | 0 | 100% | 0 |
| scarso | vittoria | 5:24 | 0 | 6% | 1 |
| medio | vittoria | 4:59 | 1 | 44% | 2 |
| bravo | vittoria | 4:53 | 2 | 70% | 3 |
| asso | vittoria | 4:45 | 2 | 85% | 3 |
| distratto | vittoria | 5:48 | 0 | 5% | 1 |
| solitario | vittoria | 6:22 | 0 | 27% | 2 |
| sprecone | sconfitta | 2:52 | 0 | 66% | 0 |
| lento | sconfitta | 2:45 | 0 | 100% | 0 |
| abbattuto | sconfitta | 2:26 | 0 | 0% | 0 |

## Che cosa è storico

- `giocatore.pos[1]`: Il VB-6 passò da 21.000 a 15.000 piedi (4.570 m) durante l'avvicinamento; il VS-6 volava a 20.000. Qui si parte tutti da 15.000. [F22](https://www.ibiblio.org/hyperwar/NHC/NewPDFs/USN/Action%20reports/USN.CTF16-VB6.VS6.reports.Midway.1942-06-04.05.06.pt.II.pdf) [F23](https://history.navy.mil/research/archives/digital-exhibits-highlights/action-reports/wwii-battle-of-midway/bombing-squadron-6.html)
- `giocatore.rotta`: Attacco in direzione ovest, con la flotta avvistata a nord. [F23](https://history.navy.mil/research/archives/digital-exhibits-highlights/action-reports/wwii-battle-of-midway/bombing-squadron-6.html)
- `giocatore.carico`: Gli SBD del VS-6 portavano una bomba da 500 libbre e due da 100. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html) [F22](https://www.ibiblio.org/hyperwar/NHC/NewPDFs/USN/Action%20reports/USN.CTF16-VB6.VS6.reports.Midway.1942-06-04.05.06.pt.II.pdf)
- `ambiente.vento`: Vento al suolo da sud-est, 5-8 nodi; cielo sereno, visibilità ottima. [F22](https://www.ibiblio.org/hyperwar/NHC/NewPDFs/USN/Action%20reports/USN.CTF16-VB6.VS6.reports.Midway.1942-06-04.05.06.pt.II.pdf) [F23](https://history.navy.mil/research/archives/digital-exhibits-highlights/action-reports/wwii-battle-of-midway/bombing-squadron-6.html)
- `ambiente.ora`: L'attacco cominciò alle 10:22. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html)
- `gruppi.capo.compito.errore_m`: Il primo a buttarsi e i suoi due gregari mancarono la Kaga; colpì il quarto. [F24](https://www.nationalww2museum.org/war/articles/first-strike-midway-attacking-and-discovering-ijn-kaga)
- `gruppi.capo.compito.sgancio_quota_m`: Picchiata a circa 70 gradi, sgancio fra 2.000 e 2.500 piedi (600-760 m), a 240-250 nodi. [F25](https://worldwariiaviation.org/sbd-dauntless-dive-bomber-a-pilots-perspective)
- `gruppi.bomba6.quanti`: Il comandante del VB-6, con due soli gregari, andò sull'Akagi; una bomba sola la colpì. [F11](https://www.usni.org/magazines/naval-history/2017/june/sinking-carriers)
- `gruppi.yorktown.pos[1]`: Il VB-3 della Yorktown si buttò da circa 14.500 piedi (4.420 m), da sud, e colpì la Soryu con tre bombe. Erano diciassette, qui quattro. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html) [F11](https://www.usni.org/magazines/naval-history/2017/june/sinking-carriers)
- `gruppi.zero_bassi.compito`: La caccia giapponese era in basso sui siluranti: nessun attacco agli SBD prima della richiamata. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html) [F22](https://www.ibiblio.org/hyperwar/NHC/NewPDFs/USN/Action%20reports/USN.CTF16-VB6.VS6.reports.Midway.1942-06-04.05.06.pt.II.pdf) [F23](https://history.navy.mil/research/archives/digital-exhibits-highlights/action-reports/wwii-battle-of-midway/bombing-squadron-6.html) [F24](https://www.nationalww2museum.org/war/articles/first-strike-midway-attacking-and-discovering-ijn-kaga)
- `inneschi.prima_bomba`: Pochissima contraerea fino alla richiamata. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html) [F22](https://www.ibiblio.org/hyperwar/NHC/NewPDFs/USN/Action%20reports/USN.CTF16-VB6.VS6.reports.Midway.1942-06-04.05.06.pt.II.pdf)
- `inneschi.uscita`: Uscita veloce e bassa, attraverso un'apertura fra le navi di scorta. [F22](https://www.ibiblio.org/hyperwar/NHC/NewPDFs/USN/Action%20reports/USN.CTF16-VB6.VS6.reports.Midway.1942-06-04.05.06.pt.II.pdf)
- `inneschi.vinta`: Dei 33 SBD della Enterprise 18 non tornarono, quasi tutti rimasti senza carburante. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html)

**Inventato per il gioco:**

- Il giocatore è un gregario immaginario del VS-6
- La ricerca della flotta, durata ore, qui non si gioca
- Le parole alla radio, l'appello e il compagno che non risponde
- Le navi sono più vicine fra loro di quanto fossero
