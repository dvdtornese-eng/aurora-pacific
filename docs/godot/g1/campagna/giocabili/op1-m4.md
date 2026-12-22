# op1-m4 · I bimotori sulla Lexington

*LEXINGTON UNDER ATTACK. Al largo di Bougainville, 20 febbraio 1942. Tardo pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op01.md).

**Non lasciare che buchino il ponte della Lexington.** Disobbedire: lasciare l'ala del capo, che insegue chi scappa, e tornare da solo sull'altro lato della flotta, dove arriva la seconda formazione.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_1 | Dalla prua, a pelo d'acqua: la nave enorme, il fumaiolo grande come un palazzo, il ponte vuoto e lunghissimo. È la cosa da difendere, si deve capire senza parole. Suono: l'acqua tagliata dalla prua, un fischio di altoparlante, poi la voce bassa del radar. |
| 3.6-6.4 | gregario_1 | Dietro al capo: i Wildcat neri contro il sole basso, le eliche che lo tagliano a fette. Sotto, nubi con i bordi d'oro. Suono: quattro motori, il fiato in una maschera. |
| 6.4-9.8 | nemico_5 | Dentro la loro formazione, dietro a uno di loro: le ali quasi si toccano, nessuno si muove. In fondo alla coda, dietro il vetro, la canna del cannone gira piano e si ferma su di noi. Suono: diciotto motori all'unisono, un ronzio basso che non finisce. |
| 9.8-11.8 | giocatore | Il giocatore di profilo, il sole negli occhiali. Guarda il capo, poi avanti. Suono: il motore vicino. |
| 11.8-15.0 | giocatore | Dietro al giocatore: sotto il sole, una fila di punti scuri che non cambia forma. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -8693, 2329 | 4000 | 255 | 105 | il giocatore |
| capo | 1 f4f | +40, -32, +4 da giocatore |  |  |  | rotta |
| tre | 1 f4f | -30, +60, +6 da giocatore |  |  |  | segui capo |
| altri | 2 f4f | -90, -190, +30 da giocatore |  |  |  | segui capo |
| solo | 1 f4f | 3900, -2300 | 3900 | 324 | 95 | pattuglia nord_est |
| riserva | 1 f4f | -50, +40, +5 da solo |  |  |  | segui solo |
| bettya | 9 g4m | -15165, 4063 | 3500 | 75 | 87 | bombarda lexington |
| bettyb | 7 g4m | 8744, -9157 | 3450 | 225 | 98 | bombarda lexington |
| capofila | 1 g4m | +45, 0, +5 da bettyb |  | 225 | 98 | segui bettyb |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| lexington | portaerei | 0, 0 | 234 | 25 |
| minneapolis | incrociatore | -1492, -523 | 234 | 25 |
| indianapolis | incrociatore | 418, 1427 | 234 | 25 |
| clark | cacciatorpediniere | -2280, 1286 | 234 | 25 |
| bagley | cacciatorpediniere | 1081, -1404 | 234 | 25 |

Finché manca il modello giusto: `f4f` usa `f6f`, `lexington` usa `yorktown`, `minneapolis` usa `fletcher`, `indianapolis` usa `fletcher`, `clark` usa `fletcher`, `bagley` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: ponte |  |
| 0:00 |  | controllo: «Nemici per due cinque cinque, ventiquattro miglia. La quota non la so. A tutto gas.» |
| 0:07 |  | capo: «Proprio sotto il sole. Nove bimotori, senza scorta.» |
| 0:15 |  | capo: «Due, sei la mia ala. Dove vado io, vai tu. Chiaro?» |
| 0:21 |  | capo: «Ricordate il cannone in coda. Di lato, mai da dietro.» |
| 0:26 | comincia la fase prima_formazione |  |
| 0:26 |  | capo: «Prendete quelli più esterni. Giù!» |
| 0:37 | cade bettya (giocatore) |  |
| 0:37 |  | tre: «Una passata, ed è una torcia! Ma di che cosa sono fatti?» |
| 0:40 | cade bettya (capo) |  |
| 0:43 |  | capo: «Ne cade uno e gli altri stringono le file. Non deviano di un metro.» |
| 0:50 |  | tre: «A questo gli sto proprio dietro. Non mi scappa.» |
| 0:56 |  | capo: «Tre, non da dietro! Vattene di lì!» |
| 0:58 | cade tre (copione) |  |
| 1:03 |  | controllo: «Le vedette vedono un paracadute. Un cacciatorpediniere va a prenderlo.» |
| 1:07 | cade bettya (giocatore) |  |
| 1:11 | cade bettya (altri) |  |
| 1:37 | cade bettya (giocatore) |  |
| 1:46 |  | controllo: «A tutte le navi, fuoco. Caccia, state lontani dagli scoppi.» |
| 2:07 | cade bettya (giocatore) |  |
| 2:15 |  | controllo: «Hanno sganciato! Timone tutto a dritta! Tutti giù!» |
| 2:19 |  | capo: «Adesso scappano. Con me, Due! Li prendiamo tutti!» |
| 2:19 | comincia la fase scappano |  |
| 2:27 |  | controllo: «Seconda formazione! Da nord-est, l'altro lato! Dodici miglia, e corrono!» |
| 2:27 | comincia la fase seconda_formazione |  |
| 2:27 | entra bettyb |  |
| 2:27 | entra capofila |  |
| 2:27 | punto di ripresa |  |
| 2:27 | nuovo obiettivo: torna |  |
| 2:34 |  | controllo: «Da quella parte ho due caccia. Due.» |
| 2:43 |  | controllo: «Le prime bombe sono in mare. Corte, e di molto.» |
| 2:48 |  | controllo: «Siete andati tutti a ovest. Chi può tornare? C'è qualcuno?» |
| 2:53 |  | capo: «Ne ho uno che fuma! Due, non lasciarmi adesso!» |
| 2:58 |  | capo: «Due? Due, dove vai?» |
| 3:02 |  | controllo: «Un Wildcat torna indietro. Chiunque tu sia: tremilatrecento metri, dritto sopra di noi.» |
| 3:08 |  | riserva: «Li vediamo. Otto, serrati come mattoni. Contro noi due.» |
| 3:13 |  | controllo: «Non sparate! È un Wildcat! È dei nostri!» |
| 3:39 |  | riserva: «Wildcat da ovest, fa' presto. Questi non rallentano per noi.» |
| 3:49 |  | riserva: «Mi si sono inceppate le armi. Resto lo stesso. Loro non lo sanno.» |
| 3:49 | obiettivo riuscito: torna |  |
| 3:55 |  | riserva: «Il mio capo lavora a destra. Tu prendi il lato sinistro!» |
| 4:05 | cade bettyb (solo) |  |
| 4:05 | cade bettyb (solo) |  |
| 4:06 |  | riserva: «Uno in meno a sinistra. Rifai il giro, ancora!» |
| 4:06 | cade bettyb (giocatore) |  |
| 4:16 |  | controllo: «Sono sopra la scorta. A tutte le navi, fuoco. Trenta secondi.» |
| 4:36 | cade bettyb (giocatore) |  |
| 4:47 |  | controllo: «Bombe! Tutto a sinistra! Tenetevi!» |
| 5:14 | nave colpita lexington (bettyb) |  |
| 5:14 |  | controllo: «Colpiti! Un buco nel ponte, a poppa. Possiamo ancora farvi atterrare.» |
| 5:21 | comincia la fase ultimo |  |
| 5:21 | punto di ripresa |  |
| 5:21 | nuovo obiettivo: ultimo |  |
| 5:21 |  | riserva: «Il loro capo ha perso un motore. Vira. Va addosso alla nave!» |
| 5:30 |  | riserva: «In coda sparano ancora. Arrivagli di lato!» |
| 5:31 | cade capofila (giocatore) |  |
| 5:31 | obiettivo riuscito: ponte |  |
| 5:31 | obiettivo riuscito: ultimo |  |
| 5:31 | esito: vittoria |  |
| 5:31 | comincia la fase cessato_allarme |  |
| 5:35 |  | controllo: «È in mare, davanti a noi. Stiamo virando per evitare le fiamme.» |
| 5:40 |  | capo: «Due, mi sono girato e non c'eri. Avevo già pronta la predica.» |
| 5:46 |  | capo: «Poi ho visto la nave. Lascia stare la predica.» |
| 5:50 |  | controllo: «Il vostro Tre è su un cacciatorpediniere. Bagnato, e di pessimo umore.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:25 | 0 | 100% | 0 |
| scarso | vittoria | 5:51 | 4 | 18% | 1 |
| medio | vittoria | 5:51 | 7 | 85% | 2 |
| bravo | vittoria | 5:25 | 12 | 93% | 3 |
| asso | vittoria | 4:24 | 13 | 98% | 3 |
| ala_fedele | sconfitta | 6:25 | 4 | 88% | 0 |
| in_ritardo | vittoria | 5:51 | 7 | 88% | 2 |
| a_un_passo | vittoria | 6:32 | 11 | 88% | 2 |
| abbattuto | sconfitta | 1:21 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 20 febbraio 1942: la prima passata alle 16:40, la seconda formazione vista dal radar alle 16:49 e affrontata alle 17:00-17:05. [F11](https://en.wikipedia.org/wiki/Action_off_Bougainville) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `ambiente.livello`: Nubi a varie quote fra 850 e 7.600 metri, rotte da grandi schiarite; visibilità da 15 a 20 miglia; mare poco mosso. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html)
- `gruppi.bettya.quanti`: Prima formazione di nove bimotori, in V di V serrata. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `gruppi.bettya.rotta`: Il radar li prende a 255 gradi, 75-76 miglia; a 24 miglia partono i caccia. Qui la distanza è accorciata. [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/) [F37](https://ethw.org/The_CXAM_Goes_to_War_-_Chapter_6_of_Radar_and_the_Fighter_Directors)
- `gruppi.bettya.pos[1]`: Bombardieri a circa 11.500 piedi (3.500 m) e 170 nodi (87 m/s). [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `giocatore.pos[1]`: I Wildcat attaccano da 13.000 piedi (circa 4.000 m), dall'alto e di lato. [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `gruppi.bettya.compito.errore_m`: Le bombe della prima formazione caddero a 3.000 iarde dalla nave. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html)
- `gruppi.bettyb.quanti`: Seconda formazione di otto bimotori (sette più il capofila); i rapporti d'epoca ne contavano nove. [F11](https://en.wikipedia.org/wiki/Action_off_Bougainville) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `gruppi.bettyb.pos`: Vista a 12 miglia sul lato opposto, da nord-est (15 gradi secondo F37, da est secondo F10b); il suo capo voleva raggiungere la nave da poppa. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/) [F37](https://ethw.org/The_CXAM_Goes_to_War_-_Chapter_6_of_Radar_and_the_Fighter_Directors)
- `gruppi.bettyb.velocita`: Scendevano a 11.000 piedi, a circa 190 nodi (98 m/s). [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `gruppi.solo`: Due soli Wildcat tenuti di riserva sopra la nave; a uno si incepparono subito le armi. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/) [F37](https://ethw.org/The_CXAM_Goes_to_War_-_Chapter_6_of_Radar_and_the_Fighter_Directors)
- `inneschi.tre_colpito`: I due Wildcat perduti attaccavano dritti da dietro e furono colpiti dal cannone da 20 mm in coda; un pilota si salvò con il paracadute e lo raccolse un cacciatorpediniere, l'altro morì. [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `inneschi.punta_la_nave`: Il bombardiere del comandante, senza un motore, cercò di schiantarsi sulla Lexington e cadde in mare a circa 1.500 iarde dalla prua, a sinistra. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html) [F11](https://en.wikipedia.org/wiki/Action_off_Bougainville) [F12](https://warfarehistorynetwork.com/article/defending-the-uss-lexington-action-off-bougainville/)
- `inneschi.e_nostro`: Dopo la battaglia un mitragliere della Lexington, nervoso, sparò davvero su un Wildcat che rientrava. [F19](https://www.usni.org/magazines/naval-history-magazine/1992/march/oral-history-butch-ohare-and-thach-weave)
- `navi`: Con la Lexington c'erano gli incrociatori Minneapolis, Indianapolis, Pensacola e San Francisco e i cacciatorpediniere, fra cui Clark e Bagley. Qui cinque navi, in posti scelti per il gioco. [F10b](https://ibiblio.org/hyperwar/USN/USN-CN-Raids/USN-CN-Raids-2.html)

**Inventato per il gioco:**

- Il giocatore, il suo capo, il Tre e tutte le parole alla radio. Il giocatore non prende il posto di O'Hare: arriva ad aiutare, dal lato sinistro.
- Che uno dei caccia all'inseguimento sia tornato indietro in tempo: quel giorno non ci riuscì nessuno.
- Che il pilota con le armi inceppate sia rimasto apposta per fare numero.
- Che il Tre sia insieme il pilota salvato e quello che attacca da dietro all'inizio: i due Wildcat caddero più tardi, inseguendo.
- Distanze e tempi accorciati, posto delle navi, vento zero. Nel gioco le bombe possono colpire la nave: quel giorno nessuna ci riuscì.
