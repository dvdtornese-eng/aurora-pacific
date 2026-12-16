# Aurora Squadron: Pacific 1942 — a che punto siamo (per chi riprende il lavoro)

Scritto il 6/12/2026 per un'altra AI (Claude, Codex o altre) che deve continuare senza fare domande a Davide.
Ultimo stato del gioco su `main`: `fcc88b2` (5/12, tablet in qualità alta). Questo file si aggiorna nella stessa modifica
che cambia qualcosa di grosso: se è vecchio, fidati del codice e di `git log`, non di qui.

> **Dal 15/12 l'ordine del lavoro e lo stato di ogni richiesta stanno in [`PIANO-MASTER.md`](PIANO-MASTER.md)**: fasi
> con gate, registro di cosa è fatto e cosa no, «persi per strada». Leggilo prima di iniziare un lavoro nuovo e
> aggiornalo prima di chiudere.

> **English TL;DR.** Browser flight combat game, WW2 Pacific (Midway 1942). three.js r187 + Vite, plain JS, no
> framework. Deterministic fixed-step sim in `src/sim/` (replays with a hash), graphics in `src/grafica/` and
> `src/scena.js`. Built into the tornil.it site and published by pushing to `main` (GitHub Action → FTP to Aruba).
> Code comments and this doc are in Italian; the game UI is in English on purpose. Owner: Davide (non-developer,
> plays on iPhone 16 Pro Max, must run down to iPhone X/11). Read sections 4 and 10 before touching anything.

## 1. Cos'è e dove gira

- Gioco di combattimento aereo nel browser, Pacifico 1942, attorno all'atollo di Midway. Il giocatore pilota un P-51D.
- Indirizzo: `https://www.tornil.it/apps/aurora-squadron/pacifico/` (dietro l'accesso del sito; esiste anche un link
  pubblico `/p/<token>/pacifico/` creato dall'amministratore). È una prova interna, non un gioco pubblico.
- Sorgenti: `app-sorgenti/aurora-squadron/pacifico/` nel repository `dvdtornese-eng/tornil`. Il resto del repository è
  il sito tornil.it (leggi anche il `CLAUDE.md` della radice: mappa, CSP, regole del sito).
- Il sito sta su hosting Aruba condiviso: solo file statici, PHP 8 e SQLite. **Sul server non c'è Node**, niente
  WebSocket, niente processi sempre accesi. Tutto il gioco gira nel browser.
- CSP del sito: `script-src 'self'; style-src 'self'` (niente script o stili scritti dentro l'HTML, niente CDN). Per
  questo gioco Davide ha approvato il 5/12 anche `'wasm-unsafe-eval'` (in `apps/apps.json`), come per Vittoria:
  WebAssembly nel browser ora si può usare, ma oggi il gioco non ne usa.

## 2. Stack e cartelle

- three.js r187 (`WebGLRenderer`), `postprocessing` di pmndrs 6.x, Vite 8. JavaScript semplice (ES moduli), niente
  TypeScript, niente React nel gioco. Circa 16.000 righe in `src/`.
- Musica: in volo 16 brani (5 del 25/11 e 11 Pixabay del 15/12), scelti secondo l'azione da `src/colonna.js`; nel menu
  3 brani di Kevin MacLeod, CC BY 4.0 (dal 6/12). Suoni: dal 15/12 registrazioni vere Pixabay in cinque fogli
  (`src/audio/`: `gioco.js` il motore, `banca-dati.js` dove sta ogni pezzo, fatti da `strumenti/suoni-gioco.py`): spari a
  tre strati, motori veri, suoni nello spazio col ritardo del suono, mixer con compressore e limitatore. I suoni in codice
  (`src/suoni.js`) restano di riserva. Prova: `strumenti/prova-audio.mjs` (prima/dopo in mp3 e misure LUFS). Crediti in
  `CREDITS.md`.

| Dove | Cosa c'è |
|---|---|
| `src/main.js` | Avvio, ciclo a passo fisso con interpolazione, HUD, scelta della qualità e del dispositivo, scala della risoluzione |
| `src/sim/` | **La simulazione deterministica** (volo, nemici, battaglia, navi, mondo, rilievi, numeri). Niente three.js qui |
| `src/sim/volo.js` | `nuovaPartita(seme, modalita)`, `passo(s, cmd)`, `REGOLE`, `POTENZIAMENTI`, `TASTO`, impronta dello stato |
| `src/sim/battaglia.js` | La battaglia su Midway (incursioni G3M, scorte di Zero, B-17 amici, pattuglia USA): `MODELLI_BATTAGLIA` |
| `src/sim/nemici.js` | Gli Zero che attaccano il giocatore (stati, livelli, manovre), `casuale(s)` |
| `src/sim/mondo.js` | Atollo, piste, `AREA` (volo libero), `ARENA` (dogfight), `SCENARI` della base nemica |
| `src/sim/aerei-dati.js` | (12/12) I numeri della simulazione di ogni aereo pilotabile (velocità, virata, danno, corazza): solo dati |
| `src/aerei/` | (12/12, W1) **Il registro degli aerei pilotabili**: una scheda per aereo (`<id>.js`: hangar, modello, cabina, occhi, camere, canne, eliche, tettuccio, preparazione, battaglia, crediti), elencate in `index.js`. Il gioco e gli strumenti leggono solo da qui. Come si aggiunge un aereo: `AGGIUNGERE-UN-AEREO.md` |
| `src/killcam.js` | (16/12) Kill cam: la camera gira al rallentatore attorno al caccia abbattuto o alla nave affondata (`scena.cinepresa`), pausa 18 s (9 s navi), saltabile con tocco/Invio, opzione Video → Kill cam. Solo grafica: i passi e il registro non cambiano. Il replay del volo (REPLAY LAST FLIGHT, e WATCH REPLAY nel debriefing) usa le stesse kill cam con pausa più corta. Prova: `strumenti/prova-killcam-browser.mjs` |
| `src/replay-cam.js` | (16/12) Barra del replay: velocità ½×/1×/2×/4× (accumulo × fattore, stessi passi) e FREE CAM (trascina = gira, rotella/pizzico = distanza, via `scena.cinepresa`). Prova: `strumenti/prova-replay-browser.mjs` |
| `src/preferiti.js` | (16/12) Replay preferiti: fino a 5 voli salvati su questo dispositivo (`aurora-pacifico:preferiti`), scheda REPLAYS nel libretto (WATCH / DELETE), si salvano da SAVE REPLAY nel debriefing o da ★ SAVE nella barra del replay. Con regole cambiate (VERSIONE_REGOLE) restano nell'elenco ma non si rivedono. Il replay libera il mouse bloccato (niente pausa) |
| `src/foto.js` | (16/12) Modalità foto: dalla pausa PHOTO MODE, camera libera (come il replay), filtri NONE/SEPIA/B&W/COLOR/FADED dal vivo (CSS sul canvas, vignetta, grana) e SAVE (JPEG rifatto pixel per pixel; sul telefono si condivide). Esc/DONE tornano alla pausa. Prova: `strumenti/prova-foto-browser.mjs` (anche kill cam portaerei). Per lo scatto si alza la risoluzione al massimo dello schermo e la qualità al massimo, poi si ripristinano |
| (montaggio in `main.js`) | (16/12) BEST MOMENTS nel debriefing: il registro porta `momenti` [passo, tipo] (1 uccisione, 2 nave, 3 portaerei, 4 passaggio ravvicinato < 70 m; non entrano nell'impronta). Il montaggio rigioca il volo saltando (simulazione senza disegno, taglio nero) a ogni momento, 3 s prima e 2 dopo, max 8, con la camera CINEMA; NEXT/END. Prova: `strumenti/prova-momenti-browser.mjs` |
| `src/clip.js` | (16/12) SAVE CLIP: registra il montaggio dei momenti migliori (MediaRecorder + captureStream, mp4 se il browser lo sa, altrimenti webm), pausa tra un salto e l'altro; sul telefono la condivisione nativa, sul PC il download. Pulsante nel debriefing e BEST MOMENTS / SAVE CLIP per ogni volo del libretto (scheda REPLAYS). Prova: `strumenti/prova-clip-browser.mjs` (mp4 h264 1280x720, 33 s). Non verificato: telefono vero, share sheet |
| `src/foto.js` (filtri) | (16/12) PHOTO MODE: in più KODACHROME (rossi pieni, ombre dense) e NEWSREEL (bianco e nero duro, grana grossa), FOCUS BLUR (profondità di campo: centro a fuoco, bordi sfocati; dal vivo con backdrop-filter, nel JPEG sfocatura a 1/6 mescolata pixel per pixel). Prova: `prova-foto-browser.mjs` (PC). Non verificato: telefono, Safari |
| `src/cinegiornale.js` | (16/12) cinegiornale di fine operazione: dopo l'ultima missione vinta di ogni operazione (una volta per operazione, sempre se Filmati = sempre, mai se = no o movimento ridotto) parte un filmato in bianco e nero con grana, schede di titolo anni '40, voce fuori campo scritta a schermo e i momenti migliori (max 3 per missione, camera CINEMA) dei tre voli più forti dell'operazione (`aurora-pacifico:cinegiornale`, scritto da chiudiVolo). SKIP, tocco o Invio; poi il debriefing. Prova: `strumenti/prova-cinegiornale-browser.mjs` (voli di prova sintetici). Non verificato: un volo giocato vero fino al cinegiornale, telefono |
| `src/consigli.js` | (16/12) OCCASIONI UNA VOLTA SOLA: bombe (bersaglio a terra sotto un carico), razzi (bersaglio davanti), appontaggio (poca benzina o munizioni con un ponte amico); testo per tocco/tastiera/gamepad, pref `consigliVisti`; prova `strumenti/prova-consigli.mjs`. TRAILER CORTO: all'avvio parte da `INIZIO_CORTO` (24,02 s: flotta nemica, contraerea, picchiata, titolo, 12 s) con la musica agganciata a metà (come allo sblocco tardivo della fonica); WATCH INTRO rifà quello intero (36 s); SKIP è un pulsante bordato subito visibile. Non verificato: la musica allineata alle immagini ascoltata dal vivo (la prova è senza audio vero). Primo volo:  (telefono per primo): una riga contestuale alla volta, «trascina il pollice dove vuoi per sterzare» → «gira verso il segno rosso» → «tieni lo Zero nell'anello, tieni FIRE» → «ZERO DOWN»; spariscono da soli e non tornano dopo il primo abbattimento (pref `consigliVisti`); solo con 0-1 voli e mai nella scuola. Offerta EARN YOUR WINGS accorciata. Dal trailer al volo: 2 tocchi (NOT NOW, FLY). Prova: `strumenti/prova-primi-minuti-browser.mjs` (844x390 e 390x844, foto in $FOTO). Non verificato: telefono vero |
| Trailer di gameplay (`docs/media/`) | (16/12) mp4 di 38 s e GIF di 6 s, generati dal gioco: `strumenti/registra-voli-trailer.mjs` (pilota automatico in Node, 30 semi, tiene i 4 voli più ricchi e annota i momenti come `segnaMomento`) e `strumenti/filma-trailer.mjs` (Chromium con rAF e `performance.now` finti, 24 fps, `__volo.catenaMomenti`, camera CINEMA, interfaccia nascosta; ~0,5 s a fotogramma con SwiftShader). Titoli e musica (`apertura-epic-3.mp3`) aggiunti con ffmpeg. |
| `src/registro.js` | Registrazione dei comandi e replay; **`VERSIONE_REGOLE` (oggi 26)** |
| `src/scena.js` | La scena three.js: camera, visuali, vetrina del menu, aereo del giocatore |
| `src/nemici3d.js` | Disegno di aerei in volo, a terra, navi, mezzi, contraerea (istanze, vicino/lontano, ritaglio) |
| `src/grafica/` | Mare, cielo/foschia, isole, basi, modelli (`flotta.js`), P-51D (`mustang.js`, `tettuccio.js`, `superfici.js`), immagini della cabina, una per aereo (`cabine.js`), effetti, post-produzione (`schermo.js`) |
| `src/grafica/fx/` | (12/12, W4a) **Effekseer vero**: il motore (`vendor/effekseer-1.80.8/`, MIT), `effekseer.js` (carica, suona, disegna dentro la scena), `catalogo.js` (gli effetti, chi fa cosa, i tetti), `effetti/` (i progetti `.efkproj` dell'editor, i `.efk` cotti e le texture `tex/`) |
| `src/menu.js`, `src/navigazione.js`, `index.html`, `src/stile.css` | Menu (tastiera, gamepad, tocco), schede, libretto del pilota |
| `src/apertura/` | (9/12, giro 3 10/12) Caricamento, trailer di 36 s fatto col motore, passaggio al menu e menu dal vivo: `apertura.js` (le fasi), `regia.js` (riprese su una copia della partita), `copione.js` (le inquadrature), `fonica.js` (i suoni registrati e la musica), `suoni/` (25 registrazioni CC0) |
| `src/modelli/` | I GLB del gioco (già alleggeriti) e `rilievi.bin` (isole cotte) |
| `strumenti/` | Script da usare a mano: catena dei modelli, controlli, audit grafico, confronti A/B (sezione 8) |
| `CREDITS.md` | Origine e licenza di **ogni** risorsa presa da fuori. Si aggiorna nella stessa modifica |
| `REGOLE-GRAFICA.md` | (12/12, regole 15-17 il 15/12) Budget per fotogramma, come si misura, le 17 regole di rendering, come si sceglie una tecnica. Da leggere prima di toccare la grafica |
| `PIANO-MASTER.md` | (15/12) **Il piano master a gate**: richieste del 15/12 (N1–N7), registro dello stato di W1–W15, «persi per strada», fasi 0 e A–F con i criteri di uscita, decisioni aperte, valutazione del repository pubblico per i minuti di GitHub |
| `ALBERI.md` | (15/12) La ricetta per rifare gli alberi in stile realistico morbido: cosa non va oggi, specie del 1942, i 7 ingredienti, le 4 strade, la prova fotografica da fare prima, i passi nella catena |
| `prova.mjs` | Prova del determinismo |
| `../LEGGIMI.md` | Descrizione storica delle tre prove (gioco 2D, `volo/`, `pacifico/`) |

## 3. Come si prova

```bash
# dalla radice del repository
npm ci
node app-sorgenti/aurora-squadron/pacifico/prova.mjs            # determinismo: due voli uguali, stessa impronta
node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-scala.mjs   # regole della scala di risoluzione
node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-modelli.mjs   # modelli troppo scuri / normali rotte / pezzi staccati
node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-aerei.mjs     # (12/12) il registro degli aerei: campi, file, crediti, sagome
node app-sorgenti/aurora-squadron/pacifico/strumenti/foto-aerei.mjs --scrivi=/tmp/a.json   # (12/12) foto dei 4 aerei + dati; poi --confronta=/tmp/a.json: uguali al pixel?
node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-aggancio.mjs  # il tempo dei fotogrammi agganciato allo schermo
node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-nuovo-pilota.mjs  # (15/12) NEW PILOT: la carriera vera e il localStorage restano identici, nessun avviso all'account
node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-nuovo-pilota-browser.mjs [nome W H tocco]  # (15/12) lo stesso nel browser (serve il gioco compilato); VOLO=1 aggiunge un volo di prova
node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-fx.mjs /tmp/fx/dopo --foto   # (12/12) Effekseer: strisce di foto, scena peggiore (--misure), senza WASM (--senza-wasm); uso in testa al file
npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js # solo il gioco
#   → dist/_privato/apps/aurora-squadron/pacifico/  (servila con un server statico qualunque e apri index.html)
npm run build    # tutto il sito: controlla la mappa e i pesi, compila tutte le app (lo fa anche la pubblicazione)
```

- Parametri utili nell'indirizzo: `?debug` (fotogrammi, chiamate di disegno, triangoli, `window.__scena`, `window.__volo`),
  `?q=alta|media|bassa`, `?modalita=dogfight|esplora`, `?dpr=`, `?aa=`.
- Foto e misure nel cloud: Playwright con Chromium già installato (SwiftShader: lento, circa 2 fotogrammi al secondo;
  i tempi assoluti non valgono, contano le proporzioni). Aspetta circa 40 s che la scala si assesti, poi
  `__volo.risparmia(0)`. Per confronti a pixel: ferma `performance.now` e il mare (vedi `strumenti/ab-grafica.mjs`).
- **Misure delle scene di riferimento (12/12): `strumenti/misura-scene.mjs`** (Dogfight, passaggio basso su Eastern
  Island, attacco alla flotta, trailer intero; telefono dritto, di traverso e PC; triangoli, chiamate, particelle,
  memoria della scheda). Base in `strumenti/misure-base.json`, budget e uso in `REGOLE-GRAFICA.md`. Prima e dopo ogni
  modifica alla grafica: `--confronta=strumenti/misure-base.json`.
- Misure vere della scheda grafica: sul Mac di Davide (Chrome, Apple M3 Pro) con `strumenti/audit-grafica.mjs --gpu`.
  Sul Mac il repository è `~/CLAUDE CODE/TORNIL`, di solito sul branch `anteprima`: **non toccarlo**, usa un worktree.
- Il telefono non si misura da qui: le prove sul telefono le fa Davide.
- Scatti in volo (7/12): `strumenti/scatti.mjs` (lavoro di ogni fotogramma, memoria da buttare, shader e texture nati
  a metà volo; `--leggi a.json b.json` confronta due versioni) e `strumenti/cadenza.mjs` (quanto sobbalzano camera e
  aereo sullo schermo con gli orologi dei browser veri: 60 Hz preciso o a millesimi interi come Safari, 30, 45, 120).
  Il secondo usa un orologio finto, quindi vale anche col processore lento del cloud.

## 4. Regole che non si discutono

1. **La simulazione è deterministica.** Dentro `src/sim/`: niente three.js, niente tempo del browser, niente
   `Math.random`, `Math.sin/cos/tan/atan2/pow/exp`. Solo + − × ÷, `Math.sqrt/abs/min/max/floor/imul` e le funzioni di
   `sim/numeri.js`; il caso viene da `casuale(s)` (seme della partita). `prova.mjs` controlla anche questo.
2. **Ogni cambio della simulazione alza `VERSIONE_REGOLE`** in `src/registro.js`, con una riga che dice cosa cambia
   (la lista è lì). I replay vecchi smettono di valere: è voluto.
3. La grafica (`src/grafica/`, `scena.js`, `nemici3d.js`) non entra mai nella simulazione: lì `Math` si usa liberamente.
4. Niente CDN, font e librerie in locale; niente script o stili dentro l'HTML (CSP).
5. Ogni modello, texture, musica o dato preso da fuori va in `CREDITS.md` (autore, licenza, link, cosa si è cambiato),
   e nei crediti del menu. Niente modelli presi da altri giochi. **Obiettivo App Store (Davide 6/12): niente licenze NC
   (non commerciali), ND o di origine non chiara**; CC BY sì, col credito. I modelli Meshy di Davide sono suoi (piano a
   pagamento, confermato il 6/12).
6. Niente dati inventati spacciati per veri: ciò che non si sa si scrive `[DA VERIFICARE]`.
7. Codice e commenti in italiano; testi del gioco in inglese (pubblico internazionale); risposte a Davide in italiano.
8. Telefono per primo. Tetto del telefono: circa 250.000 triangoli per fotogramma (oggi 70–125 mila misurati in media).
9. Il menu mostra solo cose vere: niente pulsanti finti («Campaign», «Multiplayer») finché non esistono.
10. **Grafica: `REGOLE-GRAFICA.md`** (12/12): il budget per fotogramma (telefono e PC), come si misura e le 17 regole di
    rendering (si disegna solo ciò che la camera vede, copie, dettaglio secondo i pixel, ombre vicine, niente oggetti
    nuovi per fotogramma, chiome di foglie e non blocchi, particelle morbide, licenze buone per l'App Store…). Valgono
    per gioco, trailer e menu; si leggono prima di toccare la grafica. Gli alberi nuovi seguono `ALBERI.md` (15/12).

## 5. Modalità di gioco

- **DOGFIGHT**: arena piccola sopra la laguna di Midway (`ARENA` in `sim/mondo.js`: centro −2000, −700, raggio 2200 m,
  si parte a 1500 m, tetto 1800). Zero a ondate di 2/3/4, niente bombardieri né contraerea; oltre il bordo l'aereo
  torna indietro da solo. Camera più vicina. **Sul telefono è l'unica modalità** (tocco e lato corto < 600 px).
- **OPEN BATTLE** (nel codice `esplora`, prima «Free Flight»): tutta la mappa, battaglia su Midway con incursioni di
  G3M scortati, flotte, base nemica, contraerea, B-17 amici. Si parte a 1200 m. Solo tablet e computer.
- Tablet e computer scelgono dal menu (Dogfight di base, scelta ricordata). Replay senza `modalita` = esplora.
- **Scelta dell'aereo (12/12):** sopra FLY una riga sottile «◀ P-51D ▶» (dal 15/12, N6; prima una fila di sagome) con i 4 aerei pilotabili (`aggiornaScelta` in
  `src/menu.js`; sagome bianche viste dall'alto in `src/menu/sagome.css`, fatte dai GLB da `strumenti/crea-sagome.mjs`).
  Un tocco sceglie e vale per ogni volo (`aereoScelto` in `main.js`); un aereo chiuso (vista giocatore) apre l'hangar.
- **Radio (12/12):** piccola chat bianca senza riquadro a sinistra, sopra la minimappa (`#radio`, `src/radio.js`): al
  massimo 3 righe, nome in Stardos Stencil e frase in Courier Prime (`src/font/`), una riga ogni 8 s e non più di 4 al
  minuto, ogni riga resta 12 s. Le frasi stanno in 2 righe (≤ 54 caratteri col nome). Le frecce fuori schermo
  scansano la chat (`zonaChat` in `hud.js`); sul telefono dritto sale sopra EVADE e LOOK BACK.
- Il volo: niente stallo, niente raddrizzamento forzato, cabrata e picchiata libere; resta solo il livellamento delle
  ali. Mezzo tonneau automatico se si resta capovolti a stick fermo. Colpi .50 a 870 m/s con la caduta. Fuoco automatico
  acceso di base. Il mouse è una cloche. Destro = EVADE (il doppio clic non deve farlo partire).
- Libretto del pilota: `localStorage` `aurora-pacifico:pilota` (missioni, vittorie, migliore, secondi), gradi USAAF a
  0/5/15/30/60 vittorie (`GRADI` in `src/menu.js`). Preferenze: `aurora-pacifico:pref`.

### L'apertura (9/12, giro 3 il 10/12)

Davide (9/12, «MASTER PROMPT»; 10/12, «INTRO TRAILER AAA»): caricamento cinematografico con l'avanzamento vero, trailer
di 30-40 s fatto col motore del gioco (niente video), saltabile, a ogni ricarica, poi il menu senza nero e con la scena
viva dietro. Suono con registrazioni vere (licenza adatta alla vendita), musica che cresce fino all'attacco alla flotta.
- Fasi in `src/apertura/apertura.js`: carica (la laguna dall'alto, il marchio, la riga col vero avanzamento di modelli,
  piante, nuvole, musica e suoni, da `main.js`; SKIP già visibile: vuol dire niente trailer) → trailer (parte da solo
  anche con l'audio bloccato dal browser: in basso a destra TAP FOR SOUND / CLICK OR PRESS A KEY FOR SOUND, il primo
  gesto sblocca e non salta, poi SOUND ON per 1,6 s) → uscita (il marchio vola al suo posto, l'ultimo fotogramma, con
  la cabina se c'era, sfuma sul menu) → menu dal vivo. Saltare (Esc, SKIP, un tocco o tasto con l'audio acceso, A/B
  del gamepad, la scheda nascosta) succede una volta sola; un errore nelle riprese porta al menu.
- Le riprese (`regia.js`) girano su una **copia** della partita del menu: la simulazione non si tocca. Il copione
  (`copione.js`, `DURATA` 36 s) ha 16 inquadrature in 5 sequenze: oceano, squadriglia (solo P-51D), elica, pilota,
  cabina (con la foto della cabina del P-51D e l'anello del collimatore sopra, `#ap-cabina`), rottura, Zero dal sole,
  virata, mirino, Zero colpito (fumo → motore che tossisce → instabilità → fuoco → mare, niente vite), in mare, flotta,
  contraerea, picchiata, impatto, titolo sul colpo dell'orchestra a 32,57 s. Il trailer si gira sempre col P-51D
  (`main.js` crea la scena con lui se il trailer si vedrà; l'aereo dell'hangar torna col menu, `aereo()`).
- Il suono del trailer (`fonica.js`): 25 registrazioni CC0 di Freesound in `src/apertura/suoni/` (elenco in
  `CREDITS.md`, preparate da `strumenti/suoni-trailer.py` → `campioni-dati.js`), con distanza, effetto Doppler,
  panorama e attenuazione; la musica (`apertura-epic-3.mp3`, 38,27 s) passa dalla presa della musica del gioco, gli
  effetti da quella degli effetti, e la musica si abbassa sotto i colpi forti. Tutto è scritto in un registro a tempo
  di trailer: allo sblocco dell'audio si rifà dal punto giusto; `__apertura.audio()` lo rende fuori linea in un WAV.
  A fine trailer la memoria dei suoni si rende (restano merlin, vento, boato e flak del menu dal vivo).
- **I piloti vivi** (13/12, W5): `src/grafica/pilota-vivo.js` muove due piloti con lo scheletro (testa, busto, mani sui
  comandi, gesti), senza animazioni registrate; `src/grafica/aerei-vivi.js` disegna gli aerei della battaglia più vicini
  (PC 6, telefono 3; 150 m in gioco, 320 m nel trailer) con tettuccio di vetro, cabina e pilota al posto dell'istanza:
  vale per gli Zero e per i gregari P-51. Nel copione un attore può avere `pilota: (τ, A) => ({ guarda, gesto })`; senza
  ordini guarda il nemico vicino.
- **La portaerei del trailer** (13/12, W5): `src/grafica/portaerei-eroe.js`. Si scarica quando il trailer parte (PC 4,7 MB,
  telefono 1 MB), prende il posto della prima portaerei finché il trailer gira e poi libera la memoria. I `lampi` della
  regia che cadono sul ponte lasciano squarci, incendiano gli aerei parcheggiati e fanno inclinare la nave. Flotta,
  contraerea, picchiata e impatto stanno nel riferimento della nave (`sulPonte`), ripresa dal lato del sole.
- `?intro=0` mai, `?intro=1` sempre, `?intro=prova&dt=…&da=…` per le foto (tempo finto, `window.__apertura`: `fino`,
  `t`, `fase()`, `inq()`, `info()`, `audio()`). Con «movimento ridotto» il trailer non parte da solo. Impostazioni →
  VIDEO → WATCH INTRO lo rifà; AUDIO → Master volume (pref `generale`).
- Il menu da allora è blu notte e acciaio, l'ambra solo sui pulsanti del via (FLY): niente ruggine, bronzo o rosso.
- Attenzione alle classi: il body porta `apertura`, `ap-carica`, `ap-visto`, `ap-trailer`, `ap-titolo`,
  `ap-entra`, `ap-logo`; nessun elemento deve usare gli stessi nomi come classe (il 9/12 `.ap-carica` su un div spostava
  tutta la pagina in una striscia larga 440 px).

## 6. Qualità e dispositivi

- Tre livelli: `alta`, `media`, `bassa` (`QUALITA` in `main.js`). Telefoni (tocco, lato corto < 600 px) partono in
  **media**; tablet e computer in **alta** (da `fcc88b2`). Una scelta salvata nelle impostazioni vince.
- Devono girare bene i telefoni dall'iPhone X / 11 (A11/A13) in su.
- Scala della risoluzione (`src/scala.js`): conta la nitidezza con un pavimento di 30 fotogrammi al secondo; sale e
  scende a gradini fino a dpr 2. Opzione «Performance info» nelle impostazioni.
- Ciclo di gioco (7/12): passi fissi a 60 Hz, il disegno sta a metà fra due passi (`prima` in `main.js`). Tutto ciò che
  la camera legge dallo stato (posizione, assetto, assi del volo `qv`, velocità) deve passare dalla via di mezzo: un
  valore preso dall'ultimo passo fa scattare la camera quando un fotogramma fa 0 o 2 passi. Il tempo di ogni
  fotogramma si aggancia al battito dello schermo (`src/aggancio.js`): con 30, 40, 60, 120 Hz ogni fotogramma fa
  sempre lo stesso numero di passi anche con l'orologio a millesimi interi di Safari; 90 e 144 Hz restano col tempo vero.
- Niente shader o texture nuovi a metà volo: si preparano al caricamento (riflessi del sole in `lente.js`, isole in
  `rilievi.js`). Restano le texture dei modelli (1024², circa 3 MB l'una) alla prima comparsa di un tipo di aereo o
  nave: caricarle tutte prima sarebbero circa 66 MB in più sui telefoni vecchi.
- Il controllo di versione ricarica il gioco se sul telefono gira una compilazione vecchia (la versione è il commit,
  scritta in fondo al menu).

## 7. Grafica oggi

- Post-produzione (`grafica/schermo.js`): scena in HDR, bagliore con tetto, curva Neutral, colore «1942», vignetta,
  grana solo in alta, MSAA in alta e SMAA in media, gocce di pioggia sul vetro. 5 passaggi a piena risoluzione (5/12).
  In bassa niente post-produzione.
- Mare (`grafica/mare.js`): onde FFT a tre scale, colore per profondità, caustiche, Fresnel, schiuma; mare lontano
  filtrato per pixel («LEAN leggero», 5/12) contro il seghettato radente. Mare e cielo si disegnano dopo le cose solide.
- Foschia: prospettiva aerea (prende il colore del cielo dietro, il blu sbiadisce prima, aria più sottile in alto).
- Isole: quote vere cotte in `rilievi.bin` (`strumenti/cuoci-rilievi.mjs`), maglia RTIN che si infittisce dove serve.
  Piante a cinque livelli (7/12): forma vicina, forma media, cartoncini incrociati, sagoma ottaedrica, cartello girato
  verso la camera; passaggi sfumati a puntini. Edifici delle basi fusi per zone di 800 m, distruggibili a vista.
- Aerei e navi: istanze, ritaglio per istanza fuori inquadratura, copia leggera `lod` per distanza e dimensione a
  schermo (28 px), ombre solo vicino. Carrelli tolti agli aerei in volo da `grafica/carrelli.js` (scatole per modello).
- Effetti alla Effekseer fatti in three.js (fuoco, fumo, flak, scie): `grafica/fiamme.js`, `effetti.js`.
- (12/12, W4a) **Effekseer vero** (EffekseerForWebGL 1.80.8, WebAssembly) per scoppi, colpi e flak **vicini** (entro
  1,5 km, 1 km sul telefono) con la post-produzione accesa (media e alta): lampo, bagliore, palla di fuoco, fuliggine,
  onda, scintille. fiamme.js tiene il fumo che resta, i detriti con la scia, la polvere, tutto il lontano, la bassa e
  il ripiego (motore non ancora arrivato, WASM bloccato, `?fx=0`). Si disegna dentro la scena (oggetto finto
  `gancio`, renderOrder 6) con la profondità vera: dietro un'isola o un edificio non si vede. Tetto delle chiamate di
  tutto il fotogramma (three + Effekseer, `catalogo.js`): 150 sul telefono, 220 sul PC; oltre, l'effetto lo fa
  fiamme.js. Gli effetti si fanno così: `strumenti/effekseer/genera-effetti.mjs` scrive i progetti `.efkproj` (o li
  ritocca Davide nell'editor sul Mac), `cuoci.mjs` li converte in `.efk` con l'editor da riga di comando (anche nel
  cloud, Linux + xvfb) convertendo i colori in lineare (fissi, casuali, a passaggi, curve e sfumature; HSV no) e
  controllando valore per valore, `cuoci-texture.mjs` fa le texture. (13/12) L'editor con Cmd+S salva in binario
  («EFKE») anche sopra il `.efkproj`: `cuoci.mjs` e `genera-effetti.mjs` riconoscono il formato dal contenuto, e un
  file salvato dall'editor vale più di quello generato. Sul Mac: `EFFEKSEER_EDITOR` non serve, lo trova in
  `~/CLAUDE CODE/STRUMENTI-CLAUDE/Effekseer-1.80.8/`. Regola dei colori: negli strati che superano il bianco il verde resta ≥ 210 su 255, se no la curva Neutral
  li fa rosa salmone.
  (13/12, W4b, ritocco fatto da Claude su scelta di Davide «Fallo tu») scoppio più grande e lungo (fuliggine 90-140
  fotogrammi, palla di fuoco 12 sbuffi, 22 scintille, braci che cadono), flak con bagliore e più schegge, colpo con una
  fiammata arancio; istanze misurate 80/48/48 in `catalogo.js`. A terra lo scoppio di Effekseer parte 2,5 m più su
  (`effetti.js`): nato al suolo, il terreno tagliava il fumo con una riga dritta. Le ricette stanno in
  `genera-effetti.mjs` (Giro 2): si cambiano lì e si ricuoce.
  (15/12, giro 3, «spari ed effetti fanno pena») palla di fuoco più rossa con bordi scuri (niente più color sabbia),
  fuliggine quasi nera, nucleo bianco più breve, anello di condensa (9 strati: `chiamate: 9` in `catalogo.js`), flak
  nero col cuore rosso, colpo con più scintille; in fiamme.js sbuffi dei colpi più scuri con schegge nere che cadono,
  detriti e scie più fitte, fumo che resta più denso. Traccianti con nucleo bianco e bordo caldo (`LUME_SCIA` 2,6),
  lampi alle canne in tre forme a caso (`scena.js`, `textureFiammate`). Foto: `strumenti/prova-spari.mjs` (spari dietro
  e dall'ala, `--unisci`) e `prova-fx.mjs --unisci --titoli=prima,dopo`. Misure: telefono ≤ 144 chiamate vere (tetto 150),
  PC ≤ 199 (220), istanze 80/48/48 come prima. L'editor di Effekseer per Linux nel cloud si scarica da
  `https://github.com/effekseer/Effekseer/releases/download/1808/Effekseer1.80.8Linux.zip` (servono `xvfb`,
  `libopengl0`, `libglu1-mesa`; `EFFEKSEER_EDITOR` o `/tmp/efk-linux/x/Effekseer1.80.8Linux/Tool/Effekseer`).
- P-51D del giocatore: tettuccio di vetro trasparente con pilota dentro, alettoni, flap, equilibratori e timone che si
  muovono, eliche fatte in codice. Camera dietro a circa 15 m.
- Visuale COCKPIT: niente cabina 3D e niente aereo, solo un'**immagine 2D per aereo** sotto il mirino. Storia: il 6/12
  Davide voleva «una simil foto 2D solo fino al supporto dello HUD e al cruscotto che lo regge» (un solo screenshot
  ritagliato, velato col colore dell'aereo); il 7/12: «per tutti i modelli aerei devi prevedere una immagine del cockpit
  realistica, non puoi lasciare sotto il mirino vuoto». Ora ogni aereo pilotabile ha la sua fotografia
  (`src/grafica/cabine/<aereo>.webp`, 2477×2084, misure in `cabine.js`): cruscotto con la sua forma e i suoi strumenti,
  collimatore del suo tempo, montanti, muso. Sono nostre: cabine costruite e fotografate con Blender da
  `strumenti/cabine/cabina.py` (quadranti da `strumenti/cabine/quadranti.py`). Tutte coprono 54° ai lati, 46° sopra e
  52° sotto il punto dove guarda il muso; `hud.js` (`cabinaSotto`) le mette su quel punto alla scala vera degli angoli
  (anello = 0,0794 della focale, minimo 30 px), le riduce una volta in una tela grande quanto lo schermo e a ogni
  fotogramma la copia pixel per pixel. L'anello arancione del mirino è uno solo per tutti (`riflettore`). Un aereo
  nuovo: una funzione in `cabina.py` (contorno del cruscotto, strumenti, collimatore, colori), la sua fotografia e una
  riga in `CABINA.url`. La cabina 3D del P-51D (`cabina.js`, `cruscotto.js`, 4/12-6/12) e la foto ritagliata del 6/12
  (`ritaglia-cabina.py`) sono nella storia di git.
- Texture: **niente KTX2**. Provato il 5/12 su tutte le 27 texture: fedele = download ×5, leggera = colori rovinati.
  Davide ha scelto di lasciarle come sono.

## 8. Modelli 3D: la catena

Tutti i modelli del gioco sono GLB con **una maglia e un materiale** (atlante unico), letti da `grafica/flotta.js`
(`FLOTTA`: file, tipo, da che parte guarda il muso `avanti`, misura vera in metri, `pieghe`, correzione `luce`). Il
gioco gira, scala e centra da solo: scala e origine del file non contano, ma l'aereo deve essere in piano.

Passi per un modello nuovo (tutto a mano, fuori dalla build; librerie in una cartella a parte):

```bash
mkdir /tmp/gltf && cd /tmp/gltf && npm i @gltf-transform/core@4 @gltf-transform/extensions@4 \
  @gltf-transform/functions@4 meshoptimizer sharp three@0.187 three-mesh-bvh xatlas-wasm
cd app-sorgenti/aurora-squadron/pacifico
NODE_PATH=/tmp/gltf/node_modules node strumenti/alleggerisci-modello.mjs originale.glb src/modelli/aereo-x.glb 5000   # ALLINEA=1 se è storto
NODE_PATH=/tmp/gltf/node_modules node strumenti/aggiungi-lod.mjs src/modelli/aereo-x.glb 600                          # copia da lontano
# aggiungi la voce in FLOTTA (flotta.js), poi, per i modelli di Meshy (UV della riduzione sovrapposte):
NODE_PATH=/tmp/gltf/node_modules node strumenti/cuoci-dettagli.mjs NOME originale.glb src/modelli/aereo-x.glb
node strumenti/controlla-modelli.mjs        # scuro o normali rotte = la build si ferma; ritocca `luce`/`pieghe`
```

- Budget: caccia circa 5.000 triangoli (lo Zero di Meshy non scende sotto 6.700 senza rovinarsi), bombardieri
  6.000–9.000, navi 5.000–8.000, copia `lod` circa un decimo. Atlante 1024 px JPEG (+ normali 512 px WebP se cotte).
- Niente Draco né meshopt nei file (servirebbero decoder WebAssembly; oggi permessi ma non usati).
- I modelli di Meshy: col piano gratuito CC BY 4.0, con un piano a pagamento sono di Davide; il credito «Model created
  with Meshy – CC BY 4.0 License» resta comunque in `CREDITS.md` e nel menu.
- Se cambia un aereo che vola, vanno rimisurate le scatole del carrello in `grafica/carrelli.js`.
- Chi usa cosa: `MODELLI_BATTAGLIA` (sim/battaglia.js) = zero, b5n, f4f, f4u, p51, g3m, d3a, b17; attaccanti del
  giocatore = zero, zero2 (grigio, solo grafica) e shinden; aerei parcheggiati a Midway = `PARCHEGGIO_USA` in
  `nemici3d.js` (p38 secondo, poi f4u, p51, t28…).
- L'aereo del **giocatore** è un caso a parte: `src/modelli/p51d.glb` (20.000 triangoli, texture 2048) preparato da
  `strumenti/prepara-p51.mjs` + `cuoci-dettagli.mjs p51d`, con elica, tettuccio, superfici mobili e cabina in codice.
  Regola di Davide: ogni aereo del giocatore, visto da fuori, ha il tettuccio di **vetro trasparente** con un pilota
  dentro (mai opaco, mai cubi). Un nuovo aereo pilotabile costa quindi molto più di un nemico.
- (12/12) **Un aereo pilotabile nuovo**: la catena passo per passo è in `AGGIUNGERE-UN-AEREO.md` (scheda in `src/aerei/`,
  riga in `src/sim/aerei-dati.js`, `controlla-aerei.mjs` nella build).
- Gli altri aerei pilotabili (`giocatore-f4u`, `-p38`, `-p47`) li prepara `strumenti/prepara-caccia.mjs`, che toglie
  carrello, serbatoi e pale ferme **per posizione**: può restare un pezzo che non tocca più il corpo. Il 7/12 Davide ha
  visto «un pezzo di solido nero bloccato vicino all'elica» del P-47: era il fondo di una pala (34 cm). Ultimo passo
  della catena, dopo `cuoci-dettagli`: `strumenti/togli-isole.mjs file.glb` li elenca, con `--togli` toglie quelli
  sotto il mezzo metro. `controlla-modelli.mjs` ferma la build se un aereo del giocatore (`giocatore-*.glb` e, dall'8/12,
  `p51d.glb`) ha un pezzo staccato oltre i 10 cm. Non coperti: gli aerei dell'IA, che tengono apposta pale ferme e
  carrello del file.
- P-51D, 8/12 (Davide: «Sì togli»): sotto **ogni** ala, appena dentro le mitragliatrici, restava un moncone scuro di
  26 cm (tubo della gamba e portello: il taglio del carrello di `prepara-p51` si ferma a y −1,41, e Meshy fa uscire la
  gamba dall'ala senza pelle sopra). `strumenti/togli-moncone.mjs` lo toglie fra due sezioni sane dell'ala (|x| 1,53 e
  1,92), mette una **pezza** di pelle nuova 4 mm fuori dalla vecchia, porta 2 mm sotto la pezza i vertici rimasti lì
  (così niente passa sopra) e ridipinge quel tratto (colore, metallo, normali) col colore dell'ala ai due lati, perché
  Meshy aveva dipinto sulla pelle anche l'«ombra» del moncone. Poi `togli-isole --togli` ha levato 2 schegge rosse di
  15 cm nel muso e 5 briciole sotto la pancia. Le pezze sono staccate dal corpo ma appoggiate: `isole.mjs`
  (`eUnaPezza`: tutto il bordo a meno di 2 cm dalla pelle) le fa lasciare a `togli-isole` e ignorare dal controllo.
  Resta da vicino, solo da sotto l'ala destra, una leggera differenza di luce sul rettangolo della pezza (39 cm): le
  normali di Meshy in mezzo all'ala non sono quelle delle due sezioni. Foto: `/mnt/project-files/aurora-pacifico/p51d-moncone-0812/`.
- Modelli di Meshy sul Mac di Davide: `~/CLAUDE CODE/AURORA PACIFIC/MODELLI AEREI - AURORA PACIFIC` (150.000–8
  milioni di triangoli, 14–280 MB, una maglia fusa ciascuno). Già nel gioco dal 6/12: Corsair, P-38, Zero grigio
  («Zero Over Clouds»), hangar («Industrial Hangar at Dawn»), torre («Aerodrome Controller»), e (per togliere i modelli
  non commerciali) P-47 (`p47`, veste il Wildcat della battaglia: `VESTE` in nemici3d.js, la simulazione dice ancora
  `f4f`), B-25 parcheggiato, portaerei americana («08 On Deck», ponte angolato moderno), corazzata in testa agli
  americani («Dreadnought Dawn»). Dal 10/12 le navi giapponesi del 1942 fatte da Davide con Meshy (originali in
  `~/CLAUDE CODE/AURORA PACIFIC/MODELLI NAVI 1942/`): il cacciatorpediniere Fubuki (`fubuki`, per i cacciatorpediniere giapponesi). Dal 13/12 la portaerei col ponte dritto (`portaereiGiap`,
  `nave-portaerei-1942.glb`) è un'altra di Meshy, rifinita in Blender con `prepara-portaerei.py` (isola a sinistra e
  fumaiolo a dritta come l'Akagi; ponte, isola, alberi e cannoni rifatti). Navi: `rifai-modello.mjs` con il verso giusto in FLOTTA (prua: lo scafo a V, guardato dai due capi) e il
  pescaggio misurato sulla fascia rossa o nera della carena. Ancora da usare: idrovolante, altri Zero, baracche,
  depositi, tende, postazioni, isole, piloti.
- **Edifici veri** (6/12): tipo `edificio` in FLOTTA (porta su +z, base a y = 0, `misura` = profondità, o altezza con
  `asse: 'y'`). In `grafica/terra.js` `sostituibile(nome, x, z, rot, misure, f)` avvolge i pezzi in codice di un
  edificio: restano finché il modello non è caricato, poi si chiudono sotto terra e al loro posto c'è una copia del
  modello (`vestiModello`: un `THREE.LOD` per zona di 300 m con `InstancedMesh`, copia leggera oltre 450 m, colore per
  copia con `instanceColor`). Crollo e ripristino restano quelli di prima (`crolla` schiaccia e annerisce la copia).
  I modelli Meshy di edifici sono grumosi: prima di `cuoci-dettagli` si saldano i punti per posizione e si semplifica
  con `meshopt` (altrimenti le cuciture delle UV fermano la riduzione); l'altro hangar di Meshy si accartocciava
  anche a 5.000 triangoli ed è stato scartato.
- **Piante vere** (6/12, Davide: «non posso continuare a vedere quegli alberi fatti di quattro sfere»): palma, albero,
  cespuglio (la chioma dell'albero) e roccia di Meshy in `src/modelli/piante.glb`, fatto da
  `strumenti/prepara-piante.mjs` (due forme per specie, texture 512, colore medio nelle `extras`). `grafica/piante.js`
  le carica dopo l'avvio; finché non arrivano restano le piante in codice. Rocce solo sull'isola nemica (vulcano e
  qualche riva).
- **Piante a cinque livelli** (7/12, Davide: «billboarding, octahedral impostors, foliage cards e LOD»). In `terra.js`
  `creaPiante(…, lontane, vere)`, distanze in parti di lodVicino (V) in `FASCE`: vicina fino a 0,45 V, media fino a
  0,7 V, cartoncini (4 fogli incrociati, 8 triangoli) fino a 2,2 V, sagoma ottaedrica (8×8 foto, 2 triangoli) fino a
  6 V (al massimo 0,6 lodLontano), cartello girato verso la camera (4 foto da quattro altezze, 2 triangoli) fino a
  lodLontano. Le palme saltano i cartoncini (tronco piegato: sui fogli si sdoppiava) e passano dalla media alla sagoma.
  Le foto di tutte le specie si cuociono all'avvio con `cuociLontane` (`grafica/sagome.js`) in tre immagini, una per
  livello: ogni livello piatto è una chiamata sola per tutte le specie. Dalla media in poi i passaggi sono sfumati a
  puntini nell'ultimo 10-12% di ogni fascia (`SFUMA`); vicina e media si scambiano di netto. Due giri di liste: quello
  vicino (forme vere e cartoncini, solo celle inquadrate) ogni 12 m di camera, quello lontano (sagome e cartelli)
  ogni 80 m. In qualità alta una gemella della forma media, solo sullo strato delle ombre, fa l'ombra fino a V.
  Misurato 7/12 (media, dpr 2): piante 3,5-18k triangoli e 3-9 chiamate secondo la vista, come prima; sono il 2-10%
  dei triangoli del fotogramma.
- **Alberi da rifare** (15/12, Davide: vuole gli alberi dei giochi grandi, stile realistico morbido): la catena qui sopra
  resta; cambiano i modelli (chiome di cartoncini di foglie, vento, luce che passa, sottobosco). Ricetta e prova
  fotografica da fare prima, con la scelta di Davide: `ALBERI.md`.
- **Aerei «a cubetti»** (6/12): in `nemici3d.js` i modelli veri non vanno più ai primi della lista per tipo ma ai più
  vicini, entro un tetto di triangoli per tutti gli aerei in volo (`TETTO_AEREI`: 90k media, 150k alta, 50k bassa).
- **Nuvole vere** (6/12, Davide: «stessa cosa per le nuvole»): cinque cumuli dai modelli Meshy di Davide in
  `src/modelli/nuvole.glb`; `grafica/nuvole.js` le carica dopo l'avvio e prende il posto di `creaNuvole` (che resta
  come ripiego). **Rifatte il 7/12** (Davide: «le nuvole stonano rispetto il resto dello scenario, cerca di farle meno
  complesse, più soffici e leggere come poligoni»): `strumenti/prepara-nuvole.mjs` riparte dalle forme del 6/12
  (`strumenti/nuvole-originali/forme-meshy.glb`), le mette in una griglia, ne riempie le valli strette, le sfoca e ne
  ritira fuori la superficie: restano i rigonfiamenti grossi, 320 triangoli da vicino (prima 840–1500) e 80 da lontano
  (prima 140–260, ora da una sfocatura più larga, così restano tonde). Normali dalla griglia sfocata, occlusione e
  quota nell'attributo `_NUV`, sfere interne nelle `extras` per sapere quando la camera è dentro.
  Nel gioco: per forma e livello due InstancedMesh con la stessa geometria e le stesse matrici, la parte piena
  (scrive la profondità, `renderOrder` 0,69) e quella rada (solo colore, prova «più vicino», 0,7); le copie in ordine
  dalla più lontana. Il bordo si dirada per un bel tratto (misurato come se la nuvola fosse tonda, così un banco
  basso visto di lato resta pieno nel corpo), più largo per le nuvole piccole sullo schermo; i fianchi sfumano verso la
  base piatta; luce avvolta più luce del cielo da sopra; foschia 1,0 volte la distanza (prima 0,8). Le misure sono in
  `MORBIDEZZA` in cima al file. Costo misurato sulle stesse cinque inquadrature (contando le due passate): telefono
  (`media`) 3,2–5,9 mila triangoli di nuvole a fotogramma contro 9,3–13,6 mila del 6/12, PC (`alta`) 4–8,5 mila contro
  11,7–21 mila; chiamate uguali (10–16). Attenzione: `renderer.info.autoReset` è
  spento, per misurare si chiama `renderer.info.reset()` prima del disegno.

## 9. Pubblicazione

- Un push su `main` compila tutto il sito e lo carica su Aruba via FTP (`.github/workflows/pubblica.yml`, «Pubblica su
  Aruba»). Prima: `git fetch` e rebase su `origin/main`; **mai forzare `main`** (altre conversazioni pubblicano sullo
  stesso repository). Controlla poi che l'azione sia verde.
- La pubblicazione non tocca mai `_privato/dati/**`.
- Cambiare `apps/apps.json` fa partire anche una compilazione macOS lunga (GPU Monitor): evitalo se non serve.
- `npm run build` si ferma se un modello è troppo scuro o un aereo del giocatore ha un pezzo staccato
  (`controlla-modelli.mjs`), se una scheda del registro degli aerei è incompleta o manca dei crediti
  (`controlla-aerei.mjs`, 12/12), se manca un nodo della mappa del sito
  o se un pacchetto supera il tetto dei pesi (`strumenti/controlla-pesi.mjs`: il tetto non si alza per farla passare).

## 10. Decisioni di Davide che valgono sempre

- Se Davide ha già chiesto una modifica e il lavoro è provato, **si pubblica su `main` senza chiedere di nuovo**.
- Il motore resta three.js per questo gioco. Godot è il motore di riferimento solo per i giochi **nuovi**.
- Flak tanta ma mai dannosa; la pesante mai sotto 380 m. Ogni nemico ha la barra della vita (sottile, solo vicino).
- Le isole sullo sfondo stanno oltre il muro dell'area, non si sorvolano. Navi lente ad affondare, Zero duri ed evasivi.
- La musica non si cambia se non lo chiede lui. HUD sempre visibile, stile anni '40.
- Lavora spesso da remoto (thread nel cloud: niente Blender né Unity, i modelli si sistemano con script). Quando è sul
  MacBook si possono usare Blender, Unity ecc. sul Mac (sessione Remote Control).
- Vuole un salto di qualità «da grande studio»; non vuole perdere qualità per alleggerire. Misurare, non supporre.

## 11. Lavori aperti

- N3 (16/12): linee di traiettoria dell'HUD solo a Facile (`grafica/segni.js`, `hud.js`): linea rossa del nemico puntato, linea dei propri colpi, 1–3 chevron di virata. Prova: `strumenti/prova-traiettorie.mjs`. Da provare su telefono vero.

- Modelli che mancano, da fare da Davide in Meshy Pro: un Wildcat blu-grigio della Marina (oggi lo fa il P-47 con le
  strisce del 1944), una portaerei americana del 1942 senza ponte angolato. (La portaerei giapponese vera c'è dal 10/12.)
- Carriera e missioni: da progettare (sezione 12). Oggi il gioco non ha missioni con obiettivi.
- Aki (trasporto) da sostituire con un modello più adatto (Liberty ship). Il Chungmu fa ancora i cacciatorpediniere
  americani; quelli giapponesi dal 10/12 sono il Fubuki.
- Piano Meshy: a pagamento (Davide, 6/12). Per i modelli più vecchi non si sa se è nato prima: il credito resta.
- Per un'app sull'App Store: portare con l'app il testo delle licenze MIT (three.js, postprocessing) e OFL (caratteri).
- Costo del mare lontano sul telefono mai misurato (sul Mac non si vede differenza).
- Ombre delle navi con la geometria piena entro 260 m.
- Forme di isole, piste ed edifici di Midway approssimate `[DA VERIFICARE]`; base nemica inventata.

## 12. Prossimo passo: carriera e missioni (proposta, non ancora costruita)

Davide (6/12): con tanti modelli nuovi il gioco deve allargarsi con una carriera iniziale e delle missioni. Questa è
una proposta da approvare con lui, non un piano deciso.

**Cosa esiste già e si riusa:** il motore deterministico con seme e replay, due aree (arena e mappa intera), la
battaglia di Midway con incursioni e scorte, gli Zero con livelli, potenziamenti delle armi in volo, il libretto del
pilota coi gradi, il menu a schede navigabile, la radio in inglese anni '40 (`src/radio.js`).

**Struttura proposta**

1. **Missione = dati, non codice.** Un elenco in `src/sim/missioni.js` (deterministico, letto dalla simulazione):
   area (arena o mappa intera), ora e meteo, partenza (punto, quota, rotta), aereo del giocatore, gregari, ondate
   (tipo, numero, quando, da dove, chi attaccano), obiettivi e condizioni di sconfitta, tempo massimo. Obiettivi tipo:
   abbatti N caccia; proteggi i B-17 / la portaerei / la pista finché arrivano a X; distruggi l'hangar o la nave;
   intercetta l'incursione prima che bombardi; resisti T minuti; ricognizione (passa sopra 3 punti). La missione entra
   nel registro (id + `VERSIONE_REGOLE`): il replay di una missione si rigioca uguale.
2. **Campagna «Midway, giugno 1942»** in capitoli corti (missioni da 4–8 minuti, adatte al telefono):
   - Capitolo 0, addestramento: decollo e volo, mira e anticipo, EVADE, primo Zero.
   - Capitolo 1, difesa di Midway: pattuglia all'alba, incursione di G3M con scorta, difesa della pista, caccia ai
     ricognitori.
   - Capitolo 2, contrattacco: scorta ai B-17 sulla flotta, soppressione della contraerea, attacco alla base nemica.
   - Capitolo 3, le portaerei: scorta ai bombardieri in picchiata, difesa della Yorktown, battaglia finale.
   I nomi e i fatti storici vanno controllati; dove il gioco si prende libertà (aerei di altre date, base inventata) lo
   si dice nel briefing invece di spacciarlo per storia.
3. **Briefing e debriefing.** Briefing nello stile del menu attuale (fascicolo, mappa con obiettivi e rotta, radio,
   aereo assegnato). Debriefing con obiettivi riusciti, abbattimenti, precisione, tempo, medaglie e punti esperienza.
4. **Progressione.** Il grado sale con l'esperienza delle missioni (oggi solo con le vittorie). Si sbloccano: aerei
   pilotabili (proposta: P-51D di partenza, poi F4U Corsair, P-38, P-47), livree, potenziamenti tra una missione e
   l'altra (motore, armi, corazza: numeri nella simulazione, uguali per tutti i giocatori a parità di scelte).
   Dogfight e Open Battle restano come modalità libere, con gli aerei sbloccati.
5. **Salvataggio.** Prima fase in `localStorage` (`aurora-pacifico:carriera`, accanto a `:pilota`). Dopo, se serve
   tra più dispositivi: tabella SQLite sul sito via PHP (come `classifica.php` del gioco 2D), legata all'account.

**Cose da decidere con Davide prima di costruire**

- Sul telefono oggi c'è solo il Dogfight. La carriera va sul telefono? Proposta: sì, con missioni costruite tutte
  dentro un'area piccola (come l'arena) e i capitoli grandi solo su tablet e computer, oppure tutte compatte.
- Ogni aereo pilotabile nuovo è un lavoro grosso: modello del giocatore a 20.000 triangoli con tettuccio di vetro e
  pilota, superfici mobili, cabina in codice, numeri di volo suoi nella simulazione (`VERSIONE_REGOLE` sale). Quanti
  aerei nella prima versione? Proposta: due (P-51D e Corsair).
- Gregari comandabili (formazione, attacca il mio bersaglio) sì o no nella prima versione. Proposta: no, solo gregari
  automatici.

**Ordine di lavoro proposto (ogni passo pubblicabile e provato da solo)**

1. Motore delle missioni in `src/sim/` con 3 missioni di prova nell'arena + briefing/debriefing minimi; `prova.mjs`
   esteso (ogni missione due volte, stessa impronta).
2. Capitolo 0 e 1 completi, salvataggio della carriera, voce CAMPAIGN vera nel menu.
3. Corsair pilotabile (secondo aereo del giocatore) e sblocchi.
4. Capitoli 2 e 3 nella mappa intera, con torri e hangar veri come bersagli.

**Rischi:** la simulazione deterministica cresce (ogni obiettivo è codice in `src/sim/` senza trigonometria né caso del
browser); più testi in inglese da scrivere bene; il tetto dei triangoli del telefono con scene di missione più piene;
il menu deve restare «solo cose vere» (niente voce CAMPAIGN finché il primo capitolo non funziona).

## 12b. I gregari (16/12, B2, regole 28)

`src/sim/gregari.js`. Red Two e Red Three sono caccia americani (P-51, squadra USA) che volano con il giocatore nelle missioni
della campagna: 2 nel capitolo I, 1 nel II, 0 nel III e nessuno nel Dogfight e nel volo libero (`GREGARI_CAPITOLO`). Stanno in
`s.stormo` con il flag `gregario` (la grafica, i piloti vivi, la caduta e i segnalini blu sono quelli di sempre).
- **Ordini** (un pulsante `#t-ordini` che scrive l'ordine in corso e a ogni tocco passa al prossimo; tasto T, B del gamepad; bit
  `TASTO.ORDINE` a fronte): COVER (di partenza: 200 m dietro, attaccano lo Zero più vicino al giocatore entro 900 m), ATTACK
  (cercano lo Zero più vicino a loro entro 3,5 km), FORM UP (ali strette sul giocatore, non sparano). La radio risponde subito
  (priorità 0 in `radio.js`, fuori dal passo di 8 s). Nessun messaggio a schermo. Su PC la fila dei pulsanti non c'è: restano T e la radio.
- **Combattimento**: colpi finti a probabilità, come i caccia blu della battaglia (20%, 10 di danno; salute 130); gli Zero che li hanno
  davanti al muso mentre attaccano e i cannoni in coda dei G3M li colpiscono. Possono essere abbattuti (`gregarioAbbattuto`, non tornano).
- **Punti**: i loro abbattimenti stanno in `s.abbattutiGregari`, non in `s.abbattuti` (punti, potenziamenti, stelle): contano solo per
  finire l'obiettivo «tutti gli Zero giù» (`missioni.js`) e per il contatore dell'HUD.
- **Impronta**: i campi nuovi (`ordine`, `abbattutiGregari`, `gregariPersi`, `gregariVivi`) entrano solo con `s.nGregari` ≠ 0:
  `prova.mjs` dà le stesse impronte di prima per i voli senza gregari (le missioni dei capitoli I e II cambiano, com'è giusto).
- Prove: `node strumenti/prova-gregari.mjs`; nel browser `node strumenti/prova-gregari-browser.mjs [W H]` (foto in `$FOTO`).

## 13. Dove trovare il resto

- Il piano del grande aggiornamento (12/12: registro degli aerei, effetti, trailer, armi, carrello, gregari, campagna di
  100 missioni, scuola di volo, terreno, aerei nuovi), con fasi, decisioni di Davide e prompt dei thread:
  `/mnt/project-files/aurora-pacifico/piano-grande-aggiornamento-1212.md`. La Fase 0 è fatta (scelta dell'aereo, radio,
  `REGOLE-GRAFICA.md`, `strumenti/misura-scene.mjs`). Fase 1: W1 fatto (registro degli aerei), W4a fatto (Effekseer
  vero nel gioco); W4b fatto il 13/12 (editor sul Mac collegato agli strumenti, primo giro di ritocchi fatto da
  Claude); tempi veri su iPhone e Mac ancora da misurare. W5 fatto il 13/12 per piloti e portaerei (W5a, W5b, W5c); 16/12 fatti nel trailer gli aghi della cabina
  che si muovono (`src/apertura/strumenti.js`, lancette tolte dalla foto con `strumenti/cabine/aghi.py`), i raggi di luce
  del sole e la periferia sfuocata (`fuoco` nel copione, `.ap-fuoco` e `.ap-raggi`: solo DOM, niente WebGL in più; il costo
  su iPhone è da misurare). Restano di W5 i danni progressivi sugli Zero e W5d (tremolii, motore che tossisce, vignetta dei g
  nel volo normale).
- Foto prima/dopo, documenti e pacchetti delle prove passate: cartella condivisa del progetto
  `/mnt/project-files/aurora-pacifico/` (solo nelle sessioni del progetto di Davide su claude.ai).
- Storia delle decisioni: `git log -- app-sorgenti/aurora-squadron/pacifico` (i messaggi dei commit dicono il perché) e i
  commenti datati nel codice («(5/12, Davide: …)»): sono la fonte più affidabile.

## Umani più umani (16/12)
- Pilota Meshy (usa e giap): `sostituisciMani()` in `pilota-vivo.js` toglie i guanti a blocco di Meshy e costruisce un guanto vero (18 cm, polsino, palmo, 4 dita in 3 pezzi, pollice) pesato sull'osso della mano, prima di misurare la gabbia del vetro. Il file `.glb` non cambia. Dita animate: 4 ossa per mano aggiunte nel codice (DitaA/B/C in catena, Pollice; `dati.asse` = asse di chiusura), strette sul comando (un po' di più sotto i g), aperte nei gesti (`braccio()` in creaPilota).
- Personale di coperta, segnalatore dell'atterraggio e segnalatore della catapulta: non più scatole ma `src/grafica/uomo.js` (1,76 m, ~520 triangoli, elmo di stoffa con occhialoni, braccia piegate, mani vere). Maglia del colore dell'istanza (`materialeUomini`, attributo `tinta`).
- Gli uomini hanno volto con occhi, sopracciglia, bocca e mento; chi cammina muove gambe e braccia e i direttori (maglia gialla) salutano: movimento nello shader (`materialeUomini`, attributi `osso` e `moto`, `userData.tempo`), nessun costo CPU.
- Foto prima/dopo: `/mnt/project-files/aurora-pacifico/umani-1612/`. Limiti: volti a poligoni (da vicino si vede), il pilota seduto non ha dita animate, non provato su iPhone vero; modelli Meshy/Blender non usati (il cloud non ha Blender e Meshy chiede l'accesso).
- Meccanici di terra (16/12): `src/grafica/meccanici-basi.js`, tre uomini leggeri (~260 triangoli, una chiamata di disegno) per aereo a terra (fino a 24, 15 o 9 secondo la qualità): due ai lati dell'ala con le braccia avanti, uno in coda col tubo della benzina; carrello con due bombe e fusto in una seconda mesh unita. Corrono al bunker più vicino quando un aereo nemico o il giocatore (per le basi giapponesi) è entro 900 m, abbassati fino a 6 s dopo. Movimenti `lavora` e `corre` nello shader di uomo.js. `?gente=0` li toglie. Agganciati a scena.js sotto il gruppo del traffico.
  Limiti: orientamento dell'aereo parcheggiato non letto (posti fissi sui lati), il carrello può restare dietro il riparo di terra, la fuga con il giocatore vicino vista solo nel codice [DA VERIFICARE nel gioco: la prova automatica non è partita in tempo], non provato su iPhone.

## Volti dei piloti (16/12)
`src/grafica/volto-pilota.js` (dentro un LOD, 14 m): sopra la testa di Meshy, attaccato all'osso Testa, riflesso di luce negli occhi, riflessi sulle lenti degli occhiali da volo, palpebre che battono ogni 2–6 s e bocca che si apre quando il pilota parla (`parla` negli ordini del pilota: copione → regia → aerei-vivi/siediPilota → muovi). Colori nei vertici della pelle (`coloriPelle` in pilota-vivo.js: tinta calda per l'americano, ombra sotto il mento). Parla nel primo piano del trailer (7,75 s, voce1). Misure nei dati FACCIA (presi con un raggio dalla camera: se si cambia il glb vanno rifatte). Provato nel visualizzatore (foto in project-files aurora-pacifico/umani-1612/volti-prima-dopo.png); NON provato nel filmato vero (il browser di prova nel cloud non si ferma sull'istante giusto) né sul telefono. Sopracciglia, occhi, naso e casco sono quelli della texture Meshy, non toccati.

## Comparse nei filmati (16/12)
`grafica/comparse.js` (una InstancedMesh, ≤10 uomini leggeri) + `comparse(tau, A)` nell'inquadratura (filmati-dati.js, regia.js lo converte in mondo e chiama scena.comparse). Decollo dalla portaerei USA: due che salutano il pilota, uno che segnala, due che corrono via a motore pieno. Base (op 6): sei meccanici che lavorano e poi corrono via al primo allarme, ingranditi 2,6x. Posizioni a occhio [DA VERIFICARE]. Foto: project-files aurora-pacifico/umani-1612/filmati-equipaggio.png (prova-filmati-browser.mjs op 1 e 6). Bocca del pilota col bordo morbido (gradiente in volto-pilota.js).

## Ponte giapponese e comandante (16/12)
Decollo dal ponte giapponese: 4 comparse (due in bianco che agitano il braccio, due in cachi che poi corrono dietro la corsa); niente bandierine né grida (solo uomini, nessun suono) [DA VERIFICARE]. Debriefing: `src/comandante.js` (SVG piatto del comandante, americano col berretto bianco, giapponese cachi) con la frase a macchina e la bocca che si apre a ogni lettera (vocali larghe), palpebre; inserito in menu.js sopra le stelle. Provato su una pagina di prova (non nel debriefing completo in gioco: l'harness è lento). Non è un 3D come i piloti.

16/12 (poi): bandierine del sole rosso in mano ai giapponesi del decollo (comparse.js, seguono la mano con la formula del braccio alzato) e «banzai» sintetizzato (`suoni.banzai`, 4 voci, due volte ban-zai, segnale a 1,0 s: non ascoltato, solo scritto). Debriefing col comandante provato in gioco con foto-carriera.mjs (SOLO=orizz): foto in project-files umani-1612/debriefing-comandante-in-gioco.png.

16/12 (naufraghi): in `nemici3d.js` i marinai in acqua sono uomini veri (uomo.js leggero, ≤60, spalle fuori dall'acqua, un braccio che agita); zattere e rottami restano scatole. Barca di soccorso (solo grafica): dopo 25 s dall'affondamento arriva da 450 m, va al marinaio più vicino, lo raccoglie (sparisce) e passa al prossimo, poi riparte. Provato: la barca si muove, nessun errore; i marinai NON si sono visti in una foto (nei filmati non ci sono affondamenti e la camera non li inquadrava): [DA VERIFICARE a occhio in una missione con una nave affondata]. Mancano: idrovolante di soccorso, missioni di salvataggio vere (non esistono nel sim), soccorso del giocatore lanciato col paracadute. Prove: `__volo.naufraghiAttorno(r, passo)`, `__volo.naufraghiVisti()`. Comandante: `fraseComandante` ora con riserve di varianti per esito, abbattimenti, precisione, record, caduti e feriti della squadriglia, colpi subiti.

## Marinai visibili, pilota vero col paracadute, Catalina di soccorso (16/12)
- Difetto corretto: i marinai di nemici3d.js (`umani`) restavano invisibili per sempre. `ritaglio.js` rilegge `im.visible` a ogni fotogramma: una mesh che parte con 0 copie e nessuno che la riaccende non torna più. Ora `umani.visible = nu > 0` ogni fotogramma. Chi segue con `ritaglio.segui` una mesh a conteggio variabile deve impostare `.visible` da sé. Foto: project-files `umani-1612/marinai-in-acqua.png` (visti dalla cabina, ~30 uomini attorno: foto con `naufraghiAttorno`, non con un affondamento vero atteso in tempo reale).
- `paracadute.js`: sotto la calotta c'è il pilota vero (`caricaPilota('usa')` + `creaPilota`, testa a y 1,18 sotto le funi), l'omino di forme resta finché il file non arriva. Le gambe sono quelle della posa seduta (il modello non ha ossa delle gambe): ginocchia piegate, stinchi giù. Braccia sui «comandi», non alzate alle funi.
- `grafica/catalina.js` (nuovo, ~700 triangoli): PBY Catalina fatto a codice. Parte all'apertura del paracadute sopra il mare (scena.js: `quotaSolida < 0,6` sotto il pilota), arriva da 640 m a 44 m/s, ammara a 110 m, frena (scia bianca), si ferma a 9 m dal pilota e lo «issa» (il gruppo del pilota si spegne da solo quando la partita lo fa ricomparire dopo 5 s: SALTO.attesa), poi decolla. SOLO GRAFICA: la simulazione non sa del Catalina, nessuna missione di salvataggio, nessun suono del motore [DA VERIFICARE].
- Prova: `npx vite build ...` poi `FOTO=/tmp/soccorso node strumenti/prova-soccorso-browser.mjs` (tasto J, foto del pilota a 4 e 9 m con `__scena.provaSalto.dist`, del Catalina in arrivo, ammaraggio e accanto al pilota). Non provato su telefono, né con terra sotto (il Catalina non parte).
TRAILER DI GAMEPLAY v2 (16/12): `docs/media/aurora-pacific-gameplay.mp4/.gif` rifatti con missioni vere (tempesta IRON WALL, incursione BOMBER STREAM, sbarco BEACHHEAD, portaerei SINK THE CARRIER, appontaggio: avvicinamento alla portaerei in mare aperto dopo le regole 101, senza il tocco sul ponte che mostra ancora vegetazione sul ponte), 58 battute a 87 BPM (cyberwave-orchestra-combat-loop). Pipeline: `strumenti/registra-scene-trailer.mjs` + `registra-appontaggio-trailer.mjs` (piloti automatici, registri riproducibili) → `filma-scena.mjs` (tagli esatti via `reg.segmenti`, tempo finto) → `monta-trailer-v2.py` (piani, ripresa, ffmpeg). Il replay nel browser dà la stessa impronta della simulazione. Limiti: lo sbarco è visto dalla scorta, non dai mezzi; musica non ascoltata dal vivo.

## Braccia alle funi, motore del Catalina, soccorso a terra (16/12)
- `paracadute.js`: a calotta aperta braccio e avambraccio del pilota vero si girano verso l'alto (slerp a `alzate`, direzioni calcolate da `dati.posti`); le mani sono quelle del guanto di Meshy, non chiuse sulle funi [DA VERIFICARE da vicino].
- Audio: `audio/gioco.js` `fonteSoccorso(f)` + `soccorso()` (anelli `catalinaA/B` = due radiali scordati, `jeepS` = anello jeep, 3D con Doppler e distanza); `scena.soccorso()` dà la fonte, main.js la passa prima di `audio.aggiorna`. NON ascoltato (solo codice, build e nessun errore in pagina).
- `grafica/soccorso-terra.js`: jeep (~150 tri) + 3 soldati veri; parte all'apertura sulla terra se esiste una rotta asciutta di 220 m (8 direzioni), arriva a 17 m/s, si ferma a 11 m, i soldati scendono, corrono al pilota (3 s), alla ricomparsa tornano e ripartono. Prova: `LUOGO=terra node strumenti/prova-soccorso-browser.mjs` (lancio a −4400,−200 su Sand I.). Foto: umani-1612/soccorso-terra-jeep-soldati.png.

TRAILER VERTICALE 9:16 (16/12): `docs/media/aurora-pacific-vertical.mp4`, 25 s, 720x1280 girato in verticale vero (`VERT=1 python3 strumenti/monta-trailer-v2.py piani|filma|monta`, voli registrati sulla simulazione di allora: se le regole cambiano vanno registrati di nuovo). Modo `scorta` in registra-scene-trailer.mjs (orbita a 90 m sui mezzi da sbarco). Limiti: in verticale la portaerei non si legge (scena tolta), i bombardieri sono nuvole e fumi di contraerea; non verificato su telefono. CAMERA DELL'ARMA: killcam.js tipo `arma`, innesco camArma() in main.js, prova-arma-browser.mjs.

CAMERA DEI MEZZI DA SBARCO (16/12): nelle missioni di sbarco (BEACHHEAD) il tasto V, dopo l'ultima visuale, porta su una camera bassa che gira attorno al mezzo vivo più vicino (main.js `camMezzi`, `aggiornaCamMezzi`; solo grafica, una pressione ancora torna alla prima visuale, finiti i mezzi torna da sola). Prova `strumenti/prova-mezzi-browser.mjs`. Il trailer verticale la usa (scena `mezzi`, `MEZZI=1` in filma-scena.mjs) e mostra bombardieri veri (tagli 5750/6350 del volo registrato). Non verificato: telefono (il pulsante VIEW lo raggiunge col tocco breve), la camera dei mezzi mentre si pilota davvero (l'aereo vola alla cieca finché non si torna indietro).

AUTOPILOTA CON LA VISTA DEI MEZZI (16/12): finché la camera dei mezzi è attiva l'aereo vola livellato (ala dritta, muso all'orizzonte, sotto 150 m cabra un po'; turbo e freno restano, fuoco e armi no): `comandoLivellato` in main.js, il comando registrato è quello livellato, quindi il replay torna. Con un nemico entro 1200 m (`nemicoVicino`) la vista non si apre ("ENEMY NEARBY") e, se ne arriva uno mentre è aperta, si torna alla prima visuale ("AUTOPILOT OFF"). Prova in `prova-mezzi-browser.mjs` (livellato ok; la regola del nemico con un nemico finto, perché in BEACHHEAD all'inizio non ci sono Zero). Non verificato: il caso con un Zero vero in volo, il telefono. Trailer verticale: tolto il fotogramma ripetuto (il taglio dei bombardieri 6480 cadeva dentro la finestra del precedente: spostato a 6700; nessun taglio corto).
