---
name: rtk
description: "Shorten long terminal output (git log/diff, find, grep, logs) with RTK before it fills the context. For exploration only, never for test, build or gate results."
---

# RTK, output corti dal terminale

> Project rules win: CLAUDE.md, .claude/REGOLE-AGENTI.md and the fixed agents come first; do not stop to ask for confirmations already given.

RTK 0.50.0 (Apache-2.0, https://github.com/rtk-ai/rtk, commit 1d87b8e) esegue un comando e ne mostra una versione ridotta.
Qui si usa solo chiamandolo a mano: niente hook, niente installazione nel computer, telemetria spenta.

```bash
R=.claude/skills/rtk/scripts/rtk.sh   # dalla radice del repository; il primo uso scarica e controlla il programma
bash $R git log -20
bash $R git diff origin/main
bash $R grep -rn "VERSIONE_REGOLE" app-sorgenti/aurora-squadron/pacifico/src
bash $R find . -name "*.glb"
bash $R log percorso/registro.log
bash $R json file.json --keys-only
bash $R gain                          # quanto ha fatto risparmiare
```

## Quando sì
- Esplorare: storia di git, differenze lunghe, elenchi di file, ricerche larghe, registri ripetitivi.

## Quando no
- Prove, build, controlli, semaforo, `godot-run` e `godot-headless-harness`: serve l'output intero e il codice di uscita vero. Un «tutto bene» letto da RTK non vale come prova.
- Quando si devono citare righe esatte, o prima di modificare un file: RTK toglie righe (`[+4 lines omitted]`).
- Comandi `init`, `config`, `trust`, `telemetry`: spenti nello script, perché cambierebbero CLAUDE.md, impostazioni o file globali.
- Mai mostrare variabili d'ambiente o file con chiavi: la storia dei comandi resta in `.strumenti-locali/rtk/storia.db` (non va su git).

Se RTK sbaglia o il risultato è strano, rifare il comando senza RTK.
