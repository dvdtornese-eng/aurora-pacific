# op3-m4 · Difendere la Yorktown

*SAVE THE YORKTOWN. A nord di Midway, 4 giugno 1942. Mezzogiorno.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Fai restare in moto la Yorktown dopo tutti e due gli attacchi.** Difendere la stessa nave due volte: prima in quota, poi a pelo d'acqua, dove i siluranti ti passano sotto. I danni del primo attacco la rendono più lenta nel secondo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_1 | Da poppa, poco sopra il ponte: la nave lunga e larga, la scia bianca che curva, intorno il cerchio delle altre navi. È la cosa da difendere. Suono: turbine, vento, un altoparlante che chiama ai posti di combattimento. |
| 3.6-6.4 | gregario_1 | Dietro al capo, sopra le nuvole piccole: luce piena dall'alto, le ombre delle ali sulla fusoliera. Suono: quattro motori, respiro nella maschera. |
| 6.4-9.8 | nemico_1 | Dal basso e davanti al loro capo: la bomba appesa sotto la pancia, dietro di lui gli altri in ordine. Il cielo sopra di loro è vuoto. Suono: nove motori, basso e regolare. |
| 9.8-11.8 | giocatore | Il giocatore di profilo, dal lato opposto alle altre missioni. Si sporge a guardare in basso. Suono: il motore vicino. |
| 11.8-15.0 | giocatore | Dietro al giocatore: più in basso, contro il mare, una V di V di puntini chiari. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -3898, 1420 | 3400 | 250 | 105 | il giocatore |
| capo | 1 f4f | +40, -32, +4 da giocatore |  |  |  | rotta |
| tre | 1 f4f | -30, +60, +6 da giocatore |  |  |  | segui capo |
| altri | 2 f4f | -90, -190, +30 da giocatore |  |  |  | segui capo |
| val | 9 d3a | -8597, 3130 | 2900 | 70 | 85 | picchiata yorktown |
| zero_tardi | 3 a6m | -13295, 4840 | 3300 | 70 | 120 | scorta val |
| poppa | 2 b5n | -4700, -7200 | 900 | 135 | 88 | silura yorktown |
| capitano | 1 b5n | +60, 0, +5 da poppa |  | 130 | 88 | silura yorktown |
| prua | 3 b5n | 2900, -9500 | 900 | 129 | 88 | rotta |
| zero_due | 3 a6m | -500, -300, +500 da poppa |  | 130 | 95 | scorta poppa |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| yorktown | portaerei | 0, 0 | 100 | 30 |
| astoria | incrociatore | -1515, 1061 | 100 | 30 |
| portland | incrociatore | 1061, 1515 | 100 | 30 |
| hammann | cacciatorpediniere | 1515, -1061 | 100 | 30 |
| pensacola | incrociatore | -900, -2300 | 100 | 30 |

Finché manca il modello giusto: `f4f` usa `f6f`, `d3a` usa `b5n`, `astoria` usa `minneapolis`, `portland` usa `minneapolis`, `pensacola` usa `minneapolis`, `hammann` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: nave |  |
| 0:00 |  | nave: «A tutti i caccia. Trenta aerei, forse quaranta, per due cinque zero. Salgono. Cercano noi.» |
| 0:06 |  | nave: «Stavamo facendo il pieno. La benzina la buttiamo in mare. Voi fate con comodo.» |
| 0:13 |  | capo: «Bombardieri in picchiata, davanti e sotto. E sopra di loro… nessuno. Dov'è la scorta?» |
| 0:18 | comincia la fase prima_ondata |  |
| 0:18 | nuovo obiettivo: bombe |  |
| 0:19 |  | capo: «Eccoli! Rompete la formazione! Passateci in mezzo e rifate il giro!» |
| 0:24 |  | capo: «I loro caccia si sono persi per strada. Abbiamo un minuto, forse. Usatelo.» |
| 0:29 | cade val (giocatore) |  |
| 0:29 |  | tre: «Preso, Due! Quello la bomba se la tiene!» |
| 0:34 | cade val (capo) |  |
| 0:41 |  | capo: «Ecco gli Zero, in ritardo! Lasciateli perdere! I bombardieri, solo i bombardieri!» |
| 1:05 | cade val (giocatore) |  |
| 1:05 |  | capo: «Non è più una formazione. Ognuno per conto suo, ma vanno avanti lo stesso.» |
| 1:06 | cade val (altri) |  |
| 1:11 |  | nave: «A tutte le navi, aprite il fuoco. Caccia, attenti ai nostri scoppi.» |
| 1:41 |  | nave: «Cinque in meno sullo schermo. Il conto ve lo tengo io, ragazzi.» |
| 1:41 | cade val (giocatore) |  |
| 1:51 |  | nave: «Si buttano! Tutto a sinistra! Ci siamo!» |
| 2:20 |  | nave: «Colpiti, a centro nave. Le mitragliere dietro la torre… non rispondono.» |
| 2:20 | nave colpita yorktown (val) |  |
| 2:32 | comincia la fase tregua |  |
| 2:32 | obiettivo riuscito: bombe |  |
| 2:34 |  | nave: «È finita. Una caldaia è rimasta accesa. Gli uomini là sotto non vogliono uscire.» |
| 2:40 |  | nave: «Il buco nel ponte è coperto di assi. Da lassù sembriamo nuovi.» |
| 2:43 | comincia la fase seconda_ondata |  |
| 2:43 | entra poppa |  |
| 2:43 | entra capitano |  |
| 2:43 | entra prua |  |
| 2:43 | entra zero_due |  |
| 2:43 | punto di ripresa |  |
| 2:47 |  | pensacola: «Qui Pensacola, il radar adesso lo guardo io. Seconda ondata! Tre quattro zero, vicini!» |
| 2:53 |  | capo: «Tre quattro zero. Tremila metri. Qui non c'è niente. Cielo vuoto.» |
| 2:58 |  | tre: «Sotto! Vi passano sotto! A pelo d'acqua! Siluri! Giù, giù!» |
| 3:01 | nuovo obiettivo: lato |  |
| 3:03 |  | capo: «Si dividono. Due, tu quelli che vanno verso la prua. La poppa è mia!» |
| 3:08 |  | nave: «Venti nodi. Di più non me ne dà. Non riesco a girare più stretto di loro.» |
| 3:25 |  | tre: «Il loro capo è in fiamme. Non vira. Brucia, e non vira!» |
| 3:29 | cade poppa (capo) |  |
| 3:32 |  | tre: «Volano a venti metri. Vagli dietro dall'alto, Due, raffiche corte. Sotto c'è il mare.» |
| 3:47 | cade poppa (altri) |  |
| 3:52 | cade prua (giocatore) |  |
| 4:10 |  | pensacola: «Tutte le navi sparano. Caccia, se li seguite qui dentro restategli incollati.» |
| 4:28 | cade prua (giocatore) |  |
| 4:49 |  | nave: «Siluri in acqua! A sinistra, ancora! Mettiamogli la poppa!» |
| 5:00 |  | nave: «Vedo le scie. Una, due… vengono dritte. Gira, vecchia mia. Gira.» |
| 5:01 | comincia la fase scie_in_acqua |  |
| 5:01 | obiettivo fallito: lato |  |
| 5:21 |  | nave: «Le prime sono passate a poppa. Le altre arrivano. Tieni il timone dov'è. Tienilo lì.» |
| 5:47 | nave colpita yorktown (prua) |  |
| 5:47 | obiettivo riuscito: nave |  |
| 5:47 | esito: vittoria |  |
| 5:47 |  | nave: «Siluro, a sinistra. Si piega. Si muove ancora. Un altro, e non si muove più.» |
| 5:47 | comincia la fase cessato_allarme |  |
| 5:53 |  | nave: «Un nostro ricognitore l'ha appena trovata. La quarta portaerei. Adesso tocca a noi.» |
| 6:00 |  | capo: «Guardala, Due. Giureranno che erano due navi diverse.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:08 | 0 | 100% | 0 |
| scarso | sconfitta | 6:00 | 3 | 44% | 0 |
| medio | vittoria | 6:05 | 5 | 65% | 2 |
| bravo | vittoria | 4:53 | 10 | 86% | 3 |
| asso | vittoria | 4:25 | 10 | 96% | 3 |
| in_alto | sconfitta | 5:19 | 7 | 82% | 0 |
| altro_lato | sconfitta | 5:52 | 7 | 74% | 0 |
| abbattuto | sconfitta | 4:25 | 4 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il radar della Yorktown prende la prima ondata alle 11:59, i bombardieri attaccano fra le 12:08 e le 12:15; gli aerosiluranti alle 14:41, i due siluri alle 14:45. Qui le due ore di mezzo diventano pochi secondi. [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `ambiente.livello`: Giornata bellissima, piccole nuvole a batuffolo fra 1.000 e 1.500 piedi, a volte più fitte, a volte rade. [F20](https://m.usni.org/magazines/naval-history-magazine/2007/june/flying-beehive-fighting-three-midway)
- `gruppi.val.pos`: Da 250 gradi, 46 miglia; intercettati a 15-20 miglia. Qui la distanza è accorciata. [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `gruppi.val.pos[1]`: Bombardieri in picchiata fra 8.000 e 10.000 piedi (2.440-3.050 m). [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `gruppi.val.quanti`: Diciotto bombardieri in picchiata; ne passarono sette (otto secondo F26). Qui la metà. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `gruppi.zero_tardi`: I sei Zero di scorta avevano lasciato i bombardieri per attaccare degli SBD di ritorno: ne restavano quattro, e raggiunsero la formazione quando i Wildcat l'avevano già rotta. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html)
- `gruppi.val.compito.sgancio_quota_m`: Sganciarono a circa 500 piedi (150 m). Qui più in alto, perché la picchiata si veda. [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html)
- `navi`: Con la Yorktown gli incrociatori Astoria e Portland e cinque cacciatorpediniere, fra cui l'Hammann, in cerchio a un miglio; il Pensacola arrivò da un'altra squadra un'ora dopo le bombe. Qui cinque navi, e il Pensacola è già in vista. [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `navi.yorktown.rotta`: Rotta cambiata a 110 gradi, poi a 145, all'arrivo della prima ondata; 90 gradi durante la seconda. Velocità massima circa 30 nodi. [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.benzina`: Rifornimento dei caccia interrotto, tubi svuotati e riempiti di anidride carbonica, un serbatoio di benzina gettato in mare da poppa. [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.bomba_1`: Una bomba dietro l'ascensore di mezzo uccise e ferì gli uomini delle mitragliere da 28 mm; una scoppiò nei condotti del fumaiolo e spense quasi tutte le caldaie. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.ferita`: Restò accesa una caldaia sola, tenuta dagli uomini in mezzo al fumo; dopo un'ora e dieci la nave faceva di nuovo circa venti nodi. [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.assi`: Il buco nel ponte di volo fu coperto in meno di mezz'ora; dall'alto la nave sembrava intatta, e gli aerosiluranti la presero per un'altra. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.seconda`: Al radar ora guardava il Pensacola: aerei per 340 gradi, 33 miglia. [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.cielo_vuoto`: I primi quattro caccia, fra 10.000 e 12.000 piedi, passarono sopra i siluranti che arrivavano a 5.000 e dovettero tornare indietro a cercarli. [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `gruppi.prua.quanti`: Dieci aerosiluranti (F26 ne stima da 12 a 16), divisi in due gruppi per attaccare da lati diversi. Qui otto. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `gruppi.zero_due.quanti`: Con loro un numero di caccia che i rapporti americani stimavano simile a quello dei siluranti; quattro tornarono. Qui tre. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.brucia`: Il capo degli aerosiluranti, con l'aereo in fiamme, tenne la rotta abbastanza da lanciare: il suo siluro mancò la nave. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html)
- `obiettivi.nave.fallisce`: Due siluri furono schivati, due colpirono a sinistra, al centro della nave: buio completo, sbandamento fino a 26 gradi, nave abbandonata. [F16](https://ibiblio.org/hyperwar/USN/ships/logs/CV/cv5-Midway.html) [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html)
- `inneschi.trovata`: Un ricognitore della Yorktown trovò la Hiryu verso le 14:30, quasi nel momento del secondo attacco. Dei 24 bombardieri partiti dall'Enterprise contro di lei, 14 erano della Yorktown. [F26](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-8.html) [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html)

**Inventato per il gioco:**

- Il giocatore è un pilota immaginario del VF-3 e vola entrambe le ondate senza rifornirsi
- Le due ore e mezza fra i due attacchi diventano quindici secondi: anche le caldaie e il ponte si riparano subito
- Il Pensacola è già in vista durante il primo attacco; arrivò un'ora dopo
- Aerei e navi sono circa la metà di quelli veri
- Il numero di colpi subiti dipende dal gioco; i fatti veri sono nel testo finale
