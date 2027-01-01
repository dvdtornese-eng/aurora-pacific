# Scena campione (vertical slice) — proposta da approvare

Prima di toccare il resto del gioco si porta **una** scena al livello della direzione artistica. Il rifacimento visivo si allarga solo dopo il sì di chi dirige, dato giocando.

## La scena
**Battaglia aperta a Midway, mezzogiorno, sereno con cumuli sparsi**: il banco di prova già fissato per ogni modifica. Sequenza di 90 secondi che passa per le sei tappe dei giri automatici:
1. menu e pagina d'attesa → 2. partenza in volo fra Midway e l'isola nemica → 3. duello con un caccia → 4. passaggio basso sull'aeroporto → 5. arrivo sulla flotta sotto la contraerea → 6. colpi e colonne d'acqua.

Mette alla prova: aereo del giocatore, mare, cielo, nuvole, luce, materiali, camera, effetti, HUD, pagina web. **Giocabilità, motore e numeri non cambiano.**

## Migliorie proposte (in ordine, una consegna per voce)
| # | Cosa | Pilastro | Area / agente | Perché (da `AUDIT-BASE.md`) |
|---|---|---|---|---|
| 1 | Aria a strati: orizzonte azzurro-caldo che non diventa latte, saturazione che cala con la distanza, dithering contro le fasce del cielo | D | mondo (Atlante) | cielo e aria piatti nel browser |
| 2 | Cumuli al largo con base piatta e cima illuminata, fila all'orizzonte più profonda, ombre sul mare; nessuna nuvola vicina alla camera | A, D | mondo | nuvole solo come striscia bassa |
| 3 | Aereo del giocatore: riflesso largo e morbido del cielo sulla vernice opaca, bordo che si stacca dal mare, nitidezza misurata (MSAA 2x/4x) | B | modelli + mondo | aereo da dietro scuro e sgranato |
| 4 | HUD in volo in un linguaggio solo: carte degli obiettivi da carta/Courier a vetro scuro/Barlow, quadranti invariati | E | interfaccia (agente campagna) | tre linguaggi diversi |
| 5 | Esplosioni e flak con scala in metri e quattro tempi uniformi | C | effetti | scoppi di misura diversa |
| 6 | Pagina d'attesa con carattere e oro del menu, dissolvenza verso il menu | E | strumenti / interfaccia | pagina diversa dal gioco |

Facoltativa, solo se la misura lo consente: SSAO semplificato di Compatibility sui mezzi.

## Prove
- Foto prima (già prese: giri del 30/12, file del progetto `aurora-pacifico/grafica-3012/`) e dopo, stesse sei tappe, Safari Mac + WebKit iPhone e iPad di lato, più iPhone in piedi.
- Misura nel momento pieno della Battaglia aperta, profilo `web`, prima/dopo (`docs/rendering/VISUAL-PROFILING-PROCEDURE.md`).
- `godot/strumenti/prova.sh` delle aree toccate; giri senza rossi.

## Criteri di accettazione (misurabili)
1. Lista `VISUAL-QUALITY-CHECKLIST.md`: A, B, C tutti «sì» nelle sei tappe.
2. Nelle foto, l'orizzonte e il cielo fino a 10° sopra non hanno pixel più chiari del bordo delle nuvole al sole.
3. Isole a 6 km: più azzurre e meno contrastate di quelle a 1 km, mai bianche.
4. Nessuna fascia visibile nel cielo sulle foto iPhone ingrandite al 200%.
5. Un solo linguaggio nell'HUD in volo: nessun testo su carta chiara sopra la scena.
6. Costo: fotogramma medio nel momento pieno del profilo `web` peggiorato al massimo di 1 ms; p99 su iPhone entro 33 ms (30 fps fissi); peso e memoria nei tetti.
7. Giudizio di chi dirige, da iPhone vero: «ci siamo».

## Dopo il sì
Le stesse regole passano, una alla volta, a campagna, missioni e altre mappe, sempre con foto prima/dopo.
