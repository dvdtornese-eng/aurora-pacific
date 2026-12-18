# Regole del Semaforo, dettaglio (18/12)

L'agente è `.claude/agents/semaforo.md` (corto); qui stanno i dettagli, controllati da `strumenti/semaforo.mjs --prova` (nella build).

## Mai annullare i run altrui
Nessun thread annulla, ferma o rilancia a mano un run di «Pubblica il gioco» che non ha lanciato lui (`gh api …/cancel`, `rerun`, `workflow_dispatch` sopra un run in corso): un run lento o rosso si corregge con un commit nuovo e lo si dice a Semaforo e Guardia. Unica eccezione: run FERMO oltre il limite del passo (25 minuti, che il workflow applica da solo), dopo averlo scritto al Semaforo con id e passo. (18/12 12:54: un run annullato a mano dopo 23 minuti nel passo WebKit.)

## Controlli nuovi: prima WebKit in CI, poi main (18/12)
Chi cambia `strumenti/prova-dispositivi*.mjs` o `strumenti/comune.mjs` (cioè aggiunge o modifica un controllo che gira su iPhone/iPad/Mac) NON porta la modifica su main finché non è passata su WebKit in CI. Il 18/12 un controllo nuovo sul nome degli aerei nell'hangar misurava 0 aerei in WebKit e ha fatto fallire tre run di fila (d2486eb, e04bb4d, 3cdc2ee).
1. Spingi la modifica su un ramo, non su main: `git push origin HEAD:claude/webkit-<nome>`. Parte il workflow «Prova WebKit» (`.github/workflows/prova-webkit.yml`: build + prova-dispositivi su WebKit e Chromium).
2. Quando è verde (`gh run list --workflow prova-webkit.yml`), il commit per main scrive la riga `WebKit: <sha del commit provato>`.
3. Il cancello di `pubblica.yml` rifiuta il commit se manca la riga, se lo sha non esiste, se i file della prova sono diversi da quelli provati, o se «Prova WebKit» non è verde per quello sha. Anche l'hook pre-push controlla riga e file.

## Coda del lucchetto (18/12)
Prima il lucchetto libero passava a chi sondava per primo: un thread è rimasto fuori 25 minuti. Ora chi trova il lucchetto occupato si mette in `coda` (nel file `SEMAFORO-LUCCHETTO.json`) e il lucchetto libero lo prende SOLO il primo della fila; le voci scadono dopo 45 minuti. `prendi --attendi 540` aspetta il proprio turno e, se il tempo finisce, dice il posto: riprovare non lo perde. Chi usa ancora uno script vecchio ignora la coda (si aggiorna con `git fetch && git rebase origin/main`). Controlli: sei prove di `prossimaMossa` in `semaforo.mjs --prova`.
