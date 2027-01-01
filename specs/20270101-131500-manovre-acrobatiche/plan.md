# Piano
- `nucleo/volo/acrobazie.gd`: riconoscimento (stato dei gesti) e guida delle figure. Numeri in `dati/volo/acrobazie.json`.
- `nucleo/volo/volo_arcade.gd`: aggancio se `acrobazie != null`; costanti di risposta rese variabili col valore di oggi.
- `nucleo/battaglia.gd`, `dati/volo/regole.json`: regola `acrobazie`; `Partita.VERSIONE_REGOLE` +1.
- `regia/regia.gd`: «sopra» della camera nelle figure, campo e distanza con velocità e accelerazione.
- Prove: `prove/nucleo/prova_acrobazie.gd`, `prove/base/prova_camera_acrobazie.gd`.

## Passi
1. Inerzia. 2. Gesti e figure. 3. Camera. 4. Prove, costo per passo, foto. 5. Consegna.
