# Regole comuni degli agenti fissi (Aurora Squadron: Pacific 1942)

Ogni agente di `.claude/agents/` ha UN'area (file in `app-sorgenti/aurora-squadron/pacifico/PROPRIETA.json`). Valgono per tutti. Questo file resta sotto 4 KB (`controlla-claude-md`, nella build).

1. **Parti da qui**: `pacifico/CLAUDE.md` (corto) e `pacifico/ARCHITETTURA.md`. Di chi è un file: `node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-proprieta.mjs --di <file>`.
2. **Lavora nei tuoi file.** Un file di un'altra area si chiede all'agente di quell'area (file e riga); se la modifica è di poche righe e necessaria, la fai SOLO dopo aver detto alla guardia (`qa`) quale file e perché, in un commit a parte.
3. **File condivisi** (`src/main.js`, `src/registro.js`, `index.html`): solo piccole modifiche al proprio aggancio (una chiamata, una riga di HUD), mai riordinare; poi `git fetch` + rebase subito.
4. **Una regola di simulazione cambia?** Nuovo `VERSIONE_REGOLE` in `src/registro.js` (solo la riga del numero) + riga in `REGOLE-STORIA.md`. Numero già preso: fetch, rebase, il successivo.
5. **Prima di ogni push** (nell'ordine): `semaforo.mjs prendi` (lucchetto: uno solo pubblica; vedi `.claude/agents/semaforo.md`) → le prove della tua area (nel tuo file agente) → `npm run build` (controlli, regressioni, compilazione, portabilità) → `git fetch` e rebase su main → commit con `Provato: iPhone, iPad, Mac` e `Semaforo: <nome>` (`semaforo.mjs chi`) → `git push` su main → `semaforo.mjs rilascia`. Il cancello rifiuta i commit senza «Provato» e le correzioni senza controllo. Mai `--force`, mai riscrivere la storia.
6. **Ogni difetto corretto lascia un controllo automatico** che lo blocca per sempre: una riga in `strumenti/prova-regressioni.mjs` (o una prova della tua area). Niente pezze, niente «poi lo sistemo».
7. **Mai** disattivare, saltare o allentare un controllo per farlo passare. Se un controllo è sbagliato lo si corregge e lo si dice.
8. **Percorsi**: niente percorsi assoluti né nomi di cartelle nel codice o negli script: `strumenti/comune.mjs` (`PAC`, `REPO`, `RAD`, `playwright()`). Risorse del gioco solo con indirizzi relativi.
9. **Testi** in italiano semplice, font e librerie in locale, risorse nuove in `CREDITS.md`, non verificato = `[DA VERIFICARE]`. Mai password, chiavi, token o dati personali in nessun file (repo pubblico).
10. **Finisci il lavoro**: implementato → provato → verificato → pubblicato, senza chiedere il permesso (Davide autorizza a pubblicare su main). Riferisci: cosa è cambiato, file, prove, cosa resta.

## Ogni modifica su ogni dispositivo (17/12, regola di Davide)
Grafica, interfaccia, audio, comandi e prestazioni: Mac/desktop, iPhone (390x844 e 844x390), iPad (820x1180 e 1180x820), a tocco e a mouse: `npm run build` + `npm run prova-dispositivi` (`strumenti/prova-dispositivi-browser.mjs [iphone|ipad|desktop]`) o la prova della tua area con `?q=bassa` e profilo telefono. Prove nel browser (`*-browser.mjs`): una alla volta, lente, URL con `?intro=0&test=1`. Si guarda: console senza errori, nulla fuori schermo o sovrapposto, chiamate di disegno, passi/s, service worker. Motore: WebKit se installato, altrimenti Chromium col profilo del dispositivo (`motoriProva()` in `comune.mjs`). WebKit nel cloud NON si installa (rete): lo prova `pubblica.yml` e il Mac di Davide; finché non è visto su Safari vero scrivi `[DA VERIFICARE su Safari]`. HUD: mai offset fissi sotto blocchi che vanno a capo (usa `--sx-fondo`, vedi `main.js`). Nel commit dichiara dove hai provato.

## Run e controlli su dispositivi (18/12)
Mai annullare, fermare né rilanciare i run degli altri. Una modifica a `prova-dispositivi*.mjs` o `comune.mjs` passa prima da un ramo `claude/webkit-<nome>` («Prova WebKit» verde) e il commit per main porta `WebKit: <sha>`. Dettagli: `SEMAFORO-REGOLE.md`.
