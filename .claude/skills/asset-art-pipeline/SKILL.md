---
name: asset-art-pipeline
description: "Aurora Pacific: make or fix an aircraft, ship or building model to the art standard (Blender, Meshy, PBR, Godot import, budgets)."
user-invocable: true
disable-model-invocation: true
---

# Catena artistica dei modelli

Versione 1.0 (30/12/2026). Non si carica da sola. Completa (non sostituisce) `assets-pipeline` (importazione in Godot, generica) e `ccgs-asset-audit` (pesi, nomi, crediti).

## 1. Scopo
Portare un mezzo dal modello d'origine al gioco con forma, superficie e peso al livello di `docs/art-direction/VEHICLE-ART-GUIDE.md`, in modo ripetibile.

## 2. Ambito
Modellazione a superfici dure, mezzi, ambiente e forme organiche (giungla, rocce), topologia e riduzione, UV, cottura delle mappe, texture PBR, usura, importazione glTF/GLB, scala, nomi, cartelle, versioni da lontano, controllo del modello. **Substance Painter non è nella catena** (non installato, nessun acquisto): la cottura e la pittura delle mappe si fanno in Blender (Cycles) e Python.

## 3. Quando usarla
Mezzo nuovo; mezzo da rifinire da vicino; difetto di forma, superficie, insegne o peso; versione `_lontano` che stona.

## 4. Quando no
Taratura del volo o dei danni; effetti (skill `particles-vfx`); soli tetti di peso senza cambio visivo (`ccgs-asset-audit`).

## 5. Cosa serve
- Origine con licenza scritta (archivio Meshy, modelli liberi senza condizioni, oppure costruita con Sculta o Blender/Python). Licenze con permessi o condizioni oltre al credito: si scartano e si rifà in Blender.
- Quote vere del mezzo (apertura, lunghezza, altezza) e foto d'epoca della versione giusta.
- **Quale attrezzo** (regola unica, 30/12/2026): per **geometria nuova** la prima scelta è Sculta (npm `sculta-3d`, provato alla 0.6.0: stessa qualità a vista di Blender su un mirino, circa un terzo del testo da scrivere). Blender resta obbligatorio per correggere modelli che ci sono, per texture e cottura delle mappe e dove Sculta non arriva: non ha aperto il modello del PBY e perde le mappe di rilievo e di lucido.
- Blender nel cloud: `python3 -m venv /tmp/bpyenv && /tmp/bpyenv/bin/pip install bpy==5.3.1` (versione indicata nelle note del progetto); sul Mac di chi dirige anche con interfaccia.

## 6. Vincoli del progetto
- Muso −z, y in alto, 1 unità = 1 m, nomi delle parti e meccanismi di `godot/CONTRATTI.md` §7; i `.glb` senza immagini.
- Tetti di triangoli (§7) e di peso/memoria (§11): si alleggerisce la risorsa, mai il tetto.
- Tre mappe `_colore`, `_orm`, `_normali`; materiali condivisi di `godot/mezzi/materiali/`.
- Mai modelli a blocchi (la geometria costruita con Sculta o Blender va bene se regge il confronto con i mezzi approvati); Meshy solo da foto vera, mai da testo, coi crediti rimasti, nessun acquisto.
- Ogni risorsa nuova in `RISORSE.json` della cartella e nei riconoscimenti (`interfaccia/impostazioni/riconoscimenti.gd` per i CC BY).

## 7. Procedimento
1. Ricetta in `godot/strumenti/modelli/ricette/<id>.json`; `prepara_aereo.py` / `prepara_nave.py` / `prepara_edificio.py` (pulizia, scala, taglio, riduzione, cottura, uscita).
2. Superficie da vicino: `rivesti_aereo.py` (manuale in testa) dopo ogni cottura, partendo dai file cotti.
3. Versione lontana: `--lontano` / `lontano_aereo.py` (se perde pezzi, tenere la sagoma che c'è).
4. Dopo ogni `.glb` cambiato: `strumenti/effetti/frantuma.gd -- <id>`, `strumenti/effetti/scatole.gd`, `prove/effetti/prova_rottami`; per armi e cabine `prove/modelli/prova_bocche -- --scrivi`.
5. `node godot/strumenti/pacchetti/rilievi.mjs --scrivi`, poi `godot/strumenti/prova.sh modelli`.
6. Foto (manuale in testa a `godot/prove/modelli/foto.gd`): `SCENA=res://prove/modelli/foto.tscn godot/strumenti/mondo/scatta.sh --res 1440x900 --profilo=web --tipo=<id> --pose=… --foto=CARTELLA`; in battaglia `--gioco --missione=… --guarda=<id>`; accanto a un mezzo già approvato della stessa famiglia.
7. Esito con `docs/quality/ART-ASSET-ACCEPTANCE.md`.

## 8. Considerazioni tecniche
- Senza la mappa `_normali` un modello sembra ammaccato: guardare la forma con e senza.
- Normali in convenzione OpenGL (Y+), `compress/normal_map=1`; tutte le texture `compress/mode=2`.
- Su iPhone pesa il lato dell'immagine aperta, non il file scaricato.
- Due esportazioni uguali devono dare file identici (pacchetti che non si riscaricano): niente valori a caso negli script.

## 9. Lista rapida
Quote entro 1,5% · sagoma riconoscibile a 1 km · parti con perno giusto, senza fessure · vani chiusi · vetro con riflesso · usura coerente · niente bagliore sulle ali · lontano dello stesso tono · tetti rispettati · licenza scritta · prove verdi.

## 10. Errori comuni
Rilanciare un arrotondamento su un glb già arrotondato; dimenticare `prova_rottami` dopo un glb nuovo; texture estratte dal glb non compresse; mirini o armi doppie (modello + pezzo nuovo); più di due verniciature insieme (memoria).

## 11. Fatto quando
Foto delle pose e in battaglia allegate, lista di accettazione compilata, `prova.sh` verde, pesi dentro i tetti, licenza e crediti scritti.

## 12. Documenti
`docs/godot/PIPELINE-MODELLI.md`, `godot/CONTRATTI.md` §7 e §11, `docs/art-direction/VEHICLE-ART-GUIDE.md`, `MATERIAL-AND-TEXTURE-STANDARD.md`, `docs/godot/LICENZE-G9.md`; skill `ecc-blender-motion-state-inspection` per animazioni e perni.
