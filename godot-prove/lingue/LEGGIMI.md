# Prova lingue (Godot 4.8)

**Cosa dimostra:** le 2255 frasi del gioco (2488 righe nei dizionari, 351 con buchi `{}`) in 7 lingue si leggono in Godot come le legge `src/lingua.js`: traduzioni dal CSV, segnaposto, cambio lingua in corsa, font.

**Come si lancia** (dalla cartella `godot-prove/lingue/`):
- `bash prova.sh` — rigenera `testi.csv` e `attesi.json` dal gioco vero, importa e prova in Godot. Circa 90 s. Esito 0 = VERDE.
- `bash prova-rottura.sh` — rompe una copia (toglie una traduzione, un segnaposto, il ripiego dei font): deve dare ROSSO tre volte. Circa 20 s.
- Foto: `xvfb-run -a /opt/godot/godot --path . --rendering-method gl_compatibility --audio-driver Dummy -- --foto=$PWD/foto/lingue.png`
- Pulsanti più lunghi dell'inglese: `node lunghezze-pulsanti.mjs`.

**Risultato vero (22/12/2026, Godot 4.8.stable, headless su Linux):** VERDE, 49313 controlli, 0 errori. Rottura: 3 su 3 ROSSO.

**Come si scrivono i buchi:**
- In Godot la chiave resta la frase inglese (`"Guns level {} of {}"`). Nella traduzione i buchi diventano `{0}`, `{1}`… (indice da zero) e `String.format` li riempie con l'array dei pezzi. Il `{}` vuoto non funziona in Godot: resta com'è.
- `converti.mjs` traduce così: `{}` in ordine, `{n}` nel pezzo n. Ordine diverso tra lingue = `{n}` esplicito (71 traduzioni in italiano lo usano).

**File:**
- `converti.mjs` — dizionari → `testi.csv` (righe, errori segnaposto, doppioni).
- `attesi.mjs` — risultati veri di `lingua.js` → `attesi.json` (ogni risultato da una copia nuova del motore: vedi commento nel file).
- `lingua.gd` — autoload `Lingua` (classe `Traduzioni`): `frase`, `traduci`, `frase_in`, `imposta`, font.
- `prova.gd` — la prova; `prova.sh` — il comando unico; `prova-rottura.sh` — la prova della prova.
- `scena/`, `foto/lingue.png` — pagina con le 7 lingue. `font/` — Courier Prime, Stardos Stencil, Noto Sans JP (ridotto), Inter (simboli), con le licenze OFL.

**Limiti:**
- Solo headless Linux: niente iPhone, niente export iOS, niente GPU vera.
- Il gioco ha un bug che qui non si riproduce: `lingua.js` ricorda le frasi già tradotte; se una traduzione è uguale a un'altra frase inglese («FULL» è la traduzione di «FULL HOUSE» in es e fr), la risposta dipende dall'ordine. Godot non copia questo comportamento.
- Pulsanti: 21 scritte con `${…}` non sono nel dizionario e si controllano a mano.
- Il font giapponese è il sottoinsieme di Noto: copre i caratteri dei dizionari ja, non un testo nuovo.
