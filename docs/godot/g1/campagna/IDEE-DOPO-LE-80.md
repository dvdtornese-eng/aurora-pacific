# Idee per dopo le 80 missioni

Missioni non previste nella campagna di oggi. Si scrivono solo se lo decide Davide.

## op7-s3 · Fotografie di Truk (4 febbraio 1944, PB4Y Liberator)

Era op7-s1 fino al 22/12/2026, poi sostituita da «La foto di Kwajalein» perché il Liberator non aveva un modello. Ora il modello c'è
(tipo `pb4y`). Rimandata lo stesso giorno: sarebbe l'81ª missione e la terza di fotografie.

- **Gesto:** alti e soli, le navi si vedono solo nei varchi fra le nuvole. Si tengono le ali livellate qualche secondo mentre le macchine
  scattano, poi si decide se fare un altro passaggio mentre salgono i caccia. Diverso da op5-s2 (dritti sulle piste) e da op7-s1 (dal fianco).
- **Fatti con fonte:**
  - due PB4Y-1 della VMD-254 volarono su Truk a circa 23.000 piedi [Pacific Wrecks, 4 febbraio 1944](https://img.pacificwrecks.com/date/1944/02/04.html);
  - erano partiti da Bougainville; le nuvole resero incompleta la copertura, ma si videro una corazzata, portaerei e incrociatori
    [NHHC H-026-3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html);
  - ci fu contraerea, e tre intercettori salirono verso uno dei due (Pacific Wrecks);
  - i giapponesi capirono di essere stati visti e la flotta lasciò Truk (NHHC H-026-3 e
    [Naval History, gennaio 2014](https://www.usni.org/magazines/naval-history-magazine/2014/january/two-birds-one-hailstone)).
- **Inventato:** il giocatore sarebbe un terzo aereo, mai esistito; i varchi, i punti di scatto e lo scontro con i caccia.
- **Già provato:** la mappa `truk` vista da 4.300 m con `livello` 1,1: la laguna e le isole si vedono nei varchi, quindi l'idea regge anche con
  le nuvole basse del gioco. Non provato: come vola il `pb4y` a quella quota, i caccia in salita, il telefono in piedi.
- **Che cosa cambiare:** in `controlla-campagna.mjs` la regola «80 missioni» e l'elenco `RUOLI`; nella schermata della campagna
  (`interfaccia/campagna/campagna.gd`) le tessere stanno in due colonne da quattro, e una nona finirebbe in una terza colonna.
