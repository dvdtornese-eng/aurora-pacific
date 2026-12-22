# La guida: che cosa fare, prima e durante il volo

Chiesta da Davide il 22/12: «gli fai capire bene cosa deve fare prima di partire durante il gioco. Deve essere tutto facilitato e guidato». Una soluzione sola per tutte le missioni, letta dai loro dati: nessuna missione ha righe scritte apposta.

## I pezzi
- `interfaccia/guida/piano.gd` (`PianoVolo`): le tappe di una missione (al massimo quattro) dagli obiettivi principali, dalla partenza e dal segno `casa`. È il vocabolario delle azioni (`PAROLE`, chiavi in `lingue/hud.csv`).
- `interfaccia/guida/scheda_piano.gd`: le tappe numerate sul briefing, sopra VOLA.
- `interfaccia/guida/passo.gd` (`PassoVolo`): il passo di adesso in volo: obiettivo dinamico più nuovo, se no il principale; chi è lontano è «AVVICINATI», chi parte in formazione senza bersaglio «SEGUI IL CAPO».
- `interfaccia/hud/guida.gd`: la riga sotto l'obiettivo, di lato (parola e distanza, la frase della missione per 7 secondi quando cambia, «FATTO!» o «MANCATO»). La radio le sta sotto.

La scuola di volo non la usa: ha i suoi segni (`docs/godot/g1/modi/VOLI-LIBERI.md`).

## Per chi scrive missioni e modi
La guida segue `segna` e il `genere` degli obiettivi: un obiettivo scritto come gli altri (con `testo` e `segna`) si guida da sé. Senza niente da segnare la riga dice «SEGUI IL CAPO» o «ASCOLTA LA RADIO».

## Prove
`prove/interfaccia/prova_guida.gd`: le 80 missioni hanno un piano e un passo in volo; la riga e le tappe stanno in tutte le lingue.
