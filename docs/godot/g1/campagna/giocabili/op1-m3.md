# op1-m3 · Il primo colpo di ritorno

*STRIKE ON ROI. Roi, atollo di Kwajalein, 1 febbraio 1942. Il sole è appena sorto.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op01.md).

**Distruggi due bersagli a Roi, poi esci verso il sole.** Riconoscere l'isola giusta nella foschia grazie a chi guarda all'indietro, poi volare dritto nel sole con i caccia in coda perché il mitragliere possa mirare.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.2 | gregario_1 | Da dietro: i Dauntless scuri nell'aria azzurra e, sotto, un anello di isole basse, pallide, tutte uguali. Suono: motori regolari, lontani; la voce del capo che non finge. |
| 4.2-7.8 | giocatore | Dall'altra parte: il mitragliere seduto all'indietro, di spalle al pilota, e dietro la coda la prima unghia di sole che accende la foschia di arancione. Lui guarda quella. Suono: il vento nel tettuccio aperto, la sua voce vicina. |
| 7.8-10.8 | gregario_4 | Dall'alto, i tre bombardieri che fra poco andranno a Kwajalein: sotto le ali scorre un'isola, sabbia e palme, poi un'altra identica, poi la laguna. Suono: il motore si allontana, resta il vento. |
| 10.8-15.0 | giocatore | Dietro al giocatore: i compagni davanti, la fila delle isole che si perde nella foschia. La camera si ferma dove comincia il gioco. Suono: una nota tenuta, fredda. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 4400, 1580 | 4270 | 256 | 88 | il giocatore |
| capo | 1 sbd | +80, -45, +6 da giocatore |  |  |  | rotta |
| due | 1 sbd | +35, -95, +2 da giocatore |  |  |  | segui capo |
| tre | 1 sbd | +30, +45, +8 da giocatore |  |  |  | segui capo |
| bomba6 | 3 sbd | +60, -420, +40 da giocatore |  |  |  | segui capo |
| caccia | 2 a5m | 3000, -2600 | 2200 | 170 | 105 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|

Finché manca il modello giusto: `a5m` usa `a6m`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase foschia |  |
| 0:00 | nuovo obiettivo: roi |  |
| 0:00 |  | capo: «Roi è una di queste isole. Nella foschia sembrano tutte uguali.» |
| 0:05 |  | mitragliere: «Io vedo solo da dove veniamo. Dove andiamo, dimmelo tu.» |
| 0:12 |  | capo: «La mappa è una foto grande come una cartolina. Chi vede una pista, lo dica.» |
| 0:18 |  | capo: «I bombardieri vanno a Kwajalein. Roi resta a noi.» |
| 0:23 |  | due: «Quella, dritta davanti. Sembra più grande delle altre.» |
| 0:27 |  | capo: «La vedo. Dev'essere Roi. Preparatevi a scendere.» |
| 0:34 |  | tre: «Capo, lì non c'è nessuna pista. C'è sabbia, e tre palme.» |
| 0:42 | nuovo obiettivo: trova |  |
| 0:42 |  | mitragliere: «A destra, quasi dietro. Una riga chiara, dritta. Le isole non hanno righe dritte.» |
| 0:50 |  | mitragliere: «È una pista, ti dico. Vira a destra!» |
| 1:10 | comincia la fase attacco |  |
| 1:10 | punto di ripresa |  |
| 1:10 | obiettivo fallito: trova |  |
| 1:10 |  | tre: «Ho virato troppo largo e... capo, è qui! La pista è qui!» |
| 1:16 |  | capo: «Buoni occhi. Io prendo gli hangar. Voi scegliete un bersaglio e scendete.» |
| 1:22 |  | due: «Ci hanno sentiti passare! Sono già ai pezzi!» |
| 1:30 |  | tre: «A sud, sotto i teloni: casse. Tante casse. Sono munizioni.» |
| 1:58 |  | due: «Quattro, non girare lassù. Scegli qualcosa e scendi.» |
| 2:07 | bersaglio perso: bimotore |  |
| 2:09 | il giocatore sgancia su hangar_sud |  |
| 2:10 |  | tre: «Hanno preso il capo! Brucia! Tira su, capo! Tira su!» |
| 2:11 | cade capo (copione) |  |
| 2:13 | bersaglio perso: hangar_sud |  |
| 2:15 |  | mitragliere: «Preso. Tu non puoi vederlo, ma brucia.» |
| 2:20 |  | due: «Qui Due. Non è risalito. Comando io. Continuate.» |
| 2:28 | il giocatore sgancia su fila |  |
| 2:40 |  | mitragliere: «Ancora sabbia. Te ne resta una.» |
| 2:43 |  | due: «Quattro, hai ancora bombe. Hangar, radio, aerei: va bene tutto.» |
| 2:50 | il giocatore sgancia su radio |  |
| 3:02 | bersaglio perso: radio |  |
| 3:02 | comincia la fase colpito |  |
| 3:10 |  | due: «Può bastare. Fuori tutti, verso il sole!» |
| 3:10 | comincia la fase uscita |  |
| 3:10 | punto di ripresa |  |
| 3:16 |  | tre: «Caccia! Due, escono dalla foschia, a nord!» |
| 3:16 | entra caccia |  |
| 3:25 |  | due: «Hanno il carrello fisso. Non sono Zero, ma corrono più di noi.» |
| 3:33 |  | mitragliere: «Vola dritto nel sole. Chi ci segue non vede niente. Io sì.» |
| 3:38 | comincia la fase nel_sole |  |
| 3:38 | nuovo obiettivo: dritto |  |
| 3:38 |  | due: «Quattro, due in coda! Vira! Vira!» |
| 3:42 |  | mitragliere: «Non ascoltarlo. Dritto.» |
| 3:49 |  | mitragliere: «Così non prendo niente! Dritto!» |
| 3:54 |  | mitragliere: «Così... Fermo così...» |
| 4:00 |  | mitragliere: «Uno. Non muoverti ancora.» |
| 4:00 | cade caccia (copione) |  |
| 4:00 | obiettivo riuscito: dritto |  |
| 4:09 |  | mitragliere: «L'altro ha capito. Viene da sotto... Aspetta...» |
| 4:17 |  | mitragliere: «Due. Adesso puoi virare quanto vuoi.» |
| 4:18 | cade caccia (copione) |  |
| 4:18 | comincia la fase casa |  |
| 4:23 | obiettivo riuscito: roi |  |
| 4:23 | esito: vittoria |  |
| 4:23 |  | tre: «Eravamo in quattro. Ne conto tre.» |
| 4:28 |  | due: «L'isola. Chi l'ha trovata?» |
| 4:32 |  | tre: «Io, per sbaglio. Avrei preferito la trovasse lui.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:22 | 0 | 100% | 0 |
| scarso | vittoria | 5:03 | 0 | 8% | 1 |
| medio | vittoria | 4:38 | 0 | 44% | 2 |
| bravo | vittoria | 3:26 | 0 | 74% | 3 |
| asso | vittoria | 3:04 | 0 | 87% | 3 |
| ordinato | vittoria | 3:40 | 0 | 72% | 3 |
| segnalatore | vittoria | 4:52 | 0 | 55% | 3 |
| sprecone | sconfitta | 4:33 | 0 | 51% | 0 |
| indugia | vittoria | 4:34 | 0 | 51% | 2 |
| abbattuto | sconfitta | 2:30 | 0 | 0% | 0 |

## Che cosa è storico

- `giocatore.pos[1]`: La squadriglia da ricognizione cominciò la discesa da 14.000 piedi (4.270 m). [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html)
- `giocatore.rotta`: Roi stava a 256 gradi dalla Enterprise, a 154 miglia. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `giocatore.carico`: Una bomba da 500 libbre e due da 100 per aereo. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `punti.pista`: La pista di Roi sta a 9° 23' 49'' nord, 167° 28' 15'' est. [F35](https://pacificwrecks.com/airfield/marshalls/roi/index.html)
- `ambiente.foschia`: L'orizzonte era velato: una striscia di terra fu vista alle 6:53, ma fu riconosciuta come Roi solo alle 7:05. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `inneschi.la_mappa`: I piloti avevano solo piccole copie fotografiche delle carte. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `inneschi.kwajalein`: Il comandante del gruppo aereo mandò la squadriglia dei bombardieri a Kwajalein, dove erano state segnalate navi. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `inneschi.ognuno`: La scelta del bersaglio fu lasciata a ogni pilota. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `inneschi.ai_pezzi`: Gli aerei erano passati vicino all'isola una ventina di minuti prima: a Roi la difesa era in allarme. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `inneschi.capo_giu`: Il comandante della squadriglia passò per primo sul campo, attirò il fuoco e fu abbattuto. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `inneschi.deposito_salta`: Saltò in aria un deposito di munizioni, e lo scoppio demolì magazzini e depositi vicini. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `bersagli.hangar_nord`: I due hangar stavano sul lato est delle piste. [F35](https://pacificwrecks.com/airfield/marshalls/roi/index.html)
- `bersagli.radio`: Fu distrutto anche l'edificio della radio. Due anni dopo la stazione radio stava su Namur, l'isola accanto: qui la si trova già lì. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm) [F36](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/b/building-the-navys-bases/buidling-navys-bases-vol-2-chapter-26.html)
- `bersagli.bimotore`: A terra furono distrutti sei ricognitori bombardieri e un bimotore. [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)
- `gruppi.caccia.tipo`: I caccia erano monoplani a carrello fisso del tipo 96 (A5M), non Zero. [F34](https://pacificeagles.net/marshalls-gilberts-raid)
- `inneschi.due_giu`: Tre caccia giapponesi furono abbattuti dalla squadriglia; quattro SBD andarono perduti, due per mano dei caccia. [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-1.html) [F33](http://cns74238.hostwindsdns.com/ship/logs/action19420201.htm)

**Inventato per il gioco:**

- Il SBD del giocatore, il suo mitragliere e la sezione di quattro aerei: la squadriglia ne aveva diciassette o diciotto, in tre divisioni.
- Che sia stato un mitragliere a riconoscere l'isola, e che il capo l'abbia scambiata per un isolotto a sud-ovest.
- Volare dritto nel sole per accecare chi insegue: ognuno rientrò come poté.
- Il passaggio basso sul deposito per mostrarlo al Tre.
- Il sole già sopra l'orizzonte: a 4.200 metri se ne vedeva appena la punta.
- Distanze e tempi accorciati, posto di hangar, radio e depositi sull'isola, le parole alla radio.
