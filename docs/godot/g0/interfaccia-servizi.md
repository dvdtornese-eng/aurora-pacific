# G0, area interfaccia, campagna, salvataggi e servizi online

Base letta: main `4684658`. Percorsi sotto `app-sorgenti/aurora-squadron/pacifico/src/`. File per file in `moduli.csv`. Le classi valide sono quelle dei CSV; qui sono riassunte per sistema. Le osservazioni sulla sicurezza del server non stanno qui, perché il repository è pubblico.

| Sistema | File | Classe | Verso Godot |
|---|---|---|---|
| Carriera, gradi, onori | `carriera.js`, `onori.js` | B | regole da convertire, salvataggio in `user://` |
| Stato del fronte | `fronte.js` | B | regola da riscrivere |
| Dati delle missioni | `sim/missioni-dati.js` | B | risorse o JSON |
| Lingue: inglese più 6, 2.255 voci | `lingua/` (55 file), `lingua.js` | A e B i testi, C il meccanismo | esportare in CSV per `TranslationServer` |
| Menu, HUD, hangar, briefing, debriefing, impostazioni | `menu.js` (1.636), `hud.js`, `index.html`, CSS | C, riferimento | scene `Control` nuove |
| Comandi touch, tastiera, mouse, controller | `comandi.js` | B | `InputMap` più controlli touch; si tengono curve e zone morte |
| Sincronizzazione con Tornil | `sincro.js` | C | da rifare con l'accesso per app (sotto) |
| Pulsante «nuovo pilota» | `nuovo-pilota.js` | D | solo per le prove |

Le schermate chieste dalla direttiva esistono tutte tranne la gestione dell'account dentro il gioco.

## Servizi Tornil

In `tornil` esistono account su invito, sessioni, salvataggi, classifiche, traguardi. **Il gioco di oggi usa solo il salvataggio** (`sincro.js:69,75`): la sua classifica è locale, dentro la carriera. Il gioco li usa con il cookie del sito (`sincro.js:58-75`): **in un'app nativa non funziona**. Servono un accesso con token per le app, il rinnovo della sessione, e «Accedi con Apple» se l'app offre altri accessi di terzi `[DA VERIFICARE con le regole App Store del momento]`.

## Difetti verificati

1. `sincro.js:81-85`: dopo un errore 419 la carriera viene rispedita senza controllare che l'account sia ancora lo stesso. Su un dispositivo condiviso può mescolare due carriere (dedotto dal codice, non riprodotto).
2. `SBLOCCA_TUTTO = true` (`carriera.js:39`).
3. 75 frasi su 2.255 hanno due traduzioni italiane diverse; vince l'ultima caricata (`lingua.js:47`).
4. `index.html:312` spiega lo stallo, che nel gioco non c'è; la riga 428 dice trailer di 15 secondi, ma ne dura 36.
5. Manca il testo della licenza OFL per Noto Sans JP, Chakra Petch, Saira Stencil One e IBM Plex Mono; `CREDITS.md:111` cita un file di licenza che non esiste.
