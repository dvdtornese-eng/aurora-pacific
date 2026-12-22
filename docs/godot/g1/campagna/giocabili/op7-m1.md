# op7-m1 · Ombre nel tramonto

*SHADOWS AT SUNSET. Trenta miglia a ovest di Tarawa, 20 novembre 1943. Tramonto.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op07.md).

**Ferma gli aerosiluranti prima che affondino la Independence.** Scendere a pelo d'acqua e cercare gli aerosiluranti come ombre nere contro la luce del tramonto; quando arrivano dal lato buio, passare oltre e rimetterli davanti al sole.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_1 | Dalla prua, a pelo d'acqua: la portaerei nera contro il tramonto, il ponte con una riga d'oro sul bordo. È la cosa da difendere. Suono: l'acqua tagliata dalla prua, un uomo che ride lontano, la voce annoiata del radar. |
| 3.6-6.4 | gregario_1 | Dietro al capo: tre Hellcat blu che diventano neri, il sole già grande sull'orizzonte. Sotto, l'acqua non ha più colore. Suono: motori al minimo, qualcuno che fischietta. |
| 6.4-9.8 | nemico_1 | Davanti alla fila, quasi nell'acqua: ali larghe una accanto all'altra, eliche che alzano spruzzi, il siluro appeso sotto la pancia. Dietro di loro il sole. Suono: due motori che diventano dodici, bassi, tutti insieme. |
| 9.8-11.8 | giocatore | Il giocatore di profilo, il tramonto negli occhiali. Non ha visto niente. Suono: il motore vicino. |
| 11.8-15.0 | giocatore | Dietro al giocatore: davanti solo mare nero e una striscia di luce. La radio si riempie di disturbi: è l'Avenger che grida. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | -2600, 950 | 2400 | 250 | 115 | il giocatore |
| capo | 1 f6f | +40, -32, +4 da giocatore |  |  |  | rotta |
| altri | 2 f6f | -90, +130, +20 da giocatore |  |  |  | segui capo |
| avenger | 1 tbf | -13450, 4630 | 950 | 70 | 100 | segui linea |
| linea | 6 g4m | -14280, 5197 | 60 | 70 | 100 | silura bunkerhill, independence |
| giro | 4 g4m | -150, +1000, 0 da linea |  | 70 | 100 | rotta |
| davanti | 3 g4m | 9400, -1630 | 60 | 285 | 105 | silura independence |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| independence | portaerei | 0, 0 | 100 | 20 |
| bunkerhill | portaerei | 820, -1180 | 100 | 20 |
| essex | portaerei | 2000, 560 | 100 | 20 |
| pensacola | incrociatore | 640, 1650 | 100 | 20 |
| hale | cacciatorpediniere | -1320, -1150 | 100 | 20 |

Finché manca il modello giusto: `independence` usa `yorktown`, `essex` usa `yorktown`, `pensacola` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase ultimo_giro |  |
| 0:00 | nuovo obiettivo: nave |  |
| 0:00 |  | controllo: «Hellcat, lo schermo è pulito. Un altro giro e vi riportiamo a casa.» |
| 0:06 |  | capo: «Ricevuto. Guarda che tramonto. Mia moglie lo metterebbe in cornice.» |
| 0:12 |  | avenger: «Avenger a tutti! Bimotori, una fila intera, a pelo d'acqua!» |
| 0:12 | comincia la fase allarme |  |
| 0:19 |  | controllo: «Avenger, il mio schermo è ancora pulito. Ripeti. Dove?» |
| 0:23 |  | avenger: «A ovest, sotto il radar. Sono dentro il sole, e vanno sulla mia nave.» |
| 0:28 | comincia la fase cerca |  |
| 0:28 | nuovo obiettivo: trova |  |
| 0:29 |  | capo: «Da quassù l'acqua è nera. Scendi fin laggiù, e guarda dentro la luce.» |
| 0:43 |  | capo: «Ancora troppo alto, Due. Giù, finché dietro hanno il cielo.» |
| 0:55 | riconosciuto linea |  |
| 0:55 | riconosciuto giro |  |
| 0:55 | comincia la fase prima_ondata |  |
| 0:55 | obiettivo riuscito: trova |  |
| 0:55 |  | capo: «Eccoli. Come denti neri sulla luce. Addosso!» |
| 1:00 |  | controllo: «Buona vista, Hellcat. A tutte le navi, pronti a virare.» |
| 1:03 | cade linea (giocatore) |  |
| 1:04 |  | avenger: «Metà gira a sud. Vi stanno passando intorno!» |
| 1:09 |  | capo: «È andato su come un fiammifero. Il prossimo, Due.» |
| 1:25 | cade linea (giocatore) |  |
| 1:47 | cade linea (giocatore) |  |
| 1:49 |  | controllo: «A tutte le navi, fuoco. Hellcat, state fuori dalle traccianti.» |
| 1:55 | cade linea (altri) |  |
| 2:09 |  | capo: «Quattro, Due! Lasciamene uno per mia moglie.» |
| 2:09 | cade linea (giocatore) |  |
| 2:24 |  | controllo: «Il Kidd è via, a caccia di un sommergibile. A dritta c'è un buco.» |
| 2:24 | comincia la fase seconda_ondata |  |
| 2:24 | punto di ripresa |  |
| 2:31 |  | capo: «Ed è lì che entrano. Due, chiudilo tu.» |
| 2:36 |  | controllo: «Siluri in acqua! Tutta la barra, tutta la barra!» |
| 2:51 |  | controllo: «Passano proprio dal buco! Qualcuno li fermi!» |
| 3:01 | cade giro (giocatore) |  |
| 3:23 | cade giro (giocatore) |  |
| 3:34 |  | avenger: «Hanno sganciato! Gira, bella mia, gira!» |
| 3:34 | comincia la fase dal_buio |  |
| 3:34 | entra davanti |  |
| 3:34 | nuovo obiettivo: buio |  |
| 3:36 | cade giro (independence) |  |
| 3:37 |  | avenger: «Altri tre! Ci hanno girato intorno, arrivano da est!» |
| 3:42 |  | capo: «Dietro a quelli è buio. Passa oltre, poi girati e mettili sul tramonto.» |
| 4:03 |  | controllo: «Tutti i cannoni a est! Li sento, ma non li vedo!» |
| 4:03 | riconosciuto davanti |  |
| 4:13 |  | capo: «Adesso li hai. Neri sul rosso.» |
| 4:13 | riconosciuto davanti |  |
| 4:13 | cade davanti (giocatore) |  |
| 4:20 |  | controllo: «Siamo colpiti! La sala macchine si allaga. Stiamo rallentando.» |
| 4:20 | nave colpita independence (giro) |  |
| 4:31 |  | controllo: «Siluri di prua! Tenetevi a qualcosa!» |
| 4:31 | obiettivo fallito: buio |  |
| 5:17 | nave colpita independence (davanti) |  |
| 5:17 | nave colpita independence (davanti) |  |
| 5:17 | obiettivo riuscito: nave |  |
| 5:17 | esito: vittoria |  |
| 5:17 | comincia la fase cessate_il_fuoco |  |
| 5:18 |  | controllo: «Era l'ultimo. Cessate il fuoco. Cessate il fuoco!» |
| 5:23 |  | avenger: «Qui l'Avenger. Volo con i vapori. Ce l'ho ancora, un ponte?» |
| 5:29 |  | controllo: «Il nostro no, stasera no. Ti prende la Bunker Hill. E grazie.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:28 | 0 | 100% | 0 |
| scarso | sconfitta | 5:25 | 4 | 55% | 0 |
| medio | vittoria | 5:37 | 7 | 75% | 2 |
| bravo | vittoria | 4:35 | 11 | 88% | 3 |
| asso | vittoria | 4:50 | 11 | 96% | 2 |
| solo_i_primi | sconfitta | 5:25 | 4 | 80% | 0 |
| al_buio | vittoria | 5:37 | 10 | 80% | 2 |
| abbattuto | sconfitta | 2:03 | 2 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 20 novembre 1943, primo giorno dello sbarco su Betio: l'attacco al tramonto, il siluro sull'Independence alle 18:07. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html) [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `ambiente.ora`: Alle 17:58 un Avenger in pattuglia antisommergibile avverte per radio: molti bimotori, bassissimi, da ovest. [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `ambiente.lon`: Le portaerei erano circa 30 miglia a ovest di Tarawa. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html)
- `gruppi.linea.pos`: Quindici bimotori visti a circa 250 gradi, a sette miglia, a 200 piedi (60 m) sull'acqua, in fila; volavano così bassi che il radar non li vedeva. Qui sono tredici, in tre ondate, e partono da più lontano, per dare il tempo di scendere. [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `gruppi.linea.compito.bersagli`: Tre puntarono la Bunker Hill e furono tutti abbattuti dalla contraerea; gli altri andarono sulla Independence. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html)
- `gruppi.giro.compito.punti`: Dopo aver passato l'orizzonte in linea fecero un largo giro per presentarsi alla Independence. [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `gruppi.davanti`: Tre si staccarono per passare davanti alla nave; un gruppo la strinse da un lato e uno dall'altro. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html) [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `gruppi.avenger`: L'allarme lo diede un Avenger del gruppo aereo della Independence. [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `navi.independence.rotta`: Alle 17:58 la nave navigava verso 100 gradi. [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `navi`: Nel gruppo c'erano Essex, Bunker Hill, Independence, gli incrociatori Pensacola, Salt Lake City, Chester e Oakland e cinque cacciatorpediniere, fra cui Hale e Kidd. Qui cinque navi, in posti scelti per il gioco. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html) [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `inneschi.giro_torna`: Alle 16:25 era stato segnalato un periscopio nella scia e il Kidd era andato a cercarlo, lasciando il suo posto nella scorta. [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)
- `inneschi.colpita`: Un siluro colpì la Independence a dritta, verso poppa: sala macchine allagata, timone perso dal ponte, 17 morti; la nave restò a galla e uscì con i suoi mezzi. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-025/h-025-1.html) [F16](https://navyhistory.org/2016/08/uss-independence-cvl-22)

**Inventato per il gioco:**

- Il giocatore, il suo capo, i compagni, il pilota dell'Avenger e tutte le parole alla radio. L'allarme di un Avenger è vero, l'uomo e le frasi no.
- Che l'Avenger resti sopra la fila per indicarla ai caccia, e che alla fine chieda su quale nave scendere.
- Le tre ondate separate, con sei, quattro e tre aerei, tredici in tutto: quel giorno ne furono visti quindici, e arrivarono quasi insieme, in pochi minuti.
- Che gli ultimi tre arrivino da est: le fonti dicono solo che tre si staccarono per passare davanti alla nave.
- Che il buco lasciato dal Kidd sia il punto da cui entrano.
- Distanze e tempi accorciati, posto delle navi, vento zero. Nel gioco la nave può non essere colpita, o affondare: quel giorno prese un siluro e restò a galla.
