---
name: art-direction-review
description: "Aurora Pacific: judge a visual change against the art direction, with before/after photos from the CI tours."
user-invocable: true
disable-model-invocation: true
---

# Revisione di direzione artistica e controllo visivo

Versione 1.0 (30/12/2026). Non si carica da sola: la apre chi lavora sulla grafica (`/art-direction-review`) o un agente che la legge come file.

## 1. Scopo
Dire se un cambiamento visivo (mezzo, effetto, luce, schermata, pagina) è al livello della direzione artistica, con foto prima/dopo e un esito per riga, senza confondere «funziona» con «è bello».

## 2. Ambito
Copre: direzione artistica, realismo stilizzato, composizione, colore, controllo visivo su più piattaforme, accessibilità visiva (contrasto, daltonici, misure del testo). Non copre: come si fa tecnicamente (vedi §12).

## 3. Quando usarla
Prima di consegnare un cambiamento che si vede; per la scena campione; quando chi dirige dice «non mi piace» e serve capire la causa.

## 4. Quando no
Correzioni di logica senza effetto visivo; taratura di gioco; difetti già coperti da una prova automatica che basta.

## 5. Cosa serve
- Il cambiamento (ramo o commit) e che cosa voleva ottenere.
- Foto **prima** e **dopo** dalle stesse tappe: `bash .claude/skills/art-direction-review/scripts/foto-giro.sh [ID_RUN|ultimo] [cartella] [ramo]` (fogli dei giri Safari Mac, WebKit iPhone e iPad di lato; sei tappe: menu, partenza, duello, aeroporto, flotta, mare).
- In locale, se c'è Godot: skill `godot-screenshot`, oppure `prova-browser.mjs --tappe giro` (memoria «controllo a vista»).

## 6. Vincoli del progetto
- La versione che conta è il **browser su iPhone** (Compatibility, scala 3D 0,75, niente TAA/FXAA).
- I gusti già giudicati prevalgono sulla direzione (sezioni «Regole fisse», «Effetti», «Schermo e menu» del registro delle richieste). Esclusi: shock diamonds, vapor cone, bagliore metallico sulle ali, colpi gialli o a cono, segni gialli o verdi, camera che si sporge.
- Giocabilità e numeri di gioco non si toccano per estetica.
- iPhone vero: **non provato** finché chi dirige non lo guarda.

## 7. Procedimento
1. **Cattura** lo stato attuale (foto del giro su `main`).
2. **Nomina il problema** in una frase guardando la foto, non il codice.
3. **Causa**: geometria, materiale, luce, camera, shader, effetto o pagina web? Una sola causa principale.
4. **Confronta** con `docs/art-direction/ART-DIRECTION.md` (pilastro e gerarchia visiva) e col documento del tipo.
5. **Priorità**: bloccante (leggibilità, fuori epoca, difetto tecnico visibile) > identità > rifinitura.
6. Fai fare il cambiamento all'agente dell'area (`godot/PROPRIETA.json`).
7. **Cattura** il dopo dalle stesse tappe e dispositivi.
8. **Affianca** prima e dopo nella stessa immagine (stessa misura).
9. Controlla i giri delle tre piattaforme; in piedi su iPhone se tocca testi.
10. **Misura** il costo (`docs/rendering/VISUAL-PROFILING-PROCEDURE.md`).
11. **Scrivi l'esito** con `docs/art-direction/VISUAL-QUALITY-CHECKLIST.md`: sì / no / non provato per riga.

## 8. Considerazioni tecniche
- Le foto dei giri sono a 3D ridotto: valutano composizione, colore e leggibilità, non la nitidezza fine.
- Stesso driver e stessa scheda danno immagini identiche; Safari e WebKit no: confronta solo prima/dopo dello stesso lavoro.
- Il segno di un difetto di colore nel browser (scuro, bordi chiari) è quasi sempre un materiale che non usa `da_foto()`/`al_motore()`.

## 9. Lista rapida
Leggibilità in 1 s · orizzonte · sagoma a 1.500 m · bianco raro · nessun oggetto fuori scala/epoca · nessuna riga o quadretto · costo misurato · tre piattaforme.

## 10. Errori comuni
- Giudicare dal codice o da una sola foto al computer.
- Aggiungere dettaglio o bagliore per «fare premium»: la qualità viene da forma, luce e coerenza.
- Cambiare due cose insieme: prima/dopo non dice più nulla.
- Scrivere «provato su iPhone» per una foto WebKit.

## 11. Fatto quando
Foto prima/dopo allegate, lista compilata con A-B-C «sì», costo con numeri, piattaforme dichiarate, cosa resta da far giudicare a chi dirige.

## 12. Documenti
`docs/art-direction/` (tutti), `docs/quality/VISUAL-QA-PROCEDURE.md`, `docs/quality/CROSS-PLATFORM-VISUAL-QA.md`, `docs/quality/ART-ASSET-ACCEPTANCE.md`. Tecnica: `godot-render-lookdev`, `asset-art-pipeline`, `cinematic-feel`, `web-game-experience`; interfaccia: `ui-ux-pro-max`, `design-taste-frontend`.
