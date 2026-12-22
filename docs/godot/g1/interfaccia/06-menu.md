# Il menu (rifatto il 22/12)

Richiesta di Davide: un menu «wow», semplice come Call of Duty Mobile. Le regole che lo tengono così:

- **Una scena sola, sempre viva.** L'hangar all'alba sta dietro a ogni schermata; aprire una voce sposta la camera (`HangarScena.PRESE`:
  una riga per ripresa: giro, altezza, quanto stringe, che cosa guarda), non cambia scena.
- **Pochi comandi.** Prima schermata: Campagna, Battaglie, Hangar e VOLA sotto il pollice; pilota e opzioni sono due tondi in alto.
  Il conto sta nel libretto del pilota. Una voce nuova va dentro una di queste, non accanto.
- **Battaglie = figure.** Una carta per volo (`ui/battaglie.gd`, `ui/carta_volo.gd`). Un volo nuovo: `SceltaVolo.MODALITA`, nome e riga in
  `lingue/menu.csv`, figura 400x560 in `ui/carte/<modo>.webp` (fotogrammi del gioco), altezza da tenere in `CartaVolo.FUOCO`.
  `scuola` è già pronta e compare da sola quando `Modi.ha(&"scuola")`.
- **VOLA mette in moto**: 0,95 s (`MenuPrincipale.AVVIAMENTO`) fra il tocco e la richiesta; con i movimenti ridotti si parte subito.
- **Caratteri**: `TemaUI.titoli()` (stencil) solo per titolo e VOLA; voci e righe con `TemaUI.voci()` e `TemaUI.note()` (Barlow Condensed).

Che cosa costa poco e perché
- Cielo: `sala/alba.webp`, 53 KB, cotto dal cielo del gioco. Si rifà con `strumenti/interfaccia/alba/` (comandi in testa ai file).
- Riflesso: `specchio.gd` ridisegna solo l'aereo, a 0,42 della misura; il portone nel pavimento è calcolato, non disegnato due volte.
- Sul profilo leggero, dopo 5 s senza tocchi 30 immagini al secondo, dopo 45 s la scena si ferma (`CALMA`, `RIPOSO`).

Guardarlo: `strumenti/interfaccia/foto_menu.tscn` (casi `casa,volo,hangar,pilota,impostazioni,via`). Prove: `prove/interfaccia/prova_menu*.gd`,
le mosse in `prova_menu_mosse.gd`.
