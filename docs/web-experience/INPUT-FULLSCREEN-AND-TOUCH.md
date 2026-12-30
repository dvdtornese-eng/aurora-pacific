# Comandi, schermo intero, tocco e audio

Regole dei comandi del gioco: `docs/godot/g1/interfaccia/01-interfaccia-comandi.md`; prove: `05-prova-web.md`.

| Comando | Supporto | Limiti noti |
|---|---|---|
| Tocco | principale su iPhone e iPad: pochi tasti grandi (FRENO, TURBO, FUOCO), sparo automatico, carrello e atterraggio automatici | `touch-action: none`; doppio tocco, pressione lunga e pizzico annullati |
| Tastiera | completa su computer | **Ctrl non è un comando** (Ctrl+W chiude la scheda); Esc libera il puntatore = pausa |
| Mouse | mira e menu | blocco del puntatore solo dopo un clic; perso con Esc o cambio di scheda |
| Controller | via Gamepad API del browser | Godot li chiama tutti «Standard Gamepad Mapping»: il nome vero lo legge `PaginaWeb` da `navigator.getGamepads()`; nessuna vibrazione da Godot. Controller vero non provato `[DA VERIFICARE]` |
| Schermo intero | Fullscreen API dove esiste (computer, iPad), dal tasto del menu (`auroraPagina.puoSchermoIntero`) | **iPhone: non esiste per le pagine**; la via è «Aggiungi a Home» (`IN_HOME`), suggerita nella nota d'attesa |
| Fuoco del browser | il canvas prende il fuoco all'avvio (`focus_canvas_on_start`) | dopo un clic fuori, il primo tasto può andare perso |

## Audio nel browser
1. Il contesto audio nasce sospeso: si accende al primo gesto (`touchend`, `pointerup`, `click`, `keydown`) e a ogni gesto finché non è acceso.
2. Al ritorno della pagina visibile si riaccende; quando la pagina si nasconde il gioco va in pausa.
3. Safari può rifiutare l'accensione (telefonata, nessuna uscita): la promessa rifiutata viene presa e scritta in console, non è un errore del gioco.
4. Durante il video d'attesa il tasto audio permette di sentire la presentazione.
5. La musica parte dall'avvio appena il browser lo consente.

## Ciclo di vita
| Evento | Cosa succede |
|---|---|
| `visibilitychange` nascosta | il gioco lo sa da `PaginaWeb.ascolta` (Godot nel browser non lo dice da solo) e ferma il volo; misure salvate |
| visibile di nuovo | audio riacceso; il volo non riprende di colpo (dettaglio di ripresa da guardare a occhio `[DA VERIFICARE]`) |
| `pagehide` | grafica liberata (memoria di Safari) |
| grafica persa | messaggio con «Riprova», progressi salvati intatti |
