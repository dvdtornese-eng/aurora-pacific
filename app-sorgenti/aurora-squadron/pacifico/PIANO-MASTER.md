# Aurora Squadron: Pacific 1942 — Piano master a gate (15/12/2026)

Scritto il 15/12/2026 sera per Davide e per ogni thread (Claude o altra AI) che lavora al gioco. Raccoglie in un posto
solo le richieste del 15/12, quelle del 12/12 e quelle rimaste indietro nei giri precedenti, e le mette in fasi con un
**gate** in fondo a ciascuna: una fase non parte finché il gate di quella prima non è chiuso.

- **Questo file comanda l'ordine del lavoro e lo stato.** La specifica tecnica dei workstream W1–W15 resta
  `/mnt/project-files/aurora-pacifico/piano-grande-aggiornamento-1212.md` (il «piano del 12/12»): qui si cita, non si
  ricopia. Le regole di grafica restano `REGOLE-GRAFICA.md`, gli alberi `ALBERI.md`, gli aerei nuovi
  `AGGIUNGERE-UN-AEREO.md`, lo stato tecnico del codice `STATO-PROGETTO.md`.
- Ciò che non è verificato è segnato `[DA VERIFICARE]`. Ogni stato del registro (sezione 2) è stato controllato sul
  codice di `main` (c896d5d) il 15/12, salvo dove è scritto altrimenti.

## 1. Regole per non perdere più niente

1. **Una richiesta nuova di Davide entra qui subito**, con un codice `N<numero>`, nello stesso thread che la riceve. Se il
   thread non la può fare, la scrive comunque qui (sezione 3) e lo dice a Davide.
2. **Ogni thread, prima di chiudere, aggiorna il registro** (sezione 2): stato, commit, cosa manca. Ciò che resta a metà
   va in «Persi per strada» (sezione 4) con il motivo. Mai lasciarlo solo in una chat o in una nota di memoria.
3. **«Fatto» vuol dire**: commit su `main`, «Pubblica su Aruba» verde, prove del gate allegate. Un lavoro su un branch o
   in una cartella di prova è «parziale».
4. **Un gate si chiude solo con le prove** in `/mnt/project-files/aurora-pacifico/gate-<lettera>-<data>/` (foto, misure,
   video) e con la risposta di Davide quando il gate la chiede. Il thread che chiude il gate scrive qui la data.
5. **Una fase alla volta.** Dentro una fase possono lavorare due thread solo se non toccano gli stessi file e solo uno
   tocca `src/sim/` (la simulazione e `VERSIONE_REGOLE` vanno in fila). Un aereo nuovo (W14) entra solo tra due fasi.
6. Restano valide tutte le regole del piano del 12/12 (§3 vincoli, §4 budget, §10 regole di rendering) e le regole
   fisse di Davide: risposte in italiano; il lavoro che ha già chiesto, provato, va su `main` senza un'altra scheda
   («fallo e basta», 02/12 e 04/12); prima di eseguire, domande a scelta multipla se serve e prompt da ingegnere da
   approvare (09/12); tettuccio di vetro con pilota per l'aereo del giocatore; volo arcade senza stallo; Dogfight unica
   modalità sul telefono; telefono prima di tutto (iPhone X/11 in su); niente CDN né script nell'HTML; nessun asset NC
   nuovo (obiettivo App Store); modelli mancanti si cercano o si fanno su Meshy senza chiederli a Davide.

## 2. Registro dello stato (controllato il 15/12)

| Codice | Cosa | Stato | Prova | Cosa manca |
|---|---|---|---|---|
| W1 | Registro degli aerei pilotabili | FATTO | 151d052 | — |
| W2 | Scelta dell'aereo in ogni modalità | FATTO, da rifare | ac53788 (fila di sagome) | N6: selettore sottile con frecce |
| W3 | Radio come chat a lato | FATTO | ac53788 | — |
| W4 | Effekseer vero, FX più ricchi | FATTO | 668c5a7, ef3390d, 5a39b0f | Misura su iPhone vero (sezione 4) |
| W5 | Trailer: piloti vivi, portaerei nuova | QUASI FATTO | 19eb6af, 01f6b74, 42d9760, 6d38b09, d5db714, 7903268, c2feb8f | Il video finale per il giudizio di Davide (rimandato al 15/12, non consegnato) |
| W7 | Bombe, grappolo, razzi, attacco a terra, D4 | FATTO 16/12 (D1), `VERSIONE_REGOLE` 31 | `src/sim/armi.js`, `src/grafica/ordigni.js`; tasti 1/2/3, croce del gamepad, 3 pulsanti; contraerea con danno solo da `operazione >= 3` nelle missioni `attacco` (la pesante mai sotto 380 m); prove `strumenti/prova-armi.mjs`, `prova-comandi-armi.mjs`, `prova-attacco-browser.mjs`; foto in `gate-d-1612/` | Taratura (danni, carico 4 bombe / 2 grappoli / 8 razzi) da provare su telefono vero; la tappa bombe nella scuola va aggiunta alla sessione unica; il testo di W7 non era nei file: scelte mie, da far vedere a Davide |
| W8 | Carrello, decollo, atterraggio | FATTO 16/12 (B1), `VERSIONE_REGOLE` 27, atterraggio sulle ruote in 29 | 715e79c8 (B1), 92a02073 | Lezione 8 della scuola (bombe) resta alla fase D |
| W9 | Gregari | FATTO 16/12 (B2), `VERSIONE_REGOLE` 28 | `src/sim/gregari.js`; 2 gregari nel capitolo I, 1 nel II, 0 nel III; pulsante COVER / ATTACK / FORM UP (tasto T, B del gamepad); prove `strumenti/prova-gregari.mjs` e `prova-gregari-browser.mjs` | Non provato su telefono vero; taratura di forza e precisione `[DA VERIFICARE]` |
| W10 | Campagna di 100 missioni | D2 FATTO 16/12: 20 missioni (operazioni I–II) | `src/sim/missioni.js`: `DIFFICOLTA` (tabella), `generaMissione`, `ORDINE`; 4 missioni d'attacco (`scenario` fissa la base o la flotta); prova `prova-armi.mjs` (campagna) e `prova-campagna-browser.mjs` | D3: operazioni III–X fino a 100, 10 finali a mano; da D3 le missioni d'attacco dall'operazione 3 hanno contraerea dannosa |
| W11 | Scuola di volo EARN YOUR WINGS | FATTO 16/12 (fase C, rifatta la sera su richiesta di Davide), `VERSIONE_REGOLE` 30; UNA sola sessione di volo di 22 passi (virate, cabrata, velocità, freno, manovre, tiro, anticipo, Zero veri, bassa quota, bombardieri, gregari, atterraggio, decollo) con segni 3D rosso→verde (frecce e anelli) e la radio; le bombe (lezione 8) sono un passo in più della fase D | `src/sim/scuola.js`, `src/scuola.js`, `src/scuola-segni.js`, foglio nel menu; prove `strumenti/prova-scuola.mjs` e `prova-scuola-browser.mjs`; foto in `gate-c-1612/` | Il testo di W11 non era nei file: passi e frasi sono scritti da me, da far vedere a Davide; le ali stanno solo nel dispositivo; non provata su un telefono vero |
| W12 | Terreno più ricco | PARZIALE | alberi misti 0469f62 | Sottobosco, scatter, resto di W12 |
| W13 | Regole di rendering, occlusione, streaming | PARZIALE | regole ac53788 + e9f24fb | Occlusione dietro le isole, streaming a zone, aggiornamenti lenti da lontano, particelle morbide |
| W14 | Aerei nuovi | NON INIZIATO | catena in `AGGIUNGERE-UN-AEREO.md` | N5: catena completa anche per suoni, carrello, selettore |
| W15 | Teatri nuovi (Salomone, Marianne) | NON INIZIATO | — | Dopo W10 |
| N1 | NEW PILOT (primo avvio di prova) | FATTO 16/12 (15/12 il pilota di prova, 16/12 la proposta della scuola dopo il trailer) | pilota di prova in `src/carriera.js`, `src/nuovo-pilota.js`, `src/main.js`; prova `strumenti/prova-nuovo-pilota.mjs` | — (la proposta si aggancia in `proponiScuola()` di `main.js`) |
| CAR | Carriera con gradi Navy, medaglie, sfide, sblocchi | FATTO 16/12 | `src/onori.js` (dati), `src/carriera.js`, `src/medaglie-svg.js`, `src/hangar.js` (livrea e blocchi), `src/scena.js` (`impostaLivrea`), `src/menu.js`; prove `strumenti/prova-carriera.mjs` (Node) e `strumenti/foto-carriera.mjs` (foto) | non provato su telefono vero; debriefing vero fotografato (390×844) con sfide, medaglie e cerimonia di promozione (timbro PROMOTED, insegne, radiogramma: nel debriefing, non nell'audio); toppa del grado sul giubbotto del pilota (`pilota-vivo.js`, `impostaGrado`), vista da vicino con `strumenti/foto-giubbotto.mjs`; da fuori dal tettuccio è piccola; diario di guerra (`c.diario`, ultime 60 pagine, testo composto da `paginaDiario` in `onori.js`, scheda DIARY del libretto); telescrivente del radiogramma (`suoni.js`, `telescrivente`, non ascoltata: solo il testo che si scrive è provato) e bacheca 3D delle medaglie nell'hangar (`grafica/bacheca.js`, pulsante MEDALS nella testata, foto `strumenti/foto-bacheca.mjs`); livrea = tinta moltiplicata sulle parti con texture (taratura a occhio); squadriglia con nomi e carriere (`src/squadriglia.js`, scheda SQUADRON, radio per nome, foto `strumenti/foto-squadriglia.mjs`; perdite non provate in un volo giocato a mano); fronte del Pacifico (`src/fronte.js`, pagina FRONT MAP dalla campagna: 10 isole = 10 operazioni, pressione del nemico salvata in `c.fronte.pen`, isola presa = rinforzo, persa = compagno ferito, carta nautica animata (frecce che marciano, flotte che beccheggiano, bandiere che sventolano e cambiano con animazione solo per le isole mutate dall'ultima visita, `localStorage aurora-pacifico:fronte-visto`), cinegiornale scritto a macchina nel debriefing e in archivio sulle isole prese (`cinegiornale` in `fronte.js`); foto `strumenti/foto-fronte.mjs` e `foto-fronte2.mjs`; taratura 8/4/15 e soglia 40 a occhio, non provata a mano in una campagna intera) |
| N2–N7 | Richieste del 15/12 | N2 e N3 FATTI (B1; N3 b0f9d046); N4–N7 NON INIZIATE | — | Sezione 3 |

Perché la campagna e i gregari non si sono visti: nel piano del 12/12 W9 e W10 stavano nelle fasi 3 e 4, dopo FX
(fase 1) e trailer (fase 2). In tre giorni sono stati fatti FX, audio, trailer e alberi; la simulazione non è stata
toccata (`VERSIONE_REGOLE` è ancora 26). Questo piano mette i gregari subito dopo il carrello.

## 3. Le richieste del 15/12

Ogni voce dice cosa si consegna, come si accetta e da cosa dipende. Le scelte aperte sono in sezione 6.

**N1 · Pulsante «nuovo utente» per rifare il primo avvio (temporaneo).** Un pulsante nel menu (in inglese come il resto
dell'interfaccia: «NEW PILOT», sotto c'è la proposta in D8) che fa partire il gioco come la prima volta: trailer,
proposta EARN YOUR WINGS, lezioni. Usa un **profilo di prova temporaneo**: la carriera vera nell'account tornil.it non
si tocca. Si vede solo finché l'interruttore delle prove `SBLOCCA_TUTTO` è acceso e sparisce con lui.
*Accettazione:* carriera vera identica prima e dopo (impronta del JSON uguale); il percorso completo si ripete ogni volta
che si preme. *Dipende da:* W11 (senza scuola di volo c'è poco da rifare). Si fa nella fase C.
*Fatto il 15/12 (senza la scuola):* il pulsante «NEW PILOT» sta in cima al foglio PILOT RECORD (si apre dalla scheda del pilota; una riga di prova con la scritta TEST BUILD); fa ripartire il trailer e poi il menu con una carriera vuota e i blocchi veri; «NEW PILOT AGAIN» ricomincia da zero, «BACK TO MY RECORD» torna alla propria. Il pilota di prova è solo in memoria (`avviaProva()` in `carriera.js`): niente dispositivo, niente account (sincro.js lavora su `leggiVera`/`sostituisciVero`), anche il REPLAY dell'ultimo volo sta in memoria (`registro.js`). Provato: `node strumenti/prova-nuovo-pilota.mjs` (carriera vera e localStorage identici, nessun avviso a sincro.js) e nel browser su PC, telefono in verticale e in orizzontale (nessun POST all'account, volo di prova che conta solo nella prova). Resta: la proposta EARN YOUR WINGS dopo il trailer, quando W11 esisterà (punto d'aggancio: `nuovoPilota()` in `main.js`, commento in `nuovo-pilota.js`).

**N2 · Carrello automatico sulla linea della pista e atterraggio.** Il carrello esce da solo quando l'aereo è sulla linea d'avvicinamento di una pista (amica o nemica): allineato all'asse della pista, in discesa verso la soglia, più vicino alla pista di quanto proposto il 15/12 (1,5 km; la distanza esatta si tara in prova `[DA TARARE]`), bassi, lenti e con BRAKE. Il tasto G e il pulsante GEAR lo forzano a mano. Atterraggio su pista nemica permesso, senza riarmo (D7). Da mettere d'accordo in prova: la linea precisa di D6 e le tolleranze generose che W8 chiede sotto i 400 m. Proposta: il carrello si decide sulla linea, il contatto con la pista si giudica con tolleranze generose.
*Accettazione:* atterraggio riuscito su Eastern Island e su una pista nemica con tocco, mouse, tastiera e gamepad; il carrello non esce durante una virata lontana dalla pista; carrello visibile che esce e rientra su tutti e 4 gli aerei; replay identici con `VERSIONE_REGOLE` nuova; video telefono orizzontale e PC; Davide atterra sul suo iPhone.
*Dipende da:* modelli con il carrello (oggi `prepara-caccia.mjs` lo taglia via: servono gli originali Meshy dal Mac o un carrello nuovo fatto in Blender o su Meshy). Fase B.

**N3 · Aiuti di traiettoria «come la linea del tiro in FIFA».** Sopra ai rombi d'anticipo che ci sono già (fino a 1,5 km con la caduta del colpo): (a) la traiettoria prevista dell'aereo nemico puntato, una linea a puntini per il prossimo secondo e mezzo, dalla sua velocità e dalla sua virata; (b) la linea dei propri colpi con la caduta, fino al rombo; (c) una guida corta per la virata da fare (frecce sul bordo del collimatore). Le linee di N3 si vedono solo al livello Facile (D9). Tenendo premuto un comando (da scegliere in fase A, domanda Q1) la previsione si allunga a 3 s. Solo disegno: la simulazione non cambia e i replay restano uguali. **FATTA 16/12** (solo HUD, regole invariate): si vede solo a Facile, foto Facile/Medio/Difficile su PC in `gate-a-1612-n3/`; Q1 non risolta (la previsione resta a 1,5 s, non c'è il comando per i 3 s); non provata su telefono.
*Accettazione:* al livello Facile foto in virata stretta su telefono verticale, orizzontale e PC; al livello Difficile nessun rombo e nessuna linea; costo ≤ 0,1 ms per fotogramma e ≤ 2 chiamate di disegno in più; `node prova.mjs` con la stessa impronta; Davide la prova. Fase A.

**N4 · Usare tutti i suoni.** Della cartella `AURORA PACIFIC/AUDIO MUSICA EFFETTI` (29 file il 14/12) il gioco usa 24
(11 brani e 13 effetti, elenco in `CREDITS.md`). Non usati: jeep CJ5 (ora utile: ci sono jeep e camion nelle basi),
rombo in cabina (airplane-sound), battaglia lontana (ambientgunfire, qualità bassa), piccolo aereo a elica (pwlpl,
per gli aerei lontani), messa in moto e decollo (scottishperson, serve con il carrello in fase B). Se Davide ha messo
altri file dopo il 14/12 vanno aggiunti all'elenco `[DA VERIFICARE: la cartella sul Mac non era raggiungibile il 15/12]`.
*Accettazione:* in `CREDITS.md` una tabella «ogni file → dove suona, oppure perché no», licenza ricontrollata sulla
pagina di ognuno; mix nei valori del 15/12 (`strumenti/prova-audio.mjs`); costo audio ≤ 0,08 ms per fotogramma.
Fase A (il decollo nella fase B).

**N5 · Catena pronta per i prossimi aerei di Davide.** La catena c'è (`AGGIUNGERE-UN-AEREO.md`,
`strumenti/controlla-aerei.mjs`). Manca: il suono del motore (Merlin, radiale, altro), la sigla per il selettore di N6,
i dati del carrello per N2, l'immagine della cabina, e una pagina per Davide: dove mettere il file Meshy sul Mac
(proposta: `AURORA PACIFIC/AEREI NUOVI/<nome>/` con una scheda di 5 righe: nome, anno, ruolo, motore, chi lo usa).
`controlla-aerei.mjs` ferma la build se manca uno di questi pezzi.
*Accettazione:* prova a secco su un branch rifacendo da zero la scheda di un aereo esistente; la build passa solo con
tutti i pezzi. Fase A (la parte carrello si completa in fase B).

**N6 · Selettore dell'aereo sottile.** Al posto della fila di sagome sopra FLY (`aggiornaScelta()` in `src/menu.js`,
`src/menu/sagome.css`): una riga sola «◀ P-51D ▶», la sigla grande (`breve` del registro), il nome intero piccolo,
lucchetto e punti mancanti se l'aereo è chiuso. Frecce sinistra/destra da tastiera, LB/RB o croce dal gamepad, frecce
grandi almeno 44 px sul telefono. L'hangar resta com'è.
*Accettazione:* altezza della riga ≤ 48 px sul telefono verticale (la fila di oggi, sagoma più sigla più nome, va misurata prima `[DA VERIFICARE]`); foto nei 3 formati; prova
di navigazione con tastiera e gamepad; nessuna sagoma rimasta senza uso nel CSS. Fase A.

**N7 · Quanto costa migliorare la campagna.** Stima, non misura. Unità: un «giro» è un thread di qualche ora con prove
e pubblicazione.

| Pezzo | Cosa vedi alla fine | Taglia | Giri stimati |
|---|---|---|---|
| W9 gregari | 1–2 gregari in formazione nel capitolo 1, ordini ATTACK / COVER / FORM UP, la radio risponde | M | 2 |
| W10 tappa 1 | generatore di missioni, operazioni I–II (20 missioni, le 9 di oggi incluse), difficoltà a tabella, mappa delle operazioni | L | 3–4 |
| W10 tappa 2 | operazioni III–X fino a 100 missioni, 10 finali scritti a mano (assi con nome, attacco alla portaerei) | L | 4–5 |
| W7 armi d'attacco | bombe, grappolo, razzi, missioni d'attacco a terra, contraerea D4 | L | 3–4 |
| W15 un teatro nuovo | isole vere da DEM, basi, flotte, missioni del teatro | XL | 6+ per teatro |

Totale per «campagna che si sente diversa» (gregari + 20 missioni nuove): circa 5–6 giri. Per le 100 missioni con un
teatro nuovo: circa 20 giri. Il consumo vero dipende dal modello e dalle prove; il 13/12 Davide era al 97% del limite
settimanale, quindi le tappe vanno distribuite su più settimane.

## 4. Persi per strada (dalla memoria del progetto e dai thread, controllati il 15/12)

Ognuno ha la fase dove rientra. «Chiuso» = controllato sul codice e già a posto.

| Cosa | Da dove | Stato | Fase |
|---|---|---|---|
| Nessuna misura su un iPhone vero di Effekseer, Jolt, audio, trailer, alberi misti, foschia, scatti della camera, avvio morbido | note 5/12–15/12 | aperto | ogni gate (prova iPhone) |
| Video finale del trailer per il giudizio di Davide | fase 2, rimandato al 15/12 | aperto | A (solo consegna) |
| Giudizio di Davide sull'audio nuovo 5a39b0f; tenere o no i 2 brani «AI generated» e i 9 con Content ID | 15/12 | aperto | gate A (domanda) |
| Bersaglio della cabina del trailer `CABINA.url.p51d` → `/undefined` | 15/12 | **chiuso**: `apertura.js` usa `CABINA.url.p51` | — |
| Fuoco automatico: `inMira` forse ignora la caduta del colpo | nota 4/12 | `[DA VERIFICARE]` | B1 |
| Guardando dietro, i quadranti dell'HUD coprono il muso | nota 4/12 | `[DA VERIFICARE]` | E |
| Palla di fuoco color sabbia per 0,15–0,3 s | 14/12 | aperto | E |
| Compilazioni a metà prova (materiali del mondo dopo un salto della camera) | 15/12 | aperto | E |
| Rottami Jolt che non urtano edifici e navi; costo sul telefono non misurato; wasm 128 MB | 10/12 | aperto | E |
| Trailer: gli aghi degli strumenti della cabina che si muovono | thread del trailer, 10/12 | aperto | E |
| Trailer: danni progressivi sugli Zero colpiti (fori, fumo, pezzi che si staccano) | thread del trailer, 10/12 | fatto 16/12 (fori, fumo crescente, 3 pezzi staccati, vampata sabbia 0,15–0,3 s; solo grafica; foto in danni-zero-1612) | E |
| Trailer: sfocatura dello sfondo (profondità di campo) e raggi di luce | thread del trailer, 10/12 | aperto | E |
| Aki e Chungmu da sostituire (Fubuki fatto; manca la nave Liberty); cacciatorpediniere USA moderni | 2/12–10/12 | aperto | E |
| Modelli Meshy sul Mac non usati (idrovolante, secondo P-47, baracche, depositi, tende, comando) | 6/12 | aperto | E |
| Sottobosco e prova degli alberi misti su iPhone | 15/12 | aperto | E |
| Occlusione dietro le isole, streaming a zone, aggiornamenti lenti da lontano, particelle morbide, scatter | 12/12 e 15/12 | aperto | E |
| Contraerea che danneggia solo nelle missioni d'attacco dall'operazione 3 (D4) | 12/12 | aperto | D |
| Bombardieri 12 in quattro V, scie della contraerea (domande del giro 6B) | 1/12 | `[DA VERIFICARE se già risposte]` | E |
| Interfaccia per App Store: involucro, testi MIT/OFL nella build, asset NC da togliere, `SBLOCCA_TUTTO` spento, blocchi veri | 6/12 | aperto | F |
| Correzione `--gpu` a553030 solo su un branch di prova, non su `main` | 13/12 | aperto | infrastruttura |
| Schede di salvataggio delle skill (TORNY-, regola dei modelli, scenario leggero) in attesa del tuo «Salva» | 15/12 | aperto, tocca a Davide | — |

## 5. Fasi e gate

Ordine proposto (decisione D5): **0 → A → B → C → D → E → F**. W14 (aerei nuovi) entra tra due fasi, quando Davide
consegna un modello. Il lavoro sui minuti di GitHub (sezione 7) è fuori dal gioco e può partire quando vuoi.

Ogni gate chiede sempre, oltre ai suoi criteri: `npm run build` verde; `node prova.mjs` con l'impronta attesa;
`strumenti/misura-scene.mjs` dentro i budget di `REGOLE-GRAFICA.md`; foto su telefono verticale (390×844), orizzontale
(844×390) e PC (1280×720); «Pubblica su Aruba» verde; registro (sezione 2) aggiornato; **prova iPhone**: Davide gioca
5 minuti con l'opzione «Performance info» accesa e manda una foto dello schermo.

### Gate 0 — chiuso il 15/12, 21:37 UTC
- Davide ha approvato il file (21:30) e risposto a D5–D10 (21:37). Le risposte sono nella sezione 6.
- Resta aperto un solo punto: se ha aggiunto suoni dopo il 14/12. La cartella sul Mac non è raggiungibile da qui `[DA VERIFICARE]`: va elencata da un thread con il Mac collegato.

### Fase A — Subito visibile, senza toccare la simulazione
N6 selettore, N3 aiuti di traiettoria, N4 suoni non usati, N5 catena degli aerei, consegna del video del trailer.
Un thread (grafica e interfaccia), `VERSIONE_REGOLE` resta 26.
**Gate A:** i criteri di N3, N4, N5, N6; impronta di `prova.mjs` identica a oggi; Davide prova selettore e aiuti su
iPhone e dà il suo giudizio sull'audio e sul trailer.

### Fase B — Simulazione in fila: carrello, poi gregari
- **B1 · W8 + N2** carrello automatico, atterraggio, riarmo sul piazzale amico in 5 s, decollo con il suono di
  scottishperson. Prima di tutto: carrello nei modelli (originali Meshy dal Mac, o carrello nuovo). `VERSIONE_REGOLE` 27.
- **B2 · W9 (fatta il 16/12, regole 28)** gregari: 2 nel capitolo 1, 1 nel capitolo 2, nessuno nel 3 (adattato alle 9 missioni di oggi); ordini con
  un pulsante; possono essere abbattuti; i loro abbattimenti non danno punti. `VERSIONE_REGOLE` 28.
**Gate B:** criteri di N2 e di W9 (piano del 12/12 §5); replay registrati prima del cambio rifiutati in modo pulito;
Davide atterra su iPhone e vola le missioni 1–3 con i gregari.

### Fase C — EARN YOUR WINGS e il pulsante nuovo utente
W11 completo (piano del 12/12 §5, W11) con le lezioni 1–7, 9 (carrello), 10 (gregari), 11, 12, e gli aiuti di N3
nella lezione 5; la lezione 8 (bombe) arriva con la fase D. Più N1. Modalità `'scuola'` nella simulazione:
`VERSIONE_REGOLE` 29.
**Gate C:** un utente nuovo finisce tutto in ≤ 8 minuti sul telefono; ogni lezione provata in automatico iniettando i
comandi; foto di ogni suggerimento nei 3 formati; N1 non tocca la carriera vera; Davide la fa da capo con NEW PILOT.

### Fase D — Armi d'attacco e campagna
- **D1 · W7 + D4** bombe, grappolo contro le navi, razzi, attacco a terra, lezione 8 della scuola. `VERSIONE_REGOLE` 31.
- **D2 · W10 tappa 1** generatore, operazioni I–II (20 missioni), difficoltà a tabella. Versione nuova se cambia la sim.
- **D3 · W10 tappa 2** fino a 100 missioni, finali scritti a mano.
**Gate D (uno per tappa):** ogni missione nuova vinta da un giocatore automatico in prova (la difficoltà sale come dice
la tabella); nessuna missione impossibile; Davide gioca l'operazione nuova su iPhone.

### Fase E — Grafica e pulizia
W12 e W13 rimasti (occlusione, streaming, particelle morbide, scatter, sottobosco) e i «persi per strada» grafici della
sezione 4. Solo grafica: impronta di `prova.mjs` invariata.
**Gate E:** misure prima/dopo di `misura-scene.mjs` (nessuna scena oltre budget, memoria della scheda ≤ +15%); foto
prima/dopo; prova iPhone.

### Fase F — Verso l'App Store
Sezione «App Store» del piano del 12/12 §8 e della nota del 6/12: involucro, licenze nella build, niente NC,
`SBLOCCA_TUTTO` spento, blocchi veri, login e regola Apple 5.1.1(v).
**Gate F:** elenco licenze completo e verificato; build dell'involucro che parte su un iPhone `[DA VERIFICARE: strada
dell'involucro da scegliere]`.

W15 (teatri nuovi) parte solo dopo il gate D2, un teatro per fase.

## 6. Decisioni prese da Davide (15/12, 21:37 UTC)

| | Domanda | Decisione |
|---|---|---|
| D5 | Ordine delle fasi | Approvato: 0 → A → B → C → D → E → F |
| D6 | Carrello (N2) | Approvato con una modifica: il carrello si attiva più vicino alla pista (meno di 1,5 km, distanza da tarare in prova) e solo sulla linea d'avvicinamento, cioè allineato all'asse della pista e in discesa. Restano: sotto 150 m, con BRAKE o sotto il 75% della crociera; rientra da solo sopra 60 m; tasto G e pulsante GEAR per forzarlo |
| D7 | Atterrare su pista nemica | Sì. La contraerea continua a sparare, niente riarmo; un trofeo per chi ci riesce |
| D8 | Pulsante di N1 | Approvato: «NEW PILOT» nel menu, profilo di prova temporaneo, visibile solo con `SBLOCCA_TUTTO` acceso |
| D9 | Aiuti di N3 | Cambiato: niente pulsanti nuovi. Un solo selettore a tre livelli nelle impostazioni. Facile: aiuto alla mira automatico (fuoco automatico acceso, linee di N3 sempre). Medio: come oggi. Difficile: niente aiuto alla mira, né rombo né fuoco automatico né linee di N3. Da decidere in fase A (Q2): se il livello Difficile tiene anche gli effetti che oggi ha sulla campagna e sui nemici |
| D10 | Repository pubblico | Approvato: resta privato. Si lavora sui flussi (sezione 7) |

| | Domanda | Proposta |
|---|---|---|
| D5 | Ordine delle fasi | 0 → A → B → C → D → E → F (prima ciò che vedi subito, poi carrello e gregari, poi la scuola che li insegna) |
| D6 | Carrello (N2) | Esce da solo entro 1,5 km dalla soglia di una pista, sotto 150 m, con BRAKE tenuto o sotto il 75% della velocità di crociera; rientra da solo sopra 60 m in salita. Tasto G / pulsante GEAR per forzarlo. Numeri da tarare in prova |
| D7 | Atterrare su una pista nemica | Permesso, la contraerea continua a sparare, niente riarmo; un trofeo per chi ci riesce |
| D8 | Pulsante di N1 | «NEW PILOT» nel menu, profilo di prova temporaneo, visibile solo con `SBLOCCA_TUTTO` acceso |
| D9 | Aiuti di N3 | Accesi in Dogfight e nella scuola, opzione «Aim assist lines: full / lead only / off» nelle impostazioni; tenere premuto allunga la previsione |
| D10 | Repository pubblico per Pacific | No per ora: si risparmia molto di più sistemando i flussi di lavoro (sezione 7) |

## 7. Valutazione: un repository pubblico dedicato a Pacific

### I numeri di dicembre (misurati il 15/12 dalle API di GitHub del repository tornil)
Dal 1 al 15 dicembre: 783 esecuzioni, 834 lavori. Arrotondando ogni lavoro al minuto come fa GitHub:
**Linux 1.155 minuti (circa $6,93), macOS 91 minuti (circa $5,64), totale circa $12,57.** Il piano Free include $12 al
mese e il Pro $18: il blocco del 15/12 alle 12:57 torna con questi numeri, ma il piano dell'account e la causa esatta
non si possono leggere da qui `[DA VERIFICARE su github.com/settings/billing]`.

| Flusso | Minuti | Note |
|---|---|---|
| Pubblica su Aruba (Linux) | 422 | 268 pubblicazioni; **99 (37%) sono di Pacific**, circa 156 minuti, circa $0,94 in 15 giorni |
| Verifica Control Center (Linux) | 231 | parte a ogni aggiornamento di una richiesta di modifica verso `main` |
| Riordino Backup, prove (Linux 152 + macOS 38) | 190 | il macOS costa circa 10 volte il Linux |
| Aurora Squadron 2D, controlli (Linux) | 161 | 118 esecuzioni in 3 giorni sul branch `audit/aurora-squadron-g0`, ogni commit gira due volte (push e richiesta di modifica) |
| Altri (inviti, Piazza Affari, GPU Monitor, Pillole) | resto | GPU Monitor e DMG usano macOS |

**Spostare Pacific in un repository pubblico farebbe risparmiare circa $2 al mese** su circa $25 di consumo al mese.

### Pro
- I runner standard nei repository pubblici sono gratis («Runner usage in public repositories stays free», changelog
  GitHub del 16/12/2025; pagina «GitHub Actions billing»).
- I segreti del deploy restano al sicuro se il deploy gira solo su `push` a `main`: alle richieste di modifica da un
  fork i segreti non arrivano (tranne `GITHUB_TOKEN`).
- Per l'App Store il codice pubblico non è un problema: le linee guida chiedono licenze per i contenuti (5.2), non
  codice chiuso. Le librerie del gioco sono MIT, Apache e OFL, niente GPL.

### Contro
- **Licenze dei file**: la licenza Pixabay vieta di distribuire i file «da soli» senza un intervento creativo. Gli mp3
  in `src/musica/` e i fogli in `src/audio/fogli/` in un repository pubblico si scaricano uno per uno: rischio concreto.
  Il modello M71 (licenza Sketchfab Standard, §2.2(b)) non può stare come file a sé. I modelli Meshy a pagamento si
  possono pubblicare (sono di Davide), lasciando i metadati AI. CC0 e CC BY (con crediti) vanno bene.
- **La storia del repository**: copiare la cartella con la sua storia pubblicherebbe anche i file vecchi. Serve un
  repository nuovo senza storia, o una pulizia della storia.
- **Il gioco diventa di tutti**: oggi sta dietro l'accesso di tornil.it; con il codice pubblico chiunque lo compila e lo
  gioca, e senza file LICENSE nessuno può riusarlo legalmente ma le copie girano lo stesso.
- **Lavoro di separazione**: un deploy FTP suo verso la cartella del gioco su Aruba, la build di tornil che non lo compila
  più, la carriera che resta sulle API di tornil.it (accesso e CORS da rifare), due posti dove lavorare.
- Un runner sul Mac non va usato con un repository pubblico: chiunque può aprire una richiesta di modifica ed eseguire
  codice sul Mac (avviso esplicito della documentazione GitHub).

### Cosa conviene fare invece (thread di infrastruttura, non tocca il gioco)
1. `pubblica.yml`: `cancel-in-progress: true` (oggi `false`): più push di fila pubblicano una volta sola, l'ultimo.
   Controllare prima che la pubblicazione FTP interrotta a metà non lasci il sito a metà `[DA VERIFICARE]`.
2. `verifica-control-center.yml` e il controllo del gioco 2D: filtri `paths` (partono solo se cambiano i loro file) e
   un solo evento (non push e richiesta di modifica insieme).
3. I lavori macOS (Riordino Backup, GPU Monitor, DMG) solo a mano o su tag, oppure su un runner nel Mac per i
   repository privati (oggi gratis: il costo di $0,002 al minuto annunciato per marzo 2026 è rinviato).
4. Un budget di spesa con un metodo di pagamento valido (per esempio $5–10 al mese) per non restare bloccati a metà mese.
5. Se un giorno servirà comunque il codice pubblico: solo codice, file grezzi in un repository privato scaricati dalla
   build con un token, deploy solo su `push` a `main`, niente `pull_request_target`, niente runner sul Mac.

Fonti lette il 15/12/2026: docs.github.com (billing di Actions, prezzi dei runner, limiti, budget, account bloccato,
uso sicuro, segreti, eventi, ambienti, licenze dei repository, file grandi), changelog GitHub del 16/12/2025,
pixabay.com/service/license-summary e /terms, meshy.ai/terms-of-use, sketchfab.com/licenses, creativecommons.org,
opensource.org/license/mit, apache.org/licenses/LICENSE-2.0, openfontlicense.org, developer.apple.com/app-store/review/guidelines.
Non è un parere legale.

## 8. Prompt d'avvio di una fase (da incollare nel thread nuovo)

> Sei il thread della fase **<lettera>** di Aurora Squadron: Pacific 1942. Leggi prima
> `app-sorgenti/aurora-squadron/pacifico/PIANO-MASTER.md` (sezioni 1, 2, 5 e la tua fase), poi i workstream citati nel
> piano del 12/12 (`/mnt/project-files/aurora-pacifico/piano-grande-aggiornamento-1212.md`), `REGOLE-GRAFICA.md` e
> `STATO-PROGETTO.md`. Fai solo la tua fase. Prima di scrivere codice: domande a scelta multipla a Davide se qualcosa
> non è chiaro, poi il prompt da ingegnere da fargli approvare. Alla fine: prove del gate in
> `/mnt/project-files/aurora-pacifico/gate-<lettera>-<data>/`, push su `main` (rebase, mai forzare), registro e «persi
> per strada» aggiornati in questo file, una riga sola a Davide con il risultato e cosa deve provare su iPhone.

## 9. Prompt della fase A (in attesa del tuo ok)

**Ruolo e obiettivo.** Sei il thread della fase A di Aurora Squadron: Pacific 1942. Fai cinque cose visibili senza cambiare la simulazione. Non tocchi `src/sim/`, né `VERSIONE_REGOLE`, né la logica dei comandi: `node prova.mjs` deve dare la stessa impronta di prima. Se serve cambiare la simulazione, ti fermi e lo chiedi a Davide.

1. **Selettore di livello (D9).** In `index.html` sostituisci la casella «Auto fire» e il selettore «Difficulty Facile/Difficile» con un selettore a tre livelli, Facile / Medio / Difficile. Facile accende il fuoco automatico e le linee di N3; Medio come oggi; Difficile spegne fuoco automatico, rombo e linee di N3. La casella «Easy flight» (aereo che livella da solo) non cambia. Le preferenze salvate con la vecchia coppia si convertono una volta sola (`src/main.js`, `src/comandi.js`). Il bit DIFFICILE resta com'è per la campagna finché Davide non risponde a Q2.
2. **Linee di traiettoria (N3).** Solo disegno, in `src/grafica/segni.js` e `src/hud.js`: le tre linee della sezione 3 (previsione nemica, linea dei propri colpi, guida per la virata) e l'allungamento con il comando scelto in Q1.
3. **Selettore sottile (N6).** Sostituisci la fila di sagome sopra FLY (`aggiornaScelta()` in `src/menu.js`, `src/menu/sagome.css`, stile in `src/stile.css`) con una riga «◀ P-51D ▶»: sigla grande, nome piccolo, lucchetto e punti se l'aereo è chiuso. Frecce da tastiera, gamepad e tocco; altezza della riga ≤ 48 px sul telefono verticale (misura prima la fila di oggi e scrivilo nel gate). L'hangar non cambia.
4. **Suoni non usati (N4).** Dei 29 file della cartella di Davide il gioco ne usa 24 (vedi `CREDITS.md`). Metti in gioco i quattro che restano: jeep CJ5 come rumore di fondo delle basi, rombo della cabina (airplane-sound) sotto la cabina, un fondo di battaglia lontano filtrato (ambientgunfire), il piccolo aereo a elica (pwlpl) per gli aerei lontani. Il decollo (scottishperson) va alla fase B. Aggiungi in `CREDITS.md` la tabella «ogni file → dove suona o perché no», con la licenza ricontrollata sulla pagina di ciascuno. Il mix resta nei valori del 15/12 (`strumenti/prova-audio.mjs`); costo audio ≤ 0,08 ms per fotogramma.
5. **Catena per gli aerei nuovi (N5).** Estendi `strumenti/controlla-aerei.mjs` perché la build si fermi se manca uno dei pezzi che servono (suono del motore, sigla corta, dati del carrello quando ci saranno, immagine della cabina). Aggiorna `AGGIUNGERE-UN-AEREO.md`. Prova a secco su un branch: rifai da zero la scheda di un aereo che c'è già e controlla che la build passi solo con tutti i pezzi.
6. **Video del trailer.** Si consegna solo con il Mac collegato (Remote Control). Se non c'è, resta aperto nella sezione 4.

**Domande da chiudere prima di scrivere codice (a scelta multipla a Davide).**
- Q1: quale comando tenere premuto per allungare la previsione di N3? Proposta: il comando di mira già nel gioco, se ce n'è uno; altrimenti la previsione dura 3 s senza tenere premuto nulla.
- Q2: il livello Difficile tiene anche gli effetti che oggi ha su campagna e nemici (proposta), oppure tocca solo gli aiuti alla mira?

**Vincoli.** Nessun CDN né script nell'HTML; telefono prima; `CREDITS.md` aggiornato nello stesso cambiamento; nessun pulsante nuovo oltre a NEW PILOT (fase C).

**Gate A (criteri).** Come nella sezione 5: foto nei tre formati; `node prova.mjs` con impronta identica; `misura-scene.mjs` nei budget; prova sull'iPhone di Davide con «Performance info» accesa.

- **B1b (16/12, regole 29)** atterraggio rifinito: ruote a terra (campo `ruote` in `sim/aerei-dati.js`, misurato per aereo), rimbalzo leggero, muso alto che si abbassa, frenata più decisa, fumo e polvere al tocco (`grafica/rullaggio.js`, tabella `GEO` per aereo), suono gomme (`suoni.gomme`). Provato col ciclo completo su 4 aerei; fumo e suono mai ascoltati/visti da vicino `[DA VERIFICARE]`.
- **IA nemici più furba (16/12)** in `src/sim/nemici.js`: `LIVELLI` ha `anticipo` (mira con correzione di velocità e caduta del colpo: metà al facile, piena e col tempo di volo corretto al difficile, per Zero e contraerea), `coppia` (con due attaccanti il secondo arriva di lato e più in alto; mai nella scuola), `fuga`/`fugaProb` (si ritirano sotto il 20% / 30% di salute), `immelmann` (nuova schivata, solo difficile, 1 su 5). Provato in simulazione (`prova.mjs`, armi, scuola, missioni); **non provato nel browser né sul telefono** `[DA VERIFICARE]`; tarature inventate.
- **Contraerea di gruppo (16/12)**: `LIVELLI.concentra` (solo difficile, 0,7): le batterie di terra e delle navi sparano verso uno scarto comune (`s.flakCom`, rinnovato ogni 1,5 s, `concentra()` in `nemici.js`), così scoppi e traccianti convergono. Provato solo in simulazione `[DA VERIFICARE]` a vista e sul telefono.
- **Meteo e notti (16/12)** `grafica/meteo.js`: alba (5,9), tramonto (18,1) e notte con luna e stelle (`buio(ora)`, la luna prende il posto del sole), foschia fitta (`cielo.foschia`); pioggia, temporale e lampi c'erano già. Ogni missione può avere `cielo: { ora, livello, foschia }` in `sim/missioni-dati.js` (69 delle 100; senza, il tempo cambia di giorno come prima; solo grafica, nessun cambio di regole). `grafica/fari.js`: da 3 a 6 fari della contraerea (coni additivi, uno aggancia l'aereo vicino), solo di notte. Prova: `strumenti/prova-meteo-browser.mjs` (foto in project-files `aurora-pacifico/meteo-notte-1612/`). **Non provato sul telefono vero né misurato con `misura-scene.mjs`** `[DA VERIFICARE]`; tarature (luci, ore, quali missioni) inventate.
- **Difesa della flotta (16/12, regole 42)** nemici nuovi: aerosiluranti B5N a pelo d'acqua che lanciano siluri (`s.siluri`, scia continua `STILI.siluro`) e G3M in formazione con mitraglieri di coda (quelli di prima) che bombardano la portaerei amica (`s.nave`, 100 di scafo: siluro 25, bomba 6; cannoni della nave in `cannoniNave`). Eventi di missione `flotta`, `siluranti`, `incursione` con `nave: true`; obiettivo `flotta`, stella `nave`. Otto missioni della campagna rifatte con lo stesso id (op3m4, 4m8, 5m7, 6m1, 7m1, 8m9, 9m6, 10m4; tabella `CONVERSIONI` in `sim/missioni-dati.js`), tutte nella laguna. Prove: `strumenti/prova-flotta.mjs` (terminale), `prova-flotta-browser.mjs` (foto). Modelli già nel gioco (b5n, g3m), nessun G4M. **Non provato sul telefono vero né nel formato 844x390**; tarature (danni, numeri, mira dei siluri) inventate `[DA VERIFICARE]`.
- **Assi nemici (16/12, regole 46)**: gli assi dei finali (`asso` in `missioni-dati.js`: Kage, Hoshi, Ryu, Wingman dell'ammiraglio, e nuovi Iwao e Shiro nei finali 7 e 8) hanno una livrea (`tinta`, moltiplicata sul modello in `nemici3d.js`), tattiche dure (`ASSO` in `nemici.js`: +10% velocità, virata +20%, portata +30%, mira più stretta, reazione rapida, anticipo pieno, Immelmann più frequente, non attaccano a turno e non fuggono mai) e una frase alla radio quando cadono (`perso`). Nomi, frasi e colori inventati `[DA VERIFICARE]`; la livrea non è ancora vista in foto da vicino.
- **Gregari più svegli (16/12, regole 50)**: in COVER (`gregari.js`, `scegliZero`) attaccano per primi lo Zero che ti ha in coda (`sullaCoda`, entro 1300 m) e lo dicono alla radio (`gregarioCoda`, `gregarioAvvista`, una chiamata ogni 12 s). Assi: foto della livrea di Kage in cabina in `/mnt/project-files/aurora-pacifico/assi-1612/`. `prova.mjs` esce con errore anche senza queste modifiche (fondale delle rotte dei teatri nuovi, non è roba di Pacific IA).
- **Ordini ai gregari in più (16/12)**: il giro del pulsante diventa COVER, ATTACK, FORM UP, MY TARGET (lo Zero più in linea col muso), BREAK (largo, cacciano per conto loro entro 900 m), GO HOME (verso la prima pista, senza sparare; nel Dogfight si fermano al bordo dell'arena). Risposte alla radio e colori del pulsante nuovi. Livree degli altri assi: montaggio in `assi-1612/` (si vede bene solo Hoshi, dorato; le altre erano fuori inquadratura) `[DA VERIFICARE]`. Corretto anche un errore vecchio di `radio.js`: virgole sciolte nell'elenco delle frasi (`ondata`, `abbattuto`…) lasciavano buchi e la radio andava in errore a caso.
- **Duelli con gli assi (16/12)**: quando arriva l'asso (`lanciaOndata`) gli altri Zero dell'ondata diventano scorta (`scorta`, `aggiornaDuello` in `nemici.js`): girano a 2,2 km senza sparare finché l'asso non cade o passano 90 s; l'asso sfida alla radio dopo 4 s (`sfida` in `missioni-dati.js`). Livree riviste (Iwao azzurro, Shiro arancio, Wingman viola chiaro): montaggio in `assi-1612/assi-montaggio3.png`; il viola di notte resta poco visibile `[DA VERIFICARE]`.
- **Zero in coppia (16/12)**: con due Zero all'inseguimento (`ruolo` in `nemici.js`) l'id più basso fa l'ESCA (dritto addosso al giocatore, un filo più basso) e l'altro il CACCIATORE: sale al punto «sopra il giocatore dalla parte del sole» (`SOLE`, copia fissa della luce della grafica, non segue il meteo) e si tuffa quando l'esca è a meno di 800 m, quando ha 200 m di quota o dopo 10 s. Se uno è colpito chiama aiuto alla radio (`zeroAiuto`) e il compagno attacca subito. Non vale nella scuola né per gli assi. Provato in simulazione, non visto nel browser `[DA VERIFICARE]`.
- **Sole condiviso (16/12)**: `src/sim/sole.js` è l'unica fonte di ora del giorno, tempo e direzione del sole (tabella ogni mezz'ora al posto di seno e coseno, che la simulazione non può usare); la grafica (`grafica/meteo.js`) la importa. La simulazione legge `s.cielo` (il cielo del volo: ora, livello, foschia) e `s.semeMeteo`, che `main.js` mette sulla partita dopo averla creata. Chi aggiunge altro che dipende dal seme del meteo (il vento per missione) deve usare lo stesso `s.semeMeteo`. I Zero in coppia attaccano dal sole solo di giorno e con il sole a più di 12° (`s.soleUtile`); di notte e all'alba piena resta l'attacco di lato. Foto del tuffo dal sole: non riuscita (il Zero in picchiata resta fuori inquadratura), il comportamento è provato solo in simulazione `[DA VERIFICARE]`.
- 16/12 Bombardieri nemici che si difendono: formazione G3M che si stringe all'arrivo dell'attaccante, fuoco incrociato sul più vicino (BATTAGLIA.difesa, minacciaFormazione in battaglia.js), bombardiere colpito esce di formazione. Numeri e soglie miei [DA VERIFICARE]; non provato su iPhone.
- 16/12 Taratura mitraglieri G3M: coda piu forte, dall'alto meno raffiche (BATTAGLIA.difesa.coda*/alto*). Misura in sim (difficile, passaggio): coda 32 pt, alto 13, fronte 7; facile quasi 0. Foto in project-files aurora-pacifico/bombardieri-1612. [DA VERIFICARE] su iPhone.
- 16/12 Abilita dei nemici (ABIL in nemici.js, z.abilita 0/1/2, scegliVittima, z.rientro/z.picchiata): novellino sbaglia, veterano verticale e gregari come bersagli, danneggiato rientra alla base. Probabilita in LIVELLI.abilita, tutto mio [DA VERIFICARE]. Misura in sim con bot a inseguimento (70 partite x 300 s, difficile): raffiche novellino 6,7k / normale 8,0k / veterano 8,2k; rientri 109/77/84; danni al giocatore quasi uguali (400/359/359). 7 frasi radio senza traduzione (controlla-lingua).
- 16/12 Veterani piu pericolosi (ABIL cad/pausa/mira, z.coordinata): bot a inseguimento, difficile, 70 partite x 300 s con grazia 1 s: colpi al bot per Zero veterano 1,78 vs normale 1,10 (x1,6); in facile la grazia di 5 s satura i colpi, ma i proiettili entro 30 m sono x1,5. Foto dei colori a 844x390 NON riuscita (Zero fuori inquadratura, strumenti/foto-abilita-browser.mjs da sistemare).
- 16/12 Assi di meta campagna (ASSI_MEZZO in missioni-dati.js): op4m7 Takeda (giada), op5m9 Sora (argento), op6m7 Mori (bronzo), op7m8 Hayate (turchese); nomi, colori e frasi miei [DA VERIFICARE]. Foto colori novellino/veterano e radio dell'asso in project-files aurora-pacifico/abilita-1612; strumenti foto-abilita-browser.mjs e foto-asso-browser.mjs (cinepresa con ?debug).
- 16/12 Manovre difensive (MOSSA.FORBICI/SOLE in nemici.js, scelta per abilita in iniziaSchivata; radio zeroSole). Novellino giallo-verde vivo (Color 3,2.3,0.6, moltiplicatore oltre 1). Foto col sereno in project-files aurora-pacifico/abilita-1612. Nel bot i veterani si schiantano un po' di piu (25 su 396).
- 16/12 Contraerea furba (s.dritto in contraerea(), kd cadenza, granata extra a quota prevista, sbarramento a quota prevista). Prova flak.mjs (4 missioni d'attacco, 90 s a 700 m): volando dritto raffiche leggere +21%, cannoni pesanti +70%; a zigzag invariato. Colpi al giocatore troppo pochi per confrontare [DA VERIFICARE]. Schianti dei veterani 25 -> 5 (margine dal suolo con la picchiata).
- 16/12 Scorte che intercettano (minacciaFormazione.int in battaglia.js, BATTAGLIA.difesa.intercettori 2): provato in sim (69 colpi veri di scorta in 85 s, bot dietro la formazione). Colpi totali al bot invariati (21): la taratura del danno e' da fare giocando [DA VERIFICARE]. 21 frasi radio non tradotte (avviso lingua).
- 16/12 regole 92: navi nemiche più furbe sotto attacco aereo (virata stretta, cortina di fumo, flak concentrata sul picchiatore); numeri miei [DA VERIFICARE]
- 16/12 regole 98: comandante di flotta nemico (navi si stringono attorno alla portaerei); foto cortina strumenti/foto-cortina-browser.mjs; il TBF non lancia siluri (nessun siluro del giocatore) [DA VERIFICARE]
- 16/12 siluro Mk 13 del TBF (carico mk13, tasto bomba, s.mk13, navi pettinano la scia); numeri miei [DA VERIFICARE]; carico appeso mostra una bomba al posto del siluro
- 16/12 HUD siluro: pulsante TORP con bordo verde/rosso (quota<90 m, vel<85 m/s), segno d'acqua verde/rosso; foto in aurora-pacifico/siluro-1612, strumenti/foto-siluro-browser.mjs
- 16/12 aerosiluranti nemici a tenaglia (siluranteMissione, evento tenaglia, radio tenaglia da tradurre); 55° a sinistra/destra della rotta della portaerei [DA VERIFICARE]
- 16/12 Zero: virata -45% oltre 105 m/s (velDura, NEMICI); solo bot, non giocato [DA VERIFICARE]
