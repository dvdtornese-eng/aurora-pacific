# Esperienza del gioco nel browser

Indirizzo: `/apps/aurora-pacific-3d/gioco/` su tornil.it, dietro l'accesso del sito. Codice della pagina: `godot/strumenti/web/pagina.{html,css,js}`; ponte col gioco: `godot/servizi/pagina_web.gd` ↔ `window.auroraPagina`. Come si lavora: skill `web-game-experience`.

## Il percorso, passo per passo
| # | Momento | Oggi (verificato nel codice) | Obiettivo da prodotto |
|---|---|---|---|
| 1 | Si apre la pagina | fondo `#0A1216`, icona, titolo AURORA PACIFIC | identico, con i caratteri e l'oro del gioco (oggi `system-ui` e `#d9a441`) |
| 2 | Si capisce che gioco è | video di presentazione (versione in piedi e di lato) mentre scarica | il video mostra il gioco vero di oggi; foto ferma finché il video non parte |
| 3 | Si capisce come iniziare | il gioco parte da solo a scaricamento finito; tasto audio sul video | un solo invito chiaro quando serve un tocco (audio, schermo intero) |
| 4 | Si scarica | pezzi da 1,5 MB, Cache API, solo i tratti cambiati dopo un aggiornamento | uguale |
| 5 | Si vede quanto manca | barra vera sui byte + preparazione; nota con la fase; su iPhone fuori da Home il consiglio «Aggiungi a Home» | uguale; mai percentuali inventate |
| 6 | Il gioco si accende | menu a carte con hangar 3D; il volo scende mentre si guarda il menu | passaggio pagina → menu senza stacco nero |
| 7 | Si gioca | tocco, tastiera, mouse, controller | — |
| 8 | Schermo intero | dove il browser lo permette (non su iPhone: lì «Aggiungi a Home») | tasto nel menu solo dove funziona (`puoSchermoIntero`) |
| 9 | Pausa e ripresa | Esc o tasto pausa; cambio di app = pausa, audio ripreso al ritorno | uguale |
| 10 | Errori | rete persa, sessione scaduta («Entra»), grafica persa, versione vecchia, caduta: messaggio in 7 lingue e un tasto d'azione | uguale, con lo stesso stile della pagina |

## Principi
- La pagina è parte del gioco: stessi colori (`INCHIOSTRO`, `AMBRA`), stessi caratteri, stesso tono delle parole (italiano semplice, tradotto).
- Nessun testo tecnico a chi gioca; i dettagli per chi ripara vanno nel diario delle cadute (localStorage) e nella schermata «Misure» (`?misura=1`).
- Un solo tasto d'azione evidente per schermata.

## Fuori portata
App native, negozi, account a pagamento. Il sito (accesso, account, salvataggi online) è di tornil: qui solo il guscio del gioco.

Documenti collegati: `WEB-SHELL-SPECIFICATION.md`, `CANVAS-AND-RESOLUTION.md`, `LOADING-AND-BOOT-FLOW.md`, `INPUT-FULLSCREEN-AND-TOUCH.md`, `BROWSER-COMPATIBILITY.md`, `WEB-PERFORMANCE-CHECKLIST.md`.
