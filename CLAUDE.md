# Aurora Squadron: Pacific 1942 — per chi lavora al codice

## Prima di tutto: la regola di Davide (29/12)

- Si fa **ciò che chiede Davide**, alla lettera, non ciò che decide Claude. Il gate è lui: niente lavori non chiesti (collaudi generali compresi) senza il suo ok.
- Prima le sue richieste aperte (`docs/godot/RICHIESTE-DAVIDE.md`), poi il resto. Il banco di prova è la Battaglia aperta: ciò che chiede si deve vedere lì, non solo nella campagna.
- Il lavoro si distribuisce fra gli agenti fissi (`.claude/agents`) secondo `godot/PROPRIETA.json`, in modo equilibrato.
- Si finisce una cosa prima di cominciare la successiva; mai lo stesso lavoro due volte; niente token sprecati.

Repository pubblico (così le Actions sono gratis): **mai password, chiavi, token o dati personali in nessun file**, nemmeno nei documenti o nei commit.

**Richieste di Davide**: `docs/godot/RICHIESTE-DAVIDE.md`. Ogni richiesta nuova ci entra quando arriva, prima di lavorarci; si rilegge dopo ogni compattazione.
**Il gioco è quello in Godot 4.8** (dal 22/12): sta in `godot/`, documenti in `docs/godot/`. Leggi `godot/CONTRATTI.md` (cartelle, proprietari, interfacce) e `.claude/REGOLE-AGENTI.md`, prova con
`godot/strumenti/prova.sh`. Licenze: ogni risorsa nuova nel `RISORSE.json` della cartella e in `app-sorgenti/aurora-squadron/pacifico/CREDITS.md`.
Testi dell'interfaccia in italiano semplice; font e librerie in locale (niente CDN); ciò che non è verificato si segna `[DA VERIFICARE]`.

## Risparmiare token

- File `.gd` oltre 15 KB: non leggerlo intero. Prima la mappa, `grep -nE '^(static )?func |^class |^signal ' FILE | cut -c1-90`, poi solo le righe che servono (Read con `offset` e `limit`).
- Storia: `git log --oneline`. Differenze: prima `git diff --stat`, poi i soli file che servono.
- Ricerche larghe: prima `grep -rl` o `grep -c`, poi il file giusto.
- Prove e build: tutto in un file, se ne leggono solo gli errori (il codice di uscita si controlla sempre).
- Ponytail (in prova dal 26/12, skill `ponytail`): usala quando scrivi o correggi codice. Non toglie mai controlli, prove, prova completa o voci del registro; nei lavori lunghi ricontrolla che ogni passo chiesto sia fatto; Spec Kit resta per quelli grandi. Per toglierla: via `.claude/skills/ponytail/` e questa riga.

## Vecchio gioco web (congelato)

Sta in `app-sorgenti/aurora-squadron/pacifico/`, resta online: solo correzioni gravi, seguendo il suo `CLAUDE.md`. Le due parti non si toccano.

- Compilare: `npm ci && npm run build` → `dist/_privato/apps/aurora-squadron/pacifico/`. Provare: `npm run dev`.
- Un push su `main` compila e carica su Aruba solo la cartella del gioco (`.github/workflows/pubblica.yml`, Secrets FTP del repo).
  Prima di pubblicare: `git fetch` e rebase; mai forzare `main`.
- Server, accesso, account e salvataggio online stanno nel repo privato `tornil` (non qui). Le prove che servono `server/gate.php`
  o `apps/apps.json` (prova-fx, prova-rottami…) vanno eseguite con tornil accanto.

## Controllo dei conflitti e dei numeri delle regole (16/12)

`npm run build` e il workflow partono da `strumenti/controlla-conflitti.mjs` (anche `npm run controlla-conflitti`): si ferma se in un file
resta un segno di conflitto (`<<<<<<<`, `>>>>>>>`) o se `VERSIONE_REGOLE` (src/registro.js) è definita due volte, è scritta da due commit
diversi o torna indietro (dal 61 in poi). Se un numero è già preso: `git fetch`, rebase, e prendi il successivo.
Prima del push si può attivare il controllo anche in locale (una volta per clone): `git config core.hooksPath .githooks`.

## Spec Kit (solo funzioni grandi e nuove)

Lo usa Claude da solo: Davide non dà comandi. **Sì**: una cosa nuova che chi gioca vede o fa e che tocca più aree (nuova modalità, nuovo sistema).
**Mai**: ritocchi, difetti, taratura, testi, o nel dubbio. Ordine: `speckit-specify` → `speckit-clarify` (solo se deve decidere Davide, con schede
a scelta multipla) → `speckit-plan` → `speckit-tasks` → `speckit-analyze` → `speckit-implement` → `speckit-converge`.
Per questi lavori sostituisce `spec-driven-development`. Documenti in `specs/`; principi in `.specify/memory/constitution.md`.
