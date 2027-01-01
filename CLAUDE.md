# Aurora Squadron: Pacific 1942 — per chi lavora al codice

## Prima di tutto (29/12)

- Si fa **solo ciò che il proprietario chiede**: il gate è lui, niente lavori non chiesti (collaudi compresi).
- Prima le richieste aperte, che si vedono nella Battaglia aperta.
- Lavoro distribuito fra gli agenti fissi (`.claude/agents`, `godot/PROPRIETA.json`).
- Una cosa finita prima della successiva, mai due volte, niente token sprecati.

Repository pubblico (Actions gratis): **mai password, chiavi, token o dati personali** in file, documenti o commit.

## Il gioco: Godot 4.8 (dal 22/12)

Sta in `godot/`, documenti in `docs/godot/`. Regole degli agenti: `.claude/REGOLE-AGENTI.md`. Cartelle, proprietari, interfacce: `godot/CONTRATTI.md`. Prove: `godot/strumenti/prova.sh`.

- **Richieste**: `docs/godot/RICHIESTE-DAVIDE.md`. Ogni richiesta nuova ci entra quando arriva, prima di lavorarci; si rilegge dopo ogni compattazione.
- Grafica: `docs/art-direction/ART-DIRECTION.md`, poi `docs/rendering`, `docs/web-experience`, `docs/quality`.
- Licenze: ogni risorsa nuova nel `RISORSE.json` della cartella e in `app-sorgenti/aurora-squadron/pacifico/CREDITS.md`.
- Interfaccia in italiano semplice; font e librerie in locale (niente CDN); ciò che non è verificato si segna `[DA VERIFICARE]`.

## Risparmiare token

- **Documenti grandi** (registro delle richieste, `CONTRATTI.md`): mai interi. `grep -n '^## ' FILE`, poi solo le sezioni che servono: nel registro «Regole fisse» e la propria area (i doppioni si cercano con `grep`), nei contratti §1-2 e le parti che si toccano.
- File `.gd` oltre 15 KB: prima la mappa, `grep -nE '^(static )?func |^class |^signal ' FILE | cut -c1-90`, poi solo le righe che servono (`offset`, `limit`).
- Storia: `git log --oneline`. Differenze: `git diff --stat`, poi i soli file che servono. Ricerche larghe: prima `grep -rl` o `-c`.
- Prove e build: uscita in un file, si leggono solo gli errori (il codice di uscita si controlla sempre).
- Ponytail (in prova dal 26/12, skill `ponytail`) quando scrivi o correggi codice: non toglie mai controlli, prove, prova completa o voci del registro; nei lavori lunghi ricontrolla che ogni passo chiesto sia fatto; per quelli grandi resta Spec Kit. Per toglierla: via `.claude/skills/ponytail/` e questa riga.

## Vecchio gioco web (congelato)

In `app-sorgenti/aurora-squadron/pacifico/`, online: solo correzioni gravi, seguendo il suo `CLAUDE.md`. Le due parti non si toccano.

- Compilare: `npm ci && npm run build` → `dist/_privato/apps/aurora-squadron/pacifico/`. Provare: `npm run dev`.
- Un push su `main` compila e carica su Aruba solo la cartella del gioco (`.github/workflows/pubblica.yml`, Secrets FTP del repo). Prima di pubblicare: `git fetch` e rebase; mai forzare `main`.
- Server, accesso, account e salvataggio online stanno nel repo privato `tornil`. Le prove che servono `server/gate.php` o `apps/apps.json` (prova-fx, prova-rottami…) si eseguono con tornil accanto.

## Conflitti e numeri delle regole (16/12)

`npm run build` e il workflow partono da `strumenti/controlla-conflitti.mjs` (anche `npm run controlla-conflitti`): si ferma se resta un segno di conflitto (`<<<<<<<`, `>>>>>>>`) o se `VERSIONE_REGOLE` (src/registro.js) è definita due volte, è scritta da due commit diversi o torna indietro (dal 61 in poi). Se un numero è già preso: `git fetch`, rebase, prendi il successivo. In locale, una volta per clone: `git config core.hooksPath .githooks`.

## Spec Kit (solo funzioni grandi e nuove)

Lo usa Claude da solo. **Sì**: una cosa nuova che chi gioca vede o fa e che tocca più aree (nuova modalità, nuovo sistema). **Mai**: ritocchi, difetti, taratura, testi, o nel dubbio. Ordine: `speckit-specify` → `speckit-clarify` (solo se decide il proprietario, con schede a scelta multipla) → `speckit-plan` → `speckit-tasks` → `speckit-analyze` → `speckit-implement` → `speckit-converge`. Sostituisce `spec-driven-development`. Documenti in `specs/`; principi in `.specify/memory/constitution.md`.
