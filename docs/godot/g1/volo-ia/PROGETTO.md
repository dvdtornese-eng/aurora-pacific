# Volo, IA, formazioni, combattimento e danni: progetto tecnico

22 dicembre 2026, sezioni 7, 8 e 9 della direttiva. Descrive il nucleo com'è in `godot/nucleo/` (regole 16), non un'intenzione: ciò che manca è nel capitolo 9. Le interfacce verso le altre aree sono in `godot/CONTRATTI.md`, il vocabolario delle missioni in `../campagna/FORMATO-MISSIONI.md`; qui non si ripetono.

## 1. In breve

- La simulazione è codice puro in GDScript tipizzato: nessun nodo di scena, nessuna fisica di Godot. Grafica, audio e HUD leggono lo stato e gli eventi, non decidono niente.
- Tre modelli di volo dietro la stessa interfaccia: quello **arcade del gioco web** per il giocatore, copiato bit per bit e poi esteso; uno leggero per gli aerei del computer; uno a forze e momenti, pronto ma non usato di partenza.
- Piloti del computer e giocatore hanno le stesse armi e gli stessi danni. Il computer vola però su un modello più leggero, con le sue prestazioni per tipo; fra un pilota e l'altro cambiano riflessi, vista e mira.
- JSBSim resta fuori dal gioco (`jsbsim-valutazione.md`): costo sopportabile, ma ripetibilità fra dispositivi non garantita, schede degli aerei non vendibili, nessuna prova su iPhone.
- **Nessun numero di questo documento viene da un telefono.**

## 2. Le parti e chi parla con chi

```
missione (motore_missione, compiti, insieme)      dice CHE COSA deve fare ogni gruppo
  └ coordinatore → squadriglia → formazione       dice DOVE e QUANDO
       └ pilota_ia → manovre                      dice COME, scrive Intento
            └ autopilota / volo_lontano           lo esegue; il giocatore invece scrive ComandiVolo
modello di volo ⇄ Aereo ⇄ armi → balistica → sagome → danni → Menomazioni → modello di volo
                              └────────── eventi → effetti, audio, radio, HUD
```

Due soli ponti, scelti apposta stretti:
- **`Intento`** (una direzione, una velocità, un tetto di g): l'IA non tocca mai le superfici.
- **`Menomazioni`** (otto numeri, 1 = intatto): i danni non conoscono il modello di volo e viceversa.

| Cartella | Righe | Che cosa contiene |
|---|---|---|
| `nucleo/volo/` | circa 2.300 | arcade, a forze, leggero, caduta, rullaggio, aiuti, autopilota, schede |
| `nucleo/ia/` | circa 2.800 | profili, situazione, pilota, manovre, squadriglia, formazione, coordinatore |
| `nucleo/combattimento/` | circa 1.700 | armi, balistica, sagome, danni, eventi |
| `nucleo/missione/` | circa 2.300 | compiti, storia, ordini, contraerea, bombe, navi, portaerei, resoconto |

## 3. Volo

| Modello | Chi lo usa | Come funziona | Costo |
|---|---|---|---|
| `VoloArcade` | il giocatore | porto di `sim/volo.js`: velocità che insegue un valore, stallo spento per scelta di Davide (22-24/11) | non misurato da solo |
| `VoloLontano` | tutti gli aerei del computer | porto di `gira()` di `nemici.js` più 12 numeri per tipo: virata, g, rollio, velocità, picchiata, quando i comandi si induriscono | circa 0,015 ms per aereo |
| `VoloFisico` | il giocatore, se nel menu sceglie «Realistico» (`realistica`) o «Personalizzato» (`personalizzata`) | portanza su due semiali, resistenza, elica, peso, stallo e vite; due sottopassi | circa 0,1 ms per aereo |
| `VoloCaduta` | chi è perduto | quattro cadute diverse: fumo, spirale, vite, senza un'ala | non misurato da solo |
| `Rullaggio` | chi ha le ruote su un ponte o una pista | nave che si muove, cavo, flap, corsa di decollo | non misurato da solo |

- Che cosa ha in più l'arcade rispetto al web: la salita costa velocità secondo il motore e la quota di tangenza (`salita_vera`; a 0 torna quello del web, ed è così che la prova lo confronta), l'emergenza, i freni di picchiata, il motore danneggiato, i confini della missione al posto dei muri del web.
- L'arcade tiene il suo stato a 64 bit e lo ricopia in `Aereo` a fine passo. Chi sposta un aereo da fuori deve richiamare `inizia()`.
- **Le schede di `VoloLontano` sono numeri di gioco**, scelti per i rapporti fra gli aerei (lo Zero gira più stretto e si indurisce in velocità, gli americani picchiano meglio). Quelle di `VoloFisico` partono dai dati storici dove c'è una fonte. Le une e le altre portano `[DA VERIFICARE]` riga per riga.
- Il profilo «Realistico» che si sceglie nel menu è `VoloFisico` senza aiuti. Fino alle regole 13 aveva due difetti: ogni aereo volava con la scheda del Corsair, anche il P-40 e il Dauntless, e nei filmati, dove chi gioca non tocca i comandi, l'aereo scendeva da solo (in `op1-m1` e `op7-g2` si schiantava prima che finissero). Ora ogni aereo ha la sua scheda e nei filmati lo tiene `ManoFisica` (`Battaglia.tieni_dritto`). Lo tiene fermo `prova_volo_realistico.gd`.
- `ManoFisica` è anche la mano del pilota di prova: `racconta.tscn -- --volo=realistica` gioca una missione intera col modello a forze. Con la scheda giusta il Dauntless picchia a 123-127 m/s coi freni aperti, come nei dati storici (prima passava i 250). Il pilota di prova, a bravura 0,8, vince 5 partite su 9 (`op1-m1`, `op1-m2`, `op1-m4`, `op3-g2`); nelle picchiate sgancia ancora fuori bersaglio: è un limite suo, non del modello.

### Chi gioca a dito (regole 16)

Nati dalla prima partita di Davide, il 22/12. Il pilota di prova mira troppo bene per accorgersi di questi difetti: si misurano con `prove/nucleo/pollice.gd`, una mano che vede con 0,22 s di ritardo, sbaglia di un grado e mezzo e punta l'aereo invece dell'anticipo. Nessuna persona è stata misurata.

- **Presa** (`nucleo/combattimento/presa.gd`): i colpi di chi gioca vanno dalle canne al punto d'anticipo del nemico che sta nel cerchio, sempre meno stretti verso il bordo. Prima quella mano metteva a segno 2 colpi su 100; ora 33 in duello e 38 contro i bombardieri di Midway. I colpi fanno meno danno di prima (`Battaglia.AIUTO_GIOCATORE`), così un caccia cade dopo due o tre secondi buoni invece che al primo contatto. Nel «Realistico» è spenta.
- **Quanto regge chi è colpito**: stando incollati alla coda, un caccia cade dopo circa 2 secondi di fuoco e un bombardiere dopo circa 4 (`Battaglia.AIUTO_GIOCATORE`, `DURO_BOMBARDIERE`): senza, in op1-m4 un G4M cadeva prima di averlo inseguito. Nel «Realistico» senza dito non c'è la presa e i colpi fanno male come prima (`AIUTO_SENZA_PRESA`). Un bimotore preso di muso non ha questo sconto (`Balistica.DI_MUSO`): muso contro muso si spara per due secondi e mezzo, e davanti ci sono vetri, piloti e motori (op5-s1).
- **Inseguimento**: vicino a chi si insegue TURBO dà al massimo una dozzina di m/s più di lui (`VoloArcade.tetto_turbo`), e il nemico con chi gioca in coda serpeggia, sale e picchia a una velocità che si segue (`Manovre.DANZA`). Su «difficile» difende come prima.
- **Secondo pilota** (`nucleo/volo/secondo.gd`, `ComandiVolo.automatico`): carrello, flap, freno, decollo, discesa, sosta e ripartenza, con gli stessi comandi di una mano. Scende su una portaerei della sua parte, su una pista con cose della sua parte vicino, o dove la missione lo aspetta (`MotoreMissione.aspetta`), mai con un nemico entro 2,5 km. Barra tenuta forte per 0,6 s, o TURBO: chi gioca si riprende l'aereo. Tiene anche il muso fuori dall'acqua.
- **Siluro** (`Secondo.Fase.LANCIO`): col siluro appeso e una nave nemica davanti l'aereo scende da solo a 32 m e 82 m/s, i numeri con cui il Mk 13 entra in acqua intero; a chi gioca restano destra, sinistra e lo sgancio. Dopo il lancio risale. Tirando a fondo o col TURBO si rinuncia.
- **Fase di prova** (`comune/fase_prova.gd`): i colpi arrivano e si sentono, l'aereo non si rompe e non va perduto. Gli amici che, perduti loro, fanno perdere la missione reggono il triplo (`Battaglia.REGGONO`, `MotoreMissione.preziosi`). Un interruttore solo, da spegnere quando lo dice Davide.

Lo tengono fermo le 20 prove di `prove/nucleo/prova_a_dito.gd`.

### La mischia attorno a chi gioca (regole 20)

Seconda partita di Davide, il 22/12: «più caos, più movimento». Misurato col pollice: nel Dogfight passavano davanti 6 aerei al minuto e per quattro secondi su dieci non c'era nessuno entro 1500 m. Tutto sta in `nucleo/ia/mischia.gd` e in tre punti di `manovre.gd`; vale solo col volo semplice.

- **Taglio** (`Manovre.TAGLIO`): ogni 1,6-3,6 s un pilota libero, che non è la preda di chi gioca e non si sta difendendo, gli passa davanti a 150 m (di fianco a 45 m se arriva muso contro muso o da dietro), poi sale o si tuffa e torna a combattere.
- **Danza** (`_danza`): chi ha dietro chi gioca non serpeggia soltanto. Quattro figure a turno: serpeggio, tuffo e risalita, giro largo attorno alla rotta, rottura da una parte e poi dall'altra. Velocità e virate restano quelle che una mano segue.
- **Compagno**: chi sta in ala a chi gioca (`segui`), con un caccia nemico entro 1300 m, ne attacca uno diverso dal suo e torna in ala oltre 1600 m o quando è finita.
- **Restare lì** (`Manovre.resta`): chi manovra senza sparare, fra 1 e 4 km da chi gioca, piega verso di lui e verso la sua quota. Più lontano ognuno fa la sua battaglia. A parità si sceglie la preda più vicina a chi gioca.

Non aggiunge aerei. Nel Dogfight invece le ondate sono più grosse (3, 4 e 5 a difficoltà media), la seconda arriva quando della prima ne resta uno, e i compagni sono tre.

| 90 s, pollice, difficoltà media | Prima | Dopo |
|---|---|---|
| Dogfight: aerei entro 1500 m | 2,2 | 4,9 |
| Dogfight: incroci davanti, al minuto | 6 | 13 |
| Dogfight: tempo senza nemici vicini | 39% | 16% |
| Dogfight: colpi a segno, abbattuti al minuto | 33%, 2,7 | 37%, 4,4 |
| `op5-m1`: incroci davanti, al minuto | 7 | 14 |

Prove: `prove/nucleo/prova_attorno_a_chi_gioca.gd`. Il costo di un passo non cambia in modo misurabile.

## 4. Piloti

**Chi è il pilota** (`profili_ia.gd`): esperienza × quattro tratti a seme (aggressività, disciplina, prudenza, precisione) × dottrina dell'aereo.

| | Novellino | Normale | Veterano | Asso |
|---|---|---|---|---|
| Riflessi, s | 1,8 | 1,0 | 0,6 | 0,35 |
| Errore di mira, millesimi di radiante | 55 | 28 | 13 | 8 |
| Si accorge di chi è in coda, a ogni sguardo | 3% | 10% | 28% | 45% |
| Apre il fuoco da, m | 600 | 450 | 400 | 350 |

**Come decide** (`pilota_ia.gd`): ogni 0,2-0,4 s guarda, dà un punteggio a nove obiettivi (pattuglia, attacca, energia, disimpegno, difesa, aiuto, rientro, ricongiungi, missione) e cambia solo se il nuovo vale abbastanza di più. Il caso entra nella percezione e negli errori, **mai nella scelta**: è ciò che la direttiva chiede quando vieta l'IA «solo casuale».

**Che cosa sa fare** (`manovre.gd`): 25 manovre con un inizio, delle fasi, una fine e un motivo. Inseguimenti, yo-yo alto e basso, picchia e risali, frontale, virata di rottura, forbici, mezzo rovesciamento, spirale, fuga in picchiata, sole alle spalle, rifugio dagli amici, attacco di fianco a chi ha un mitragliere, picchiata, siluro, bombardamento in quota.

**Dottrine**: energia (caccia americani), virata (A6M, A5M), attacco (SBD, D3A, D4Y), siluro (TBF, TBD, B5N, B6N), orizzontale (bombardieri). Contro uno Zero un Wildcat non gira: passa, spara e risale, come diceva l'Intelligence Summary 85 (`fonti-storiche.md`).

## 5. Formazioni e squadra

- **Formazioni** (`formazione.gd`): quattro dita, sezione, V, shotai, shotai in colonna, chutai, scaglione destro e sinistro, fronte, colonna, box dei bombardieri, linea dei siluranti, fila dei picchiatori. Le disposizioni hanno la fonte; le distanze sono scelte di gioco, più larghe del vero.
- **Tenere il posto**: il posto si sposta dolcemente mentre il capo vira (i gregari si scambiano di lato), con un'imperfezione a seme che cala con l'esperienza.
- **Non toccarsi mai**: separazione a ogni passo fra tutti gli aerei vivi e i relitti. Regola di Davide sui gregari, controllata dalle prove.
- **Ordini del giocatore**: copri, attacca, serra, il mio bersaglio, rompi, a casa.
- **Attacchi coordinati** (`coordinatore.gd`, `insieme.gd`): tenaglia e passaggi in successione; la tessitura di Thach come difesa a due. Sono **una scelta di chi scrive la missione** (`insieme`, `tesse`), non un comportamento automatico: le misure del capitolo 7 dicono perché.

## 6. Armi e danni

- **Armi** (`dati/armi/`): dieci, con velocità, cadenza, massa, dispersione, traccianti e fonte. Convergenza, armi in caccia e mitraglieri sono nella scheda dell'aereo; lo stesso aereo può avere più armamenti (`versione`: il B-25 di Doolittle ha una sola mitragliatrice nel muso e due canne finte in coda).
- **Proiettili** (`balistica.gd`): tabella a capienza fissa, gravità e resistenza secondo la densità dell'aria. Ogni colpo è vero: niente colpi «a tiro di dado».
- **Dove colpisce conta** (`sagome.gd`, `danni.gd`): dodici tipi di parte (motore, abitacolo, serbatoio, radice e punta dell'ala, alettone, fusoliera, coda, equilibratore, timone, radiatore, munizioni), con corazze e serbatoi autosigillanti per tipo di aereo.
- **I guasti crescono**: un serbatoio bucato perde, può incendiarsi; un motore senza olio o liquido scalda, perde potenza, grippa; un'ala indebolita cede se si tira troppo; un pilota ferito tira meno. Poi l'aereo cade nel modo che la sua ferita decide.
- **Perdita dei pezzi, paracadute, urti fra aerei, terreno, acqua e navi** sono nel nucleo; schegge e fumo li disegna l'area effetti leggendo gli eventi.
- **Tetti di gioco** (`sconto`, `pilota_tenace`, `cede_sotto`, `minimo`): sono campi leggibili di `Danni`, li scrive solo chi conduce la partita. Li usano il giocatore (pilota tenace) e i personaggi che una scena deve tenere in vita.

## 7. Prove e misure

Le prove stanno in `godot/prove/nucleo/` (29 file) e `godot/prove/campagna/`; girano con `strumenti/prova.sh`. I tre tipi che contano:

1. **Uguale al web**: l'arcade e il volo leggero contro i numeri registrati dal gioco web, bit per bit.
2. **Rifà la stessa partita**: stesso seme, stessi comandi, stesso esito, anche ripartendo da un ritratto a metà.
3. **Un guasto, una prova**: `prova_guasti.gd` e `prova_guasti_ia.gd` tengono fermi i 19 difetti trovati da due revisori indipendenti, più quelli trovati giocando. Controprova: 14 guasti rimessi a mano nel codice, trovati tutti e 14.
4. **Uguale nel browser**: `godot-prove/volo-ia/browser/prova-nucleo-browser.mjs` gioca le stesse battaglie sul computer e nel browser e confronta l'impronta di tutti gli aerei a ogni passo (workflow «Nucleo Godot nel browser»).

**Mira** (regole 15). Il computer anticipava ogni bersaglio come se tutte le armi tirassero a 800 m/s: i cannoni dello Zero, che partono a 600, passavano a 16 m da un aereo a 300 m che tagliava la strada. Ora usa il tempo di volo vero delle armi che ha. Per non rendere gli Zero più forti di quanto le missioni siano state tarate, l'errore del pilota cresce con quel tempo: danno al secondo di fuoco contro Wildcat che duellano, 12 battaglie:

| Zero | Prima | Solo anticipo giusto | Anticipo ed errore |
|---|---|---|---|
| veterani | 22,0 | 27,0 | 22,8 |
| normali | 12,6 | 15,8 | 12,5 |

Contro chi vola dritto (SBD in formazione) resta più alto: 15,0 prima, 26,7 ora. Volare dritti davanti a uno Zero adesso costa caro.

**Attacchi coordinati** (misurati con le regole 12; 4 contro 4, chi attacca parte 500 m più in alto; persi : abbattuti; 48 battaglie, «successione» 24):

| | Ognuno per sé | Tenaglia | Successione |
|---|---|---|---|
| Wildcat contro Zero | 89 : 26 | 61 : 81 | 3 : 92 |
| Zero contro Wildcat | 13 : 160 | 65 : 132 | 37 : 45 |

Stare insieme serve a chi combatte di energia e danneggia chi vira. «Successione» è troppo forte: gli Zero del computer salgono incontro a chi sta sopra e, quando lui passa sopra la testa, provano a puntarlo col giro della morte a 75 m/s: verticali, fermi, bersagli facili. Tre correzioni provate con il criterio scritto prima, nessuna entrata: due non toccavano la causa; la terza (sotto due volte la velocità minima si vira di lato) salva qualche Zero dai passaggi in successione (48 persi → 42 e 48 → 47) ma nei duelli normali ne fa perdere di più (30 → 47).

**Tessitura di Thach** (4 Wildcat veterani sorpresi da 4 Zero, 12 battaglie): senza 20 : 18, con 20 : 33. Chi può andarsene in picchiata perde meno aerei (2 : 3).

**Costo**, ms per passo in media, macchine di GitHub; il tetto che ci siamo dati è 4 sul telefono:

| Aerei | Mac M1: programma | Mac M1: motore di Safari | Mac M1: Chromium | Intel: programma | Intel: motore di Safari |
|---|---|---|---|---|---|
| 27 | 1,5 | 1,8 | 1,5 | 1,4 | 1,9 |
| 40 | 2,8 | 2,3 | 2,2 | 2,1 | 2,8 |
| 80 | 5,4 | 5,2 | 5,8 | 4,5 | 5,9 |
| Midway (`op3-m1`), 4 minuti | 1,7 | 1,9 | 2,1 | 1,4 | 1,8 |

Il browser costa al massimo 1,3 volte il programma. L'M1 è della stessa famiglia dei processori degli iPhone: è un buon segno, non una misura su un telefono, dove contano anche grafica e calore. Il Mac di GitHub è virtuale e ogni tanto si ferma (punte di 40 ms): le medie valgono, i massimi no.

**Stessa battaglia ovunque**: tre missioni da 4 minuti (`op3-m1`, `op1-m1`, `op4-m1`), 27 impronte. Programma, WebKit e Chromium, su Intel e su Apple M1: identici fino all'ultimo bit.

**Difficoltà**: 31 missioni rigiocate con 8 semi da un pilota automatico di bravura 0,5, dopo le correzioni. 30 si vincono almeno 6 volte su 8. `op8-m1` è scesa da 8 a 5, tutte perse per tempo: con un minuto in più torna a 6.

## 8. Che cosa si è riusato del gioco web

Classi dell'audit (`../../g0/moduli.csv`): A si riusa, B si riscrive con miglioramenti, C riferimento.

| Modulo web | Classe | In Godot |
|---|---|---|
| `sim/volo.js` | B | `volo_arcade.gd`, identico bit per bit a estensioni spente |
| `sim/nemici.js` | B | la cinematica in `volo_lontano.gd`; il cervello rifatto da zero |
| `sim/gregari.js` | B | `squadriglia.gd` e `formazione.gd`, rifatti; restano gli stessi sei ordini |
| `sim/cervello.js` | B | `compiti.gd` e `portaerei.gd` (decollo, circuito, appontaggio) |
| `sim/armi.js`, `mitraglieri.js` | B | rifatti: colpi veri, dati nelle schede |
| `sim/numeri.js` | B | `numeri.gd`, bit per bit |
| schede `aerei/*.js` | A | `dati/aerei/*.json`, 23 aerei, con le fonti |

## 9. Punti deboli noti

1. **Mai misurato su un telefono**: né costo né piacere di guida.
2. **L'asso vale poco più del veterano.** Una correzione è stata provata con il criterio scritto prima; sui semi nuovi non lo ha superato (33-31 com'è, 35-28 corretto, ma peggio con lo Zero) e non è entrata.
3. **Gli Zero del computer restano appesi, quasi fermi, quando il nemico passa sopra di loro.** La causa si conosce, la correzione buona no (capitolo 7). Un giocatore attento se ne accorge.
4. **Un motore fermo su due non fa deviare l'aereo**, e perdere bombe o benzina non lo alleggerisce: `Menomazioni` non ha né asimmetria né peso.
5. **I compagni decollano dalla portaerei ma non ci tornano.**
6. **Stesso risultato su dispositivi diversi: provato su tre missioni, Intel e Apple M1** (capitolo 7). Resta un punto fragile: `nuvole/meteo.gd` usa il coseno di sistema, che un altro processore può arrotondare diversamente.
7. **Molti numeri sono `[DA VERIFICARE]`** (schede di volo leggere, punti delle parti, corazze, settori dei mitraglieri). La scheda del F4F-4 è stata letta con un riconoscimento del testo da una scansione: va ricontrollata a occhio.
8. **80 aerei superano il tetto di 4 ms già su un server.** Le missioni di oggi ne hanno al massimo 31, contando anche chi arriva dopo.

## 10. Rischi e che cosa fare

| Rischio | Segnale | Rimedio previsto |
|---|---|---|
| Troppo lento sul telefono | passo medio sopra 4 ms | decisioni ogni 0,4 s invece di 0,2 per chi è lontano; poi griglia per la separazione; per ultimo, il nucleo in C++ |
| Un numero non valido che si propaga | `prova_mischia`, `prova_volo_fisico` | le prove si fermano al primo stato non valido; nessuna fisica di Godot (Jolt) nel nucleo, quindi un suo errore non può entrarci |
| Un cambio di regole rompe i replay | `VERSIONE_REGOLE` | il replay di una versione diversa viene rifiutato, non riprodotto male |
| Il terreno del nucleo e quello disegnato si separano | prove del mondo | leggono gli stessi file `dati/mappe/` |

## 11. Che cosa viene dopo

1. Misurare il costo su un iPhone vero, nel browser, con la missione da 31 aerei (`op3-g2`).
2. Dare agli Zero una risposta a chi passa sopra di loro che non li indebolisca nei duelli (una vera scalata a spirale, non solo la virata), poi rimisurare tutte le missioni con caccia nemici.
3. Asimmetria e peso in `Menomazioni`.
4. Rientro dei compagni sulla portaerei.
5. Far provare a Davide il profilo realistico: è già nel menu, ma nessuna persona l'ha ancora giudicato.

## Niente blocco: ci si schianta, ci si posa, si riparte (regole 27)

Davide, 23/12: «togli sta cazzata che non posso schiantare sul terreno, tu dici pull up ok, ma poi se sbaglio sbaglio». Il cuscino di `Secondo.tieni_su` e le
protezioni della fase di prova (`Battaglia.sfiora` e `risparmia`) non ci sono più: chi ha la barra in mano va dove vuole, e terra, mare, navi e ponti presi male uccidono.
La fase di prova protegge solo dai colpi.

- `tieni_su` resta per i due momenti in cui l'aereo lo porta il secondo pilota: il giro di pista e il lancio del siluro.
- A dito non c'è il pulsante del carrello: esce da sé quando si scende in fila verso una pista senza nemici o un proprio ponte (`Secondo._sta_atterrando`, da 1500 m).
- «PULL UP» è solo un avviso: `HudVolo.pericolo` (2 s scendendo piano, 5 in picchiata; col carrello giù solo se si scende a picco) e `HudVolo.muro_davanti` (colline entro 2,5 s).
- Col volo fisico il cuscino a stick fermo si spegne col carrello giù, e a ruote dentro o in acqua non ci si «posa».

Prova: `prove/nucleo/prova_schianto.gd`.
