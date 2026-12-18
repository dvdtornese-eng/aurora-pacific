# Aurora Squadron: Pacific 1942 — guida corta per chi lavora al gioco

**Questo file resta sotto 4 KB** (la build lo ferma: `strumenti/controlla-claude-md.mjs`): i dettagli vanno nei documenti sotto, qui solo un puntatore. Leggi questo e `.claude/REGOLE-AGENTI.md`; gli altri documenti solo se servono (grep, mai per intero).

## Comandi (dalla radice del repo)
- `npm ci` una volta; `npm run dev` per provare; `npm run build` = controlli + prova-regressioni + compilazione (esce in `dist/`).
- Simulazione: `node app-sorgenti/aurora-squadron/pacifico/prova.mjs` e `strumenti/prova-*.mjs` senza `-browser` (secondi).
- Browser (`prova-*-browser.mjs`): dopo la build, una alla volta, lente, URL con `?intro=0&test=1`; elenco in `strumenti/INDICE.md`. Dispositivi: `npm run prova-dispositivi`; lingue: `npm run prova-lingua`.

## Agenti fissi (17/12)
Nove in `.claude/agents/`: Icaro volo, Marte combattimento, Atlante mondo 3D, Vulcano effetti, Eco audio, Menu interfaccia, Officina build, Guardia rilascio, Semaforo (flusso verso main). Ognuno lavora SOLO nei suoi file (`PROPRIETA.json`, `ARCHITETTURA.md`); regole comuni, prove e ordine del push (lucchetto `strumenti/semaforo.mjs`) in `.claude/REGOLE-AGENTI.md`. Le richieste di Davide per area sono nei «Compiti» di ogni agente.

## Regole di Davide (da non perdere, anche per ripartire da zero)
- Lavoro da studio professionale, niente pezze: implementato → provato → verificato → pubblicato; ogni difetto corretto lascia un controllo automatico (prova-regressioni). Pubblicare su main senza chiedere (repo pubblico, Actions gratis).
- OGNI modifica (grafica, interfaccia, audio, comandi, prestazioni) va provata su Mac, iPhone (in piedi e di lato) e iPad, a tocco e a mouse; Davide gioca soprattutto da iPhone. Come: `REGOLE-AGENTI.md`. Non visto su Safari vero = `[DA VERIFICARE su Safari]`.
- Gli aerei e il mare PIACCIONO: non peggiorarli. Navi e portaerei SOLO del 1942. MAI modelli 3D costruiti in codice: solo i .glb Meshy di Davide.
- Proporzioni stabili: aerei alle misure vere, erba mai più alta di alberi o aerei e mai su navi o piste. Effetti a particelle vere, non cubetti; scie solo con manovre che le giustificano. Dettagli: `DECISIONI-DAVIDE.md`.
- La giocabilità si rifinisce DOPO aver stabilizzato la grafica. Portabilità: spostare la cartella non cambia il gioco (controllo nella build).

## Mappa
- `src/sim/` simulazione deterministica, senza three.js. Una regola cambia → nuovo `VERSIONE_REGOLE` in `src/registro.js` (solo la riga del numero, mai commenti lunghi) + riga in `REGOLE-STORIA.md`.
- `src/main.js` ciclo e HUD · `scena.js` camera e aereo · `nemici3d.js` nemici e navi · `menu.js`, `hangar.js` · `grafica/` mare, cielo, terra, effetti · `audio/`, `musica/` · `lingua/` testi (6 lingue + inglese; ogni testo nuovo in tutte, la build lo controlla) · `aerei/` una scheda per aereo · `modelli/` GLB.
- Testi in italiano semplice; font e librerie in locale; risorse nuove in `CREDITS.md`; non verificato = `[DA VERIFICARE]`.

## Documenti (grandi: apri solo la sezione che serve)
`ARCHITETTURA.md` (aree) · `DECISIONI-DAVIDE.md` (mondo 3D, proporzioni) · `REGOLE-GRAFICA.md` (prima di toccare la grafica) · `PASSAGGIO-PROGETTO.md` (trappole) · `REINTRODUZIONE.md` (novità tolte il 18/12 e a che punto sono: aggiornalo a ogni voce) · `AGGIUNGERE-UN-AEREO.md` · `ALBERI.md` · `STATO-PROGETTO.md` (6/12: fidati del codice) · `PIANO-MASTER.md` · `REGOLE-STORIA.md` · `CREDITS.md`.

## Git
Prima del push `git fetch` e rebase, mai forzare `main`; numero `VERSIONE_REGOLE` già preso → il successivo.
