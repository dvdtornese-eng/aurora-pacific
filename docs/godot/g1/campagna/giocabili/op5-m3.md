# op5-m3 · Il Mare di Bismarck

*BISMARCK SEA STRAFERS. Golfo di Huon, Nuova Guinea, 3 marzo 1943. Le dieci del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op05.md).

**Affondare due trasporti..** Far rimbalzare la bomba sull'acqua contro il fianco della nave, poi saltarne gli alberi.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Dietro ai tre B-25 in linea, bassi: il mare corre sotto, sull'orizzonte le navi e due fumi. Suono: sei motori, vicini. |
| 3.4-6.4 | gregario_1 | Il capo da davanti: le mitragliatrici nel muso e ai lati, l'acqua dietro. Suono: motori, poi solo il vento. |
| 6.4-9.8 | nave_1 | Il mercantile di testa dalla parte del sole, basso sull'acqua; dietro, una nave che fuma. Suono: sirena di bordo, lontana. |
| 9.8-11.8 | giocatore | Il giocatore di tre quarti, le eliche che quasi toccano la sua ombra sul mare. Suono: una manetta che sale. |
| 11.8-15.0 | giocatore | Dietro al giocatore: le navi davanti, più grandi di un attimo prima. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 b25 | 1292, 5555 | 110 | 345 | 105 | il giocatore |
| capo | 1 b25 | +70, +120, +4 da giocatore |  |  |  | silura arashio |
| tre | 1 b25 | -50, -130, +6 da giocatore |  |  |  | silura teiyo |
| fortezze | 3 b17 | 4004, -2056 | 2130 | 255 | 82 | bombarda nojima |
| p38 | 2 p38 | 3321, 2734 | 2300 | 345 | 140 | attacca zero |
| zero | 3 a6m | -2743, -4441 | 2500 | 165 | 115 | pattuglia alto |
| passati | 2 a6m | -1500, +250, +500 da giocatore |  |  | 125 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| oigawa | trasporto | 0, 0 | 255 | 7 |
| taimei | trasporto | 902, -304 | 255 | 7 |
| teiyo | trasporto | -659, -838 | 255 | 7 |
| nojima | trasporto | 334, -1073 | 255 | 7 |
| kembu | trasporto | -1272, 82 | 255 | 7 |
| arashio | cacciatorpediniere | 942, -1702 | 255 | 22 |
| shirayuki | cacciatorpediniere | 2008, -41 | 255 | 24 |

Finché manca il modello giusto: `b17` usa `b25`, `arashio` usa `fubuki`, `shirayuki` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: mercantili |  |
| 0:00 |  | beau: «Beaufighter in uscita. I ponti ve li abbiamo spazzati. Adesso tocca a voi, Mitchell.» |
| 0:00 | nave colpita teiyo (copione) |  |
| 0:00 | nave colpita nojima (copione) |  |
| 0:07 |  | capo: «Grazie, Beau. Novantesimo, uno accanto all'altro. Giù sull'acqua.» |
| 0:13 |  | capo: «Due, la grossa davanti è tua. Nel fianco, e ce ne vorranno due.» |
| 0:20 |  | secondo: «Così. Tienilo qui. Sento il sale in bocca.» |
| 0:22 | comincia la fase corsa |  |
| 0:26 |  | mitragliere: «Le Fortezze, lassù in alto. Guarda come salta il mare.» |
| 0:36 |  | secondo: «Sparano. Le armi! Spazza il ponte, falli stare giù!» |
| 0:48 |  | secondo: «Ora! Mollala!» |
| 0:50 | il giocatore sgancia su oigawa |  |
| 0:50 | il giocatore mitraglia oigawa |  |
| 0:51 |  | secondo: «I loro cannoni tacciono.» |
| 0:55 |  | secondo: «È rimbalzata! Tira su! Gli alberi!» |
| 0:58 | nave colpita oigawa (giocatore) |  |
| 0:58 |  | mitragliere: «È scoppiata sotto! Rallenta, ma galleggia ancora!» |
| 1:02 | comincia la fase giro |  |
| 1:03 |  | capo: «Gira largo, Due. Riprendi distanza, poi di nuovo dentro.» |
| 1:07 | nave colpita teiyo (tre) |  |
| 1:07 | bersaglio perso: teiyo |  |
| 1:11 | nave colpita arashio (capo) |  |
| 1:11 | nave colpita arashio (copione) |  |
| 1:11 |  | tre: «Il capo ha preso un cacciatorpediniere! Proprio sotto la plancia!» |
| 1:16 |  | mitragliere: «Caccia, in alto! Tanti caccia!» |
| 1:16 | entra zero |  |
| 1:16 | entra p38 |  |
| 1:23 |  | p38: «Mitchell, ci sono sopra i P-38. Voi restate giù.» |
| 1:33 |  | capo: «Un cacciatorpediniere si mette in mezzo. Affondalo, o giragli intorno.» |
| 1:33 | punto di ripresa |  |
| 1:33 | comincia la fase convoglio_rotto |  |
| 1:33 | nuovo obiettivo: in_mezzo |  |
| 1:39 |  | secondo: «Sgancia! Ora!» |
| 1:40 | il giocatore sgancia su oigawa |  |
| 1:41 | il giocatore mitraglia oigawa |  |
| 1:42 |  | mitragliere: «Due sono passati! Dietro di noi! Ci penso io!» |
| 1:42 | entra passati |  |
| 1:46 |  | mitragliere: «In mare. Troppo lontano, o troppo alti.» |
| 1:50 |  | capo: «Resta sull'acqua, Due. Da sotto non ti prendono.» |
| 1:51 | cade zero (p38) |  |
| 1:51 | nave colpita nojima (copione) |  |
| 1:51 | nave colpita nojima (copione) |  |
| 1:51 | bersaglio perso: nojima |  |
| 1:51 | nave colpita nojima (copione) |  |
| 1:55 |  | secondo: «Non la governa più nessuno! È finita addosso al suo mercantile!» |
| 1:59 |  | secondo: «Prendila di fianco. Così hai tutta la nave da colpire.» |
| 2:06 | cade passati (giocatore) |  |
| 2:17 |  | secondo: «Ora!» |
| 2:19 | il giocatore sgancia su oigawa |  |
| 2:19 | il giocatore mitraglia oigawa |  |
| 2:23 |  | secondo: «È dentro! Su, su!» |
| 2:26 |  | tre: «Si sta rovesciando! E una per il Due!» |
| 2:26 | nave colpita oigawa (giocatore) |  |
| 2:26 | bersaglio perso: oigawa |  |
| 2:34 |  | mitragliere: «Non ci sono più addosso. Vai, fai il tuo lavoro.» |
| 2:56 |  | secondo: «Ora! Mollala!» |
| 2:58 | il giocatore sgancia su taimei |  |
| 2:59 | il giocatore mitraglia taimei |  |
| 3:03 | comincia la fase corsa |  |
| 3:06 |  | capo: «E sono due trasporti. Eravamo qui per questo.» |
| 3:06 | nave colpita taimei (giocatore) |  |
| 3:06 | bersaglio perso: taimei |  |
| 3:06 | comincia la fase senza_bombe |  |
| 3:06 | comincia la fase fatto |  |
| 3:11 |  | capo: «Novantesimo, basta così. A sud, bassi, si torna a casa.» |
| 3:11 | comincia la fase si_torna |  |
| 3:11 | obiettivo riuscito: mercantili |  |
| 3:11 | esito: vittoria |  |
| 3:18 |  | mitragliere: «Ci sono uomini in acqua. Tanti uomini.» |
| 3:23 |  | secondo: «Lo so. Tu guarda il cielo.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:46 | 1 | 100% | 0 |
| medio | vittoria | 3:28 | 1 | 80% | 2 |
| bravo | vittoria | 3:02 | 1 | 92% | 3 |
| solo_acqua | sconfitta | 3:26 | 1 | 84% | 0 |
| benzina | vittoria | 4:05 | 1 | 80% | 1 |
| le_piccole | vittoria | 3:05 | 1 | 83% | 3 |
| troppo_alto | sconfitta | 5:46 | 1 | 49% | 0 |
| abbattuto | sconfitta | 2:02 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: L'attacco principale cominciò verso le 10, una cinquantina di miglia a sud-est di Finschhafen. [F10](https://www.airandspaceforces.com/article/0896bismarck/) [F28](https://vwma.org.au/explore/campaigns/136)
- `ambiente.livello`: Il 3 marzo il cielo era sereno, dopo due giorni di maltempo. [F28](https://vwma.org.au/explore/campaigns/136)
- `navi.oigawa.nodi`: Il convoglio andava a sette nodi, il passo delle navi più lente. [F28](https://vwma.org.au/explore/campaigns/136) [F29](https://www.combinedfleet.com/bismksea.htm)
- `navi.kembu.esplode`: La piccola Kembu Maru portava benzina in fusti: esplose in una palla di fuoco. [F29](https://www.combinedfleet.com/bismksea.htm)
- `gruppi.fortezze.pos[1]`: I bombardieri pesanti attaccarono da 7.000 piedi (2.130 m) mentre gli altri entravano bassi. [F10](https://www.airandspaceforces.com/article/0896bismarck/)
- `inneschi.spazzato`: Tredici Beaufighter australiani passarono per primi, all'altezza dei ponti, su plance e cannoni. [F7](https://anzacportal.dva.gov.au/wars-and-missions/ww2/where/swpa/png/bismarck-sea-1943) [F8](https://www.awm.gov.au/articles/blog/battle-of-bismarck-sea) [F10](https://www.airandspaceforces.com/article/0896bismarck/)
- `giocatore.carico`: Bombe da 500 libbre con cinque secondi di ritardo, sganciate all'altezza degli alberi a 400-600 iarde dalla nave. [F26](https://www.airuniversity.af.edu/Portals/10/AUPress/Books/B_0096_RODMAN_WAR_OF_THEIR_OWN.PDF)
- `inneschi.zitta_oigawa`: Aprendo il fuoco da un migliaio di iarde, le armi di prua dei B-25 facevano calare la contraerea. [F26](https://www.airuniversity.af.edu/Portals/10/AUPress/Books/B_0096_RODMAN_WAR_OF_THEIR_OWN.PDF)
- `inneschi.arashio_presa`: Una bomba di rimbalzo prese la plancia dell'Arashio, che girò a sinistra senza governo e speronò la Nojima. [F27](https://irandpcorp.com/products/pacific-powerhouse) [F30](https://www.ibiblio.org/hyperwar/USN/USN-Chron/USN-Chron-1943.html)
- `navi.shirayuki`: Il cacciatorpediniere Shirayuki, con l'insegna dell'ammiraglio Kimura, fu affondato quella mattina. [F29](https://www.combinedfleet.com/bismksea.htm) [F30](https://www.ibiblio.org/hyperwar/USN/USN-Chron/USN-Chron-1943.html)
- `gruppi.p38`: I P-38 coprivano dall'alto e si batterono con gli Zero mentre i bombardieri attaccavano. [F9](https://img.pacificwrecks.com/date/1943/03/03.html) [F28](https://vwma.org.au/explore/campaigns/136)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario dello squadrone.
- Il numero di navi in scena è ridotto a ciò che il telefono regge.
- La finestra di rimbalzo (quota, velocità, distanza) è una regola di gioco.
