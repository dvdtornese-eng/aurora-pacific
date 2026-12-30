---
name: godot-render-lookdev
description: "Aurora Pacific: change light, sky, sea, clouds, terrain, shaders or quality profiles in Godot 4.8 so it looks right AND runs in the browser on iPhone."
user-invocable: true
disable-model-invocation: true
---

# Render e look development (Godot 4.8, browser prima di tutto)

Versione 1.0 (30/12/2026). Non si carica da sola. È lo strato del progetto sopra le skill generiche `3d-essentials`, `shader-basics`, `godot-optimization` (che restano per le API) e `ccgs-perf-profile` (misure).

## 1. Scopo
Cambiare l'aspetto (luce, atmosfera, mare, nuvole, terreno, materiali, post) senza rompere il browser, i colori e i tetti di costo.

## 2. Ambito
Architettura di render, capacità dei renderer, shader, luce e ombre, riflessi, effetti a schermo, atmosfera, mare, nuvole, terreno, post, look dei materiali, misura su GPU e memoria, profili per piattaforma, budget artistico di prestazioni.

## 3. Quando usarla
Ogni modifica a `godot/cielo/`, `oceano/`, `nuvole/`, `isole/`, `mezzi/materiali/`, `comune/*.gdshaderinc`, `profili/`, `comune/risoluzione.gd`, o a un `.gdshader` qualsiasi.

## 4. Quando no
Solo logica di gioco; effetti a particelle (prima `particles-vfx`, poi questa per il costo); solo interfaccia 2D.

## 5. Cosa serve
La foto del problema (vedi `art-direction-review`), il profilo su cui si vede (`web` prima di tutto), la riga di `docs/rendering/RENDERER-CAPABILITY-MATRIX.md` della tecnica che si vuole usare.

## 6. Vincoli del progetto (da `godot/CONTRATTI.md` §10-11)
- **Pubblicato solo il browser: Compatibility / WebGL 2**, 8 bit per canale, profondità a 24 bit. Non esistono: nebbia a volume, SSR, SSIL, SDFGI, VoxelGI, TAA, FSR2, FXAA, SMAA, `CompositorEffect`, scie e collisione SDF delle particelle, shader di calcolo, `RenderingDevice` (scriverne il nome come tipo impedisce allo script di compilarsi: `ClassDB` e `call`).
- Esistono in Compatibility 4.8: **SSAO semplificato** (dal 4.6), **decal** (8 per superficie, 64 per vista). MSAA 3D c'è (senza alpha to coverage): il profilo `web` usa il 2x in volo (`avvio/scena_volo.gd`). Accendere il resto solo con misura.
- Colori: ogni shader che fa conti usa `da_foto()`/`al_motore()` di `comune/colore.gdshaderinc`; `blend_premul_alpha` nel browser diventa `blend_mix`.
- Profili solo numeri (`ProfiloGrafico`); chi ha due misure chiede `p.leggero()`, mai il nome del renderer. Campi nuovi li aggiunge l'integratore.
- Aria comune: `comune/aria.gdshaderinc` per tutto ciò che sfuma con la distanza; la prospettiva aerea di Godot resta spenta.
- Motore web ridotto: una classe che manca fa rosse prova e pubblicazione (`strumenti/web/motore/classi-assenti.txt`).
- Programmi del browser: un programma nuovo va nell'elenco dei programmi in anticipo (`prova-browser.mjs --registra true`), altrimenti scatti alla prima comparsa.

## 7. Procedimento
1. Foto prima (giro o `godot/strumenti/mondo/scatta.sh`), profilo `web` e `high`.
2. Verifica la tecnica nella matrice dei renderer; se non c'è in Compatibility, progetta la versione browser **prima** di quella computer (stessa identità, meno costo).
3. Scrivi lo shader con `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY` dove le due vie differiscono (come `mezzi/materiali/vernice.gdshader`).
4. Parse gate: skill `godot-headless-harness` (ogni `.gdshader` compila).
5. `godot/strumenti/prova.sh <area>`, poi foto dopo dalle stesse inquadrature.
6. Misura (`docs/rendering/VISUAL-PROFILING-PROCEDURE.md`): tempo del fotogramma nel momento pieno della Battaglia aperta, `?misura=1` nel browser.
7. Giro nel browser (Safari Mac, WebKit iPhone/iPad di lato): niente cielo nero, niente programmi vuoti.
8. Esito con `docs/art-direction/VISUAL-QUALITY-CHECKLIST.md`.

## 8. Considerazioni tecniche
- In Compatibility senza bagliore la curva dello schermo la mette ogni materiale (`adjustment` spento): un post nuovo va dentro i materiali o in un quadrato a schermo intero.
- Fasce del cielo a 8 bit: dithering fermo nello shader, `use_debanding` non garantito in Compatibility `[DA VERIFICARE nel browser]`.
- Costo del browser: alto per pixel e per oggetto; una passata a schermo intero costa più del 3D che copre. Meglio un calcolo in più per vertice che una lettura di texture in più per pixel.
- Riflessi: in Compatibility max 2 sonde per mesh; il mare calcola il suo riflesso da sé (`unshaded`), non aggiungergli sonde.
- Il renderer Mobile taglia l'immagine a 2,0 (soglia del bagliore diversa: `soglia_bagliore()`).

## 9. Lista rapida
Esiste in Compatibility? · colori da `colore.gdshaderinc` · aria comune · profilo con numeri · parse gate · foto prima/dopo su `web` · misura nel momento pieno · giro dei browser verde · programmi registrati.

## 10. Errori comuni
Provare solo su Forward+; `p.renderer == "mobile"` al posto di `p.leggero()`; `hint_screen_texture` in nebbie o mare; dimenticare la versione lontana dei materiali; alzare un tetto per far passare la pubblicazione; dichiarare «più bello» senza foto dallo stesso punto.

## 11. Fatto quando
Foto prima/dopo su `web` e `high`, numeri di costo, giro dei browser senza rossi, `prova.sh` verde, nessuna classe assente, profili aggiornati dall'integratore se servono campi nuovi.

## 12. Documenti
`docs/rendering/` (strategia, matrice, budget telefono e web, misura), `docs/art-direction/LIGHTING-AND-ATMOSPHERE.md`, `ENVIRONMENT-ART-GUIDE.md`, `docs/godot/g1/mondo/PROGETTO-TECNICO.md`, `godot/CONTRATTI.md` §10-11; documentazione di Godot 4.8 (renderers.html) per ogni dubbio, con skill `source-driven-development`.
