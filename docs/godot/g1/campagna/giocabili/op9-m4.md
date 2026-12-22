# op9-m4 · Samar: tenerli occupati

*CHARGE OFF SAMAR. Al largo di Samar, Filippine, 25 ottobre 1944. Le 7:36.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Fai virare le navi giapponesi almeno due volte.** Fingere un attacco col siluro che non hai più, per far virare le navi nemiche.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.0 | nave_1 | La nostra portaerei, piccola, di prua: attorno salgono colonne d'acqua rosa e verdi più alte di lei. Suono: il fischio, poi il tonfo, poi l'acqua che ricade. |
| 4.0-7.0 | nave_8 | La corazzata a tutta forza, dal pelo dell'acqua: una vampa arancio, un attimo dopo il rombo. Suono: la bordata, il mare spaccato. |
| 7.0-9.8 | giocatore | La pancia dell'Avenger, appena partito. Suono: il motore spinto al massimo. |
| 9.8-12.0 | gregario_1 | Il Due, da davanti: dietro di lui, piccole, le portaerei in mezzo agli spruzzi. Suono: due motori. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti l'orizzonte pieno di navi che lampeggiano. La camera si ferma dove comincia il gioco. Suono: il vento. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 tbf | 617, -467 | 210 | 31 | 84 | il giocatore |
| due | 1 tbf | -30, +55, +4 da giocatore |  |  |  | segui giocatore |
| capo | 1 tbf | +260, -160, +20 da giocatore |  |  |  | rotta |
| caccia | 2 f4f | 3051, -2827 | 500 | 20 | 105 | mitraglia chikuma |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| nostra | portaerei | 0, 0 | 200 | 17 |
| gambier | portaerei | 1294, 99 | 200 | 17 |
| terza | portaerei | -1008, 431 | 200 | 17 |
| johnston | cacciatorpediniere | 595, -2657 | 20 | 30 |
| hoel | cacciatorpediniere | 1752, -1597 | 35 | 28 |
| chikuma | incrociatore | 3735, -4706 | 262 | 26 |
| haguro | incrociatore | 4760, -5185 | 200 | 28 |
| kongo | corazzata | 745, -6433 | 200 | 27 |
| yamato | corazzata | 3634, -9106 | 200 | 24 |

Finché manca il modello giusto: `casablanca` usa `shoho`, `chikuma` usa `mogami`, `haguro` usa `mogami`, `kongo` usa `haruna`, `yamato` usa `haruna`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: virare |  |
| 0:00 |  | due: «Quelle sono corazzate. Nessuno aveva parlato di corazzate.» |
| 0:05 |  | mitragliere: «Gli spruzzi sono colorati! Rosa, verdi, gialli! Un colore per ogni nave!» |
| 0:11 |  | capo: «Prima l'incrociatore di testa. Bassi e vicini. Poi ci inventiamo qualcosa.» |
| 0:16 |  | mitragliere: «Adesso ci hanno visti. Ci tirano di tutto, capo!» |
| 0:20 |  | due: «Il mio siluro è bloccato! Non si stacca! Vengo con te lo stesso.» |
| 0:24 | mitragliata da caccia chikuma |  |
| 0:37 |  | mitragliere: «Ali pari. Più vicino. Più vicino.» |
| 0:38 | mitragliata da caccia chikuma |  |
| 0:46 | il giocatore sgancia su chikuma |  |
| 0:46 | comincia la fase uscita |  |
| 0:46 |  | mitragliere: «È andato! Era l'unico che avevamo.» |
| 0:52 | mitragliata da caccia chikuma |  |
| 0:53 |  | capo: «Sono vuoto anch'io. Ma loro non lo sanno. Guardate la corazzata.» |
| 0:58 | punto di ripresa |  |
| 0:58 |  | capo: «Visto? Vado basso, come se avessi il siluro. Adesso tocca a voi.» |
| 1:04 | comincia la fase gira |  |
| 1:04 | comincia la fase una |  |
| 1:04 |  | mitragliere: «Sta girando! Sta girando! Non avevamo niente, e sta girando!» |
| 1:06 | mitragliata da caccia chikuma |  |
| 1:10 |  | base: «Chiunque sia stato, grazie. Una di loro ha smesso di sparare.» |
| 1:16 |  | base: «Adesso è la corazzata che ci ha presi di mira. Toglietecela di dosso.» |
| 1:16 | punto di ripresa |  |
| 1:16 | comincia la fase una |  |
| 1:20 | mitragliata da caccia chikuma |  |
| 1:26 |  | capo: «Usate anche le mitragliatrici. Fategli tenere giù la testa.» |
| 1:34 | mitragliata da caccia chikuma |  |
| 1:36 |  | due: «Guardate quel cacciatorpediniere. Gli va addosso da solo.» |
| 1:48 | mitragliata da caccia chikuma |  |
| 1:49 |  | mitragliere: «Giriamo, capo. Bassi, e dritti su di lei.» |
| 1:51 | comincia la fase gira |  |
| 1:54 |  | mitragliere: «Le è passato accanto. Accidenti. Proprio accanto.» |
| 1:59 |  | due: «Ecco che gira anche l'altra! Ci credono davvero!» |
| 1:59 | comincia la fase due |  |
| 2:02 | mitragliata da caccia chikuma |  |
| 2:07 |  | due: «Si è mosso! Il siluro si è mosso! L'incrociatore è mio. Fatti guardare!» |
| 2:07 | punto di ripresa |  |
| 2:11 | nuovo obiettivo: esca |  |
| 2:13 | comincia la fase gira_kongo |  |
| 2:14 |  | capo: «L'avete sentito. Un'altra volta, bassi, sull'incrociatore.» |
| 2:14 | comincia la fase ancora |  |
| 2:16 | mitragliata da caccia chikuma |  |
| 2:30 | mitragliata da caccia chikuma |  |
| 2:33 |  | due: «Entro io. Teneteli occupati. Nessuno guardi me.» |
| 2:44 | mitragliata da caccia chikuma |  |
| 2:55 |  | mitragliere: «Guardano tutti noi! È un bene! È un bene, vero?» |
| 2:56 | comincia la fase gira |  |
| 2:56 | comincia la fase tre |  |
| 2:56 | obiettivo riuscito: esca |  |
| 2:58 | mitragliata da caccia chikuma |  |
| 3:04 |  | due: «Vai, testardo! Vai! Si è staccato!» |
| 3:12 | mitragliata da caccia chikuma |  |
| 3:22 |  | mitragliere: «Troppo alti. Da quassù nessuno lancia un siluro. Lo sanno anche loro.» |
| 3:26 | mitragliata da caccia chikuma |  |
| 3:38 |  | mitragliere: «Più giù, capo, o non ci credono.» |
| 3:40 | mitragliata da caccia chikuma |  |
| 3:42 |  | mitragliere: «L'ha presa! Il siluro testardo l'ha presa!» |
| 3:42 | nave colpita haguro (copione) |  |
| 3:42 | nave colpita haguro (copione) |  |
| 3:49 |  | due: «Un momento. Le corazzate girano. Tutte.» |
| 3:49 | comincia la fase silenzio |  |
| 3:54 | mitragliata da caccia chikuma |  |
| 3:54 |  | base: «Se ne vanno. Ripeto. Non ci credo nemmeno io. Se ne vanno.» |
| 4:00 | obiettivo riuscito: virare |  |
| 4:00 | esito: vittoria |  |
| 4:00 |  | mitragliere: «Ehi! Tornate qui! Avevamo ancora niente da tirarvi!» |
| 4:02 | nave colpita haguro (due) |  |
| 4:06 |  | capo: «Ricordatevi questa mattina. Aerei vuoti contro corazzate.» |
| 4:08 | mitragliata da caccia chikuma |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 3:53 | 0 | 90% | 0 |
| medio | vittoria | 4:14 | 0 | 77% | 2 |
| bravo | vittoria | 4:44 | 0 | 85% | 3 |
| avaro | vittoria | 4:15 | 0 | 79% | 2 |
| lento | vittoria | 6:10 | 0 | 68% | 2 |
| alto | sconfitta | 3:40 | 0 | 76% | 0 |
| abbattuto | sconfitta | 1:29 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: La squadra di Kurita aprì il fuoco sulle portaerei di scorta verso le 07:00; il combattimento durò fino alle 09:25 circa. Qui comincia alle 07:36 e le ore diventano minuti. [F3](https://history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1944/samar.html) [F28](https://warfarehistorynetwork.com/article/survival-off-samar/)
- `inneschi.via`: Le granate giapponesi portavano un colorante, diverso per ogni nave: le colonne d'acqua erano rosa, verdi, rosse, gialle, viola. [F28](https://warfarehistorynetwork.com/article/survival-off-samar/)
- `inneschi.capo_finge`: Finite le bombe e i siluri, i piloti fecero passate a vuoto contro le navi per attirare il fuoco e la contraerea. [F4](https://history.navy.mil/research/histories/ship-histories/danfs/g/gambier-bay.html) [F5](https://ibiblio.org/hyperwar/USN/rep/Leyte/TF-77-Leyte.html) [F28](https://warfarehistorynetwork.com/article/survival-off-samar/)
- `inneschi.chikuma_presa`: La Chikuma fu fermata da un siluro d'aereo alle 08:53, secondo il rapporto della Tone. [F28](https://warfarehistorynetwork.com/article/survival-off-samar/)
- `inneschi.se_ne_vanno`: Alle 09:25 un segnalatore gridò che se ne stavano andando; l'ammiraglio non credeva ai propri occhi. [F28](https://warfarehistorynetwork.com/article/survival-off-samar/)
- `navi.johnston`: I cacciatorpediniere di scorta andarono incontro alle corazzate da soli, con fumo e siluri; Hoel e Johnston affondarono. [F3](https://history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1944/samar.html)
- `navi.kongo`: La Kongo era una delle quattro corazzate di Kurita a Samar, con Yamato, Nagato e Haruna. [F3](https://history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1944/samar.html)

**Inventato per il gioco:**

- Il giocatore, la squadriglia, il gregario con il siluro bloccato e le parole
- La portaerei da difendere non ha un nome: non è una delle sei vere
- Due ore e mezza di combattimento in quattro minuti, e distanze molto accorciate
- Che siano proprio le finte a far virare la squadra: Kurita ruppe il contatto per molte ragioni
- Il giocatore non è il comandante reale che guidò le finte
