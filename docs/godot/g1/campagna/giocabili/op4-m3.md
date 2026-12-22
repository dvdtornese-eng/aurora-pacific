# op4-m3 · Santa Cruz: colpire il ponte

*SANTA CRUZ STRIKE. A nord delle isole Santa Cruz, 26 ottobre 1942. Ore 9:27.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Colpisci la portaerei, poi riporta a casa il mitragliere.** Tornare e scoprire che la propria nave è ferma e brucia: si apponta su quella accanto, con il mitragliere che legge le palette ad alta voce.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-2.6 | gregario_1 | Dietro al capo, sopra la sua spalla: l'aereo blu con la bomba sotto la pancia e, in fondo, il mare con le scie delle navi. Suono: il motore pieno, il vento. |
| 2.6-4.8 | nave_1 | La Shokaku dall'alto, sola, che corre: il ponte chiaro e lungo, la scia bianca. È il bersaglio. Suono: niente motore, solo mare lontano. |
| 4.8-6.7 | nemico_1 | Uno Zero verde grigio che si butta giù verso di noi, con gli altri accanto. Suono: un motore più acuto che arriva di colpo. |
| 6.7-10.7 | gregario_1 | Il capo da davanti: i colpi arrivano e dall'ala esce una riga che si allunga dietro di lui. L'aereo resta dritto ancora un momento. Suono: colpi secchi sulla lamiera, poi la sua voce alla radio. |
| 10.7-15.0 | giocatore | Dietro al nostro aereo: il capo scivola via, gli altri restano. La camera si ferma dove comincia il gioco, il muso già verso la nave. Suono: il motore torna vicino. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | -28242, -28326 | 3700 | 315 | 82 | il giocatore |
| primo | 1 sbd | +170, -45, +16 da giocatore |  |  |  | picchiata shokaku |
| due | 1 sbd | +80, +40, +6 da giocatore |  |  |  | picchiata shokaku |
| compagni | 3 sbd | -70, -60, -6 da giocatore |  |  |  | picchiata shokaku |
| zero | 4 a6m | -28949, -29740 | 4050 | 150 | 110 | attacca primo, compagni |
| zero_coda | 1 a6m | -29451, -32049 | 650 | 180 | 110 | attacca giocatore |
| ponte_a | 3 sbd | sul ponte di enterprise, posto -9 |  |  |  | rotta |
| ponte_b | 2 sbd | sul ponte di enterprise, posto -6 |  |  |  | rotta |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| shokaku | portaerei | -30000, -30000 | 330 | 30 |
| zuiho | portaerei | -34387, -29199 | 330 | 14 |
| nagara | incrociatore | -30171, -32095 | 330 | 30 |
| scorta_est | cacciatorpediniere | -28378, -30590 | 330 | 30 |
| scorta_sud | cacciatorpediniere | -29856, -28351 | 330 | 30 |
| enterprise | portaerei | -872, -317 | 110 | 22 |
| sudakota | corazzata | -1974, 665 | 110 | 22 |
| maury | cacciatorpediniere | 563, -752 | 110 | 22 |
| mahan | cacciatorpediniere | -2179, -1112 | 110 | 22 |
| hornet | portaerei | -7470, -2868 | 75 | 0 |
| northampton | incrociatore | -6730, -3584 | 60 | 0 |
| russell | cacciatorpediniere | -7652, -3161 | 95 | 0 |

Finché manca il modello giusto: `shokaku` usa `soryu`, `zuiho` usa `hiryu`, `enterprise` usa `yorktown`, `hornet` usa `yorktown`, `sdakota` usa `haruna`, `northampton` usa `minneapolis`, `russell` usa `fletcher`, `maury` usa `fletcher`, `mahan` usa `fletcher`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nave colpita zuiho (copione) |  |
| 0:00 | nave colpita zuiho (copione) |  |
| 0:00 | nuovo obiettivo: casa |  |
| 0:01 |  | primo: «Due portaerei. La piccola brucia già. Noi vogliamo la grande.» |
| 0:06 |  | primo: «Mi hanno preso. Perdo olio. Due, sono tuoi. Portali giù.» |
| 0:06 | perde carburante primo |  |
| 0:11 |  | due: «Qui Due. Li porto io. È proprio sotto di noi.» |
| 0:15 | comincia la fase picchiata |  |
| 0:16 |  | due: «Freni aperti. Giù. Venitemi dietro.» |
| 0:25 |  | coda: «Gli Zero picchiano con noi! Vengono giù con noi!» |
| 0:35 |  | io: «Non ancora. Non ancora.» |
| 0:44 |  | coda: «Basta così! Sgancia!» |
| 0:47 | il giocatore sgancia su shokaku |  |
| 0:47 | comincia la fase fuga |  |
| 0:47 | entra zero_coda |  |
| 0:48 | nave colpita shokaku (due) |  |
| 0:51 | nave colpita shokaku (compagni) |  |
| 0:51 | nave colpita shokaku (giocatore) |  |
| 0:51 |  | coda: «È la nostra! Dritta nel ponte!» |
| 0:56 | nave colpita shokaku (compagni) |  |
| 1:00 |  | due: «Bassi sull'acqua. Stretti. Si torna a casa.» |
| 1:01 | nave colpita shokaku (compagni) |  |
| 1:06 |  | coda: «Uno in coda! Ci penso io. Tu vola.» |
| 1:15 | salto: op4-m3.scritta.ritorno |  |
| 1:15 | comincia la fase ritorno |  |
| 1:18 | punto di ripresa |  |
| 1:19 |  | coda: «Fumo davanti. Dev'essere la Hornet.» |
| 1:25 |  | io: «Bene. Ho benzina per un appontaggio. Due, se va bene.» |
| 1:30 |  | coda: «Non si muove. Perché non si muove?» |
| 1:38 |  | coda: «L'incrociatore lampeggia. Andate... sulla... Enterprise.» |
| 1:38 | nuovo obiettivo: altra |  |
| 1:42 |  | io: «A poppa non c'è nessuno che ci faccia scendere.» |
| 1:47 |  | coda: «Le mie lettere sono tutte su quella nave.» |
| 2:11 |  | io: «Eccola. Dritta davanti. Lei si muove ancora.» |
| 2:23 |  | coda: «Ci sparano addosso! Siamo noi! Siamo noi!» |
| 2:29 |  | nave: «A tutte le navi, cessate il fuoco! Sono dei nostri!» |
| 2:52 |  | coda: «Il ponte è pieno a prua. Ruote giù, e prendi il primo cavo.» |
| 2:53 | comincia la fase appontaggio |  |
| 3:12 |  | coda: «Vedo le palette. Io le leggo, tu vola.» |
| 3:26 |  | coda: «Braccia aperte. Gli va bene. Resta così.» |
| 3:31 |  | coda: «Palette in alto. Siamo alti.» |
| 3:36 |  | coda: «Palette in alto. Siamo alti.» |
| 3:41 |  | coda: «Ancora bene. Tienilo proprio così.» |
| 3:49 |  | coda: «Vieni a destra. Poco.» |
| 3:54 |  | coda: «Vieni a destra. Poco.» |
| 3:57 |  | coda: «Ci siamo quasi. Gli vedo la faccia.» |
| 4:08 |  | coda: «Il cavo! Ci ha presi!» |
| 4:08 | prende il cavo: enterprise |  |
| 4:08 | comincia la fase a_bordo |  |
| 4:10 | obiettivo riuscito: casa |  |
| 4:10 | obiettivo riuscito: altra |  |
| 4:10 | esito: vittoria |  |
| 4:11 |  | coda: «Ci spingono già avanti. Ce n'è un altro subito dietro.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 1:49 | 0 | 100% | 0 |
| scarso | vittoria | 6:20 | 0 | 77% | 1 |
| medio | vittoria | 4:18 | 0 | 86% | 3 |
| bravo | vittoria | 4:18 | 0 | 91% | 3 |
| lento | vittoria | 6:10 | 0 | 83% | 1 |
| testardo | sconfitta | 6:56 | 0 | 80% | 0 |
| fedele | sconfitta | 6:56 | 0 | 90% | 0 |
| abbattuto | sconfitta | 1:16 | 0 | 0% | 0 |

## Che cosa è storico

- `gruppi.primo`: Il comandante che guidava i bombardieri fu abbattuto poco prima di arrivare sulle portaerei; un idrovolante lo raccolse tre giorni dopo con il suo mitragliere. Qui perde olio e torna indietro. [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html)
- `gruppi.compagni.quanti`: Partirono 15 SBD, 11 si buttarono sulla Shokaku. Qui sono cinque più chi gioca. [F2](https://www.history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-011/h-011-3.html) [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html)
- `gruppi.zero.quanti`: Gli Zero di guardia erano molti di più, e seguirono i bombardieri giù nella picchiata. [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html)
- `inneschi.via`: La portaerei più piccola fumava già quando arrivarono i bombardieri della Hornet: due ricognitori l'avevano colpita al mattino. [F2](https://www.history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-011/h-011-3.html) [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html)
- `navi.shokaku`: La Shokaku fu presa alle 09:27 da almeno quattro bombe da mille libbre; qui la missione comincia pochi secondi prima della picchiata. [F2](https://www.history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-011/h-011-3.html) [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html)
- `navi.hornet.nodi`: Al ritorno la Hornet era ferma, sbandata, con la schiuma sul ponte. [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html) [F40](https://www.nationalww2museum.org/war/articles/eyewitness-uss-hornets-last-battle)
- `navi.northampton`: L'incrociatore Northampton mandò gli aerei della Hornet verso la Enterprise. [F37](http://www.ibiblio.org/hyperwar/USN/USN-CN-SantaCruz/USN-CN-SantaCruz-6.html)
- `navi.enterprise.pos`: La Enterprise stava una decina di miglia a nord-est della Hornet. Qui è più vicina e verso est, sulla rotta di chi arriva. [F38](https://www.cv6.us/history/1942/santacruz)
- `navi.enterprise.rotta`: La Enterprise mise la prua al vento, su 110 gradi, per raccogliere gli aerei delle due navi. [F39](http://www.cv6.org/ship/logs/action19421026.htm)
- `inneschi.sparano`: La South Dakota sparò per errore su sei Dauntless amici. [F38](https://www.cv6.us/history/1942/santacruz)
- `gruppi.ponte_a.sul_ponte`: La Enterprise fece scendere aerei finché il ponte non ne tenne più; gli ultimi dovevano prendere il primo o il secondo cavo. [F38](https://www.cv6.us/history/1942/santacruz) [F39](http://www.cv6.org/ship/logs/action19421026.htm)

**Inventato per il gioco:**

- Il pilota, il mitragliere e tutto quello che si dicono; i nomi veri non si usano.
- Tempi e distanze del ritorno: tre ore di volo stanno in un taglio in nero, e le due portaerei americane sono a otto chilometri invece di circa diciotto.
- Che il mitragliere legga ad alta voce le palette: è il modo di far sentire i segnali a chi gioca, senza scritte in volo.
- Che siano proprio i nostri a finire sotto il tiro della South Dakota: non si sa di quale nave fossero i sei SBD veri.
- Meno Zero e meno bombardieri di quelli veri, e il capo che perde olio e torna indietro invece di cadere.
- La posizione delle navi di scorta.
