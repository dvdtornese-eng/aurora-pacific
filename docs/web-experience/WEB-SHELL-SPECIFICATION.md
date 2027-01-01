# Il guscio della pagina

## Struttura (in `pagina.html`)
`<canvas id="canvas">` a tutta pagina; sopra, `#attesa` (video `#presentazione`, icona, titolo, `#pista`/`#barra`, `#nota`, tasti `#riprova` e `#audio`), poi `#invito` e `#soccorso` per i messaggi in basso. Niente framework, niente CDN, CSP senza `eval`.

## Disposizione
| Elemento | Regola |
|---|---|
| Pagina | `position: fixed; inset: 0`, nessuno scorrimento, `overscroll-behavior: none`, `touch-action: none`, niente selezione di testo |
| Fondo | `#0A1216` (stesso dell'interfaccia del gioco e del `theme-color`) |
| Marchio | icona 112 px e titolo in maiuscolo spaziato; obiettivo: Barlow Condensed come il menu, in locale |
| Barra | sottile (5 px), oro dell'azione; il riempimento segue i byte veri |
| Testi | massimo 38 caratteri per riga, a capo voluto; colore secondario `#A9B7B8` |
| Tasti | ≥ 48 px di altezza, oro su scuro, un solo tasto per volta |
| Margini sicuri | ogni bordo usa `env(safe-area-inset-*)` (tacca, isola dinamica, barra in basso) |

## Stati
attesa con video → attesa senza video (prima del video o se non parte) → guasto (nota in caldo `#FFD9A0` + tasto) → gioco. Ogni stato ha la sua frase in tutte le lingue (`VOCI` in `pagina.js`).

## In piedi e di lato
- Video diverso per orientamento (`orizzontale.mp4`, `verticale.mp4`, versioni HEVC), scelto da `matchMedia('(orientation: portrait)')`.
- Il gioco si gioca di lato; in piedi il menu e i testi devono restare usabili.

## Coerenza col gioco (da fare)
1. Carattere Barlow nella pagina (file già in `interfaccia/tema/font/`, da servire accanto alla pagina) al posto di `system-ui`.
2. Oro della pagina = `AMBRA` del gioco (`#FFB53D`) o viceversa, una sola tinta.
3. Passaggio attesa → menu in dissolvenza, senza il nero del canvas vuoto.
Ogni punto si verifica con foto della pagina nei tre formati (oggi i giri non la fotografano).
