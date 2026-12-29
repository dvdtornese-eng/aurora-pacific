# Costituzione di Aurora Pacific 3D

Riassume regole che valgono già. Il dettaglio sta in `CLAUDE.md`, `.claude/REGOLE-AGENTI.md`, `godot/CONTRATTI.md`
e `docs/godot/RICHIESTE-DAVIDE.md`: se qualcosa non coincide, valgono quelli.

## Principi

### I. Solo ciò che è chiesto
La specifica descrive la richiesta di Davide alla lettera: niente funzioni, ritocchi o misure in più.

### II. Si estende il gioco che c'è
Il gioco è in `godot/` (Godot 4.8, per ora solo web). Si riusano architettura, dati e prove esistenti.
Ogni file ha un proprietario (`godot/PROPRIETA.json`). Su main unisce solo la conversazione integratrice.

### III. Telefono per primo
Ogni funzione va provata su iPhone (390x844 e 844x390, tocco), iPad e Mac: audio, grafica, comandi, prestazioni.
I tetti di peso non si alzano. Ciò che non è stato visto si segna `[DA VERIFICARE]`.

### IV. Niente passa senza prova
Ogni difetto corretto ha un controllo automatico. Nessun controllo si spegne o si allenta.
Se cambia l'esito di una partita si alza `Partita.VERSIONE_REGOLE`.

### V. Niente mezzi finti
Tutto ciò che si vede si può colpire e distruggere. Nessun modello 3D costruito in codice.

### VI. Repository pubblico
Mai password, chiavi, token o dati personali. Librerie e caratteri in locale. Risorse nuove con licenza in
`RISORSE.json` e `CREDITS.md`. Testi in italiano semplice.

## Come si cambia

Solo quando cambia una regola nei documenti citati sopra.

**Versione**: 1.0.0 | **Adottata**: 2026-12-25 | **Ultima modifica**: 2026-12-25
