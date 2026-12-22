# op6-g2 · Il cielo di Rabaul

*DEFENSE OF RABAUL. Rabaul, 2 novembre 1943. Primo pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op06.md).

**Ferma i bombardieri diretti sul porto.** Lasciare la preda: attaccare i B-25 bassi prima che arrivino alle navi, mollarli quando le navi sparano a tutto ciò che vola, riprenderli dall'altra parte.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | Il cacciatorpediniere si muove piano nell'acqua ferma del porto; dietro, i vulcani. Una giornata da cartolina. Suono: acqua contro lo scafo, un gabbiano, motori lontani. |
| 3.8-7.2 | gregario_1 | Il vecchio, di profilo. Parla senza girare la testa: qui si campa dieci giorni. Suono: il suo motore, la radio. |
| 7.2-10.6 | nemico_1 | Dall'altra parte dei vulcani: quattro bimotori affiancati, a pelo d'acqua. Suono: un rombo basso che cresce. |
| 10.6-15.0 | giocatore | Dietro al giocatore: il porto sotto, la città in fondo, i vulcani. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -500, 3600 | 580 | 5 | 95 | il giocatore |
| vecchio | 1 a6m | +45, +60, +6 da giocatore |  |  |  | scorta giocatore |
| tre | 1 a6m | -50, -60, 0 da giocatore |  |  |  | scorta giocatore |
| alti | 2 a6m | 1800, -600 | 1900 | 20 | 95 | attacca lampi |
| primi | 4 b25 | 2600, -6900 | 110 | 192 | 98 | rotta |
| lampi | 2 p38 | 3400, -9000 | 1700 | 200 | 125 | attacca alti |
| onda_a | 2 b25 | 2900, -7300 | 115 | 192 | 78 | rotta |
| onda_b | 2 b25 | 2900, -7300 | 115 | 192 | 78 | rotta |
| lampi_b | 2 p38 | 3900, -9200 | 1500 | 200 | 125 | attacca vecchio, tre |
| onda_c | 3 b25 | 2900, -7300 | 115 | 192 | 78 | rotta |
| solo | 1 b25 | 3050, -7600 | 125 | 192 | 80 | rotta |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| shigure | cacciatorpediniere | -1950, -250 | 118 | 11 |
| haguro | incrociatore | -1950, 950 | 122 | 5 |

Finché manca il modello giusto: `shigure` usa `fubuki`, `haguro` usa `mogami`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase dieci_giorni |  |
| 0:00 | nuovo obiettivo: porto |  |
| 0:01 |  | vecchio: «Venite dalle portaerei? Qui a Rabaul un pilota dura dieci giorni.» |
| 0:08 |  | tre: «Noi siamo arrivati ieri.» |
| 0:11 |  | vecchio: «Allora avete tempo.» |
| 0:16 |  | terra: «Bimotori da nord! Bassissimi, dietro i vulcani!» |
| 0:16 | comincia la fase i_primi |  |
| 0:23 |  | vecchio: «Una regola. Alle navi, lascia la preda. I nostri sparano a tutto ciò che vola.» |
| 0:47 |  | tre: «Quelli hanno due code! Sopra di noi!» |
| 0:48 | entra onda_a |  |
| 0:55 | bersaglio perso: riva_1 |  |
| 0:56 | bersaglio perso: riva_3 |  |
| 0:57 | bersaglio perso: riva_2 |  |
| 1:00 |  | terra: «Le batterie sulla riva non rispondono. Si vede solo fumo.» |
| 1:22 |  | io: «Un muro di fumo, dove c'era la città. Da lì può uscire chiunque.» |
| 1:22 | comincia la fase il_muro |  |
| 1:32 | punto di ripresa |  |
| 1:32 | entra onda_b |  |
| 1:32 | entra solo |  |
| 1:35 |  | vecchio: «Non stargli in coda: lì ti vedono i mitraglieri. Vacci di fianco.» |
| 1:51 |  | tre: «Due, dal fumo! Vogliono il cacciatorpediniere!» |
| 1:58 | entra lampi_b |  |
| 2:02 |  | vecchio: «Uno. Non guardarlo cadere.» |
| 2:03 | cade onda_a (giocatore) |  |
| 2:16 | entra onda_c |  |
| 2:24 |  | vecchio: «Adesso! Lascialo!» |
| 2:34 |  | vecchio: «Hanno passato le navi. Adesso sono di nuovo tuoi.» |
| 2:38 |  | vecchio: «Altri tre. Questi vogliono l'incrociatore.» |
| 2:47 | cade onda_b (giocatore) |  |
| 3:09 |  | vecchio: «Lascialo! Intorno, non sopra!» |
| 3:19 |  | terra: «Ancora bimotori sulla città! Ma quanti sono?» |
| 3:19 | comincia la fase gli_ultimi |  |
| 3:31 | cade onda_c (giocatore) |  |
| 3:43 |  | tre: «Dodici. Ne ho contati dodici. Più dei nostri giorni.» |
| 3:53 |  | vecchio: «Lo sai già.» |
| 4:21 |  | terra: «Colpito l'incrociatore! Continua a sparare!» |
| 4:21 | nave colpita haguro (onda_c) |  |
| 4:21 | nave colpita haguro (onda_c) |  |
| 4:21 | nave colpita haguro (onda_c) |  |
| 4:21 | obiettivo riuscito: porto |  |
| 4:24 | comincia la fase uno_solo |  |
| 4:25 |  | tre: «Uno torna indietro. Da solo. Era fuori, e rientra!» |
| 4:31 |  | vecchio: «Così le navi sparano a lui. E i suoi amici tornano a casa.» |
| 4:37 |  | tre: «Allora sono come noi.» |
| 5:09 | cade solo (copione) |  |
| 5:09 | esito: vittoria |  |
| 5:09 | comincia la fase nove_giorni |  |
| 5:11 |  | terra: «Se ne vanno. Il porto c'è ancora. Quasi tutto.» |
| 5:18 |  | tre: «Un giorno è passato. Ne restano nove.» |
| 5:24 |  | io: «E tu? Da quanto sei qui?» |
| 5:28 |  | vecchio: «Un anno. Ho smesso di contare a undici.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 2:47 | 0 | 0 su 3 | 100% | 0 |
| scarso | sconfitta | 4:29 | 3 | 0 su 3 | 61% | 0 |
| medio | vittoria | 5:35 | 3 | 0 su 3 | 68% | 2 |
| bravo | vittoria | 5:35 | 6 | 0 su 3 | 81% | 3 |
| asso | vittoria | 5:35 | 7 | 0 su 3 | 94% | 3 |
| ostinato | vittoria | 5:35 | 5 | 0 su 3 | 49% | 2 |
| abbattuto | sconfitta | 3:03 | 2 | 0 su 3 | 0% | 0 |

## Che cosa è storico

- `gruppi.onda_a.quanti`: Verso le 11:00 erano in volo ottanta B-25 e ottanta P-38. Qui se ne vede una piccola parte. [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `gruppi.primi.compito`: Gli assalitori presero una strada nuova: la penisola dei vulcani, la Figlia del Nord, poi la città e il porto, bassi. [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `bersagli`: Il 345° gruppo coprì di bombe fumogene e raffiche le batterie sulla riva prima che passassero gli squadroni diretti alle navi. [F23](https://www.ibiblio.org/hyperwar/AAF/IV/AAF-IV-10.html)
- `contraerea`: Incrociatori e cacciatorpediniere spararono anche con i cannoni grossi nell'acqua, per alzare colonne davanti agli aerei bassi. [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)
- `gruppi.vecchio`: Alla difesa c'erano anche i piloti delle portaerei della Prima Divisione, arrivati da poco a Rabaul. [F23](https://www.ibiblio.org/hyperwar/AAF/IV/AAF-IV-10.html)
- `gruppi.solo`: Il maggiore Raymond Wilkins attaccò da solo un incrociatore per attirarne il fuoco mentre il suo squadrone usciva dal porto; fu abbattuto. [F24](https://www.airandspaceforces.com/article/valor-raid-on-rabaul/)
- `navi.shigure`: Il comandante Tameichi Hara era nel porto con il suo cacciatorpediniere: dodici minuti, l'azione più spettacolare della sua vita. [F25](https://www.usni.org/magazines/naval-history-magazine/2013/july/north-guadalcanal)
- `esito`: Otto B-25 e nove P-38 perduti; i giapponesi ammisero venti aerei; affondati due mercantili e un dragamine, nessuna nave da guerra. [F22](https://www.ibiblio.org/hyperwar/USMC/II/USMC-II-V-3.html)

**Inventato per il gioco:**

- I tre piloti, i loro discorsi e la regola dei dieci giorni detta così: è il tono del tempo, non una citazione.
- Quanti aerei si vedono, le ondate, i loro tempi e che le bombe di chi viene colpito cadano larghe.
- Che la Shigure e la Haguro possano affondare: nessuna nave da guerra affondò quel giorno.
- Che il giocatore veda il B-25 solitario tornare indietro: il fatto è vero, il posto e il momento no.
- Le due navi hanno per ora la forma di altre: un cacciatorpediniere classe Fubuki e la corazzata Haruna.
