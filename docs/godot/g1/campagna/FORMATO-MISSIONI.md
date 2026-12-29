# Il formato delle missioni giocabili

Un formato solo per tutte le 80 missioni. Lo scrive l'area campagna, lo esegue il motore delle missioni (`Battaglia`, area volo-ia), lo leggono regia, radio e interfaccia.
Le tabelle si generano dai dati con `node godot/strumenti/campagna/genera-schede.mjs`: non correggerle a mano. Ogni missione giocabile ha la sua pagina, con l'apertura, chi c'è e il racconto secondo per secondo:

<!-- tabella:giocabili -->

| Missione | Aereo | Durata | Pagina |
|---|---|---|---|
| op1-g1 «La scorta sopra Luzon» | A6M Zero | 5 minuti | [op1-g1.md](giocabili/op1-g1.md) |
| op1-g2 «Mezzogiorno su Wake» | G3M Nell | 5 minuti | [op1-g2.md](giocabili/op1-g2.md) |
| op1-m1 «Decollo sotto le bombe» | P-40 | 5 minuti | [op1-m1.md](giocabili/op1-m1.md) |
| op1-m2 «Wake non si arrende» | F4F Wildcat | 4.75 minuti | [op1-m2.md](giocabili/op1-m2.md) |
| op1-m3 «Il primo colpo di ritorno» | SBD Dauntless | 4.75 minuti | [op1-m3.md](giocabili/op1-m3.md) |
| op1-m4 «I bimotori sulla Lexington» | F4F Wildcat | 6 minuti | [op1-m4.md](giocabili/op1-m4.md) |
| op1-s1 «Musica da Honolulu» | SBD Dauntless | 6.25 minuti | [op1-s1.md](giocabili/op1-s1.md) |
| op1-s2 «La scia del periscopio» | F4F Wildcat | 5.5 minuti | [op1-s2.md](giocabili/op1-s2.md) |
| op10-g1 «Cielo di Chiba» | A6M Zero | 5 minuti | [op10-g1.md](giocabili/op10-g1.md) |
| op10-g2 «Fino alle dieci» | A6M Zero | 6 minuti | [op10-g2.md](giocabili/op10-g2.md) |
| op10-m1 «La spiaggia nera» | F4U Corsair | 4.3 minuti | [op10-m1.md](giocabili/op10-m1.md) |
| op10-m2 «La prima rotta lunga» | P-51D Mustang | 4.9 minuti | [op10-m2.md](giocabili/op10-m2.md) |
| op10-m3 «L'ultima uscita della Yamato» | TBF Avenger | 4.5 minuti | [op10-m3.md](giocabili/op10-m3.md) |
| op10-m4 «Il picchetto numero 15» | F4U Corsair | 5.3 minuti | [op10-m4.md](giocabili/op10-m4.md) |
| op10-s1 «Uomini in mare» | F6F Hellcat | 4.2 minuti | [op10-s1.md](giocabili/op10-s1.md) |
| op10-s2 «Le piste di Kanoya» | F6F Hellcat | 5 minuti | [op10-s2.md](giocabili/op10-s2.md) |
| op2-g1 «Ultima pattuglia sulla Shoho» | A6M Zero | 5 minuti | [op2-g1.md](giocabili/op2-g1.md) |
| op2-g2 «La scorta del mattino» | A6M Zero | 4 minuti | [op2-g2.md](giocabili/op2-g2.md) |
| op2-m1 «Partenza prima del previsto» | B-25 Mitchell | 4 minuti | [op2-m1.md](giocabili/op2-m1.md) |
| op2-m2 «La rada di Tulagi» | SBD Dauntless | 5 minuti | [op2-m2.md](giocabili/op2-m2.md) |
| op2-m3 «La Shoho» | SBD Dauntless | 6 minuti | [op2-m3.md](giocabili/op2-m3.md) |
| op2-m4 «Difendete la Lady Lex» | SBD Dauntless | 5.5 minuti | [op2-m4.md](giocabili/op2-m4.md) |
| op2-s1 «Due portaerei, forse» | SBD Dauntless | 5 minuti | [op2-s1.md](giocabili/op2-s1.md) |
| op2-s2 «L'occhio sopra la flotta» | F4F Wildcat | 3 minuti | [op2-s2.md](giocabili/op2-s2.md) |
| op3-g1 «Scorta su Midway» | A6M Zero | 5.5 minuti | [op3-g1.md](giocabili/op3-g1.md) |
| op3-g2 «Il cielo lasciato scoperto» | A6M Zero | 6 minuti | [op3-g2.md](giocabili/op3-g2.md) |
| op3-m1 «Sopra l'atollo» | F4F Wildcat | 5.5 minuti | [op3-m1.md](giocabili/op3-m1.md) |
| op3-m2 «Sei Avenger da Midway» | TBF Avenger | 6 minuti | [op3-m2.md](giocabili/op3-m2.md) |
| op3-m3 «Dieci e ventidue» | SBD Dauntless | 5 minuti | [op3-m3.md](giocabili/op3-m3.md) |
| op3-m4 «Difendere la Yorktown» | F4F Wildcat | 6 minuti | [op3-m4.md](giocabili/op3-m4.md) |
| op3-s1 «La quarta portaerei» | SBD Dauntless | 4.5 minuti | [op3-s1.md](giocabili/op3-s1.md) |
| op3-s2 «Gli incrociatori in fuga» | SBD Dauntless | 4 minuti | [op3-s2.md](giocabili/op3-s2.md) |
| op4-g1 «La rotta lunga» | A6M Zero | 6 minuti | [op4-g1.md](giocabili/op4-g1.md) |
| op4-g2 «Fino al tramonto» | A6M Zero | 6 minuti | [op4-g2.md](giocabili/op4-g2.md) |
| op4-m1 «Picchiata sulla Enterprise» | F4F Wildcat | 4.5 minuti | [op4-m1.md](giocabili/op4-m1.md) |
| op4-m2 «Cactus, ora di pranzo» | F4F Wildcat | 7 minuti | [op4-m2.md](giocabili/op4-m2.md) |
| op4-m3 «Santa Cruz: colpire il ponte» | SBD Dauntless | 4.5 minuti | [op4-m3.md](giocabili/op4-m3.md) |
| op4-m4 «La notte non li salverà» | TBF Avenger | 5 minuti | [op4-m4.md](giocabili/op4-m4.md) |
| op4-s1 «La spiaggia di Tassafaronga» | SBD Dauntless | 5 minuti | [op4-s1.md](giocabili/op4-s1.md) |
| op4-s2 «Occhi sulla Slot» | SBD Dauntless | 6 minuti | [op4-s2.md](giocabili/op4-s2.md) |
| op5-g1 «L'inganno dei quadrimotori» | A6M Zero | 4.5 minuti | [op5-g1.md](giocabili/op5-g1.md) |
| op5-g2 «Scorta su Port Moresby» | A6M Zero | 4.2 minuti | [op5-g2.md](giocabili/op5-g2.md) |
| op5-m1 «Fulmini sopra Buna» | P-38 Lightning | 4.5 minuti | [op5-m1.md](giocabili/op5-m1.md) |
| op5-m2 «Il ponte di Wau» | P-38 Lightning | 4.5 minuti | [op5-m2.md](giocabili/op5-m2.md) |
| op5-m3 «Il Mare di Bismarck» | B-25 Mitchell | 3.5 minuti | [op5-m3.md](giocabili/op5-m3.md) |
| op5-m4 «Pioggia di paracadute su Wewak» | B-25 Mitchell | 3 minuti | [op5-m4.md](giocabili/op5-m4.md) |
| op5-s1 «Allarme su Port Moresby» | P-38 Lightning | 3 minuti | [op5-s1.md](giocabili/op5-s1.md) |
| op5-s2 «Gli occhi su Wewak» | P-38 Lightning | 3.5 minuti | [op5-s2.md](giocabili/op5-s2.md) |
| op6-g1 «Operazione I» | A6M Zero | 5 minuti | [op6-g1.md](giocabili/op6-g1.md) |
| op6-g2 «Il cielo di Rabaul» | A6M Zero | 5.5 minuti | [op6-g2.md](giocabili/op6-g2.md) |
| op6-m1 «Il giorno di San Valentino» | F4U Corsair | 3.4 minuti | [op6-m1.md](giocabili/op6-m1.md) |
| op6-m2 «18 aprile» | P-38 Lightning | 3.6 minuti | [op6-m2.md](giocabili/op6-m2.md) |
| op6-m3 «Il porto di Rabaul» | SBD Dauntless | 4.1 minuti | [op6-m3.md](giocabili/op6-m3.md) |
| op6-m4 «Armistice Day» | F4U Corsair | 5 minuti | [op6-m4.md](giocabili/op6-m4.md) |
| op6-s1 «Le batterie di Bibilo Hill» | SBD Dauntless | 4.3 minuti | [op6-s1.md](giocabili/op6-s1.md) |
| op6-s2 «Ombrello su Torokina» | F4U Corsair | 5 minuti | [op6-s2.md](giocabili/op6-s2.md) |
| op7-g1 «Aerosiluranti nella notte» | G4M Betty | 4 minuti | [op7-g1.md](giocabili/op7-g1.md) |
| op7-g2 «Sveglia a Truk» | A6M Zero | 4.9 minuti | [op7-g2.md](giocabili/op7-g2.md) |
| op7-m1 «Ombre nel tramonto» | F6F Hellcat | 6 minuti | [op7-m1.md](giocabili/op7-m1.md) |
| op7-m2 «Caccia nel buio» | F6F Hellcat | 4.25 minuti | [op7-m2.md](giocabili/op7-m2.md) |
| op7-m3 «L'alba su Roi» | F6F Hellcat | 4 minuti | [op7-m3.md](giocabili/op7-m3.md) |
| op7-m4 «Grandine su Truk» | F6F Hellcat | 5.5 minuti | [op7-m4.md](giocabili/op7-m4.md) |
| op7-s1 «La foto di Kwajalein» | TBF Avenger | 3.5 minuti | [op7-s1.md](giocabili/op7-s1.md) |
| op7-s2 «Bombe al buio» | TBF Avenger | 3.75 minuti | [op7-s2.md](giocabili/op7-s2.md) |
| op8-g1 «La prima ondata» | A6M Zero | 5 minuti | [op8-g1.md](giocabili/op8-g1.md) |
| op8-g2 «Ultima luce sulla Hiyo» | A6M Zero | 5.5 minuti | [op8-g2.md](giocabili/op8-g2.md) |
| op8-m1 «Spazzare il cielo» | F6F Hellcat | 4 minuti | [op8-m1.md](giocabili/op8-m1.md) |
| op8-m2 «Il giorno del tiro al bersaglio» | F6F Hellcat | 6 minuti | [op8-m2.md](giocabili/op8-m2.md) |
| op8-m3 «Dove sono le portaerei» | F6F Hellcat | 4.5 minuti | [op8-m3.md](giocabili/op8-m3.md) |
| op8-m4 «Accendete le luci» | TBF Avenger | 5 minuti | [op8-m4.md](giocabili/op8-m4.md) |
| op8-s1 «Catapultati su Saipan» | P-47D Thunderbolt | 5.5 minuti | [op8-s1.md](giocabili/op8-s1.md) |
| op8-s2 «Le piste di Tinian» | P-47D Thunderbolt | 3.5 minuti | [op8-s2.md](giocabili/op8-s2.md) |
| op9-g1 «Venti Zero per l'esca» | A6M Zero | 6.5 minuti | [op9-g1.md](giocabili/op9-g1.md) |
| op9-g2 «Cielo sopra Luzon» | A6M Zero | 5.5 minuti | [op9-g2.md](giocabili/op9-g2.md) |
| op9-m1 «L'incursione da Luzon» | F6F Hellcat | 4.5 minuti | [op9-m1.md](giocabili/op9-m1.md) |
| op9-m2 «La Musashi nel Sibuyan» | TBF Avenger | 4.5 minuti | [op9-m2.md](giocabili/op9-m2.md) |
| op9-m3 «Capo Engaño» | F6F Hellcat | 4.5 minuti | [op9-m3.md](giocabili/op9-m3.md) |
| op9-m4 «Samar: tenerli occupati» | TBF Avenger | 4 minuti | [op9-m4.md](giocabili/op9-m4.md) |
| op9-s1 «Il campo di Tacloban» | P-38 Lightning | 4.5 minuti | [op9-s1.md](giocabili/op9-s1.md) |
| op9-s2 «Guardia sul golfo» | P-38 Lightning | 5 minuti | [op9-s2.md](giocabili/op9-s2.md) |

<!-- fine:giocabili -->

## 1. Dove sta che cosa

| File in `godot/dati/campagna/` | Che cosa contiene |
|---|---|
| `campagna.json` | Le 80 schede: storia, fonti, briefing, obiettivi in parole |
| `missioni/<id>.json` | Una missione giocabile. Passa intera a `Battaglia.prepara(dati, seme)` |
| `testi/<id>.json` | Tutti i suoi testi: chiave, inglese, italiano, chi parla |
| `testi/comune.json` | I testi che valgono in ogni missione, nelle sette lingue: le risposte via radio agli ordini del giocatore, due varianti ciascuna (`comune.radio.ordine_1` e `comune.radio.ordine_1_b`, nell'ordine del tasto) |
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
| `formato` | quale versione del vocabolario serve per eseguirla: 1 per `op3-m1`, 2 per le altre di Midway, per `op1-m2`, `op1-m3`, `op1-m4` e `op1-s2`, 3 per `op1-m1`, 4 per `op1-s1`, 5 per `op1-g1`, 6 per chi usa le portaerei (capitolo 12), 7 per `op7-m3`, 8 per `op3-g1`, 9 per `op1-g2`, 10 per `op4-m3`, 11 per `op5-m1`, 12 per `op4-g1`, 13 per `op5-m3`, 19 per `op5-m4`. Chi esegue sa così, prima di cominciare, se la sa giocare. Il controllo rifiuta un elemento nato con un formato più alto di quello dichiarato |
| `durata_prevista_s` | minimo e massimo; la prova a secco si ferma se ne esce |
| `apertura_s` | quanti secondi dura la sequenza d'apertura, che è già missione (capitolo 8) |
| `ambiente` | `mappa` (in `dati/mappe/`), e i tre numeri di `Mondo.imposta`: `ora`, `livello`, `foschia`; `vento` in m/s. `ora` è quella dell'orologio del posto. `data`, `fuso` (ore rispetto a Greenwich), `lat` e `lon` dicono dove e quando: da lì `SoleVero` calcola il sole di quel giorno |
| `ambiente.fumi` | colonne di fumo di scena, per ciò che brucia senza essere un bersaglio: `[{ "pos": [x, z], "tipo": "corazzata_in_porto", "brucia": "nero" }]`. Si vedono da 20 km. Servono dove la radio dice «vedi il fumo?» |
| `ambiente.rovesci` | pioggia sotto le nuvole grosse: un numero (le tre più grosse) oppure `[[x, z]]` (la nuvola grossa più vicina a quel punto). Di notte proiettori, vampe e incendi si accendono da soli |
| `ambiente.luci` | `true` = navi e piste hanno le luci pronte: si vedono solo all'alba, al crepuscolo e di notte, mai di giorno (`prova_notte_pioggia.gd`) |
| `ambiente.suolo_m` | quota del terreno sotto la partenza del giocatore, quando non è al livello del mare (Wheeler: 255). `y` e le quote delle condizioni restano sempre sul mare |
| `giocatore.armi_cariche` | quali armi di bordo hanno colpi: `tutte` (se manca), `ali` o `muso`. I colpi restano infiniti: cambia solo quanto fa male e da quanto vicino bisogna sparare. L'aereo deve avere la versione con quel nome (`dati/aerei/<tipo>.json`, `armamento.versioni`) |
| `giocatore.carico` | solo nelle missioni d'attacco: `siluro_mk13`, `bombe_500_100_100` (una bomba da 500 libbre e due da 100: ogni tocco ne lascia una, prima la grossa), `bomba_1000`, `bombe_500_x4` (quattro da 500 libbre, una per tocco: il B-25), `bombe_100_100` (due da 100 libbre, una sotto ogni ala, una per tocco) |
| `area` | centro, raggio e tetto del volo; `richiamo` è la battuta radio quando il giocatore ne esce. Sostituisce muri e tetto fissi del gioco web (2600 m sarebbero troppo pochi) |
| `regole.attaccanti_sul_giocatore_max` | quanti nemici possono attaccare il giocatore nello stesso momento |
| `regole.duello_suoi`, `regole.duello_chiama_m` | duello ravvicinato più leggero: quanti caccia gli stanno addosso (di serie 3) e da quanto lontano vengono a prenderlo (di serie 7000 m) |
| `regole.navi_come_prima`, `regole.resistenza_aerei` | le navi prendono le bombe di una volta; quante volte reggono gli aerei (di serie 1.3) |
| `regole.siluri_difettosi` | vero: il siluro del giocatore che arriva a segno non scoppia (evento `SILURO_A_SEGNO`, danno zero) |
| `ripiego_modelli` | modello da usare finché quello giusto non c'è (`f4f` diventa `f6f`); vale per aerei, navi e bombe. Deve puntare a un modello che esiste in `godot/mezzi/`, se no il controllo si ferma; se non c'è niente di somigliante non si mette, e la missione resta fuori dal menu |
| `punti` | luoghi con un nome. `partenza` c'è sempre, senza scriverlo: è dove il giocatore ha cominciato |
| `giocatore`, `gruppi` | chi vola: `tipo`, `parte`, `ruolo`, `quanti`, `formazione` (i nomi di `Formazione.crea`), `esperienza` (i nomi di `ProfiliIA`), partenza (`pos` e `rotta`, oppure `accanto` a un altro), `velocita`, `carico`, `compito`. Con `in_attesa`: vero entra solo con l'azione `entra`. Un nemico con `visto_come`: `amico` ha sull'HUD il segno dei nostri, con `niente` non ha nessun segno (nessuno l'ha ancora visto); con `ignoto`, che vale anche per uno dei nostri, ha un segno ambra che non dice di chi è (bisogna andare a guardarlo). Dura finché l'azione `riconosci` non lo svela. I caccia dalla parte del giocatore ascoltano i suoi ordini (`COVER`, `ATTACK`, `FORM UP`, `MY TARGET`, `BREAK`, `GO HOME`); chi fa strada o recita una scena ha `obbedisce`: falso, e il controllo lo pretende per chi segue una rotta, pattuglia, scappa o cade per la storia. Con `figure`: `piane` un caccia inseguito fa le sue figure quasi senza cambiare quota (chi poi deve chiudersi in cerchio) |
| `navi` | chi naviga: `id`, `tipo`, `classe`, `parte`, `pos` (y zero), `rotta`, `nodi`, `compito` `naviga`, e se serve `resiste`: quante bombe regge prima di affondare (senza, non affonda). Se i colpi che la fanno cadere arrivano nello stesso passo, `NAVE_AFFONDA` dice `esplosa`. Un idrovolante che naviga sul galleggiante è una nave di classe `idrovolante`, e un innesco può dare a una nave un `naviga` con una `rotta` nuova: ci arriva con il suo timone (dal formato 6). Dal formato 15 una nave nemica può avere `visto_come`: `niente`: senza segno, anche sulla carta tonda, finché `riconosci` non la svela. Serve dove la flotta si deve cercare (`op8-m3`); i suoi cannoni sparano lo stesso. Dal formato 20 una nave può avere `insegna`: il suo nome vero, in maiuscolo, che il riquadro in alto mostra al posto del tipo quando il modello è quello di una gemella (`op8-m4`: la Lexington è una Essex). Il loro `id` vale ovunque i campi dicono «gruppo», «luogo» o «bersaglio» |
| `bersagli` | cose a terra: posto, raggio, quante bombe servono (`bombe_per_cadere`), che fumo fanno. `brucia` è `grande`, `medio`, `nero`, `piccolo` o `bianco`: bianco è il fumogeno che segna un punto, solo fumo senza fuoco. Va con `"tipo": "fumogeno"`, un bersaglio senza modello e senza scoppio che la storia accende con l'azione `colpisci` (`op6-s1`). Chi può essere mitragliato dice anche `raffiche_per_cadere`: quante passate a segno regge. Con `gia_in_fiamme`: vero brucia dall'inizio e fa da punto di riferimento |
| `contraerea` | batterie: non fanno danno finché un innesco non le accende. Quelle **nemiche di chi gioca** si **vedono** però sparare appena lui è a 3,6 km (armi leggere) o 5,5 km (pezzi grossi), distanze uguali in tutte le missioni (`FuocoDiBordo.apre`); un `ferma` le zittisce. `sorpresa_contraerea: true` (in cima alla missione) = il nemico non se lo aspetta: non si vede sparare fino al primo `fuoco` della missione. Hanno `pos` se stanno a terra, `nave` se stanno a bordo: allora si muovono con lei e tacciono se affonda. Con `spara_a_tutti`: vero mirano a chiunque voli nella loro portata, compreso il giocatore: è la contraerea nel panico |
| `obiettivi` | `quando` compare (se manca, subito), `riesce`, `fallisce`: tre condizioni. Uno solo è `principale`. `segna` dice che cosa ha il segno ambra a schermo finché è aperto, `poi` che cosa si segna quando lì non è rimasto niente (vedi «Che cosa si segna») |
| `segna` | come quello degli obiettivi, ma vale tutta la missione: per i tratti fra un obiettivo e l'altro in cui la radio dice «va' a vedere» |
| `esito` | condizione di vittoria e di sconfitta, e quanti secondi passano prima dell'evento FINE |
| `stelle` | tre condizioni, guardate alla fine e solo in caso di vittoria |
| `inneschi` | l'elenco «se succede questo, allora fai questo» |

**Regola (23/12, richiesta di Davide).** Ogni nave da guerra ha le sue armi: portaerei, corazzate e incrociatori cannoni e mitragliere; i cacciatorpediniere americani i cannoni, i giapponesi le mitragliere (voci `bordo_…`; lo controlla `prove/campagna/prova_contraerea_campagna.gd`). Le navi da guerra virano sotto attacco (`schiva_m` 900), tranne in `op2-m2` (si vinceva 4 volte su 8 invece di 8) e `op6-g1` (saltava un passaggio della storia).

### Che cosa si segna

In volo non c'è nessun ordine scritto: chi gioca sente la radio e guarda i segni. Un obiettivo senza un segno lo lascia a volare dritto senza sapere dove andare (22/12: era così per 46 obiettivi su 96), quindi il controllo lo rifiuta.

- `segna` è un elenco di nomi: gruppi, navi, bersagli a terra o `punti`. `*nave` è la nave nemica più vicina, `*terra` tutto ciò che il nemico ha a terra. Se `segna` manca, si segnano i gruppi delle condizioni `attivi`, `abbattuti` e `vivi … al_massimo` di `riesce`.
- Una voce può essere `{ "cosa": "ford" }` con: `dopo` e `fino` (da quando e fino a quale innesco), `attesa_s` (quanti secondi dopo `dopo`: per lasciar cercare da soli e poi aiutare), `col_carico` (solo finché c'è qualcosa da sganciare; con un `dopo` è l'ordine di sganciare: fino a lì il mirino di caduta resta spento, e col siluro parla solo delle navi segnate), `casa` (il riquadro in alto scrive BASE e non TARGET; se bisogna scendere su una pista va sul sentiero di discesa, qualche centinaio di metri prima, non a metà pista: chi lo segue a dito tiene il BOOST fin quasi sul segno, e col BOOST l'aereo non scende da solo), `nascosto` (segna il posto di un gruppo con `visto_come` prima che lo si riconosca).
- Un mezzo ha due frecce ambra sopra, un posto un anello con la distanza; fuori vista, una freccia al bordo. Mai più di due frecce ambra.
- `conta` (dal formato 22) è un elenco di gruppi: il riquadro in alto dice quanti ne restano vivi, invece di contare chi è segnato. Serve nelle scorte, dove i segni stanno su chi attacca e chi gioca deve sapere quanti trasporti gli restano (op5-m2).
- Se non c'è davvero niente da indicare (un gesto, come mettere fuori le ruote): `"segna": []` e `"senza_segno": "il motivo"`. Mai per l'obiettivo principale.
- Se si vince **allontanandosi** da un posto (condizione `distanza` del giocatore con `sopra_m`), quel posto non deve restare segnato e `poi` indica la strada di casa. Il 22/12 in op1-m3 e op3-m3 il segno restava sul bersaglio: chi giocava gli girava intorno finché lo abbattevano. Il controllo lo rifiuta.
- Un indovinello resta un indovinello: si segnano tutte le risposte possibili (`op3-s2`, le due navi), non quella giusta.

## 4. Come si esegue

1. Ogni **6 passi** di simulazione (0,1 s) si guardano, in quest'ordine: gli `inneschi` nell'ordine del file, poi gli `obiettivi`, poi l'`esito` (prima la sconfitta, poi la vittoria). Così lo stesso seme dà sempre la stessa partita.
2. Un innesco scatta **una volta sola**, a meno che non abbia `ripete_ogni_s`: allora può scattare di nuovo, passati quei secondi, finché la condizione è vera, al massimo `volte` volte se c'è. Le sue azioni partono tutte nello stesso passo, nell'ordine scritto.
   **L'ordine conta**: `sgancio_buono` guarda «il giocatore ha lanciato, da vicino e da basso, e `sganciato` non è ancora scattato», quindi sta prima di `sganciato`. Così si giudica il momento del lancio senza una condizione apposta.
3. Un obiettivo deciso non cambia più. Anche l'esito, una volta deciso, non cambia più: nell'attesa prima di FINE il giocatore vola ancora, ma non può più perdere né vincere.
4. Il motore parla solo con gli `Evento` che ci sono già. RADIO: `nome` è la chiave della battuta, `chi` è l'id di chi parla (-1 per il controllo a terra). OBIETTIVO: `nome` è la chiave del testo, `forza` 0, 1 o -1. FASE: `nome` è l'id della fase. FINE: `nome` è vittoria o sconfitta.
5. **Radio**: `battuta` può essere un elenco: se l'innesco si ripete, dice la prima, poi la seconda, e ricomincia. Una voce alla volta. Le urgenti passano davanti; chi aspetta da più di 8 secondi si butta, perché direbbe una cosa vecchia. La coda la tiene chi suona la radio, non il motore. In volo nessuna scritta: i sottotitoli solo se il giocatore li accende.
6. **Punto di ripresa**: si salva l'intero stato della partita in quel passo. Chi perde dopo quel punto riparte da lì, con il cielo com'era. Una missione può averne più d'uno: vale l'ultimo passato. Se in quel momento la corazza era sotto un terzo, si riparte da un terzo: un punto di ripresa non deve mai essere una trappola.
7. Le voci recitate si chiamano come la chiave, con `_` al posto dei punti: `op3-m1.radio.aiuto` diventa `op3-m1_radio_aiuto`. Un testo diviso in `frasi` ha una frase per ogni sottotitolo. `<id>.debriefing.vittoria` e `<id>.debriefing.sconfitta` ci vogliono sempre (dal 22/12): a fine missione qualcuno le recita, tre o quattro frasi corte; `<id>.storia` resta il testo dei fatti veri, da leggere.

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
| `non` | `di` condizione | quella dentro è falsa | op3-m2 |
| `fase` | `id` testo | la missione è in quella fase | atto 1 |
| `quota` | `chi` gruppo, `sotto_m?` numero, `sopra_m?` numero | la quota del più basso (sotto) o del più alto (sopra) rispetta la soglia | op3-m2 |
| `velocita` | `chi` gruppo, `almeno?` numero, `al_massimo?` numero | la velocità in metri al secondo del più lento (almeno) o del più veloce (al massimo) rispetta la soglia | op1-m1 |
| `inseguito` | `chi` gruppo, `da` gruppi, `entro_m` numero, `secondi` numero | uno di loro gli sta in coda, entro 30 gradi, da tanti secondi di fila | atto 1 |
| `carrello` | `chi` gruppo, `giu` si_no | il carrello è fuori e bloccato (giu: vero) oppure non lo è (giu: falso); mentre si muove non è ancora fuori | op1-s1 |
| `osservato` | `cosa` luogo, `entro_m` numero, `secondi` numero | il giocatore lo ha tenuto in vista e a quella distanza per tanti secondi in tutto: è la ricognizione | op1-s1 |
| `punta` | `chi` gruppo, `verso` luogo, `entro_gradi?` numero, `oltre_gradi?` numero, `lato?` sinistra o destra | l'angolo sul piano fra dove sta andando e quel posto rispetta la soglia; con «lato» conta solo se il posto è da quella parte. È la voce che dice «vieni a destra» | op3-m2 |
| `nascosto` | `chi` gruppo, `secondi` numero | è dentro una nuvola da tanti secondi di fila | op3-m2 |
| `evento` | `evento` evento, `chi?` gruppo, `da?` gruppo, `nome?` testo, `almeno` numero | quell'Evento del nucleo è successo almeno tante volte dall'inizio: «chi» è a chi è successo (nello SGANCIO chi sgancia), «da» chi l'ha causato. Copre sganci, siluri a segno, bombe sprecate, spari su amici | op3-m2 |
| `ali` | `chi` gruppo, `volte` numero, `entro_s` numero | ha battuto le ali almeno tante volte negli ultimi «entro_s» secondi. Un colpo d'ala è un'inclinazione oltre 38 gradi da una parte; si contano di fila, una parte e poi l'altra, a meno di 1,8 secondi l'uno dall'altro: chi vira resta piegato e non sta salutando | op1-g1 |
| `a_terra` | `chi` gruppo, `dove` luogo | è fermo a terra entro 500 metri da quel punto della pista, o dal centro di quel ponte. Mai nelle missioni d'aria | op1-s1 |
| `sentiero` | `chi` gruppo, `nave` ponte_o_pista, `errore` alto o basso o destra o sinistra o lento o veloce o buono, `da_m` numero, `a_m` numero, `secondi` numero | sta arrivando sul ponte di quella nave, o su quella pista della mappa (dal capo da cui parte la sua direzione), gli mancano fra «da_m» e «a_m» metri alla poppa, e da tanti secondi di fila ha quell'errore: è la voce dell'ufficiale di segnalazione. Un errore solo alla volta, il più grave; «destra» e «sinistra» sono da che parte sta l'aereo. A ruote su non è mai vera | op4-m3 |
| `comando` | `quale` turbo o schivata o su o giu, `da` innesco, `secondi` numero | chi gioca lo ha fatto per tanti secondi in tutto, contati da quando è scattato l'innesco «da»: tutta potenza, la schivata, il muso su o giù di almeno 17 gradi. La usa la scuola di volo (modi/scuola.gd) | scuola |
| `ordine` | `chi?` gruppi, `quale?` COVER o ATTACK o FORM UP o MY TARGET o BREAK o GO HOME, `contro?` gruppi | sta eseguendo un ordine del giocatore: «chi» quali gregari (se manca, uno qualunque), «quale» che ordine, «contro» il gruppo che stanno attaccando. Finisce quando la missione gli dà un altro compito o il bersaglio non c'è più | op8-m2 |

<!-- fine:condizioni -->

`gruppo` accetta anche `giocatore`; dove i campi dicono «gruppi» si può scrivere un nome o un elenco, e i numeri si sommano. Una soglia si scrive con `almeno`, `al_massimo` o tutti e due.

**Mitragliare una nave** non vuole un campo apposta: ogni pallottola a segno è già un evento `COLPO_NAVE` (`chi` la nave, `da` chi spara), e la condizione `evento` li conta. In `op1-m2` settantacinque colpi incendiano i fusti sul ponte, cinquantacinque mettono fuori uso i siluri. Le pallottole non affondano: quello lo fanno le bombe, contate da `resiste`.

## 6. Azioni

<!-- tabella:azioni -->

| Tipo | Campi | Che cosa fa | Serve da |
|---|---|---|---|
| `radio` | `battuta` battuta, `da?` gruppo, `urgente?` si_no | Evento RADIO con la chiave in «nome». «battuta» può essere un elenco: se l'innesco si ripete, se ne dice una per volta, in ordine. Con «da» parla solo se quel gruppo ha ancora qualcuno vivo. Urgente passa davanti alle altre in coda; una battuta che aspetta da più di 8 secondi si butta | G2 |
| `compito` | `gruppo` gruppo, `compito` compito | cambia il compito del gruppo; quello di prima finisce lì | G2 |
| `entra` | `gruppo` gruppo, `accanto?` vicino_a, `arriva?` arrivo | mette in volo un gruppo dichiarato con «in_attesa»: vero. Il punto d'ingresso deve essere fuori vista. Comincia alla partenza scritta nel gruppo; con «accanto» (dal formato 11), { a, scarto }, comincia invece vicino a dove è in quel momento quell'aereo, sulla sua rotta: serve a chi piomba alle spalle del giocatore, dovunque sia arrivato. Con «arriva» (dal formato 11) il punto non è quello del gruppo ma si calcola in quel momento: {a, m, gradi, su} = a m metri da a, a gradi dal suo muso (+ = destra), su metri più in alto, rivolto verso di lui | atto 1 |
| `ripara` | `chi` soggetto | l'aereo torna com'era alla partenza e una nave perde i segni delle bombe già prese, incendi compresi. Chi sta cadendo o affonda non si ripara. Serve alle ondate | modi |
| `fase` | `id` testo | Evento FASE: lo ascoltano musica e regia | G2 |
| `ripresa` | nessuno | salva il punto di ripresa: l'intero stato della partita in quel passo | G2 |
| `contraerea` | `stato` fuoco o ferma, `elenco?` contraeree | accende o spegne le batterie, tutte o solo quelle in elenco | G2 |
| `proteggi` | `gruppo` gruppo, `secondi` numero, `salute_minima` numero | per quel tempo i colpi non lo portano sotto quella salute: tiene viva una scena, non rende invincibile il giocatore | G2 |
| `abbatti` | `gruppo` gruppo, `paracadute` si_no, `quanti?` numero | l'aereo prende fuoco e cade, come se l'avesse colpito chi gli sta in coda; con il paracadute se richiesto. Senza «quanti» cade tutto il gruppo; con «quanti» cadono gli ultimi della formazione. Non si usa sul giocatore | G2 |
| `perde` | `gruppo` gruppo, `al_secondo` numero | un serbatoio d'ala bucato: dall'ala esce una riga bianca e il carburante se ne va, tanta parte del pieno al secondo (0,0015 = una riga sottile per tutta la missione, 0,0045 = larga). Da solo non lo fa cadere finché c'è carburante. Ripeterlo con un numero più alto allarga la riga, e la ridisegna dopo il punto di ripresa. Non si usa sul giocatore | op3-g1 |
| `pianta` | `gruppo` aerei | a un bimotore si ferma il motore di destra: l'elica rallenta fino a fermarsi, dal motore esce un filo di fumo grigio e la spinta è la metà. Non lo fa cadere, e non torna indietro: chi deve anche volare piano ha bisogno di una «velocita» sua. Con un motore solo non succede niente. Non si usa sul giocatore | op4-g1 |
| `colpisci` | `bersaglio` bersaglio, `colpi` numero | tante bombe a segno su una nave o un bersaglio, con gli stessi eventi di quelle vere: sono i colpi della storia, messi a segno da altri | op3-m3 |
| `carica` | `gruppo` aerei, `carico` carico | appende di nuovo un carico (uno di quelli di «carico» dei gruppi) a chi è vivo e in scena, giocatore compreso: quello rimasto va via. Serve alle seconde uscite: si torna, «a_terra» è vera, si riparte con altre armi. Un gruppo del computer ha bisogno anche di un compito nuovo | op4-m4 |
| `nodi` | `nave` nave, `nodi` numero | la nave passa piano a quella velocità; 0 = si ferma e resta lì, in fiamme se era stata colpita. Una nave che affonda non ascolta più | op4-m4 |
| `sbanda` | `nave` nave, `gradi?` numero, `prua_gradi?` numero, `subito?` si_no | una nave ferita che resta a galla si inclina piano fino a lì, un quarto di grado al secondo, e ci resta: «gradi» di lato (+ a dritta, − a sinistra, fino a 35), «prua_gradi» la prua che scende (fino a 6). Con «subito» ci sta già: è la nave che comincia la scena ferita. Se poi affonda, si corica da quella parte. Si vede e basta: non affonda e non rallenta (per quello c'è «nodi»). Chi manca resta com'è | op9-m2 |
| `cannoneggia` | `nave` nave, `stato` fuoco o ferma, `contro?` nave, `ogni_s?` numero, `errore_m?` numero, `in_aria?` si_no | i cannoni di bordo di una nave sparano su un'altra: la vampa sulla torre e, dopo il volo delle granate, una fila di colonne d'acqua attorno al bersaglio; quelle delle navi giapponesi sono colorate, ogni nave la sua tinta. «ogni_s» è il tempo fra due salve, «errore_m» quanto lontano dallo scafo può cadere la rosa, «in_aria» = sparavano già, le prime granate cadono subito. Da sola non fa danno: un colpo a segno lo dà «colpisci». «ferma» = tacciono | op9-m4 |
| `illumina` | `elenco` navi, `stato` accese o spente | di notte quelle navi accendono le luci del ponte e un proiettore verso il cielo, così chi torna le ritrova. È solo ciò che si vede | op9-m4 |
| `gesto` | `gruppo` gruppo, `gesto` ali o rovescio | il gruppo fa un segno a chi lo guarda, senza lasciare il compito né il posto: «ali» = due colpi d'ala, a destra e a sinistra; «rovescio» = mezzo giro, circa sei secondi a testa in giù, e si raddrizza. Chi sta combattendo o è stato colpito non lo fa | op1-g1 |
| `riconosci` | `gruppo` gruppo | da qui in poi l'HUD segna quel gruppo (o, dal formato 15, quella nave) per quello che è. Prima, con «visto_come» nel gruppo, un nemico aveva il segno degli amici oppure nessun segno, e chiunque poteva averne uno ambra che non dice di chi è; non era contato fra i nemici, ma i colpi lo prendevano lo stesso | op7-m3 |
| `ponte` | `nave` portaerei, `stato` aperto o chiuso | chiude o riapre un ponte di volo agli appontaggi. Chiuso = nessun cavo ferma nessuno: chi tocca deve ridare motore e andare altrove. Chi è già sul ponte può partire | op4-m3 |
| `salto` | `scritta` scritta, `pos` scarto, `rotta` numero, `velocita` numero, `area?` area, `ambiente?` tempo | il taglio dentro una missione: si fa nero con la scritta (dove e quando), e si riapre con il giocatore in volo in quel punto della stessa mappa, circa tre secondi dopo. «area» è la zona di volo di là; «ambiente» cambia ora, livello, foschia, vento, rovesci e fumi: ciò che non dice resta, tranne rovesci e fumi. Danni e carico restano; tutti gli altri rimangono dove sono | op2-m1 |
| `strumenti` | `spegni?` strumenti, `accendi?` strumenti | spegne o riaccende gli strumenti del giocatore, in cabina e sull'HUD. Non cambia come vola | op3-m2 |

<!-- fine:azioni -->

## 7. Compiti dei gruppi

<!-- tabella:compiti -->

| Tipo | Campi | Quando finisce | Serve da |
|---|---|---|---|
| `rotta` | `punti` rotta, `poi` gira o esci o avanti, `tesse?` si_no, `discesa?` numero, `docile?` si_no | all'ultimo punto; poi gira in tondo, esce di scena o prosegue dritto. «tesse»: vedi scorta. Una formazione scende di 12 metri ogni 100; con «discesa» (dal formato 9) anche di più: 0,3 = 30 metri ogni 100, una planata a motori al minimo; con «docile» (dal formato 14) chi è colpito tira dritto invece di picchiare e scappare | G2 |
| `segui` | `capo` gruppo, `scarto?` scarto | mai. Se il capo cade segue il giocatore, se è della stessa parte. Se il capo è un nemico gli resta in coda e gli spara, e non si cura di chi arriva: serve a mettere un inseguitore dietro a qualcuno («scarto» indietro di 200-300 metri) | G2 |
| `scorta` | `gruppo` gruppo, `scarto` scarto, `ingaggia_m` numero, `tesse?` si_no | mai. Attacca chi si avvicina al gruppo sotto quella distanza, poi torna al posto; 0 = non lascia mai il posto. «tesse»: vero = chi si trova un nemico in coda non scappa, incrocia la rotta con il compagno finché il nemico c'è (tessitura di Thach) | G2 |
| `attacca` | `gruppi` gruppi, `stile` passata o duello o coda, `insieme?` tenaglia o successione, `tesse?` si_no | quando i gruppi non hanno più nessuno vivo. passata = scende, spara, risale; duello = combatte girando; coda = resta dietro a uno solo. «insieme» = prima di attaccare il gruppo prende posto sopra il bersaglio (tenaglia: dai due lati, tutti a un segnale; successione: in fila dall'alto, uno ogni 4 secondi), poi ognuno combatte il suo. Misurato: rende ai Wildcat che partono più in alto, agli Zero fa male: capitolo 13. «tesse»: vedi scorta | G2 |
| `fuggi` | `da` gruppo, `verso` luogo | mai: scappa a zig zag, senza mai uscire dall'area | G2 |
| `bombarda` | `bersagli` bersagli, `aerei_per_bersaglio` numero, `separa_a_m` numero, `errore_m` numero, `quota_m?` numero, `corte_m?` numero, `uscita` punto | allo sgancio, poi va all'uscita. In quota e in formazione, alla quota della partenza oppure a «quota_m» (dal formato 9): serve a chi prima è sceso; con «corte_m» (dal formato 12) tutta la rosa cade prima del bersaglio di tanti metri: serve quando la storia dice che non fu colpita nessuna nave; a quella distanza le sezioni si dividono, i primi aerei sul primo bersaglio e così via | G2 |
| `picchiata` | `bersagli` bersagli, `aerei_per_bersaglio` numero, `separa_a_m` numero, `sgancio_quota_m` numero, `intervallo_s` numero, `errore_m` numero, `uscita` punto | allo sgancio, poi va all'uscita rasente al mare. Le sezioni attaccano insieme, dentro la sezione uno ogni «intervallo_s» | G2 |
| `rientra` | `verso` luogo | quando è fuori vista e viene tolto; non attacca più | G2 |
| `silura` | `bersagli` bersagli, `aerei_per_bersaglio` numero, `separa_a_m` numero, `uscita` punto | allo sgancio, poi va all'uscita rasente al mare. Scende a pelo d'acqua prima di separarsi | op3-m2 |
| `guida` | `chi` gruppo, `punti` rotta, `davanti_m` numero | mai: fa strada lungo i punti, sempre davanti a chi lo segue; se quello resta indietro rallenta e gira, senza mai lasciarlo | op3-m2 |
| `naviga` | `schiva_m` numero, `rotta?` numero | mai. Solo per le navi: tiene rotta e nodi (con «rotta» ne prende una nuova, e ci arriva con il suo timone: dal formato 6); se un silurante, un picchiatore o un siluro nemico arriva sotto quella distanza vira più stretto che può per offrirgli la prua o la poppa, poi torna in rotta. 0 = non schiva | op3-m2 |
| `mitraglia` | `bersagli` bersagli, `rotta` numero, `giro` destra o sinistra, `quota_m` numero, `ogni_s` numero | mai. In fila indiana, uno per volta: una raffica sul primo bersaglio ancora in piedi, volando su quella rotta a quella quota sul terreno, poi il giro del campo sempre dalla stessa parte e si ricomincia; «ogni_s» è quanto ci mette un aereo a fare il giro. Non attacca gli aerei: chi viene inseguito stringe la virata, sempre dalla parte del giro | op1-m1 |
| `atterra` | `pista` ponte_o_pista, `punti` rotta, `posto` posto | quando è fermo al suo posto. Per un aereo solo: segue i punti alla sua velocità, dall'ultimo scende dritto sull'asse della pista (o del ponte), mette fuori il carrello a due chilometri, posa le ruote e rulla fino al «posto»: metri oltre il centro della pista nel verso in cui atterra, metri a destra. Nel finale non schiva nessuno: è il momento in cui va coperto. Quando tocca c'è l'evento TOCCO con «chi» il gruppo | op5-m2 |
| `pattuglia` | `centro` luogo, `raggio_m` numero, `ingaggia_m` numero | mai: gira in tondo e attacca chi entra in quella distanza | op3-m2 |

<!-- fine:compiti -->

## 8. Sequenza d'apertura

Sta in `filmati/<id>.json`, nel formato di `regia/filmato.gd`: inquadrature sulla partita vera, con gli aerei che volano davvero. **È il primo quarto di minuto della missione**, non un filmato a parte. Perciò:

- dura al massimo 15 secondi, scritti anche in `apertura_s`; in quel tempo l'aereo del giocatore lo guida l'autopilota. Un tocco la salta e dà subito i comandi. L'autopilota passa da `SorgenteComandi` come il giocatore, così il replay resta uguale;
- la radio la dicono gli `inneschi`, non il filmato: chi salta le immagini sente comunque l'avviso;
- niente rallentatore: sposterebbe le voci dalle immagini;
- ogni inquadratura ha la sua versione per il telefono in piedi;
- l'ultima ha `"arrivo": "gioco"`: scivola da sola nella vera camera di gioco, su ogni schermo, e il giocatore prende i comandi senza stacco. Non serve scrivere `a`;
- `comandi_fermi` vero: finché dura, i comandi del giocatore non contano.

I soggetti sono quelli di `Partita.cerca`, contati nell'ordine in cui la missione li mette in volo: `gregario_1` è il primo aereo amico, `nemico_1` il primo nemico, `nave_1` la prima di `navi`. Il controllo calcola se il soggetto sta nel quadro, su tre forme di schermo, tenendo conto di dove saranno arrivati in quel secondo aerei e navi. **Nessuno l'ha ancora vista girare**: si rifinisce guardandola, quando ci sono modelli e `Battaglia`.

La corsa sulla pista non c'è (dal ponte di una portaerei sì: capitolo 12): gli aerei cominciano già in volo. `op1-m1` comincia nel punto più vicino possibile, con le ruote appena staccate dall'erba, a 48 m/s: la missione è prendere velocità prima di combattere. Le camere stanno sopra il terreno, e il controllo lo verifica con `suolo_m`.

## 9. Strumenti rotti

L'azione `strumenti` spegne o riaccende bussola, mappa, velocità, quota o radio, in cabina e sull'HUD: un evento `STRUMENTO` per ognuno, `nome` lo strumento, `forza` 0 spento e 1 acceso. È solo ciò che si vede: l'aereo vola uguale. `radio` spenta vuol dire fruscio, e gli inneschi `radio` non si sentono. Spenta la bussola, il giocatore si orienta con quello che c'è fuori (il sole, il fumo, un compagno), quindi la missione deve dirglielo a voce: la condizione `punta` dice se il muso è verso un luogo e di quanto sbaglia, a destra o a sinistra.

## 10. La prova a secco

`prova-a-secco.mjs` muove gruppi e navi lungo le rotte, fa correre siluri e bombe, finge i duelli e fa giocare alcuni giocatori finti. Come gioca ognuno sta in `godot/strumenti/campagna/copioni/<id>.mjs`, uno per missione: chi sgancia da troppo lontano, chi viene abbattuto, chi perde il compagno. Ogni obiettivo deve riuscire almeno a uno di loro, e se il copione elenca `risposte`, a ogni domanda fatta alla radio deve rispondere una voce sola. Con `attesi` il copione dice quale obiettivo deve riuscire e quale fallire a un certo giocatore finto: è il modo di provare che il gesto della missione conta davvero. Un obiettivo non può riuscire meno di 3 secondi dopo essere comparso: se chiede una cosa che si può aver già fatta, si contano solo le volte dopo che è stato chiesto (op2-m3, innesco `di_nuovo`). Con `tacciono` dice quali inneschi non devono scattare a un certo giocatore: così la radio non chiede di tornare a chi è già tornato. `dietro` dice a quali gruppi un giocatore finto si mette in coda, `a_segno` quante bombe colpiscono se arrivano in tanti aerei, `feriti` chi è già danneggiato. Il passo `ali` batte le ali quante volte dice `volte`; `accanto` in un passo `vai` vuol dire volare con quel gruppo, tanti metri avanti e a destra (vale solo nel motore vero: a secco ci si va dritti). A chi non fa niente non riesce nessun obiettivo. Dice che la storia sta in piedi, che ogni battuta prima o poi si sente, che la radio non si accavalla e non tace troppo, che si vince e si perde quando si deve. **Non** dice se è divertente né se un duello dura così. Va rifatta in volo, su iPhone, appena c'è la `Battaglia`.

`gioca_vero.tscn` gioca la stessa missione nel motore vero, senza grafica, in due modi.

- **Con il copione della prova a secco**, così i due racconti si confrontano: `node godot/strumenti/campagna/piani.mjs > /tmp/piani.json`, poi `godot --headless --path godot res://prove/campagna/gioca_vero.tscn -- --missione=op1-m2 --copione=medio --piani=/tmp/piani.json --radio`. `PilotaCopione` esegue i passi del copione con i comandi, le armi e le bombe veri e alla fine il programma scrive che cosa è scattato in più o in meno rispetto alla prova a secco, di quanto le bombe hanno mancato e i silenzi. `--cambia=tbd:tbf,p40:f4f` mette un aereo al posto di uno che il motore non ha ancora; `--ogni=10` dice dove sta ciascuno ogni dieci secondi. Un pilota finto è più goffo di una persona: conta che la storia vada come deve, non quante stelle prende.
- **Con un pilota che va da chi chiama alla radio**: `--missione=op3-m1 --bravura=0.6 --seme=1 --ascolta=salva_tre:zero_b,difendi:kate,difendi:val --radio` (`ascolta`: obiettivo e gruppo da cacciare, in ordine).

Dice anche chi cade e di che cosa e le battute rimaste mute perché chi doveva dirle è già caduto. Vale solo per le missioni di un formato che la `Battaglia` sa già giocare. Nel motore vero gli aerei virano larghi e tutto dura un po' di più: le battute che servono solo lì, per riempire un'attesa che a secco non c'è, si elencano nel copione sotto `solo_vero`.

## 11. Aggiungere una missione

1. Parti dalla missione giocabile più simile (una riga per missione: aggiungi la tua in fondo alla sua operazione). Servono quattro file con il nuovo id: `missioni/`, `testi/` e `filmati/` `<id>.json`, e `copioni/<id>.mjs`; i testi di titolo, briefing, obiettivo e debriefing devono essere quelli di `campagna.json`.
   - `op1-g1` per la scorta, per una missione senza radio (solo pensieri e gesti: battere le ali, i compagni che rispondono) e per un inseguitore messo dietro a un compagno
   - `op1-m1` per la partenza da terra, i nemici che mitragliano e la contraerea amica
   - `op1-m2` per le navi mitragliate e per un compagno ferito da portare a casa
   - `op1-m3` per le bombe su bersagli a terra scelti dal giocatore e per il mitragliere che colpisce solo se si vola dritto
   - `op1-m4` per i bombardieri in quota contro una flotta amica, per chi insegue e deve tornare indietro e per il cannone di coda
   - `op1-s1` per la ricognizione, il volo radente e il carrello come segno di riconoscimento
   - `op1-s2` per ciò che si indica volandoci sopra senza sparare, per il falso allarme e per due pericoli nello stesso momento
   - `op2-m1` per tre luoghi in una missione sola, uniti dal taglio in nero (`salto`), per la partenza da un ponte che beccheggia e per un nemico che ci crede dei suoi finché non gli si va addosso
   - `op2-s1` per la ricognizione in cui si contano le navi una per una, e per il messaggio lasciato cadere sul ponte
   - `op2-s2` per il contatto da riconoscere prima di sparare, con il compagno che spara da solo se si esita
   - `op2-m2` per tornare a guardare che cosa è stato colpito davvero: ciò che si riferisce decide quanti compagni attaccano
   - `op2-m3` per la picchiata su una nave che vira, anticipandola, e per i siluranti amici da difendere con le bombe ormai finite
   - `op2-m4` per aspettare i siluranti dove devono rallentare invece di inseguirli, e per una nave che si salva solo se il giocatore copre il suo lato
   - `op2-g1` per una nave che si perde comunque: si vince obbedendo all'ordine di andarsene, e i compagni si portano via battendo le ali
   - `op2-g2` per la scorta agli aerosiluranti: chi attacca lascia la preda e insegue il giocatore appena lo tocca, e chi resta a duellare perde chi doveva proteggere
   - `op3-m1` per il combattimento aereo
   - `op3-m2` per navi, siluri e strumenti rotti
   - `op3-m3` per bombe in picchiata
   - `op3-m4` per una portaerei da difendere: bombardieri in picchiata, poi siluranti da due lati
   - `op3-g2` per una difesa senza guida, dove sono le nuvole nere dei cannoni amici a dire da che parte arriva il nemico, e per un finale che non si può evitare
   - `op3-g1` per fermare chi scende dall'alto mettendosi sulla sua strada, senza doverlo abbattere, e per la riga bianca del carburante (`perde`) che dice chi proteggere
   - `op1-g2` per un capo da imitare: una formazione che scende in planata, sparisce in una nuvola, esce da un piovasco e sgancia, e il giocatore fa ogni cosa insieme a lui
   - `op3-s1` per la ricognizione da un aereo disarmato: contare le navi tenendole nel mirino, le nuvole come riparo, la rotta di casa come segnale per trasmettere
   - `op3-s2` per una cosa da riconoscere da lontano (posto scelto dove non ci sono nuvole e `ambiente.fumi` dietro la nave: il fumo di una nave colpita, da 5 km, non si vede), per la contraerea che tace mentre i compagni la mitragliano, per una seconda strada a chi ha finito le bombe e per smettere di sparare quando la nave si ferma (gli inneschi «conta_…»)
   - `op4-m3` per appontare: la voce che legge le palette (`sentiero`), la nave chiusa e quella aperta, gli aerei parcheggiati, il secondo tentativo, e per due parti della stessa missione unite da un taglio in nero
   - `op5-m1` per chi piomba alle spalle: un gruppo che entra accanto a dove si è in quel momento, la fuga dritta come gesto, un compagno da liberare cadendo dall'alto, l'arrivo dei nostri che chiude la caccia
   - `op5-m3` per le bombe che rimbalzano sull'acqua, per far tacere la contraerea a mitragliate prima di sganciare, per una nave colpita che ne sperona un'altra, e per una seconda strada a chi ha finito le bombe (la nave carica di benzina, con `esplode`)
   - `op7-s2` per un bersaglio da riconoscere al buio: l'isolotto è un `bersaglio` di tipo `fumogeno` messo su una secca vera della mappa e segnato come le navi, un'eco per volta (due insieme si tradiscono: il segno piccolo di una nave ha la forma di una barca); il segno si spegne quando la bomba parte e torna dopo 9 secondi, così sul telefono non se ne sganciano due sulla stessa nave, con la minimappa spenta perché mostrerebbe solo le navi e rispenta dopo ogni `ripresa`; le navi ferme stanno in asse con chi arriva, perché di traverso una bomba sganciata in piano le scavalca
   - `op7-m2` per una caccia di notte senza segni: i gruppi `visto_come: niente` si svelano con `osservato` (il gioco disegna da sé le fiammelle degli scarichi), un indizio `segna` con `nascosto` arriva solo a chi tarda, le luci galleggianti sono bersagli `fumogeno` accesi da `colpisci`, e alla fine due aerei `ignoto` dietro un compagno: uno è amico e si distingue guardandolo da vicino. Una difesa si perde quando tutti hanno lanciato (`SGANCIO` del gruppo intero), non quando la nave è già stata presa: l'attesa del siluro in corsa dura quasi un minuto
   - `op7-s1` per una foto dal fianco: `punta` con `lato` e due soglie (`oltre_gradi`, `entro_gradi`) vuole l'isola fuori dal finestrino e non davanti al muso, quattro punti in fila attorno a un posto, un consiglio per ogni sbaglio (muso addosso, lato sbagliato, troppo basso), e una quinta foto facoltativa che nasce dopo la ripresa, da vicino, mentre entrano i caccia alle spalle
2. Scrivi i gruppi e le rotte, poi gli inneschi, poi la sequenza d'apertura, poi come giocano i giocatori finti.
3. `node godot/strumenti/campagna/prova-a-secco.mjs <id> --racconta` finché tempi e radio tornano, poi `controlla-campagna.mjs` e `genera-schede.mjs`.
4. Se serve una condizione nuova si aggiunge in `formato.json`, d'accordo con il motore: mai un caso speciale nel codice di una missione.
5. **Nel motore vero.** Il copione del pilota di prova sta in `godot/prove/campagna/piloti/<id>.json` (come si scrive: in testa a `prove/nucleo/pilota_missione.gd`; senza file gioca chi attacca ciò che trova). `godot/strumenti/campagna/semi.sh <id>` la gioca su otto semi: **è pronta quando a bravura 0,5 si vince almeno 6 volte su 8 e volando dritto e basta mai.** Per vedere che cosa succede: `racconta.tscn -- --missione=<id> --bravura=0.5 --seme=1`. Chi resta fuori dall'area più di un minuto ha abbandonato: punti, partenze e ritorno stanno dentro il raggio.
6. **La prova che resta.** Un metodo per missione in `godot/prove/campagna/prova_op<N>.gd`, che estende `res://prove/nucleo/base_giocate.gd`: `_si_vince_e_si_perde(&"<id>")`, più ciò che conta in quella missione. Ogni operazione ha il suo file, così due persone non si pestano i piedi.
7. **Che cosa le manca per entrare nel menu** lo stampa `prova_ambiente` (mappa, aerei, navi, bersagli senza modello); un mezzo che somiglia a uno che manca si mette in `ripiego_modelli`. Le voci si registrano dopo: una missione senza nessuna voce non fa fallire le prove, una con le voci a metà sì. Chi parla alla radio deve avere un nome per i sottotitoli: se non è uno di quelli di sempre (`radio.nomi` in `audio/suoni.json`) o lì si chiama in un altro modo, si scrive nei testi della missione, fra le `voci`: `"nome": { en, it, es, fr, de, ja, pt }`. Una battuta che chi sta a bordo dice alla radio e non all'interfono ha `"via_radio": true`. Così una missione nuova non tocca nessun file in comune con le altre.

**Siluri nemici.** A secco un siluro lanciato da un gruppo nemico va a segno solo se il copione lo dice in `a_segno: { gruppo: n => quanti }` (senza, nessuno), e vale tre bombe come nel motore. Nel motore vero la nave offre la poppa al primo gruppo che lancia (`schiva_m` da 600 a 900; sopra i 1.300 non la prende nessuno): il secondo gruppo, se arriva da un altro lato 15-30 secondi dopo, la prende di fianco quasi con tutti. È quello che il giocatore deve fermare. I siluri mancati corrono ancora un minuto: non si aspetta che finiscano, basta un innesco «hanno lanciato tutti» e 56 secondi. Se una bomba deve cadere prima che la missione vada avanti, dalla distanza di picchiata allo scoppio passano 35-40 secondi. Per provare numeri diversi senza toccare la missione: `gioca_vero.tscn -- --missione=<id> --pilota --bravura=0.5 --metti="navi/yorktown/compito/schiva_m~900"`. Il Mk 13 americano è più lento del Tipo 91 (17 metri al secondo contro 21,6): la nave deve cominciare a virare prima, `schiva_m` 1.600, se no il secondo gruppo la trova ancora di prua e non la prende nessuno.

**Mitraglieri.** Chi sta fermo in coda a un bombardiere o a un silurante viene preso, e uno Zero regge pochissimo. Conta l'`esperienza` del gruppo (`novellino` sbaglia il doppio di `asso`) e quanto in fretta si attraversa. Se la missione mette il giocatore contro mitraglieri veri, glielo dice la radio e il copione del pilota di prova usa `fianco`; dietro ad aerei lenti e rasenti al mare il pilota di prova riesce solo con `caccia`. I mitraglieri del giocatore sparano da soli a ogni nemico entro 480 metri, ma non a chi ha `visto_come`: finché nessuno lo riconosce aspettano.

**Nuvole nere che indicano.** Una batteria di `contraerea` su una nave amica con `efficacia: 0`, arma `cannone_navale_127` e portata 9.000 spara verso il nemico lontano senza fargli niente: è il segnale di `op3-g2`. La radio lo spiega la prima volta, poi basta guardare.

**Serbatoi bucati.** `perde` (formato 8) buca un serbatoio d'ala a tutto il gruppo: dietro all'aereo esce una riga bianca sottile che si vede da lontano, e il carburante scende di `al_secondo` (frazione del pieno: 0,0015 vuol dire undici minuti). Chi è in `proteggi` perde ma non resta mai a secco; finita la protezione sì. Serve a dire al giocatore quale aereo conta senza scriverlo sullo schermo, come in `op3-g1`.

**Chi arriva alle spalle.** Un gruppo in attesa comincia alla sua `pos` (o accanto a dove era un altro gruppo **alla partenza della missione**): dopo tre minuti di volo il giocatore può essere a dieci chilometri da lì. Dal formato 11 `entra` può avere `accanto: { "a": "giocatore", "scarto": [-1300, 250, 500] }`: tutto il gruppo comincia tanti metri avanti, a destra e in su rispetto alla rotta di adesso di quell'aereo, e sulla stessa rotta. Il punto deve restare fuori vista: rispetto al giocatore almeno 400 metri dietro o 3500 davanti, e il controllo lo pretende. La sua `pos` resta come riserva, se quell'aereo non c'è più. A secco due campi dei passi del copione servono a queste fughe: `semina` (i gruppi lasciati indietro, che da lì volano a poco più di metà della velocità di chi scappa) e `alle_spalle` (il gruppo che gli sta in coda: fa scattare `inseguito` con `chi` giocatore).

**Bombe che rimbalzano.** Dal formato 13 c'è il carico `bombe_500_rit_x4`: quattro bombe da 500 libbre con la spoletta ritardata (tre secondi nel gioco, cinque quelle vere), una per tocco. Lasciate in piano sotto i 75 metri toccano l'acqua, saltano in avanti fino a quattro volte e finiscono nel fianco della nave; lasciate più in alto o in discesa affondano dove cadono. Ogni volta che una bomba tocca parte un evento `RIMBALZO` con `da` chi l'ha lanciata, `chi` la nave e `nome`: `mare` (un salto sull'acqua), `nave` (entrata nel fianco dopo almeno un salto), `diretta` (entrata nel fianco senza toccare l'acqua). Chi arriva rimbalzando vale due bombe, chi arriva diretto una: una nave con `resiste` 2 affonda con un rimbalzo, con 3 o 4 ne vuole due. Il mirino di caduta mostra i salti. A secco lo stesso gesto è `{ sgancia: 'oigawa', cosa: 'rimbalzo', entro_m: 330, quota: 40 }` (oppure `cosa: 'diretta'`), con `a_segno: 0` per chi lascia troppo presto. Il pilota di prova ha il passo `rimbalza`: `su` è l'elenco delle navi in ordine, `armi`: vero continua a passare e a mitragliare anche senza bombe.

**Bombe col paracadutino.** Dal formato 19 c'è il carico `parafrag_x35`: trentacinque bombe a frammentazione da 23 libbre, ognuna con il suo paracadutino. Un tocco ne lascia nove in fila, una ogni 21 metri di volo; il quarto tocco finisce la stiva. La calotta le ferma quasi subito: toccano terra un'ottantina di metri più avanti di dove sono partite, dopo due o tre secondi, quando chi le ha lasciate è già lontano. Perciò si può volare a trenta metri. Una bomba prende ciò che ha entro 16 metri (o entro il `raggio_m` del bersaglio, se è più piccolo): per far cadere una fila di aerei parcheggiati bisogna volare lungo la fila, di traverso se ne prende uno. Il vento le sposta, e più si vola alti più le sposta. Il mirino di caduta mostra dove cadono la prima (il cerchietto) e le altre (i puntini). I compagni con questo carico e il compito `bombarda` (con `quota_m` bassa: per loro si può scendere fino a 20 metri) lasciano tutta la stiva in una fila sola, lungo la strada che fanno: vanno messi in asse. Finché manca il modello la missione scrive `"ripiego_modelli": { "parafrag": "bomba_100" }`; la calotta è quella dei piloti. A secco: `{ fai: 'sgancia', su: ['a1', 'a2', 'a3', 'a4'], cosa: 'fila', entro_m: 90, quota: 35 }`, dove `su` è la fila di bersagli e `a_segno` quanti ne cadono.

**Una nave che ne sperona un'altra.** Nel motore le navi non si urtano da sole. In `op5-m3` il cacciatorpediniere colpito riceve `naviga` con una `rotta` che taglia quella del mercantile; un innesco `distanza` fra i due, sotto gli 85 metri, dà il colpo (`colpisci`) e li ferma (`nodi` 0). La rotta va calcolata sui tempi di virata veri, che sono lunghi, e poi guardata nel motore: due navi che si passano a cento metri senza toccarsi non raccontano niente.

**Volare con un capo.** Un gruppo amico con `rotta` e `accanto` al giocatore regola il passo sul suo e tiene la distanza di partenza. Con `discesa` (formato 9) scende più ripido dei 12 metri ogni 100 di sempre: 0,3 è una planata a motori al minimo. Chi bombarda dopo essere sceso dichiara `quota_m`, se no torna alla quota di partenza. In cabina non c'è un mirino di puntamento: il segnale per sganciare è lo sgancio del capo (evento `SGANCIO`), e la bomba del giocatore si corregge da sola di qualche decina di metri. Il copione del pilota di prova ha due passi fatti apposta: `posto` (sta al suo posto vicino a un gruppo) e `livella` (bombe in piano, una per bersaglio). Una nuvola sulla strada si mette con `ambiente.rovesci` (tende di pioggia sotto la nuvola grossa più vicina a quel punto): poi si controlla nel motore vero che la rotta ci passi dentro, perché a secco le nuvole non ci sono.

## 12. Portaerei

Dal **formato 6**. Il ponte di volo di una nave di classe `portaerei` è un suolo che si muove con lei: ci si sta fermi, si corre, si frena, ci si stacca, ci si posa. Una pista della mappa funziona allo stesso modo, ma senza cavi. Lo provano `prove/nucleo/prova_ponte.gd` e il suo pilota finto.

**Partire.** Il giocatore o un gruppo cominciano sul ponte con `"sul_ponte": { "nave": "hornet", "posto": 0 }` al posto di `pos` e `rotta`:

```json
"giocatore": { "tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "carico": "bomba_1000", "sul_ponte": { "nave": "hornet", "posto": 0 } }
{ "id": "rossi", "tipo": "sbd", "quanti": 5, "velocita": 75, "sul_ponte": { "nave": "hornet", "posto": 1 }, "compito": { … } }
```

- I posti sono sette, da 0 (il primo a partire) a 6 (a poppa), 14 metri l'uno dall'altro; un gruppo occupa quello scritto e i successivi. Il controllo rifiuta due aerei nello stesso posto.
- Dal formato 8 `"lato": -5` in `sul_ponte` sposta la fila di tanti metri a dritta (o a sinistra, col meno): serve a chi ha le ali larghe. L'isola comincia a 6 metri dalla mezzeria e l'ala di un B-25 arriva a 10,3. Al massimo 6.
- Dal **formato 10** `"fermi": true` lascia il gruppo parcheggiato: la nave se lo porta dietro, nessuno parte e nessun `compito` comincia. Solo per loro i posti continuano verso prua, da -1 a -9 (il -9 è a 42 metri dalla prua). Sono ostacoli veri: chi li prende correndo è perduto, chi manca i cavi ha circa ottanta metri per staccarsi e passarci sopra. Le ali dell'SBD non si piegano: due aerei affiancati allo stesso posto si toccano, quindi si sfalsano (`op4-m3`: posti da -9 a -7 con `lato` -4, -6 e -5 con `lato` 4).
- Dal **formato 14** `"sul_ponte": { "nave": "manila_bay", "catapulta": true }`, senza `posto`: un aereo solo comincia agganciato alla catapulta di prua. Resta fermo finché non dà motore; dopo 1,2 secondi a tutto motore parte da solo, 22 metri fino a 36 m/s rispetto alla nave, e il muso non si comanda finché non lascia il ponte. Serve a chi di corsa non ce la farebbe: un P-47 da una portaerei di scorta a 15 nodi. Esce un po' sotto la velocità di volo e affonda di qualche metro prima di salire. Un compagno `in_attesa` può entrare sulla catapulta quando chi c'era è già lontano. L'evento resta `DECOLLO` `ponte`.
- Davanti al posto 0 ci sono 145 metri. A pieno carico, con la nave a 25 nodi, un F4F ne usa circa 100, SBD e TBF tra 134 e 139: **la nave deve correre**. Ferma, un TBF dal posto 0 finisce in mare.
- I gruppi del computer partono uno alla volta, circa uno ogni 10 secondi, poi vanno dritti e piano sulla rotta della nave finché sono in formazione: cinque SBD dietro al giocatore sono riuniti dopo un minuto e tre quarti. Solo allora cominciano il loro `compito`; una seconda azione `compito` nel frattempo vale da quel momento. Il giocatore parte quando vuole, ma chi sta dietro aspetta lui.
- `velocita` è quella di crociera dopo la riunione. Per il giocatore non serve.
- Chi esce dalla prua troppo piano scende verso l'acqua: o prende velocità in tempo, o ci finisce dentro.

**Tornare.** Il gancio scende insieme al carrello: nessun comando nuovo. Si scende a 3,5 gradi dietro la poppa, col `freno`, e si tocca senza richiamare. Gli eventi, che la condizione `evento` conta (`chi` l'aereo, `da` la nave):

| Evento | `nome` | `forza` |
|---|---|---|
| `DECOLLO` | `ponte` o `pista` | velocità nell'aria, m/s |
| `TOCCO` | `ponte` o `pista`: le ruote hanno toccato | velocità di discesa, m/s |
| `TOCCO` | `mancato`: nessun cavo preso, si ridà motore e si rifà il giro | 0 |
| `AGGANCIO` | `ponte` | numero del cavo, 1 = il primo da poppa |

- «Appontato» è `a_terra` con `dove` la nave, oppure `evento` `AGGANCIO` con `da` la nave. «Al primo tentativo» è `non` `evento` `TOCCO` `mancato` almeno 1.
- L'azione `ponte` chiude una nave: nessun cavo ferma nessuno. Chi è già a bordo può ancora partire.
- La condizione `sentiero` è la voce dell'ufficiale di segnalazione, una per errore. Soglie: alto 12 m, basso 8 m, di lato 14 m, lento 10% sotto la velocità col freno, veloce 20% sopra (la velocità conta solo sotto i 900 m); `buono` è entro 5 m dalla linea senza altri errori. Fra buono e troppo non è vero niente. Esempio: `{ "tipo": "sentiero", "chi": "giocatore", "nave": "enterprise", "errore": "alto", "da_m": 1200, "a_m": 200, "secondi": 1.5 }`.
- Oltre 6 m/s di discesa il tocco rovina le ali, oltre 10 è uno schianto; anche di traverso (oltre 37 gradi), con un'ala giù di 20 gradi, con le ruote su o contro la poppa.

**Sulla pista.** Dalla prima missione che scende a riarmare (`op4-m4`): `sentiero` accetta in `nave` anche una pista della mappa (`henderson`) e vale dal capo da cui parte la sua direzione; `a_terra` con `dove` la pista vuol dire fermo entro 500 metri dal suo centro. Per ripartire si aspetta `evento` `DECOLLO`. Una sosta a terra regge circa 25 secondi se qualcuno parla ogni sette, poi chi gioca vuole ripartire.

- Giocatori finti (`copioni/<id>.mjs`): `{ fai: 'atterra', su: 'henderson', velocita: 55 }`, poi `{ fai: 'fermo', velocita: 0, finche: … }`, poi `{ fai: 'parti' }`.
- Pilota di prova (`piloti/<id>.json`): `{"fai": "atterra", "su": "henderson"}` o una portaerei, `{"fai": "parti"}`, e per i siluri `{"fai": "silura", "su": ["brisbane"]}`.

**Che cosa manca.** I compagni del computer partono ma non appontano: per loro il ritorno è `rientra`. La catapulta c'è solo dal formato 14: nel 1942 i Dauntless partivano di corsa [DA VERIFICARE per Hornet ed Enterprise nel 1942]. Cavi e isola sono misurati solo sulla classe Yorktown; per Lexington e portaerei giapponesi valgono i quattro cavi del gioco web [DA VERIFICARE]. La prova a secco conosce l'atterraggio (`a_terra`) ma non il `sentiero`, che è sempre falso: i suoi inneschi vanno in `solo_vero`.

**A secco.** Il giocatore finto ha il passo `apponta` (`nave`, `errori: [[da_m, a_m, 'alto'], …]` = che cosa gli dicono le palette e dove, `manca` = quante volte tocca senza cavo, `ruote_a_m` = quando si ricorda del carrello): fa scattare `sentiero`, `a_terra`, `TOCCO` e `AGGANCIO`. Nel motore vero il copione del pilota di prova usa `atterra` con `su` la portaerei.

### Chi atterra da solo (formato 22)

Il compito `atterra` porta giù un aereo della simulazione su una pista della mappa, senza nessuno ai comandi: `{ "tipo": "atterra", "pista": "wau", "punti": [[2524, 400, -1659]], "posto": [330, 0] }`.

- `punti`: la strada fino al finale. L'ultimo sta sull'asse della pista, almeno 1.200 metri fuori dal capo da cui si arriva: è il verso d'atterraggio. `posto`: dove si ferma, metri lungo la pista dal centro e metri di lato; aerei che scendono uno dopo l'altro vogliono posti diversi.
- Un aereo per gruppo. Il tocco è l'evento `TOCCO` con `chi` quel gruppo; in una missione d'aria non serve altro (la condizione «a_terra» vuole il giocatore che scende). Nella prova a secco il finale conta lento, a 0,72 volte la velocità del gruppo.
- La pista può salire: `pendenza` in `dati/mappe/<id>.json` sono i metri che si salgono per ogni metro nel senso di `direzione` (Wau: 0,085, in salita verso sud-ovest). In salita ci si ferma prima.
- Un aereo nuovo che deve toccare terra vuole la sua riga in `Rullaggio.TERRA` (quanto stanno sotto le ruote, assetto da fermo): la misura e la pretende `prove/modelli/prova_aerei.gd`. Senza, il C-47 affondava nella pista fino ai motori.
- Chi va scortato fino a terra non si difende: chi lo attacca lo abbatte l'innesco (`abbatti`, dopo tanti secondi da quando gli è addosso), così il tempo che chi gioca ha per arrivare è scritto nella missione e non dipende dalla mira di nessuno.

## 13. Combattere in squadra

Due campi facoltativi dei compiti. Se mancano non cambia niente. Li prova `prove/nucleo/prova_insieme.gd`.

**`insieme`** (in `attacca`): il gruppo si avvicina in formazione, da 4,5 km prende posto sopra il bersaglio più vicino, attacca, poi ognuno combatte il suo. Si rinuncia subito se si parte a meno di 900 m, se qualcuno viene colpito o se arriva un nemico in coda. Misura, 4 contro 4, chi usa il piano è veterano e parte 500 m più in alto, gli altri sono normali; ogni riga 48 battaglie da 3 minuti, `successione` 24:

| Aerei persi : abbattuti | senza | `tenaglia` | `successione` |
|---|---|---|---|
| Wildcat in quota contro Zero | 89 : 26 | 61 : 81 | 3 : 92 |
| Zero in quota contro Wildcat | 13 : 160 | 65 : 132 | 37 : 45 |

- Va dato ai Wildcat che partono più in alto. **Agli Zero fa male.** Hellcat, Corsair e P-38, che picchiano ancora meglio, non sono stati misurati [DA VERIFICARE].
- `successione` è fortissima, e il merito non sembra della fila: nella battaglia seguita passo per passo il piano si era già sciolto prima dei passaggi. Il gruppo non aveva buttato via la quota all'incontro, e gli Zero del computer gli salivano incontro fino a restare quasi fermi (circa 50 m/s). È un punto debole loro, che può sfruttare anche il giocatore. Finché non è corretto, `successione` rende una missione molto più facile o più difficile: va riprovata con `semi.sh`.
- Contro chi non si accorge di niente i piani non servono: l'agguato semplice abbatte già tutti (24 su 24).
- L'esca è stata provata e tolta: 115 persi e 43 abbattuti in 48 battaglie, contro 54 e 87 senza piano.

**`tesse`** (in `rotta`, `scorta`, `attacca`): chi si trova un nemico in coda non rompe la formazione, incrocia la rotta col compagno e spara a chi insegue lui: la tessitura di Thach dei Wildcat a Midway. Smette 8 secondi dopo che i nemici sono lontani. Misura, 4 Wildcat veterani sorpresi da dietro da 4 Zero, 12 battaglie da 3 minuti:

| | persi | abbattuti |
|---|---|---|
| ognuno per sé, si combatte | 20 | 18 |
| `tesse` | 20 | 33 |
| compito `rotta` senza `tesse`: si scappa in picchiata | 2 | 3 |

Serve quindi a chi **deve restare** (una scorta, la difesa di una nave), non a chi può andarsene: fuggire in picchiata salva più aerei. Dodici battaglie sono poche: sono indicazioni, non promesse.

**Quota delle pattuglie**: `pattuglia` gira alla quota del suo `centro` quando è un punto almeno 300 m sopra il terreno; se è una nave, un gruppo o un punto a terra resta alla quota di partenza.

## 14. Aperto

- **Bersagli a terra**: posizioni verosimili ma non storiche. Vanno controllati sulla mappa di Midway quando c'è, perché cadano sulla terra. [DA VERIFICARE]
- **Fusi orari**: a Wake nel dicembre 1941 l'orologio stava forse a +11, con il sole sorto da poco alle 7; per la Kaga il luogo è approssimato. [DA VERIFICARE]
- **Vento del 4 giugno** a Midway: non trovato nelle fonti, qui vale zero. [DA VERIFICARE]
- **Mappa di Luzon**: serve a `op1-g1`. Basta la pianura intorno a Clark a circa 150 metri, il monte Arayat a sud-est, le montagne di Zambales a ovest e la costa di Lingayen in fondo a nord. La direzione delle piste nel 1941 va cercata. [DA VERIFICARE]
- **Mappa di Oahu**: serve a `op1-m1`. Bastano l'altopiano di Wheeler a 255 metri che scende verso Ewa, i due rilievi ai lati, Pearl Harbor con il fumo, la spiaggia di Barbers Point. Le posizioni di hangar e parcheggi vanno ritoccate sulla mappa vera. [DA VERIFICARE]
- **Mappa di Wake**: serve a `op1-m2`. Un atollo a V aperto verso nord-ovest, lungo circa 7 chilometri, alto al massimo 6 metri; la pista è lo zero, la spiaggia sud è sassosa. La posizione delle punte e della spiaggia va ritoccata sulla mappa vera. [DA VERIFICARE]
- **Mappa di Roi**: serve a `op1-m3`. Zero = la pista, 9,3969 N 167,4708 E. Roi misura 1.140 per 1.070 metri, Namur 810 per 730 e sta subito a est, unita da una striscia di sabbia; tutte e due piatte, Roi spoglia, Namur coperta di palme. Verso sud-ovest e verso sud-est la barriera continua con isolotti piccoli: ne serve uno a circa 3,7 chilometri a sud-ovest (il punto `isolotto`), perché è quello che il capo scambia per Roi. **La cosa che conta**: da 4.000 metri le isole devono somigliarsi tutte, e Roi si deve riconoscere solo per le righe chiare e dritte delle tre piste. La foschia resta azzurra, non bianca. [DA VERIFICARE]
- **Il sole di Roi**: in `op1-m3` la radio dice «dritto nel sole», e il motore misura il muso verso il punto `sole`, a 108 gradi, dove il sole sorgeva davvero quel giorno. Se il cielo disegna il sole da un'altra parte la missione chiede una cosa sbagliata: qui serve l'azimut vero, non quello della tavola di giugno.
- **Il cannone in coda**: `op1-m4` è la prima missione a usare la condizione `inseguito`, con `chi` un gruppo di bombardieri e `da` il giocatore: stargli dietro entro 450 metri per tre secondi fa gridare il capo e toglie la terza stella. Perché sia giusto il mitragliere di coda dei G4M deve far male davvero a chi resta lì, e quasi niente a chi passa di lato. [DA VERIFICARE in volo]
- **Il carrello come segno**: `op1-s1` è la prima missione a usare `carrello`. Il comando esiste già (pulsante GEAR sull'HUD, sotto i 350 metri): qui non serve ad atterrare ma a farsi riconoscere, quindi deve funzionare anche se la missione non prevede atterraggi, e il pulsante deve comparire anche sopra il mare. Con le ruote fuori il forte tace (azione `contraerea`), le navi no.
- **La prima ricognizione**: `op1-s1` è la prima a usare `osservato`. Conta i secondi in tutto, non di fila, e «in vista» vuol dire dentro lo schermo e non coperto dall'isola. A secco si misura solo la distanza. [DA VERIFICARE in volo: da 700 metri il nome a prua si deve leggere davvero, o almeno intuire]
- **La musica di Honolulu**: `op1-s1` comincia con una musica hawaiana alla radio, sottile e con il fruscio AM, che si sente nelle fasi `musica`, `isola`, `rasente`, `avviso` e `campo` e si ferma di colpo alla fase `silenzio`. Serve un brano libero da diritti o composto apposta, mai una registrazione d'epoca senza licenza. Se la musica non c'è, la battuta finale «Honolulu ha smesso di suonare» perde senso: allora va tolta insieme alla prima.
- **Oahu vista da ovest**: `op1-s1` usa la mappa di `op1-m1` e il suo zero, ma arriva dal mare: servono la punta di Barbers Point, la pianura di Ewa con il campo dei Marine, Ford Island con la pista, l'ingresso del porto. Quattro colonne di fumo nero si devono vedere da venti chilometri. [DA VERIFICARE]
- **La scia del periscopio**: `op1-s2` è la prima missione con una nave di classe `sommergibile` (`periscopio` e `ritorno`, tutte e due di tipo `periscopio`). Non si vede mai il sommergibile: solo un palo sottile alto un metro e, dietro, una riga bianca dritta lunga una ventina di metri, che da duecento metri di quota si distingue appena dalle creste e da sotto i cento si legge bene. **La cosa che conta**: le creste del mare intorno devono somigliarle, se no il falso allarme non regge. Non porta né freccia né segnalino. Quando `colpisci` la manda giù non affonda come una nave: niente fuoco, il palo sparisce sotto quattro o cinque colonne d'acqua alte, buttate dal cacciatorpediniere. [DA VERIFICARE in volo: che si trovi con la sola voce]
- **Uno solo dei due**: alla fine di `op1-s2` il capofila punta il ponte e la scia ricompare. Il capo (`attacca`) quasi mai lo ferma in tempo: è voluto, il bombardiere tocca il ponte e fa poco danno. Il salto sul ponte è un `segui` con la nave, poi `abbatti` a 150 metri: da vicino serve una scena della regia, con la coda del Dauntless parcheggiato che vola via.
- **Bombe in quota sulla Lexington**: in `op1-m4` contano i colpi a segno sulla nave (`NAVE_COLPITA`), tre e il ponte è perso. La taratura cercata: sette bombardieri indisturbati la perdono, due o tre la mancano o la prendono una volta. La nave vira sotto le bombe, quindi l'errore va misurato con lei che si muove.
- **Atterraggio di fortuna**: in `op1-m2` il Due scende sulla spiaggia seguendo una rotta che arriva a cinque metri, poi esce di scena. L'aereo fermo sui sassi oggi non si vede: serve un compito nuovo o una scena della regia. Finché non c'è, la camera non deve inquadrare quel punto da vicino.
- **Modelli che mancano**: l'elenco, in ordine di quante missioni sbloccano, è in [MODELLI-CHE-SERVONO.md](MODELLI-CHE-SERVONO.md) (generato). Oltre a quelli: la corazzata Arizona affondata e in fiamme, il siluro Mk 13, gli edifici dei bersagli di Midway, e a Roi due hangar, stazione radio, deposito di munizioni sotto i teloni, magazzini, aerei parcheggiati.
- **Tarature da fare in volo**: distanze di partenza, velocità, abilità degli Zero, efficacia della contraerea, soglie delle stelle.
