# Prova: comandi e HUD di volo in Godot 4.8 (telefono, tablet, desktop)

Lanciare: `./prova.sh` (verde = uscita 0). Servono Godot 4.8 (`GODOT=`), Node, il gioco in sola lettura (`PAC=`), `xvfb-run` per le foto.
A mano: `godot --path . -- --sicura=47,0,34,0 --tocco=1 --lingua=de --mancino` (margini: alto,destra,basso,sinistra in pt).

**Per il volo:** a ogni passo di fisica `Comandi.leggi({"id","passo","fermoFino"})` → `{sx, sy, b}` (interi e bit di `TASTO`). Un solo lettore.
`comandi.gd` + `mira.gd` = `src/comandi.js` + `src/mira.js`; `hud.tscn` + `pezzi/` = l'HUD.

## Risultato del 22/12/2026 (cloud, llvmpipe)
- (a) 456 casi, 10003 letture dal vero `comandi.js` con DOM finto: 0 diverse; zona morta a 0,061: rosso.
- (b) 5 formati x 7 lingue x destro/mancino: 0 errori (fuori area sicura, sovrapposti, sotto 44 pt, scritte, glifi); 3 guasti voluti: rosso.
- (c) 30 controlli con eventi veri (fino a tre dita, mouse, tastiera): 0 errori.
- (d) `foto/`: i cinque formati più giapponese e tedesco mancino.
- Godot 4.8 legge i `woff2` così come sono: nessuna conversione. Licenze OFL in `font/`.

## Finto o non portato
- Sfondo, numeri dei contatori, carta e contatti, messaggi in radio: **dati di prova**.
- Non fatti: collimatore, frecce/segnali sui bersagli, carta grande al tocco, cartello della scuola, opzioni nel menu (grandezza pulsanti),
  «clicca per volare», foto, filmati. La carta vera e la barra del rifornimento per difficoltà vanno collegate.
- Diverso dal gioco: tondi e VIEW 44 pt (erano 40), armi 56 (46), LOOK BACK 54 (46); VIEW e GEAR spostati col telefono in piedi.

## Da verificare sul dispositivo vero [DA VERIFICARE]
- Margini di tacca e barra Home (`principale.gd`, `_sicura`) e scala in punti (`content_scale_factor`, impostata ma mai vista su un dispositivo).
- Inclinazione (`Input.get_gravity`: verso degli assi), vibrazione su iOS, gamepad (nessuno collegato qui), puntatore bloccato nel Web.
