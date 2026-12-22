# op2-m4 · Difendete la Lady Lex

*LADY LEX LOW GUARD. Task Force 17, Mar dei Coralli, 8 maggio 1942. Ore 11:13.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Ferma gli aerosiluranti prima che affondino la Lexington.** Aspettare bassi, vicino alla nave, dove gli aerosiluranti devono scendere e rallentare: prima sono troppo veloci.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | Dalla prua, a pelo d'acqua: la nave enorme che ci viene incontro. È la cosa da difendere. Suono: l'acqua tagliata dalla prua, un altoparlante lontano, poi la voce che chiama le pattuglie. |
| 3.8-7.2 | nemico_1 | Un aerosilurante da sotto la prua: il siluro lungo quasi come la fusoliera. Dietro, gli altri quattro. Suono: cinque motori all'unisono. |
| 7.2-10.0 | gregario_1 | Dietro al capo: sotto le ali non c'è niente, nessuna bomba. Suono: il motore che gira più libero del solito. |
| 10.0-12.2 | giocatore | Da dietro la coda: il mitragliere seduto all'indietro, le due canne che cercano il cielo. Suono: il vento sull'abitacolo aperto. |
| 12.2-15.0 | giocatore | Dalla coda del giocatore la camera si ferma dove comincia il gioco: il capo accanto, le navi piccole in fondo a sinistra. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 2300, -3700 | 520 | 255 | 85 | il giocatore |
| capo | 1 sbd | +70, -45, +6 da giocatore |  |  |  | rotta |
| ala | 2 sbd | -60, +50, -4 da giocatore |  |  |  | segui capo |
| kate1 | 5 b5n | 2420, -7683 | 860 | 183 | 98 | rotta |
| zero | 2 a6m | 1800, -4300 | 1500 | 190 | 110 | attacca giocatore, ala |
| val | 6 d3a | 600, -4300 | 4200 | 165 | 100 | picchiata lexington |
| kate2 | 3 b5n | 10600, -500 | 700 | 255 | 96 | silura lexington |
| kate3 | 5 b5n | 3560, 10100 | 560 | 355 | 70 | silura lexington |
| alti | 2 a6m | -1600, +200, +900 da giocatore |  |  |  | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| lexington | portaerei | 0, 0 | 125 | 25 |
| yorktown | portaerei | -3240, 2010 | 125 | 25 |
| minneapolis | incrociatore | 1700, -155 | 125 | 25 |
| neworleans | incrociatore | 435, 1650 | 125 | 25 |
| phelps | cacciatorpediniere | 1720, 1205 | 125 | 25 |
| morris | cacciatorpediniere | -1230, -860 | 125 | 25 |

Finché manca il modello giusto: `d3a` usa `b5n`, `lexington` usa `yorktown`, `minneapolis` usa `fletcher`, `neworleans` usa `fletcher`, `phelps` usa `fletcher`, `morris` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase attesa |  |
| 0:00 | nuovo obiettivo: siluranti |  |
| 0:00 |  | nave: «Lexington a tutte le pattuglie. Molti nemici, rilevamento zero due zero, arrivano veloci.» |
| 0:08 |  | capo: «Non ci sono abbastanza Wildcat. Oggi i caccia li fanno i bombardieri.» |
| 0:15 |  | capo: «Ci siamo allontanati troppo. Torniamo verso la nave, e restate sotto i seicento metri.» |
| 0:24 |  | capo: «Arrivano alti e veloci. Ma per lanciare un siluro devono scendere e rallentare.» |
| 0:40 | comincia la fase prima_ondata |  |
| 0:40 |  | mitragliere: «Ci passano sopra la testa! Sono in cinque, con i siluri!» |
| 0:45 |  | capo: «Lasciateli passare, poi mettetevi dietro. Stanno per rallentare!» |
| 0:59 | cade kate1 (giocatore) |  |
| 0:59 |  | mitragliere: «È in acqua, e il suo siluro con lui!» |
| 1:04 |  | mitragliere: «Adesso sono a pelo d'acqua, dritti come un righello. Prendili!» |
| 1:10 | cade kate1 (capo) |  |
| 1:14 | cade kate1 (giocatore) |  |
| 1:16 |  | nave: «Siluri in acqua, a sinistra! Stiamo virando!» |
| 1:25 |  | mitragliere: «Due Zero, alti, ci vengono addosso!» |
| 1:25 | comincia la fase zero |  |
| 1:25 | entra zero |  |
| 1:30 |  | capo: «Non scappate, sono più veloci. Girate contro di loro e usate le armi di prua.» |
| 1:30 | nuovo obiettivo: zero |  |
| 1:34 | comincia la fase bombe |  |
| 1:34 | entra val |  |
| 1:45 |  | mitragliere: «Hai preso uno Zero con un bombardiere. Non ci crederà nessuno.» |
| 1:45 | cade zero (giocatore) |  |
| 1:45 | obiettivo riuscito: zero |  |
| 2:00 | cade zero (giocatore) |  |
| 2:08 |  | mitragliere: «Tutti a vuoto! Non sapevo che una nave così grande girasse in quel modo.» |
| 2:14 |  | mitragliere: «Guarda su! Bombardieri in picchiata sulla nave!» |
| 2:19 |  | capo: «Non passate sopra le nostre navi. Quelli sparano a tutto.» |
| 2:24 |  | capo: «Lassù non ci arriviamo. Lasciateli andare. Il nostro lavoro è quaggiù.» |
| 2:46 | entra kate2 |  |
| 2:46 | entra kate3 |  |
| 2:51 |  | nave: «Una bomba, verso prua! Incendio ai cannoni!» |
| 2:51 | nave colpita lexington (copione) |  |
| 2:55 | nave colpita lexington (copione) |  |
| 2:59 |  | nave: «Altri aerosiluranti! Stavolta da due parti, a sinistra e a destra!» |
| 2:59 | comincia la fase seconda_ondata |  |
| 2:59 | punto di ripresa |  |
| 3:05 |  | capo: «Noi prendiamo la sinistra. Nove, la destra è tua.» |
| 3:05 | nuovo obiettivo: destra |  |
| 3:14 |  | mitragliere: «Non andargli incontro. Aspettali vicino alla nave, dove devono rallentare.» |
| 3:30 |  | mitragliere: «Eccoli, a destra. Sono in cinque, stanno scendendo.» |
| 3:48 |  | mitragliere: «Quello è andato! Sotto un altro!» |
| 3:48 | cade kate3 (giocatore) |  |
| 3:52 | cade kate2 (copione) |  |
| 4:03 |  | nave: «Siluri da due parti! Non possiamo schivarli tutti!» |
| 4:03 | cade kate3 (giocatore) |  |
| 4:19 | cade kate3 (giocatore) |  |
| 4:29 | comincia la fase scie |  |
| 4:29 | obiettivo riuscito: destra |  |
| 4:40 |  | mitragliere: «Scie bianche nell'acqua. Dai, vecchia signora. Gira. Gira.» |
| 4:48 |  | nave: «Ci hanno presi! Un siluro, a sinistra, verso prua!» |
| 4:48 | nave colpita lexington (kate2) |  |
| 4:48 | nave colpita lexington (kate2) |  |
| 4:52 |  | nave: «Un altro, dalla stessa parte! Tenetevi forte!» |
| 5:14 | nave colpita lexington (kate3) |  |
| 5:14 | nave colpita lexington (kate3) |  |
| 5:14 |  | nave: «Siluro a segno! La nave si inclina!» |
| 5:16 | obiettivo riuscito: siluranti |  |
| 5:16 | esito: vittoria |  |
| 5:16 | comincia la fase cessate_il_fuoco |  |
| 5:18 |  | nave: «Erano gli ultimi. Cessate il fuoco. Tutti i cannoni, cessate il fuoco.» |
| 5:23 |  | mitragliere: «Fuma un po'. Ma guarda come va.» |
| 5:27 |  | nave: «Lexington a pattuglia. Incendi sotto controllo. Facciamo ancora venticinque nodi.» |
| 5:32 |  | capo: «Avete sentito la signora. Teneteci del caffè in caldo.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:23 | 0 | 87% | 0 |
| scarso | vittoria | 5:36 | 2 | 65% | 2 |
| medio | vittoria | 5:36 | 7 | 73% | 3 |
| bravo | vittoria | 4:59 | 11 | 82% | 3 |
| cerca_gloria | sconfitta | 5:23 | 2 | 5% | 0 |
| parte_sbagliata | sconfitta | 5:23 | 2 | 73% | 0 |
| abbattuto | sconfitta | 1:51 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il radar vide la grossa formazione alle 10:55, a 68 miglia per 020 gradi; il nemico fu in vista alle 11:13 e i siluri presero la Lexington alle 11:20 e 11:21. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `ambiente.vento`: Vento da 125 gradi, 15 nodi; circa quattro decimi di nubi, visibilità senza limiti. [F18](https://www.ibiblio.org/hyperwar/USN/ships/logs/CV/CV2-Coral.html)
- `navi`: Task Force 17: Lexington e Yorktown con gli incrociatori, fra cui Minneapolis e New Orleans, e i cacciatorpediniere, fra cui Phelps e Morris. Qui sei navi, in posti scelti per il gioco. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `giocatore.pos[1]`: Gli SBD della pattuglia antisiluranti volavano a 2.000 piedi (600 m), a circa 6.000 iarde (5,5 km) dalla portaerei. [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `inneschi.rientra`: Il rapporto della nave dice che la pattuglia tende sempre ad allontanarsi troppo, e che deve restare vicina al punto dove i siluranti sganciano. [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `inneschi.sopra`: Gli aerosiluranti passarono sopra la pattuglia a 6-7.000 piedi, in planata veloce, si divisero sui due lati della prua e sganciarono fra 500 e 1.200 iarde. Qui la quota è più bassa, perché si vedano. [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `inneschi.zero_vengono`: Gli SBD della Yorktown furono attaccati dagli Zero: quattro perduti. Un pilota rispose virando contro di loro e sparando con le armi di prua. [F24](https://www.usni.org/magazines/proceedings/2006/november/lest-we-forget-swede-vejtasa-vf-51-part-2) [F25](https://www.ww2online.org/view/stanley-vejtasa)
- `inneschi.siluro2`: Due siluri a segno sulla Lexington, tutti e due a sinistra. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `inneschi.bomba_uno`: Subito dopo i siluri arrivarono i bombardieri in picchiata: due bombe a segno sulla Lexington. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)
- `inneschi.nodi`: Dopo l'attacco gli incendi sembravano domati, la nave era tornata dritta e faceva ancora 25 nodi; alle 12:47 esplosero i vapori di benzina. [F12](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-4.html) [F23](http://www.ibiblio.org/hyperwar/NHC/CoralSeaAARs/CoralSeaAAR-Lexington-01.pdf)

**Inventato per il gioco:**

- Il giocatore è il nono SBD immaginario della pattuglia.
- Le due ondate separate: nella realtà arrivarono quasi insieme.
- Quanti siluri arrivano dipende da quanti aerosiluranti restano: con quattro a segno la nave affonda in gioco.
- La quota da cui arrivano, più bassa perché si vedano; tempi e distanze compressi.
- Le parole.
