# Il formato delle missioni giocabili

Un formato solo per tutte le 80 missioni. Lo scrive l'area campagna, lo esegue il motore delle missioni (`Battaglia`, area volo-ia), lo leggono regia, radio e interfaccia.
La prima missione completa è `op3-m1` «Sopra l'atollo», Midway, 4 giugno 1942. Le tabelle si generano dai dati con `node godot/strumenti/campagna/genera-schede.mjs`: non correggerle a mano.

## 1. Dove sta che cosa

| File in `godot/dati/campagna/` | Che cosa contiene |
|---|---|
| `campagna.json` | Le 80 schede: storia, fonti, briefing, obiettivi in parole |
| `missioni/<id>.json` | Una missione giocabile. Passa intera a `Battaglia.prepara(dati, seme)` |
| `testi/<id>.json` | Tutti i suoi testi: chiave, inglese, italiano, chi parla |
| `filmati/<id>.json` | La sua sequenza d'apertura |
| `filmati.json` | Il trailer |
| `formato.json` | Il vocabolario: condizioni, azioni e compiti ammessi, con i loro campi |
| `campagna.gd` | `Campagna.missione(id)`, `Campagna.testo(chiave, lingua)`, `Campagna.apertura(id)`, `Campagna.partenza(dati, gruppo)` |

Controlli: `node godot/strumenti/campagna/controlla-campagna.mjs` (formato, riferimenti, testi, storia, apertura, prova a secco), `prova-controlli.mjs` (il controllo del controllo) e `godot/strumenti/prova.sh campagna`.

## 2. Misure

Metri e secondi. `x` est, `y` quota, `z` sud, zero al centro del teatro. Le rotte sono in **gradi bussola** (0 nord, 90 est): `Campagna.verso(gradi)` le trasforma. Gli scarti sono `[avanti, destra, su]` rispetto al muso di chi si segue.

**Che cosa è storico e che cosa no.** Ogni numero di una missione è una scelta di gioco da tarare, tranne quelli elencati nel suo campo `storici`, ognuno con la fonte. Il controllo rifiuta una fonte che non esiste.

## 3. Che cosa contiene una missione

| Campo | Significato |
|---|---|
| `durata_prevista_s` | minimo e massimo; la prova a secco si ferma se ne esce |
| `apertura_s` | quanti secondi dura la sequenza d'apertura, che è già missione (capitolo 8) |
| `ambiente` | `mappa` (in `dati/mappe/`), e i tre numeri di `Mondo.imposta`: `ora`, `livello`, `foschia`; `vento` in m/s |
| `area` | centro, raggio e tetto del volo; `richiamo` è la battuta radio quando il giocatore ne esce. Sostituisce muri e tetto fissi del gioco web (2600 m sarebbero troppo pochi) |
| `regole.attaccanti_sul_giocatore_max` | quanti nemici possono attaccare il giocatore nello stesso momento |
| `ripiego_modelli` | modello da usare finché quello giusto non c'è (`f4f` diventa `f6f`) |
| `punti` | luoghi con un nome |
| `giocatore`, `gruppi` | chi vola: `tipo`, `parte`, `ruolo`, `quanti`, `formazione` (i nomi di `Formazione.crea`), `esperienza` (i nomi di `ProfiliIA`), partenza (`pos` e `rotta`, oppure `accanto` a un altro), `velocita`, `carico`, `compito`. Con `in_attesa`: vero entra solo con l'azione `entra` |
| `bersagli` | cose a terra: posto, raggio, quante bombe servono (`bombe_per_cadere`), che fumo fanno |
| `contraerea` | batterie: ferme finché un innesco non le accende |
| `obiettivi` | `quando` compare (se manca, subito), `riesce`, `fallisce`: tre condizioni. Uno solo è `principale` |
| `esito` | condizione di vittoria e di sconfitta, e quanti secondi passano prima dell'evento FINE |
| `stelle` | tre condizioni, guardate alla fine e solo in caso di vittoria |
| `inneschi` | l'elenco «se succede questo, allora fai questo» |

## 4. Come si esegue

1. Ogni **6 passi** di simulazione (0,1 s) si guardano, in quest'ordine: gli `inneschi` nell'ordine del file, poi gli `obiettivi`, poi l'`esito` (prima la sconfitta, poi la vittoria). Così lo stesso seme dà sempre la stessa partita.
2. Un innesco scatta **una volta sola**. Le sue azioni partono tutte nello stesso passo, nell'ordine scritto.
3. Un obiettivo deciso non cambia più. Anche l'esito, una volta deciso, non cambia più: nell'attesa prima di FINE il giocatore vola ancora, ma non può più perdere né vincere.
4. Il motore parla solo con gli `Evento` che ci sono già. RADIO: `nome` è la chiave della battuta, `chi` è l'id di chi parla (-1 per il controllo a terra). OBIETTIVO: `nome` è la chiave del testo, `forza` 0, 1 o -1. FASE: `nome` è l'id della fase. FINE: `nome` è vittoria o sconfitta.
5. **Radio**: una voce alla volta. Le urgenti passano davanti; chi aspetta da più di 8 secondi si butta, perché direbbe una cosa vecchia. La coda la tiene chi suona la radio, non il motore. In volo nessuna scritta: i sottotitoli solo se il giocatore li accende.
6. **Punto di ripresa**: si salva l'intero stato della partita in quel passo. Chi perde dopo quel punto riparte da lì, con il cielo com'era.
7. Le voci recitate si chiamano come la chiave, con `_` al posto dei punti: `op3-m1.radio.aiuto` diventa `op3-m1_radio_aiuto`. Un testo diviso in `frasi` ha una frase per ogni sottotitolo.

## 5. Condizioni

<!-- tabella:condizioni -->

| Tipo | Campi | È vera se | Serve da |
|---|---|---|---|
| `tempo` | `secondi` numero | sono passati almeno tanti secondi dall'inizio della missione | G2 |
| `dopo` | `innesco` innesco, `secondi` numero | l'innesco è scattato da almeno tanti secondi | G2 |
| `vivi` | `gruppo` gruppi, `almeno?` numero, `al_massimo?` numero | il numero di mezzi ancora vivi rispetta la soglia. Un gruppo non ancora entrato conta come intero | G2 |
| `attivi` | `gruppo` gruppi, `almeno?` numero, `al_massimo?` numero | come «vivi», ma conta solo chi ha ancora il compito da finire: chi ha sganciato, è uscito o rientra non è più attivo | G2 |
| `abbattuti` | `gruppo` gruppi, `almeno` numero, `da?` gruppo | ne sono caduti almeno tanti; con «da» contano solo quelli abbattuti da quel gruppo | G2 |
| `distanza` | `a` luogo, `b` luogo, `sotto_m?` numero, `sopra_m?` numero | la distanza sul piano fra i due mezzi vivi più vicini (o il punto, o il bersaglio) rispetta la soglia. Se uno dei due non ha più nessuno è falsa | G2 |
| `bersagli` | `elenco` bersagli, `in_piedi` soglia | il numero di bersagli a terra ancora in piedi rispetta la soglia | G2 |
| `ordigni` | `gruppo` gruppi, `almeno?` numero, `al_massimo?` numero | il numero di bombe e siluri di quei gruppi ancora in viaggio rispetta la soglia. Serve a non dichiarare vinta una missione con le bombe in aria | G2 |
| `salute` | `chi` soggetto, `almeno?` numero, `al_massimo?` numero | l'integrità, da 0 a 1, rispetta la soglia. Per un gruppo vale la media dei vivi; chi è caduto vale 0 | G2 |
| `obiettivo` | `id` obiettivo, `stato` aperto o riuscito o fallito | l'obiettivo è in quello stato. «aperto» = già comparso e non ancora deciso | G2 |
| `esito` | `stato` vittoria o sconfitta | l'esito della missione è già deciso così | G2 |
| `tutte` | `di` condizioni | sono vere tutte | G2 |
| `una` | `di` condizioni | è vera almeno una | G2 |
| `non` | `di` condizione | quella dentro è falsa | atto 1 |
| `fase` | `id` testo | la missione è in quella fase | atto 1 |
| `quota` | `chi` gruppo, `sotto_m?` numero, `sopra_m?` numero | la quota del più basso (sotto) o del più alto (sopra) rispetta la soglia | atto 1 |
| `inseguito` | `chi` gruppo, `da` gruppi, `entro_m` numero, `secondi` numero | uno di loro gli sta in coda, entro 30 gradi, da tanti secondi di fila | atto 1 |
| `osservato` | `cosa` luogo, `entro_m` numero, `secondi` numero | il giocatore lo ha tenuto in vista e a quella distanza per tanti secondi in tutto: è la ricognizione | atto 1 |
| `nascosto` | `chi` gruppo, `secondi` numero | è dentro una nuvola da tanti secondi di fila | atto 1 |
| `evento` | `evento` evento, `chi?` gruppo, `da?` gruppo, `nome?` testo, `almeno` numero | quell'Evento del nucleo è successo almeno tante volte, con quei mezzi e quel nome. Copre siluri a segno, bombe sprecate, spari su amici | atto 1 |
| `a_terra` | `chi` gruppo, `dove` testo | è fermo su quella pista o su quel ponte. Mai nelle missioni d'aria | atto 1 |

<!-- fine:condizioni -->

`gruppo` accetta anche `giocatore`; dove i campi dicono «gruppi» si può scrivere un nome o un elenco, e i numeri si sommano. Una soglia si scrive con `almeno`, `al_massimo` o tutti e due.

## 6. Azioni

<!-- tabella:azioni -->

| Tipo | Campi | Che cosa fa | Serve da |
|---|---|---|---|
| `radio` | `battuta` battuta, `da?` gruppo, `urgente?` si_no | Evento RADIO con la chiave in «nome». Con «da» parla solo se quel gruppo ha ancora qualcuno vivo. Urgente passa davanti alle altre in coda; una battuta che aspetta da più di 8 secondi si butta | G2 |
| `compito` | `gruppo` gruppo, `compito` compito | cambia il compito del gruppo; quello di prima finisce lì | G2 |
| `entra` | `gruppo` gruppo | mette in volo un gruppo dichiarato con «in_attesa»: vero. Il punto d'ingresso deve essere fuori vista | atto 1 |
| `fase` | `id` testo | Evento FASE: lo ascoltano musica e regia | G2 |
| `ripresa` | nessuno | salva il punto di ripresa: l'intero stato della partita in quel passo | G2 |
| `contraerea` | `stato` fuoco o ferma, `elenco?` contraeree | accende o spegne le batterie, tutte o solo quelle in elenco | G2 |
| `proteggi` | `gruppo` gruppo, `secondi` numero, `salute_minima` numero | per quel tempo i colpi non lo portano sotto quella salute: tiene viva una scena, non rende invincibile il giocatore | G2 |
| `abbatti` | `gruppo` gruppo, `paracadute` si_no | l'aereo prende fuoco e cade, come se l'avesse colpito chi gli sta in coda; con il paracadute se richiesto | G2 |

<!-- fine:azioni -->

## 7. Compiti dei gruppi

<!-- tabella:compiti -->

| Tipo | Campi | Quando finisce | Serve da |
|---|---|---|---|
| `rotta` | `punti` rotta, `poi` gira o esci o avanti | all'ultimo punto; poi gira in tondo, esce di scena o prosegue dritto | G2 |
| `segui` | `capo` gruppo, `scarto?` scarto | mai. Se il capo cade segue il giocatore, se è della stessa parte | G2 |
| `scorta` | `gruppo` gruppo, `scarto` scarto, `ingaggia_m` numero | mai. Attacca chi si avvicina al gruppo sotto quella distanza, poi torna al posto; 0 = non lascia mai il posto | G2 |
| `attacca` | `gruppi` gruppi, `stile` passata o duello o coda | quando i gruppi non hanno più nessuno vivo. passata = scende, spara, risale; duello = combatte girando; coda = resta dietro a uno solo | G2 |
| `fuggi` | `da` gruppo, `verso` luogo | mai: scappa a zig zag, senza mai uscire dall'area | G2 |
| `bombarda` | `bersagli` bersagli, `aerei_per_bersaglio` numero, `separa_a_m` numero, `errore_m` numero, `uscita` punto | allo sgancio, poi va all'uscita. In quota e in formazione; a quella distanza le sezioni si dividono, i primi aerei sul primo bersaglio e così via | G2 |
| `picchiata` | `bersagli` bersagli, `aerei_per_bersaglio` numero, `separa_a_m` numero, `sgancio_quota_m` numero, `intervallo_s` numero, `errore_m` numero, `uscita` punto | allo sgancio, poi va all'uscita rasente al mare. Le sezioni attaccano insieme, dentro la sezione uno ogni «intervallo_s» | G2 |
| `rientra` | `verso` luogo | quando è fuori vista e viene tolto; non attacca più | G2 |
| `silura` | `bersagli` bersagli, `aerei_per_bersaglio` numero, `separa_a_m` numero, `uscita` punto | allo sgancio, poi va all'uscita rasente al mare | atto 1 |
| `pattuglia` | `centro` luogo, `raggio_m` numero, `ingaggia_m` numero | mai: gira in tondo e attacca chi entra in quella distanza | atto 1 |

<!-- fine:compiti -->

## 8. Sequenza d'apertura

Sta in `filmati/<id>.json`, nel formato di `regia/filmato.gd`: inquadrature sulla partita vera, con gli aerei che volano davvero. **È il primo quarto di minuto della missione**, non un filmato a parte. Perciò:

- dura al massimo 15 secondi, scritti anche in `apertura_s`; in quel tempo l'aereo del giocatore lo guida l'autopilota. Un tocco la salta e dà subito i comandi. L'autopilota passa da `SorgenteComandi` come il giocatore, così il replay resta uguale;
- la radio la dicono gli `inneschi`, non il filmato: chi salta le immagini sente comunque l'avviso;
- niente rallentatore: sposterebbe le voci dalle immagini;
- ogni inquadratura ha la sua versione per il telefono in piedi;
- l'ultima finisce **esattamente** sulla camera di gioco, di lato e in piedi: il giocatore prende i comandi senza stacco. Una prova lo confronta con i conti di `Inquadratura`. Su un iPad in piedi resta un piccolo scatto, perché lì la camera di gioco si allontana di una misura diversa.

I soggetti sono quelli di `Partita.cerca`, contati nell'ordine in cui la missione li mette in volo: qui `nemico_1` è il capo dei Kate e `nemico_16` il primo Zero. Il controllo calcola se il soggetto sta nel quadro, su tre forme di schermo. **Nessuno l'ha ancora vista girare**: si rifinisce guardandola, quando ci sono modelli e `Battaglia`.

Il decollo dalla pista non c'è: gli aerei cominciano già in quota. Se lo si vuole, sta nel filmato d'apertura dell'operazione, che è un'altra cosa.

<!-- tabella:apertura -->

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | gregario_1 | I quattro Wildcat salgono verso il nemico; dietro e sotto di loro l'atollo all'alba, laguna turchese e barriera bianca. Suono: quattro motori, vento, tasto della radio. |
| 3.6-6.4 | giocatore | Il giocatore da vicino, dal lato del sole: pilota, elica, luce radente sul muso. Suono: un motore solo, vicino. |
| 6.4-9.6 | nemico_1 | Nove Kate in V di V vengono avanti e riempiono l'inquadratura. Suono: ronzio basso e pieno, un colpo di tamburo. |
| 9.6-12.2 | nemico_16, guardando nemico_1 | Da sotto uno Zero: la pancia chiara vicina, e in alto contro il cielo la formazione che protegge. Suono: il motore dello Zero, più acuto. |
| 12.2-15.0 | giocatore | Dalla spalla del giocatore la camera scivola dietro e si ferma dove comincia il gioco. Davanti, più in basso, i puntini dei bombardieri. Suono: la musica si apre. |

<!-- fine:apertura -->

## 9. «Sopra l'atollo»: chi c'è e dove comincia

<!-- tabella:gruppi -->

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -5354, -7158 | 4300 | 320 | 105 | il giocatore |
| rosso1 | 1 f4f | +35, -30, +4 da giocatore |  |  |  | rotta |
| rosso3 | 1 f4f | -25, -95, +6 da giocatore |  |  |  | segui rosso1 |
| rosso4 | 1 f4f | -60, -130, +9 da giocatore |  |  |  | segui rosso3 |
| kate | 9 b5n | -11821, -14322 | 3660 | 148 | 72 | bombarda hangar, serbatoi, deposito_nord |
| val | 6 d3a | -10723, -18316 | 3900 | 144 | 82 | picchiata centrale, mensa, comando |
| zero_a | 4 a6m | -600, +80, -600 da kate |  | 148 | 80 | scorta kate |
| zero_b | 2 a6m | -1100, -350, -500 da kate |  | 148 | 80 | scorta kate |
| zero_c | 2 a6m | -300, +150, +350 da val |  | 144 | 82 | scorta val |

<!-- fine:gruppi -->

Il giocatore è **Rosso Due**, gregario in una sezione di quattro Wildcat, più in alto dei bombardieri, con il sole a destra e un po' indietro. Vince se almeno tre dei sei bersagli a terra restano in piedi quando nessun bombardiere ha più bombe. Perde se ne cadono quattro o se viene abbattuto.

## 10. «Sopra l'atollo»: come va, secondo per secondo

Prova a secco con un giocatore di bravura media, che abbatte un bombardiere ogni mezzo minuto circa e aiuta Rosso Tre. I tempi veri li darà il gioco.

<!-- tabella:racconto -->

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: difendi |  |
| 0:00 |  | controllo: «Molti aerei. Ottantanove miglia, rilevamento tre-due-zero.» |
| 0:12 |  | capo: «Li vedo! Bombardieri, dodicimila piedi!» |
| 0:17 |  | capo: «Rossi, bombardieri davanti, più bassi. Un passaggio veloce, poi su.» |
| 0:27 |  | controllo: «A tutti i caccia, qui Midway. Puntate i bombardieri. Lasciate stare la scorta.» |
| 0:38 |  | capo: «Non sparate finché non riempie il mirino.» |
| 0:43 | comincia la fase passaggio |  |
| 0:43 |  | capo: «Ci siamo. Giù, adesso!» |
| 0:54 | cade kate (giocatore) |  |
| 0:54 |  | quattro: «Brucia! L'hai preso, Due!» |
| 0:55 | comincia la fase scorta |  |
| 0:57 |  | quattro: «Zero! Salgono da sotto, e in fretta!» |
| 1:01 | cade kate (rosso1) |  |
| 1:03 |  | capo: «Non girate con loro! Giù, prendete velocità e tornate.» |
| 1:19 |  | tre: «Qui Rosso Tre! Ne ho due in coda, non me li tolgo!» |
| 1:19 | nuovo obiettivo: salva_tre |  |
| 1:26 | cade kate (giocatore) |  |
| 1:41 | cade zero_b (giocatore) |  |
| 1:41 | obiettivo riuscito: salva_tre |  |
| 1:41 |  | tre: «Mi hanno mollato. Ti devo un favore, Due.» |
| 1:58 | cade kate (giocatore) |  |
| 2:13 |  | controllo: «Vengono ancora, dritti su di noi. Tornate sui bombardieri!» |
| 2:30 |  | capo: «Più della metà è andata. Continuate così.» |
| 2:30 | cade kate (giocatore) |  |
| 2:35 |  | quattro: «Con questo sono quattro, Due! Quattro!» |
| 2:44 |  | controllo: «A tutte le batterie, fuoco appena sono a tiro. Caccia, alla larga dalla contraerea.» |
| 2:44 | comincia la fase atollo |  |
| 2:44 | punto di ripresa |  |
| 3:02 | cade kate (giocatore) |  |
| 3:09 |  | controllo: «Seconda ondata da nord. Picchiatori a tredicimila piedi, vanno su Eastern Island.» |
| 3:15 |  | capo: «Qualcuno ha ancora le bombe. Restiamogli addosso.» |
| 3:34 | cade kate (giocatore) |  |
| 3:36 |  | controllo: «La prima ondata è finita. Salite e prendete i picchiatori!» |
| 3:36 | comincia la fase seconda_ondata |  |
| 3:41 |  | capo: «Eccoli. Prendiamoli prima che si buttino giù.» |
| 4:04 |  | controllo: «Ci hanno colpito. Incendio sull'isola.» |
| 4:04 | bersaglio perso: deposito_nord |  |
| 4:07 |  | controllo: «Picchiatori sopra Eastern Island! Fermateli!» |
| 4:22 |  | quattro: «Si buttano! Vanno giù!» |
| 4:27 | cade val (giocatore) |  |
| 4:57 | bersaglio perso: mensa |  |
| 4:57 | bersaglio perso: comando |  |
| 4:57 | obiettivo riuscito: difendi |  |
| 4:57 | esito: vittoria |  |
| 4:57 |  | controllo: «Se ne vanno. Cessato allarme su Midway.» |
| 4:57 | comincia la fase cessato_allarme |  |
| 5:00 |  | capo: «Bel lavoro, Due. Il campo c'è ancora.» |

<!-- fine:racconto -->

<!-- tabella:partite -->

| Giocatore finto | Esito | Durata | Bombardieri abbattuti | Bersagli in piedi | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:04 | 0 | 0 su 6 | 0 |
| scarso | sconfitta | 5:04 | 4 | 2 su 6 | 0 |
| medio | vittoria | 5:13 | 7 | 3 su 6 | 2 |
| bravo | vittoria | 5:08 | 13 | 6 su 6 | 3 |
| asso | vittoria | 3:20 | 14 | 6 su 6 | 3 |
| abbattuto | sconfitta | 2:12 | 2 | 6 su 6 | 0 |

<!-- fine:partite -->

La prova a secco muove i gruppi lungo le rotte e finge i duelli: dice che la storia sta in piedi, che la radio non si accavalla, che si vince e si perde quando si deve. **Non** dice se è divertente né se un duello dura così. Va rifatta in volo, su iPhone, appena c'è la `Battaglia`.

## 11. Aggiungere una missione

1. Copia `missioni/op3-m1.json` e `testi/op3-m1.json` con il nuovo id; i testi di titolo, briefing, obiettivo e debriefing devono essere quelli di `campagna.json`.
2. Scrivi i gruppi e le rotte, poi gli inneschi, e la sequenza d'apertura in `filmati/<id>.json`.
3. `node godot/strumenti/campagna/prova-a-secco.mjs <id> --racconta` finché tempi e radio tornano, poi `controlla-campagna.mjs` e `genera-schede.mjs`.
4. Se serve una condizione nuova si aggiunge in `formato.json`, d'accordo con il motore: mai un caso speciale nel codice di una missione.

La prova a secco oggi conosce i nomi dei gruppi di `op3-m1` (chi scorta, chi va aiutato). Con la seconda missione quei nomi diventano un campo dei dati.

## 12. Aperto

- **Bersagli a terra**: posizioni verosimili ma non storiche. Vanno controllati sulla mappa di Midway quando c'è, perché cadano sulla terra. [DA VERIFICARE]
- **Vento del 4 giugno** a Midway: non trovato nelle fonti, qui vale zero. [DA VERIFICARE]
- **Modelli che mancano**: Wildcat (ripiego Hellcat) e gli edifici dei sei bersagli. Il Buffalo F2A, che quella mattina era il più numeroso, non è in questa missione.
- **Tarature da fare in volo**: distanze di partenza, velocità dei bombardieri, abilità degli Zero, efficacia della contraerea, soglia dei tre bersagli.
