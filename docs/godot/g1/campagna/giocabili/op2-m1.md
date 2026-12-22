# op2-m1 · Partenza prima del previsto

*DOOLITTLE RAID. Ponte della Hornet, 18 aprile 1942. Ore 9:20.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Colpisci la fabbrica sulla riva della baia.** Decollare con un bimotore pesante nell'attimo in cui la prua della nave ricomincia a salire.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.2 | nave_1 | La portaerei di prua che sale e scende nel mare grosso; un bombardiere le passa sopra e se ne va. Suono: vento, onde, due motori che si allontanano. |
| 4.2-7.6 | giocatore | Il muso di vetro e le due eliche che girano, da vicino. Suono: i motori al minimo, il ponte che scricchiola. |
| 7.6-10.6 | giocatore | Da dietro l'ala: il ponte corto, e in fondo la prua che scende verso l'acqua. Suono: un'onda che batte sotto. |
| 10.6-14.0 | giocatore | Dietro all'aereo, il ponte davanti. Suono: una nota tenuta, bassa; poi solo il mare. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 b25 | sul ponte di hornet, posto 0 |  |  |  | il giocatore |
| sedici | 1 b25 | 56170, 29810 | 42 | 300 | 74 | rotta |
| bimotore | 1 g4m | 31925, 12192 | 60 | 275 | 90 | segui giocatore |
| caccia | 3 a5m | -26500, -1500 | 900 | 190 | 100 | attacca giocatore |
| altri | 3 a5m | -25500, -1200 | 500 | 130 | 100 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hornet | portaerei | 56500, 30000 | 300 | 20 |
| enterprise | portaerei | 57600, 28700 | 300 | 20 |
| northampton | incrociatore | 54800, 30400 | 300 | 20 |
| fletcher | cacciatorpediniere | 55700, 28300 | 300 | 20 |

Finché manca il modello giusto: `hornet` usa `yorktown`, `enterprise` usa `yorktown`, `northampton` usa `minneapolis`, `a5m` usa `a6m`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase ponte |  |
| 0:01 |  | secondo: «Sedici su sedici. Nessuno si è bagnato. Non roviniamo la media.» |
| 0:07 |  | io: «Quanto ponte abbiamo?» |
| 0:10 |  | secondo: «Centoquaranta metri. Poi c'è il mare.» |
| 0:14 | nuovo obiettivo: prua |  |
| 0:15 |  | secondo: «Guarda la prua. Se scende, aspettiamo. Quando ricomincia a salire, tutto motore.» |
| 0:20 |  | secondo: «Flap giù, tutti. Ci serve ogni metro.» |
| 0:25 |  | secondo: «Scende. Aspetta.» |
| 0:27 |  | secondo: «Sale! Adesso!» |
| 0:32 |  | secondo: «Scende ancora. Non adesso.» |
| 0:35 |  | secondo: «Adesso! Tutto motore!» |
| 0:37 |  | secondo: «Dritto. Dritto. Al resto pensa il ponte.» |
| 0:41 |  | secondo: «Adesso tira su! Tira!» |
| 0:49 | si stacca dal ponte giocatore |  |
| 0:49 | comincia la fase mare |  |
| 0:58 | obiettivo riuscito: prua |  |
| 0:58 |  | secondo: «Con la prua in cielo. Bellissimo. Non farmelo rifare mai più.» |
| 1:04 |  | io: «Quanto manca al Giappone?» |
| 1:06 |  | secondo: «Quattro ore. E la benzina per la Cina ci basta. Quasi.» |
| 1:13 | salto: op2-m1.scritta.costa |  |
| 1:15 | comincia la fase costa |  |
| 1:15 | entra bimotore |  |
| 1:18 |  | secondo: «Terra. Quello è il Giappone.» |
| 1:27 |  | mitragliere: «Dietro, dalla spiaggia, ci salutano. Ci credono dei loro.» |
| 1:33 |  | secondo: «Bimotore, davanti, a destra. Quello è dei loro davvero.» |
| 1:38 |  | mitragliere: «Gli sparo?» |
| 1:40 |  | io: «No. Finché non spariamo, siamo un aereo come un altro.» |
| 1:45 | fa un segno (ali): bimotore |  |
| 1:46 |  | secondo: «Ci saluta con le ali. Gente educata.» |
| 1:52 | salto: op2-m1.scritta.baia |  |
| 1:54 | comincia la fase baia |  |
| 1:54 | punto di ripresa |  |
| 1:55 | nuovo obiettivo: basso |  |
| 1:57 |  | secondo: «La baia. La fabbrica è dritta davanti, sotto quel fumo.» |
| 1:57 | nuovo obiettivo: fabbrica |  |
| 2:03 |  | puntatore: «Quattro edifici in fila, quattro bombe. Una per uno, se vai dritto.» |
| 2:10 |  | io: «Ma quel mirino funziona?» |
| 2:13 |  | puntatore: «È costato venti centesimi. Funziona benissimo.» |
| 2:17 |  | secondo: «Resta basso. Quaggiù siamo solo un rumore.» |
| 2:24 |  | puntatore: «Adesso su! Quattrocento metri!» |
| 2:24 | comincia la fase attacco |  |
| 2:24 | entra caccia |  |
| 2:24 | obiettivo riuscito: basso |  |
| 2:31 |  | secondo: «Nuvolette nere. Tirano corto.» |
| 2:35 |  | mitragliere: «Tre caccia, a destra! Arrivano!» |
| 2:45 |  | puntatore: «Dritto... dritto...» |
| 2:52 |  | puntatore: «Adesso! Una alla volta! Adesso!» |
| 2:54 | il giocatore sgancia su officina |  |
| 2:55 | il giocatore sgancia su forno |  |
| 2:56 | il giocatore sgancia su deposito |  |
| 2:57 | il giocatore sgancia su capannone |  |
| 3:03 |  | puntatore: «Presa la prima!» |
| 3:03 | bersaglio perso: officina |  |
| 3:05 |  | puntatore: «E due!» |
| 3:05 | bersaglio perso: deposito |  |
| 3:06 | bersaglio perso: capannone |  |
| 3:06 |  | puntatore: «E tre!» |
| 3:14 |  | secondo: «Giù, basso, e a ovest!» |
| 3:14 | comincia la fase ovest |  |
| 3:25 |  | mitragliere: «Da dietro non viene nessuno. Hanno visto le mie due mitragliatrici in coda.» |
| 3:30 |  | io: «Abbiamo due mitragliatrici in coda?» |
| 3:33 |  | mitragliere: «Due manici di scopa. Dipinti di nero.» |
| 3:37 |  | secondo: «Dietro quelle nuvole c'è il Fuji. Sempre dritto.» |
| 3:41 |  | io: «E dopo?» |
| 3:43 |  | secondo: «Il mare. Poi la Cina.» |
| 3:46 |  | io: «E la benzina?» |
| 3:48 |  | secondo: «Quasi.» |
| 3:50 | obiettivo riuscito: fabbrica |  |
| 3:50 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 1:28 | 0 | 100% | 0 |
| scarso | vittoria | 4:48 | 0 | 40% | 1 |
| medio | vittoria | 3:54 | 0 | 73% | 3 |
| bravo | vittoria | 3:42 | 0 | 90% | 3 |
| ansioso | vittoria | 3:31 | 0 | 68% | 1 |
| sprecone | sconfitta | 3:22 | 0 | 83% | 0 |
| turista | sconfitta | 5:55 | 0 | 30% | 0 |
| abbattuto | sconfitta | 2:42 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: I sedici B-25 partirono dalla Hornet fra le 8:20 e le 9:20, circa dieci ore prima del previsto, perché un battello di vedetta aveva visto la flotta. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-004/h-004-4.html) [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html) [F5](https://www.usni.org/magazines/navalhistory/2015-04/navy-targets-tokyo)
- `giocatore.sul_ponte`: Il primo aereo aveva 467 piedi di ponte, 142 metri. Sul ponte erano dipinte due righe, per la ruota sinistra e per quella davanti, e l'ala passava a sei piedi dall'isola. [F5](https://www.usni.org/magazines/navalhistory/2015-04/navy-targets-tokyo) [F32](https://www.airandspaceforces.com/article/0409doolittle/)
- `inneschi.flap`: Per partire in così poco ponte i flap andavano giù del tutto; sul ponte arrivavano la velocità della nave e più di trenta nodi di vento. [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html) [F33](http://catdir.loc.gov/catdir/samples/random044/91003353.html) [F34](https://www.doolittle-raid.net/all-kinds-of/crew-1-pilot-report-james-h-doolittle)
- `inneschi.sale_0`: L'ufficiale con la bandiera dava il via guardando il beccheggio, così che l'aereo arrivasse in fondo al ponte con la prua in alto. [F31](https://www.army.mil/article/124003) [F33](http://catdir.loc.gov/catdir/samples/random044/91003353.html)
- `giocatore.carico`: Quattro bombe da 500 libbre ciascuno; su tredici aerei una o più erano grappoli incendiari. [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html) [F6](https://allhands.navy.mil/Stories/Display-Story/Article/1840344/doolittle-and-his-raiders-pt-2)
- `inneschi.salutano`: La gente sulla costa salutava agitando le braccia: gli aerei furono scambiati per giapponesi. [F31](https://www.army.mil/article/124003)
- `inneschi.su`: Si arrivava rasenti e si saliva a circa 1.500 piedi, 450 metri, solo per sganciare. [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html)
- `inneschi.venti_cent`: Il mirino segreto era stato tolto e sostituito con uno di lamiera, fatto a Eglin con venti centesimi di materiale; a bassa quota era più preciso. [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html) [F34](https://www.doolittle-raid.net/all-kinds-of/crew-1-pilot-report-james-h-doolittle) [F36](https://www.nationalmuseum.af.mil/Visit/Museum-Exhibits/Fact-Sheets/Display/Article/196211/doolittle-raid)
- `inneschi.scopa`: In coda sporgevano due finte mitragliatrici di legno. Nessun aereo del raid fu attaccato da dietro. [F34](https://www.doolittle-raid.net/all-kinds-of/crew-1-pilot-report-james-h-doolittle) [F35](https://www.airuniversity.af.edu/Portals/10/ASPJ/journals/Volume-31_Issue-1/V-Kane.pdf)
- `gruppi.caccia`: Un equipaggio incontrò nove caccia sulla baia; altri nessuno. La contraerea su Tokyo era fitta ma imprecisa. [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html)
- `bersagli`: Bersagli assegnati: acciaierie, raffinerie, depositi, cantieri, fabbriche. Un aereo colpì una fabbrica di autocarri e carri armati a Kawasaki, sulla riva della baia. [F2](https://ibiblio.org/hyperwar/AAF/rep/Doolittle/Report.html)
- `inneschi.quasi_b`: Nessuno arrivò ai campi cinesi: quindici aerei caddero o finirono in mare quando la benzina finì, uno atterrò in Unione Sovietica. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-004/h-004-4.html) [F4](https://www.nationalmuseum.af.mil/Portals/7/documents/other/doolittle_raiders_infographic.pdf)

**Inventato per il gioco:**

- Il giocatore guida un diciassettesimo B-25 immaginario, con equipaggio e parole inventati: ne partirono sedici, e dopo il sedicesimo il ponte era vuoto
- Il modello del B-25 ha il muso con le .50, che i B-25B del raid non avevano: si vedono ma non sparano, le armi sono quelle vere dell'aprile 1942
- Le quattro ore di volo verso il Giappone e il tratto fra la costa e la baia sono tagliati con il nero
- Il vento: quella mattina ce n'erano più di trenta nodi e i decolli riuscivano anche nei momenti sbagliati. Qui è appena una brezza, così il momento scelto conta
- Il bimotore che saluta con le ali e il tipo dei caccia
- La fabbrica: quattro edifici in fila sulla riva di Kawasaki, senza persone visibili. I palloni di sbarramento, visti da un equipaggio a Yokohama, non ci sono
- Il volo verso la Cina non si gioca
