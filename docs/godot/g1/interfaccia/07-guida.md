# La guida: che cosa fare, prima e durante il volo

Chiesta da Davide il 22/12: «gli fai capire bene cosa deve fare prima di partire durante il gioco. Deve essere tutto facilitato e guidato». Una soluzione sola per tutte le missioni, letta dai loro dati: nessuna missione ha righe scritte apposta.

## I pezzi
- `interfaccia/guida/piano.gd` (`PianoVolo`): le tappe di una missione (al massimo quattro) dagli obiettivi principali, dalla partenza e dal segno `casa`. È il vocabolario delle azioni (`PAROLE`, chiavi in `lingue/hud.csv`).
- `interfaccia/guida/taccuino.gd` (`Taccuino`): la pagina del taccuino (Davide, 23/12): caselle degli obiettivi, condizioni delle stelle che non li ripetono, tappe del piano. Si spunta dallo stato vero degli obiettivi (0 aperto, 1 riuscito, -1 fallito).
- `interfaccia/guida/foglio_missione.gd` (`FoglioMissione`): il taccuino sopra il volo, col gioco fermo e l'HUD nascosto. Alla partenza di ogni missione (tocco, o da sé dopo 6 s); si riapre toccando il riquadro in alto o la riga di guida, o col tasto O. Sta anche accanto ai tasti della pausa e in cima al foglio «Dettagli» del rapporto. Non c'è nei voli liberi né a scuola. Su tablet e computer la pagina è ingrandita di 1,3.
- `interfaccia/guida/passo.gd` (`PassoVolo`): il passo di adesso in volo: obiettivo dinamico più nuovo, se no il principale; chi è lontano è «AVVICINATI», chi parte in formazione senza bersaglio «SEGUI IL CAPO».
- `interfaccia/hud/guida.gd`: la riga sotto l'obiettivo, di lato (parola e distanza, «FATTO!» o «MANCATO»). Un obiettivo che arriva in volo compare sotto come un appunto con la casella vuota per 7 secondi; quando si decide, l'appunto si spunta. Quelli già letti sul taccuino non si ripetono. La radio le sta sotto.

La scuola di volo non la usa: ha i suoi segni (`docs/godot/g1/modi/VOLI-LIBERI.md`).

## Per chi scrive missioni e modi
La guida segue `segna` e il `genere` degli obiettivi: un obiettivo scritto come gli altri (con `testo` e `segna`) si guida da sé e compare sul taccuino. Il taccuino legge `obiettivi[].testo`, `stelle[].testo`, `<id>.titolo` e `<id>.luogo` fra i testi di campagna: senza testo la riga non c'è. Senza niente da segnare la riga dice «SEGUI IL CAPO» o «ASCOLTA LA RADIO».

## Prove
`prove/interfaccia/prova_guida.gd`: le 80 missioni hanno un piano, un passo in volo e il loro taccuino, che sta sul telefono nelle 7 lingue; in volo si apre, si chiude, si riapre e sta in pausa. `prova_menu_schermate.gd` lo cerca nel foglio del rapporto.
