# Caricamento e avvio

## Sequenza
1. **Pagina** (HTML, CSS, script con impronta nel nome) — pochi kB.
2. **Motore** (wasm ridotto) e **partenza** (menu e hangar): tetto 21 MB da scaricare.
3. **Preparazione** del motore (compilazione, montaggio dei pacchetti).
4. **Menu**: mentre lo si guarda scende il volo (`Pacchetti.anticipa`), in sei pezzi.
5. **Missione scelta**: mappa, mezzi, voci della missione (`Pacchetti.prendi`).

## Avanzamento vero
La barra unisce byte scaricati (quota `PARTE_SCARICO` quando c'è il video) e passi di preparazione; la nota dice la fase. Nessuna percentuale inventata, nessuna barra a tempo.

## Errori e riprova
| Caso | Cosa vede chi gioca |
|---|---|
| Rete ferma 20 s | messaggio e «Riprova» (prima restava appesa per sempre) |
| Sessione del sito scaduta | «Entra» porta all'accesso |
| Versione superata durante lo scaricamento | ricarica da sola una volta |
| Grafica persa (il telefono la chiude) | messaggio, i progressi salvati restano, «Riprova» |
| Caduta del gioco | diario in localStorage, messaggio e «Riprova» |
| Brotli rifiutato | si ripiega da solo sui file gzip |

## Passaggi
Attesa → menu: oggi il canvas compare quando il gioco è pronto; obiettivo dissolvenza senza nero (vedi `WEB-SHELL-SPECIFICATION.md`). Menu → volo: schermata d'attesa del gioco (`interfaccia/attesa/`) con lo stesso linguaggio.

## Prestazioni dell'avvio
Si scrivono in ogni consegna che le tocca: tempo al menu, MB al menu (giro con poca rete: tetto 62 MB, ~45 il 29/12), memoria aperta. Due esportazioni uguali devono dare file identici, altrimenti ogni aggiornamento riscarica tutto.
