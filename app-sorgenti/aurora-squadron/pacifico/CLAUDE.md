# Aurora Squadron: Pacific 1942 — guida corta per chi lavora al gioco

Leggi **solo questo** all'inizio; gli altri documenti si aprono se servono (sono grandi: cerca con grep, non leggerli per intero).

## Comandi (dalla radice del repo)
- `npm ci` una volta; `npm run dev` per provare; `npm run build` = controlli + prova-regressioni + compilazione (esce in `dist/`).
- Simulazione: `node app-sorgenti/aurora-squadron/pacifico/prova.mjs` (determinismo) e `strumenti/prova-*.mjs` senza `-browser` (secondi).
- Prove nel browser (`prova-*-browser.mjs`): servono la build e Playwright (`/opt/node-tools/node_modules/playwright/index.js` nel cloud), UNA alla volta, lente (SwiftShader); metti `?intro=0&test=1` nell'URL. Elenco: `strumenti/INDICE.md`.

## Mappa
- `src/sim/` simulazione deterministica, niente three.js (volo, nemici, armi, missioni, mondo, navi). Se cambia una regola: nuovo numero `VERSIONE_REGOLE` in `src/registro.js` e riga in `REGOLE-STORIA.md` (**mai** commenti lunghi su quella riga).
- `src/main.js` ciclo e HUD · `src/scena.js` camera e aereo · `src/nemici3d.js` disegno nemici/navi · `src/menu.js`, `src/hangar.js` menu · `src/grafica/` mare, cielo, terra, effetti · `src/audio/`, `src/musica/` suoni · `src/lingua/` testi (6 lingue) · `src/aerei/` una scheda per aereo · `src/modelli/` GLB.
- Testi in italiano semplice; font e librerie in locale; risorse nuove in `CREDITS.md`; non verificato = `[DA VERIFICARE]`.

## Documenti (grandi: apri solo la sezione che serve)
- `STATO-PROGETTO.md` (stack, cartelle, prove; datato 6/12, fidati del codice) · `PIANO-MASTER.md` (fasi e registro) · `PASSAGGIO-PROGETTO.md` (regole di Davide, trappole) · `REGOLE-GRAFICA.md` (leggi prima di toccare la grafica) · `AGGIUNGERE-UN-AEREO.md` · `ALBERI.md` · `REGOLE-STORIA.md` (storia dei numeri delle regole) · `CREDITS.md` (licenze).

## Git
Prima del push `git fetch` e rebase, mai forzare `main`; se il numero `VERSIONE_REGOLE` è già preso prendi il successivo.
