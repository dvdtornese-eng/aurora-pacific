# Aurora Squadron: Pacific 1942 — per chi lavora al codice

Repository pubblico (così le Actions sono gratis): **mai password, chiavi, token o dati personali in nessun file**, nemmeno nei documenti o nei commit.
Il gioco sta in `app-sorgenti/aurora-squadron/pacifico/` (stessa struttura di prima, i comandi e i percorsi delle prove non cambiano).
Leggi prima `app-sorgenti/aurora-squadron/pacifico/CLAUDE.md` (corto: comandi, agenti fissi, decisioni di Davide) e `.claude/REGOLE-AGENTI.md`; gli altri documenti solo se servono. Per le licenze `CREDITS.md` (ogni risorsa nuova va scritta lì).

**Gioco nuovo in Godot 4.8** (dal 22/12): sta in `godot/`, documenti in `docs/godot/`. Leggi `godot/CONTRATTI.md` (cartelle, proprietari, interfacce) e prova con
`godot/strumenti/prova.sh`. Il gioco web qui sotto resta online e congelato: solo correzioni gravi. Le due parti non si toccano.
**Richieste di Davide**: `docs/godot/RICHIESTE-DAVIDE.md`. Si rilegge dopo ogni compattazione; ogni richiesta nuova si scrive lì subito.

- Compilare: `npm ci && npm run build` → `dist/_privato/apps/aurora-squadron/pacifico/`. Provare: `npm run dev`.
- Un push su `main` compila e carica su Aruba solo la cartella del gioco (`.github/workflows/pubblica.yml`, Secrets FTP del repo).
  Prima di pubblicare: `git fetch` e rebase; mai forzare `main`.
- Server, accesso, account e salvataggio online stanno nel repo privato `tornil` (non qui). Le prove che servono `server/gate.php`
  o `apps/apps.json` (prova-fx, prova-rottami…) vanno eseguite con tornil accanto.
- Testi dell'interfaccia in italiano semplice; font e librerie in locale (niente CDN); ciò che non è verificato si segna `[DA VERIFICARE]`.

## Controllo dei conflitti e dei numeri delle regole (16/12)

`npm run build` e il workflow partono da `strumenti/controlla-conflitti.mjs` (anche `npm run controlla-conflitti`): si ferma se in un file
resta un segno di conflitto (`<<<<<<<`, `>>>>>>>`) o se `VERSIONE_REGOLE` (src/registro.js) è definita due volte, è scritta da due commit
diversi o torna indietro (dal 61 in poi). Se un numero è già preso: `git fetch`, rebase, e prendi il successivo.
Prima del push si può attivare il controllo anche in locale (una volta per clone): `git config core.hooksPath .githooks`.
