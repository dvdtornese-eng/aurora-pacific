---
name: web-game-experience
description: "Aurora Pacific: change the browser page around the Godot game (loading, canvas, DPR, fullscreen, touch, audio unlock, errors, layout) and verify it on Safari/iPhone."
user-invocable: true
disable-model-invocation: true
---

# Esperienza del gioco nel browser

Versione 1.0 (30/12/2026). Non si carica da sola. Per il disegno di pagine e schermate restano `ui-ux-pro-max` e `design-taste-frontend`; per l'esportazione `export-pipeline`.

## 1. Scopo
Far sì che dalla prima apertura della pagina al primo volo il gioco sembri un prodotto finito: si capisce cos'è, si vede quanto manca, parte, si gioca a schermo pieno, sopravvive a rete debole, telefonate e app in secondo piano.

## 2. Ambito
Guscio della pagina, canvas e risoluzione, densità di pixel, attesa e avvio, errori e «Riprova», schermo intero, tastiera/mouse/controller/tocco, fuoco del browser, ciclo dell'audio, impaginazione in piedi/di lato e margini sicuri, misura delle prestazioni nel browser, legame fra interfaccia del gioco e pagina.

## 3. Quando usarla
Modifiche a `godot/strumenti/web/pagina.{html,css,js}`, `servizi/pagina_web.gd`, `export_presets.cfg` (preset Web), `strumenti/web/impacchetta.mjs`, al modo in cui il gioco legge schermo, tocco o audio dal browser.

## 4. Quando no
Contenuto del menu dentro il gioco (area interfaccia con `ui-ux-pro-max`); peso dei pacchetti senza effetto per chi gioca (`godot-optimization`, `ccgs-perf-profile`).

## 5. Cosa serve
Il percorso utente che si vuole cambiare (`docs/web-experience/WEB-GAME-EXPERIENCE.md`), le foto o il video della pagina, i formati da provare (iPhone 390×844 e 844×390, iPad 820×1180 e 1180×820, Mac Safari).

## 6. Vincoli del progetto
- Gioco ↔ browser **solo** da `PaginaWeb` (`servizi/pagina_web.gd`) e `window.auroraPagina` (`pagina.js`). CSP senza `eval`: solo `JavaScriptBridge.get_interface` e `create_callback`; `JavaScriptBridge.eval` vietato (prova `prova_pagina_web`).
- Nessun thread (`variant/thread_support=false`), niente estensioni; `canvas_resize_policy=2` (il canvas segue la finestra).
- Densità di pixel limitata a 2 (`TETTO` in `pagina.js`); il 3D si disegna più piccolo e l'interfaccia a piena risoluzione (`comune/risoluzione.gd`).
- Barra vera: avanza coi byte dei pezzi scaricati e poi con la preparazione; **mai percentuali inventate**. Scadenza di 20 s sul silenzio della rete.
- iPhone: niente API di schermo intero per la pagina (solo «Aggiungi a Home»); iPad si presenta come «Macintosh» (`PaginaWeb.e_ipad()`). Ctrl non è un comando (Ctrl+W chiude); Esc libera il puntatore = pausa.
- Audio: il contesto si accende solo dopo un gesto (tocco, clic, tasto) e si riaccende al ritorno visibile; Safari può rifiutare (telefonata): non è un errore.
- Memoria Safari: grafica liberata in `pagehide`; nessuna cache del documento (`no-store` dal sito).
- Interfaccia in italiano semplice e in tutte le lingue del gioco (tabella `VOCI` in `pagina.js`); caratteri in locale, niente CDN.

## 7. Procedimento
1. Leggi il passo del percorso in `docs/web-experience/` che tocchi.
2. Cambia la pagina; tieni le stesse parole d'ordine fra pagina e gioco (colori `AMBRA`, `INCHIOSTRO`; carattere Barlow quando sarà in locale nella pagina).
3. `node godot/strumenti/web/prova-pagina.mjs` (Chromium; `--motore webkit` solo su GitHub).
4. Giro nel browser: `prova-browser.mjs --formati iphone,iphone-lato,ipad,ipad-lato,mac` (memoria «controllo a vista») e i giri automatici su GitHub (Safari Mac vero, WebKit).
5. Prova i guasti: rete lenta, rete persa a metà, sessione scaduta, grafica persa, ritorno dall'app in secondo piano.
6. Misura: tempo al primo menu, MB fino al menu (tetto dei giri: 62 MB), memoria aperta (tetti di `CONTRATTI.md` §11).
7. Compila `docs/web-experience/WEB-PERFORMANCE-CHECKLIST.md` e `BROWSER-COMPATIBILITY.md` con ciò che è **davvero** provato.

## 8. Considerazioni tecniche
- `devicePixelRatio` è sovrascritto prima che parta il motore: chi legge la densità usa `auroraPagina.densita()`.
- Su iOS la barra degli indirizzi cambia l'altezza: il corpo è `position: fixed; inset: 0`, mai `100vh`.
- `touch-action: none` e `overscroll-behavior: none` su pagina e canvas: niente zoom o tira-per-ricaricare.
- Un pezzo scaricato sparito dopo una nuova pubblicazione non ricarica a volo aperto: aspetta la prima scena diversa dal volo.

## 9. Lista rapida
Cos'è e come si parte chiaro in 3 s · barra vera · errori con azione · nessuna barra di scorrimento o banda vuota · margini sicuri · tasti ≥ 44 pt · audio dopo il primo gesto · pausa al cambio di app · tre piattaforme · numeri di caricamento.

## 10. Errori comuni
Percentuali finte; `eval`; `100vh`; dimenticare le traduzioni dei testi nuovi; pensare che l'iPhone faccia schermo intero; considerare un rifiuto dell'audio un errore; provare solo in Chromium.

## 11. Fatto quando
Giri Safari/WebKit verdi, guasti provati, numeri di caricamento scritti, testi tradotti, `BROWSER-COMPATIBILITY.md` aggiornato con data e motore, iPhone vero dichiarato «non provato» finché non lo guarda chi dirige.

## 12. Documenti
`docs/web-experience/` (tutti), `docs/rendering/WEB-RENDERING-BUDGET.md`, `docs/godot/g1/interfaccia/05-prova-web.md`, `godot/CONTRATTI.md` §11.
