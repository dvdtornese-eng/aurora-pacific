# Modifiche rispetto ad Archify 3.4.0 (Apache-2.0)

Origine: release `archify.zip` di tt-a1i/archify (sha256 559015d0ad1e863ad381d6fe42c0b7362a966a5d3ac41b161681603213dfa799).
Scopo: tenere il repository leggero, solo diagrammi nativi, nessuna chiamata di rete.

## Tolto
- `modules/code-analysis` e ciò che serve solo a lei: `bin/investigation/`, `bin/cli/investigation-command.mjs`
  (comandi `draft`, `build`, `start`, `code-analysis`, `inspect --question`), pulsante «Code Analysis» nei diagrammi e relativa offerta in `finalize`.
- `pr/` (comando `pr`) e `story/`, tranne `story/output.mjs` e `story/vendor/` (servono a controllo ed esportazione).
- Controllo aggiornamenti: `scripts/check-update.mjs`, `scripts/delivery-update-child.mjs`, `skill-release.json`.
- Traduzioni diverse dall'inglese (`locales/`, `examples/locales/`): l'interfaccia del visualizzatore resta in inglese.
- Guide: explainer, pr-review, story, update-awareness, repository-authoring, repository-manual; schemi pr-pack e story.

## Cambiato
- `bin/delivery-update.mjs`: ora risponde sempre «disabled» (niente rete, niente cache in `~/.cache/archify-skill`).
- `bin/update-notice.mjs`: `resolveUpdateNotice` non mostra mai avvisi.
- `renderers/shared/brand-marks.mjs`: i marchi presi da un indirizzo web non si scaricano (restano quelli inclusi).
- `renderers/shared/utils.mjs`, `bin/finalize.mjs`: tolti pulsante e offerta di Code Analysis.
- `bin/cli/dispatch.mjs`: i comandi tolti rispondono con un messaggio.
- `bin/archify.mjs`: `doctor` non cerca più la parte «story».
- `SKILL.md`: nuova intestazione; tolte le parti su Explainer (offerte spontanee, modifica di file di regole globali),
  Code Analysis, diagrammi da repository con `draft`, revisione PR, aggiornamenti.
- `references/`: tolti i rimandi alle parti rimosse.
- `references/brand-marks.md`, `brand-marks/README.md`: scritto che `brands capture` è spento.
- Ogni file cambiato porta un avviso che rimanda qui.

`THIRD_PARTY_NOTICES.md` è quello originale: cita anche componenti che stanno solo nelle parti tolte.
