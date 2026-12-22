# op5-g1 · L'inganno dei quadrimotori

*LOOK LOW. Golfo di Huon, Nuova Guinea, 3 marzo 1943. Le dieci del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op05.md).

**Tieni a galla almeno un trasporto fino alla fine del turno.** Ignorare i quadrimotori in alto, che attirano lo sguardo, e tuffarsi sui bimotori radenti.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | nave_1 | Il mercantile di testa da prua, lento, carico fino ai bordi; dietro le altre navi in fila. Suono: una macchina vecchia che batte, acqua contro il ferro. |
| 3.4-6.4 | gregario_1 | Il capo di profilo: guarda in alto e davanti a sé, mai in basso. Suono: motore, vento sul vetro. |
| 6.4-9.8 | nemico_1 | Il primo quadrimotore da davanti, grande, che riempie lo schermo: è fatto apposta per essere guardato. Suono: quattro motori insieme, un tuono che non finisce. |
| 9.8-12.0 | nave_2 | Un mercantile dal pelo dell'acqua, dal lato da cui nessuno guarda. È l'unico indizio di quello che sta per succedere. Suono: per un attimo solo il mare. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti i tre puntini grossi, sotto le navi piccole come giocattoli. La camera si ferma dove comincia il gioco. Suono: solo il motore. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -1010, -1829 | 2300 | 145 | 100 | il giocatore |
| capo | 1 a6m | +70, +45, +6 da giocatore |  |  |  | rotta |
| tre | 1 a6m | -40, -60, +8 da giocatore |  |  |  | segui capo |
| fortezze | 3 b17 | 3450, 3690 | 2130 | 320 | 82 | bombarda taimei |
| scorta | 2 p38 | 3798, 3785 | 2650 | 320 | 125 | scorta fortezze |
| a_uno | 1 b25 | 685, 6369 | 120 | 352 | 90 | silura kembu |
| a_due | 1 b25 | 1723, 6454 | 130 | 344 | 90 | silura taimei |
| bicoda | 2 p38 | 0, 0 | 1500 | 0 | 125 | attacca giocatore |
| b_uno | 1 b25 | 5788, 398 | 140 | 278 | 90 | silura teiyo |
| b_due | 1 b25 | 6350, -493 | 150 | 270 | 90 | silura nojima |
| c_uno | 1 b25 | -406, 5871 | 130 | 356 | 90 | silura oigawa |
| c_due | 1 b25 | 605, 5871 | 140 | 347 | 90 | silura kembu |
| c_tre | 1 b25 | 1627, 5706 | 150 | 338 | 90 | silura taimei |
| ultimi_caccia | 2 p38 | 1269, 8745 | 1500 | 347 | 125 | attacca capo |
| cambio | 3 a6m | -2287, -6731 | 1500 | 170 | 115 | rotta |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| oigawa | trasporto | 0, 0 | 255 | 7 |
| taimei | trasporto | 902, -304 | 255 | 7 |
| teiyo | trasporto | -659, -838 | 255 | 7 |
| nojima | trasporto | 334, -1073 | 255 | 7 |
| kembu | trasporto | -1272, 82 | 255 | 7 |
| arashio | cacciatorpediniere | 942, -1702 | 255 | 9 |
| shirayuki | cacciatorpediniere | -1500, 900 | 255 | 9 |

Finché manca il modello giusto: `b17` usa `b25`, `arashio` usa `fubuki`, `shirayuki` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase alti |  |
| 0:00 | nuovo obiettivo: convoglio |  |
| 0:01 |  | io: «Sette nodi. Da quassù sembrano ferme.» |
| 0:07 |  | tre: «Quadrimotori! Tre, alla nostra quota!» |
| 0:13 |  | capo: «Li vedo. Addosso, tutti e tre.» |
| 0:26 |  | io: «Le navi sparano in su. Laggiù hanno tutti il naso per aria.» |
| 0:38 | entra a_uno |  |
| 0:38 | entra a_due |  |
| 0:38 | comincia la fase bassi |  |
| 0:38 |  | oigawa: «Oigawa ai caccia! Sull'acqua! Da sud, a pelo d'acqua!» |
| 0:40 | nuovo obiettivo: due |  |
| 0:40 | cade scorta (giocatore) |  |
| 0:44 |  | capo: «Lascia perdere quelli grossi! Due, giù! Buttati giù!» |
| 0:52 |  | io: «Erano un trucco. E abbiamo guardato tutti.» |
| 1:12 |  | oigawa: «Vengono dritti addosso! Più bassi degli alberi!» |
| 1:12 | cade a_uno (giocatore) |  |
| 1:12 | comincia la fase fermato |  |
| 1:16 |  | io: «Le ha mollate in acqua. Sta virando.» |
| 1:20 |  | capo: «Così. Colpiscili prima che sgancino, il resto non conta.» |
| 1:36 | cade a_due (giocatore) |  |
| 1:36 | comincia la fase fumo |  |
| 1:36 | comincia la fase fermati_due |  |
| 1:36 | obiettivo riuscito: due |  |
| 1:41 |  | tre: «Altri due, da est! Dietro il fumo!» |
| 1:41 | entra b_uno |  |
| 1:41 | entra b_due |  |
| 1:41 | cade scorta (copione) |  |
| 1:41 | comincia la fase altri |  |
| 1:52 |  | capo: «Bicoda, addosso a te! A quelli pensiamo noi, tu ai bassi!» |
| 1:52 | entra bicoda |  |
| 2:03 |  | io: «Così bassi che lasciano la scia sull'acqua.» |
| 2:11 | cade b_uno (giocatore) |  |
| 2:11 | comincia la fase fermato |  |
| 2:19 |  | oigawa: «Ci hanno in mira! Fate qualcosa!» |
| 2:35 | cade b_due (giocatore) |  |
| 2:35 | comincia la fase conta |  |
| 2:38 |  | io: «Conto le navi. Poi le conto di nuovo.» |
| 2:38 | cade bicoda (copione) |  |
| 2:38 | cade bicoda (copione) |  |
| 2:39 | punto di ripresa |  |
| 2:43 |  | io: «Il mare è pieno di teste. A centinaia.» |
| 2:45 | entra c_uno |  |
| 2:45 | entra c_due |  |
| 2:45 | entra c_tre |  |
| 2:45 | entra ultimi_caccia |  |
| 2:45 | comincia la fase ultima |  |
| 2:48 |  | capo: «Tre, in riga, da sud! Uno a testa!» |
| 3:15 |  | tre: «Il mio non lo prendo! Non ci arrivo!» |
| 3:22 | cade c_uno (giocatore) |  |
| 3:22 | comincia la fase fermato |  |
| 3:24 |  | capo: «Il tuo è andato. Gli altri sono nostri.» |
| 3:33 | cade c_due (copione) |  |
| 3:33 | cade c_tre (copione) |  |
| 3:33 | comincia la fase turno |  |
| 3:38 |  | capo: «Ecco il cambio. Sono in tre. Stamattina erano in nove.» |
| 3:38 | entra cambio |  |
| 3:38 | cade ultimi_caccia (copione) |  |
| 3:38 | cade ultimi_caccia (copione) |  |
| 3:39 | obiettivo riuscito: convoglio |  |
| 3:39 | esito: vittoria |  |
| 3:44 |  | io: «Una c'è ancora. Fuma, ma si muove.» |
| 3:51 |  | capo: «Noi torniamo a casa. … A loro mancano ancora cento miglia.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:29 | 0 | 100% | 0 |
| medio | vittoria | 3:57 | 6 | 71% | 3 |
| bravo | vittoria | 3:38 | 6 | 84% | 3 |
| asso | vittoria | 3:33 | 7 | 95% | 3 |
| in_alto | sconfitta | 4:29 | 1 | 79% | 0 |
| abbattuto | sconfitta | 2:14 | 2 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: L'attacco principale cominciò verso le 10, una cinquantina di miglia a sud-est di Finschhafen. [F10](https://www.airandspaceforces.com/article/0896bismarck/) [F28](https://vwma.org.au/explore/campaigns/136)
- `ambiente.livello`: Il 3 marzo il cielo era sereno, dopo due giorni di maltempo. [F28](https://vwma.org.au/explore/campaigns/136)
- `navi.oigawa.nodi`: Il convoglio andava a sette nodi, il passo delle navi più lente. [F28](https://vwma.org.au/explore/campaigns/136) [F29](https://www.combinedfleet.com/bismksea.htm)
- `giocatore`: Sul convoglio facevano la guardia a turno gli Zero dei Kokutai 253 e 204 e della portaerei Zuiho, con i Ki-43 dell'11 Sentai. [F9](https://img.pacificwrecks.com/date/1943/03/03.html)
- `gruppi.fortezze.pos[1]`: I bombardieri pesanti attaccarono da 7.000 piedi (2.130 m) mentre gli altri entravano bassi. [F10](https://www.airandspaceforces.com/article/0896bismarck/)
- `inneschi.tutti_in_su`: La contraerea e i caccia guardarono prima ai bombardieri alti, mentre gli altri attaccavano a bassa quota. [F7](https://anzacportal.dva.gov.au/wars-and-missions/ww2/where/swpa/png/bismarck-sea-1943)
- `gruppi.scorta`: I P-38 coprivano dall'alto e si batterono con gli Zero mentre i bombardieri attaccavano. [F9](https://img.pacificwrecks.com/date/1943/03/03.html) [F28](https://vwma.org.au/explore/campaigns/136)
- `gruppi.a_uno.carico`: Bombe da 500 libbre con cinque secondi di ritardo, sganciate all'altezza degli alberi a 400-600 iarde dalla nave. [F26](https://www.airuniversity.af.edu/Portals/10/AUPress/Books/B_0096_RODMAN_WAR_OF_THEIR_OWN.PDF)
- `navi.kembu.esplode`: La piccola Kembu Maru portava benzina in fusti: esplose in una palla di fuoco. [F29](https://www.combinedfleet.com/bismksea.htm)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario aggregato al reparto.
- I tempi dei turni, l'allarme dal ponte delle navi e quale aereo colpisce quale nave sono composti per il gioco.
- L'esito resta quello storico: si può salvare tempo e qualche nave, non il convoglio.
