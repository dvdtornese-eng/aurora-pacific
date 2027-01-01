# Identità dell'interfaccia

Codice: `godot/interfaccia/` (tema in `tema/tema_ui.gd`, font in `tema/font/`, HUD in `hud/`). Regole d'uso: `docs/godot/g1/interfaccia/01-interfaccia-comandi.md`, `06-menu.md`. Skill: `ui-ux-pro-max`, `design-taste-frontend`, `hud-system`.

## Un linguaggio solo: «strumento d'epoca, vetro scuro»
Oggi convivono tre linguaggi (carte color carta con macchina da scrivere, quadranti d'ottone, tasti scuri) più il corsivo pieno del menu (vedi `AUDIT-BASE.md`). La direzione:
- **Menu, hangar, briefing, debriefing**: il linguaggio del menu attuale (carte, titoli Barlow Condensed corsivo pieno, tasto oro): è quello più «da prodotto».
- **In volo**: vetro scuro velato (`INCHIOSTRO` al 60-75%), linee sottili, testo bianco caldo; ottone solo nei quadranti; la carta chiara non sta sopra la scena (dal 30/12 obiettivo e radio in volo sono vetro scuro; carta e Courier restano nel taccuino a gioco fermo e nella pausa).

## Caratteri (in locale, mai da rete)
| Uso | Carattere | Note |
|---|---|---|
| Titoli, tasti grandi | Barlow Condensed 800-900 corsivo | maiuscolo |
| Testo e etichette | Barlow Semi Condensed 600, Barlow Condensed 500-600 | minimo 12 pt a schermo telefono |
| Numeri degli strumenti | Stardos Stencil 700 | solo numeri brevi |
| Documenti d'epoca (briefing, dispacci) | Courier Prime | **mai in volo** |
| Giapponese | Noto Sans JP 400/700 | — |
| Simboli | sottoinsieme Inter | — |

## Gerarchia dell'HUD
1. Segni dei mezzi (rombo rosso nemico, quadrato blu amico; sottili, trasparenti, misura fissa) e mirino.
2. Avvisi (PULL UP: solo avviso, rosso).
3. Tasti d'azione (telefono: pochi, grandi; FUOCO acceso in oro).
4. Mappa a cerchio e tre quadranti.
5. Obiettivo corrente e radio (piccola, di lato, mai al centro).
Nessun cartello sopra la scena; barre della salute **molto sottili** su tutti i mezzi.

## Icone e tasti
Icone a linea di spessore uniforme, angoli coerenti; tasti con bersaglio di tocco ≥ 44 pt; stato premuto visibile; tasto spento = neutro, non nascosto.

## Indicatori
Rosso solo per nemico e pericolo, blu per amico, oro per l'azione e le lancette. Mai verde o giallo nei segni. Modo per daltonici già nel tema (`NEMICO_DALTONICI`, `AMICO_DALTONICI`).

## Movimento
Comparse 0,15-0,25 s, uscite più brevi; niente rimbalzi; gli avvisi pulsano, il resto no. Transizioni fra schermate coerenti con la pagina web (`docs/web-experience/WEB-SHELL-SPECIFICATION.md`).

## Telefono
Margini sicuri (tacca e barra in basso) su ogni lato; di lato è il modo principale, in piedi deve restare usabile (testi e radio a capo). Pollici: tasti in basso a destra e sinistra, nulla d'importante al centro basso. Iconografia uguale su iPad e computer, solo più spazio.
