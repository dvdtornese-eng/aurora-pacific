# op9-s2 · Guardia sul golfo

*GUARDING THE GULF. Baia di San Pedro, Leyte, 1° novembre 1944. Pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Trova chi si nasconde fra gli aerei che rientrano: al massimo una nave colpita.** Contare gli amici che rientrano: il nemico si accoda a loro, e chi è di troppo va guardato da vicino.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Da dietro e dall'alto: due P-38 sopra la baia, le navi piccole sotto, la costa verde in fondo. Suono: quattro motori, vento. |
| 3.4-6.8 | gregario_1 | Il Due di faccia: fra poco parla lui. Suono: la radio. |
| 6.8-10.2 | giocatore | Chi vola: guarda verso le colline, muove appena le labbra, conta. Suono: i motori vicini. |
| 10.2-15.0 | giocatore | Dietro al giocatore, verso la costa: da lì arrivano i primi. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 p38 | -10900, -13500 | 1350 | 275 | 120 | il giocatore |
| due | 1 p38 | -80, +75, +8 da giocatore |  |  | 120 | segui giocatore |
| blu | 4 p38 | -22800, -11600 | 1772 | 82 | 108 | segui banjo |
| senza_biglietto | 1 a6m | -22969, -11546 | 1766 | 82 | 108 | segui blu |
| gialli | 4 p38 | -21300, -15600 | 1589 | 106 | 106 | segui banjo |
| verdi | 3 b25 | -15300, -4000 | 1626 | 17 | 98 | segui banjo |
| zitto | 1 g4m | -15484, -3262 | 1586 | 17 | 98 | segui verdi |
| rossi | 3 p38 | -23200, -10700 | 1854 | 78 | 104 | segui banjo |
| posto_vuoto | 1 a6m | -23279, -10537 | 1857 | 78 | 104 | segui rossi |
| est_a | 1 a6m | -3400, -15200 | 900 | 256 | 94 | segui banjo |
| est_b | 1 a6m | -800, -13300 | 1150 | 269 | 94 | segui dulcie |
| quarto | 1 p38 | -19300, -14500 | 1257 | 102 | 80 | segui banjo |
| dietro_al_quarto | 2 a6m | -20800, -14800 | 1507 | 102 | 115 | attacca quarto |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| banjo | cacciatorpediniere | -12500, -13000 | 0 | 6 |
| mercy | trasporto | -13500, -12650 | 340 | 0 |
| dulcie | trasporto | -12600, -11800 | 320 | 0 |

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase di_guardia |  |
| 0:00 | nuovo obiettivo: navi |  |
| 0:01 |  | banjo: «Qui Banjo. Chi torna a casa passa sopra di noi. Noi li contiamo.» |
| 0:08 |  | due: «Lo facevo di mestiere. Chicago, tram numero nove. Biglietti, prego!» |
| 0:15 |  | io: «Mia madre contava i piatti. Quattro figli, quattro piatti. Ogni sera.» |
| 0:24 | comincia la fase blu |  |
| 0:24 |  | banjo: «I primi, da ovest. I Blu. Sono partiti in quattro, tornano in quattro.» |
| 0:37 |  | due: «Uno, due, tre, quattro… cinque. Io ne conto cinque.» |
| 0:42 |  | banjo: «I Blu sono quattro. Ripeto, quattro. Andate a guardare l'ultimo!» |
| 0:45 | riconosciuto senza_biglietto |  |
| 0:48 |  | due: «Cerchi rossi sulle ali! Questo non ha il biglietto!» |
| 0:52 | cade senza_biglietto (giocatore) |  |
| 0:53 |  | due: «Capolinea.» |
| 0:56 |  | io: «È stato dietro di loro per chilometri. Nessuno si è voltato.» |
| 1:03 |  | banjo: «Noi non possiamo sparare, se siete tutti insieme. Dovete trovarli voi.» |
| 1:10 | comincia la fase due_voli |  |
| 1:10 | entra gialli |  |
| 1:10 | entra verdi |  |
| 1:10 | entra zitto |  |
| 1:10 |  | banjo: «Due voli insieme! Da sud, tre bombardieri. Da ovest, quattro caccia.» |
| 1:16 |  | due: «Io vado a ovest. Tu conta i bombardieri.» |
| 1:38 |  | io: «Tre, vicini. E uno dietro, che sta zitto.» |
| 1:42 |  | due: «I Gialli sono quattro. Hanno pagato tutti.» |
| 1:45 |  | verdi: «Dietro di noi? Dietro di noi non c'è nessuno.» |
| 1:48 | riconosciuto zitto |  |
| 1:49 |  | verdi: «È un Betty! Da quanto tempo è lì dietro?» |
| 1:54 |  | due: «Viaggiava gratis da Cebu.» |
| 1:54 | cade zitto (giocatore) |  |
| 2:12 |  | banjo: «I Rossi, da ovest. Partiti in quattro, tornano in quattro. Il conto torna.» |
| 2:12 | punto di ripresa |  |
| 2:12 | comincia la fase rossi |  |
| 2:12 | entra rossi |  |
| 2:12 | entra posto_vuoto |  |
| 2:20 |  | banjo: «Altri due da est, e questi non si nascondono! Andate!» |
| 2:20 | entra est_a |  |
| 2:20 | entra est_b |  |
| 2:35 |  | io: «Rosso Quattro è là dietro. Allora chi vola al suo posto?» |
| 2:40 |  | due: «Ai due di est ci penso io! Tu vai dai Rossi, vai!» |
| 3:04 |  | due: «Si è seduto al posto vuoto!» |
| 3:05 | riconosciuto posto_vuoto |  |
| 3:10 | cade est_a (due) |  |
| 3:11 |  | due: «Quel posto è di nuovo libero.» |
| 3:11 | cade posto_vuoto (giocatore) |  |
| 3:15 |  | quarto: «Vedo la baia. Banjo, ne ho due dietro, e non sono Rossi.» |
| 3:15 | comincia la fase quarto |  |
| 3:15 | entra quarto |  |
| 3:15 | entra dietro_al_quarto |  |
| 3:15 | perde carburante quarto |  |
| 3:18 | nuovo obiettivo: quarto |  |
| 3:21 |  | banjo: «Tutti da Rosso Quattro! Portatelo qui sopra!» |
| 3:28 | cade est_b (due) |  |
| 3:41 | cade dietro_al_quarto (giocatore) |  |
| 3:45 |  | quarto: «Ci sono ancora. Per poco.» |
| 4:01 |  | quarto: «Dietro non ho più nessuno. Che bella sensazione.» |
| 4:01 | cade dietro_al_quarto (giocatore) |  |
| 4:10 |  | banjo: «Rosso Quattro, ti vedo. Con te fanno quattro.» |
| 4:10 | obiettivo riuscito: quarto |  |
| 4:15 | comincia la fase pomeriggio |  |
| 4:16 |  | due: «Biglietto timbrato. Vai a casa, ragazzo.» |
| 4:16 | obiettivo riuscito: navi |  |
| 4:16 | esito: vittoria |  |
| 4:21 |  | io: «Quattro piatti.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:53 | 0 | 100% | 0 |
| se_ne_va | sconfitta | 2:53 | 0 | 100% | 0 |
| medio | vittoria | 4:32 | 5 | 99% | 3 |
| bravo | vittoria | 4:32 | 5 | 100% | 3 |
| asso | vittoria | 4:32 | 5 | 100% | 3 |
| aspetta | vittoria | 5:18 | 4 | 100% | 2 |
| abbocca | vittoria | 4:51 | 4 | 99% | 2 |
| lascia_il_quarto | vittoria | 4:17 | 3 | 99% | 2 |
| senza_il_due | sconfitta | 4:10 | 5 | 99% | 0 |
| abbattuto | sconfitta | 2:49 | 2 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: Il 1° novembre 1944 nel golfo di Leyte l'Abner Read affonda dopo un attacco suicida; Claxton e Ammen sono danneggiati. [F9](https://www.history.navy.mil/research/histories/ship-histories/danfs/a/abner-read.html) [F10](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-040/h-040-2.html)
- `gruppi.senza_biglietto`: Gli attaccanti si accodano agli aerei amici che rientrano, per confondersi con i loro segnali radio. [F19](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/a/suicide-attacks-apr-1945.html)
- `gruppi.est_a`: Arrivano in piccoli gruppi, da direzioni e quote diverse, e usano esche. [F19](https://www.history.navy.mil/research/library/online-reading-room/title-list-alphabetically/a/suicide-attacks-apr-1945.html)
- `giocatore.tipo`: Dal 27 ottobre la difesa aerea di Leyte passa ai P-38 di Tacloban. [F11](https://ibiblio.org/hyperwar/AAF/V/AAF-V-12.html)

**Inventato per il gioco:**

- La pattuglia del giocatore, le tre navi che protegge e tutte le parole alla radio, lontano dall'Abner Read
- I voli che rientrano: quali, quanti e da dove
- Che già il 1° novembre chi rientra passi sopra una nave per farsi contare
- Rosso Quattro e il suo motore
