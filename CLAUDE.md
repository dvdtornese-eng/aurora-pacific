# Aurora Squadron: Pacific 1942 — per chi lavora al codice

Repository pubblico (così le Actions sono gratis): **mai password, chiavi, token o dati personali in nessun file**, nemmeno nei documenti o nei commit.
Il gioco sta in `app-sorgenti/aurora-squadron/pacifico/` (stessa struttura di prima, i comandi e i percorsi delle prove non cambiano).
Leggi `app-sorgenti/aurora-squadron/pacifico/CLAUDE.md`/`STATO-PROGETTO.md` se ci sono, e `CREDITS.md` per le licenze (ogni risorsa nuova va scritta lì).

- Compilare: `npm ci && npm run build` → `dist/_privato/apps/aurora-squadron/pacifico/`. Provare: `npm run dev`.
- Un push su `main` compila e carica su Aruba solo la cartella del gioco (`.github/workflows/pubblica.yml`, Secrets FTP del repo).
  Prima di pubblicare: `git fetch` e rebase; mai forzare `main`.
- Server, accesso, account e salvataggio online stanno nel repo privato `tornil` (non qui). Le prove che servono `server/gate.php`
  o `apps/apps.json` (prova-fx, prova-rottami…) vanno eseguite con tornil accanto.
- Testi dell'interfaccia in italiano semplice; font e librerie in locale (niente CDN); ciò che non è verificato si segna `[DA VERIFICARE]`.
