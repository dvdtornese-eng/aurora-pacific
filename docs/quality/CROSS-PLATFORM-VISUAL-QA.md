# Controllo visivo su più piattaforme

## Formati obbligatori
| Formato | Come si prova oggi | Chi lo conferma davvero |
|---|---|---|
| iPhone di lato 844×390, tocco | giro WebKit su GitHub; `prova-browser.mjs --formati iphone-lato` | chi gioca, da un iPhone vero |
| iPhone in piedi 390×844 | `--formati iphone` | idem |
| iPad 1180×820 e 820×1180, tocco | giro WebKit; `--formati ipad-lato,ipad` | iPad vero (non provato) |
| Mac / computer, Safari | giro «Browser safari mac» (runner macOS vero) | — |
| Computer, Chromium | prove locali | — |
| Android | nessuna prova | `[DA VERIFICARE]` |

## Le sei inquadrature fisse
menu · partenza · duello · bassa sull'aeroporto · flotta · colpi in mare (giro di `godot/avvio/controllo_vista.gd`, `prova-browser.mjs --tappe giro`). Per la pagina web si aggiungono: attesa con video, guasto.

## Rossi automatici già esistenti
cielo nero · carrelli fuori in volo · navi troppo vicine al via · errori di console · programmi vuoti che disegnano. Non si spengono: si correggono.

## Che cosa si confronta fra piattaforme
- Stessa identità: colori, luce, sagome uguali (la qualità può scendere, l'aspetto no).
- Testi e tasti dentro i margini sicuri in ogni formato.
- Nessun elemento che compare su una piattaforma e non sull'altra senza motivo scritto (es. nuvole a volume solo su Forward+).

## Onestà
Un emulatore WebKit non è un iPhone. Ogni rapporto scrive «iPhone vero: non provato» finché non arriva la prova di chi gioca.
