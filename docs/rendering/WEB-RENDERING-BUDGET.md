# Bilancio del render nel browser

Il browser è l'unica piattaforma pubblicata: tutto ciò che entra su `main` deve reggere qui (`godot/CONTRATTI.md` §11).

## Che cosa offre il browser
- **WebGL 2 tramite il renderer Compatibility**: vedi `RENDERER-CAPABILITY-MATRIX.md`. 8 bit per canale, profondità a 24 bit, niente shader di calcolo.
- **Nessun thread** (`variant/thread_support=false`): caricamenti e calcoli lunghi divisi in passi, uno per fotogramma.
- **Motore ridotto** (`strumenti/web/motore/`): circa un terzo in meno da scaricare e da tenere in memoria; le classi tolte stanno in `classi-assenti.txt`.

## Shader
- Ogni programma nuovo costa una compilazione al primo uso (scatto visibile): va nell'elenco dei programmi preparati in anticipo (`prova-browser.mjs --registra true`; `?anticipo=0` per spegnere). Il giro `volo` è rosso se un programma vuoto disegna.
- Vietati nel browser: `hint_screen_texture` in nebbie e mare, `RenderingDevice` come tipo, `blend_premul_alpha` (diventa `blend_mix`).
- Gli shader compilati non restano sul disco tra una visita e l'altra.

## Memoria e peso
| Pacchetto | Da scaricare | Aperto in memoria |
|---|---|---|
| Partenza (motore compreso) | ≤ 21 MB | ≤ 46 MB |
| Volo | ≤ 40 MB | ≤ 58 MB |
| Mappa | ≤ 14,5 MB | ≤ 21,5 MB |
| Aereo con livrea di serie | ≤ 7,5 MB | ≤ 11,5 MB |
Tabella completa e regole in `CONTRATTI.md` §11 (`TETTI` in `impacchetta.mjs`, fermano la pubblicazione). Fermi sul menu con poca rete: ~45 MB scaricati il 29/12, tetto del giro 62 MB.

## Avvio
- Tempo al menu e MB al menu sono numeri di prodotto: si scrivono in ogni consegna che li tocca.
- Il volo scende mentre si guarda il menu (`Pacchetti.anticipa`): il menu non può nominare con `preload` un file pesante del volo.
- Dopo una pubblicazione si riscaricano solo i tratti cambiati (file tagliati per contenuto): due esportazioni uguali devono dare file identici.

## Disegno
- Pochi oggetti e pochi pixel: il costo del browser cresce molto con entrambi.
- DPR ≤ 2, scala 3D 0,75 di partenza, MSAA 2x in volo.
- Lontano sagome (`Pacchetti.LONTANI` oltre 3.800 m su telefono).

## Differenze fra browser (da prove, non da supposizioni)
- **Safari (Mac e iOS)**: il più severo per memoria; la grafica va liberata in `pagehide`; può rifiutare l'audio. Provato su Safari Mac vero e WebKit nei giri automatici; iPhone vero non provato.
- **Chromium**: usato per le prove locali; non rappresenta Safari.
- **Firefox**: tetto di partenza più stretto come Safari (`CONTRATTI.md` §11); provato `[DA VERIFICARE]`.

## Misura
Nel browser i tempi della GPU non sono leggibili in modo affidabile: si misura il tempo del fotogramma (`?misura=1`) e il numero di comandi/triangoli (`strumenti/mondo/browser.mjs … --conta tempi`). Procedura in `VISUAL-PROFILING-PROCEDURE.md`.
