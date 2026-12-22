# Prova isolata: volo e IA (G1)

Progetto Godot a parte, usato a G1 per vedere volo, formazioni e danni prima che esistesse il gioco. **Il codice vero sta in `godot/nucleo/`**: qui non c'è una copia da tenere aggiornata, e la scena non segue le regole di oggi.

- `scena/`: dimostrazione con regia automatica (cielo, mare, traccianti, scie). `strumenti/prendi-modelli.sh` prende i modelli, `strumenti/filma.sh` la filma.
- `browser/`: `prova-nucleo-browser.mjs` gioca le stesse battaglie sul computer e nel browser (Chromium, WebKit), controlla che finiscano uguali fino all'ultimo bit e dice quanto costa un passo. A mano, o dal workflow «Nucleo Godot nel browser».
- `jsbsim/`: i due programmi con cui JSBSim è stato misurato (costo, prestazioni del P-51D). Esito in `docs/godot/g1/volo-ia/jsbsim-valutazione.md`: fuori dal gioco, buono solo come confronto sul computer.

Progetto tecnico: `docs/godot/g1/volo-ia/PROGETTO.md`. Fonti storiche: `docs/godot/g1/volo-ia/fonti-storiche.md`.
