# Regole comuni degli agenti fissi (Aurora Squadron: Pacific 1942)

Ogni agente di `.claude/agents/` ha UN'area (file in `app-sorgenti/aurora-squadron/pacifico/PROPRIETA.json`). Queste regole valgono per tutti.

1. **Parti da qui**: `pacifico/CLAUDE.md` (corto) e `pacifico/ARCHITETTURA.md`. Di chi è un file: `node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-proprieta.mjs --di <file>`.
2. **Lavora nei tuoi file.** Un file di un'altra area non si modifica: si chiede all'agente di quell'area (messaggio breve con file e riga) oppure, se la modifica è di poche righe e necessaria, la si fa SOLO dopo aver detto alla guardia (`qa`) quale file e perché, e la si tiene in un commit a parte.
3. **File condivisi** (`src/main.js`, `src/registro.js`, `index.html`): solo modifiche piccole e mirate al proprio aggancio (una chiamata, una riga di HUD); mai riordinare, mai riformattare. Dopo la modifica `git fetch` + rebase subito.
4. **Una regola di simulazione cambia?** Nuovo `VERSIONE_REGOLE` in `src/registro.js` (solo la riga del numero) + riga in `REGOLE-STORIA.md`. Se il numero è già preso: fetch, rebase, il successivo.
5. **Prima di ogni push** (nell'ordine): `semaforo.mjs prendi` (lucchetto: uno solo pubblica; vedi `.claude/agents/semaforo.md`) → le prove della tua area (nel tuo file agente) → `npm run build` (controlli, proprietà, prova-regressioni, compilazione, portabilità) → `git fetch` e rebase su main → commit con le righe `Provato: iPhone, iPad, Mac` e `Semaforo: <nome>` (`semaforo.mjs chi`) → `git push` su main → `semaforo.mjs rilascia`. Il cancello del workflow rifiuta i commit senza «Provato» e le correzioni senza controllo. Mai `--force`. Mai riscrivere la storia.
6. **Ogni difetto corretto lascia un controllo automatico** che lo blocca per sempre: una riga in `strumenti/prova-regressioni.mjs` (o una prova della tua area) che descrive il difetto. Niente pezze, niente «poi lo sistemo».
7. **Mai** disattivare, saltare o allentare un controllo per farlo passare. Se un controllo è sbagliato lo si corregge e lo si dice.
8. **Percorsi**: niente percorsi assoluti né nomi di cartelle scritti nel codice o negli script; per i percorsi degli strumenti si usa `strumenti/comune.mjs` (`PAC`, `REPO`, `RAD`, `playwright()`). Risorse del gioco solo con indirizzi relativi.
9. **Testi** dell'interfaccia in italiano semplice, font e librerie in locale, risorse nuove in `CREDITS.md`, ciò che non è verificato si segna `[DA VERIFICARE]`. Mai password, chiavi, token o dati personali in nessun file (repo pubblico).
10. **Finisci il lavoro**: implementato → provato → verificato → pubblicato. Non fermarti a metà e non chiedere il permesso di proseguire: Davide ha autorizzato pubblicare su main. Riferisci solo: cosa è cambiato, file, prove fatte, cosa resta.
11. **Prove nel browser** (`*-browser.mjs`): una alla volta, lente (SwiftShader), servono `npm run build` e Playwright; URL con `?intro=0&test=1`.

## Ogni modifica su ogni dispositivo (17/12, regola di Davide)
Prima di pubblicare, ogni agente prova il proprio cambiamento su Mac/desktop, iPhone (390x844 e 844x390) e tablet (iPad in piedi e di lato), a tocco e a mouse: `npm run build` + `npm run prova-dispositivi` (o la sua prova specifica con `?q=bassa` e il profilo telefono). Dichiara nel commit su quali dispositivi/motori hai provato; ciò che non è visto su WebKit/Safari vero è `[DA VERIFICARE su Safari]`. Audio, comandi a tocco, HUD e prestazioni contano quanto la grafica.

## Mai annullare i run altrui (18/12)
Non annullare, fermare né rilanciare a mano i run di «Pubblica il gioco» degli altri (né quelli in coda): un run lento o rosso si corregge con un commit nuovo. Il workflow ferma da solo i passi bloccati (`timeout-minutes`). Dettagli in `.claude/agents/semaforo.md`.
