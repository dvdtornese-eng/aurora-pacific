# Prova: l'hangar 3D in Godot 4.8

Dimostra: l'hangar è una scena 3D (non un menu) col capannone e tre aerei Meshy del gioco (F4U, F6F, A6M) e i loro carrelli;
camera che orbita (dito, mouse, levette) senza uscire dalla sala; cambio con frecce, strisciata, tastiera, controller (l'aereo esce,
il nuovo entra); vernice scelta sul posto; tasto del carico solo in `open`/`attacco` (nel `dogfight` non viene creato).

## Come si lancia
`./prova.sh` (controlli, i due renderer) · `./prova.sh foto` (rifà anche `foto/`). Serve xvfb, lavapipe e npm (prima volta).
Comandi a mano: trascina = gira; strisciata secca o frecce = cambia; su/giù = vernice; Invio/A = VOLA (stampa soltanto); C/X = carico.

## Modelli: conversione obbligatoria
I .glb del gioco usano `KHR_mesh_quantization` + `EXT_texture_webp` (niente meshopt). Godot 4.8 legge il WebP ma **rifiuta
la quantizzazione** (errore provato in importazione). Comando: `npx @gltf-transform/cli@4.5.1 dequantize entra.glb esce.glb`.
`prepara-modelli.sh` lo fa: nel repo non entrano binari. Il capannone non ha normali: le calcola `src/sala.gd` (_con_normali).

## Risultato vero (21/12/2026, nel cloud: llvmpipe / lavapipe, senza GPU)
313 controlli verdi con `gl_compatibility` e con `mobile`. Apertura: 12,50 / 13,05 / 12,00 m (scarto 0%). Lunghezza: F4U −3,2%,
F6F +0,3%, **A6M +17,3%** (10,63 m contro 9,06): difetto del .glb del gioco, segnalato e non nascosto. `controlla-forma.mjs`
non esiste nel repo (REINTRODUZIONE.md:469): tolleranze prese da DECISIONI-DAVIDE.md:21 (±3% apertura, ±5% lunghezza).
Un fotogramma a 844×390 (ombre comprese): 81–93 mila triangoli; chiamate 43 (compat) / 31 (mobile); memoria video ~50 / ~138 MB.

## Differenze fra i renderer
`gl_compatibility`: chiazza di sole più dura e gialla, ombre a scalini sul pavimento. `mobile`: ombre morbide, più caldo e
uniforme; senza correzione usciva scuro (esposizione 1,45 solo lì). Il browser vero (export Web) NON è stato provato.

## Limiti
- Niente eliche, vetro del tettuccio, gancio, pilota e ordigni: nel gioco li fa il codice; qui sono esclusi (mai modelli a codice).
- Il capannone ha 2.300 triangoli: da dentro si vedono bordi frastagliati e buchi (il cielo alto è scurito per non farli brillare).
  Ruote e portelli del carrello sono grossolani. Serve un capannone e carrelli migliori da Meshy.
- Livree tutte aperte (nel gioco le sblocca la carriera). Testi solo in italiano/inglese del gioco, senza dizionari.
- fps, area sicura vera, tocco su iPhone, controller fisico: [DA VERIFICARE]. Margini iPhone/iPad nelle prove: valori tipici.
- Lunghezze vere: NASM (F4U-1D 10,20 m), US Navy history.navy.mil (F6F-5 10,24; A6M2 9,06), letti il 21/12/2026.
