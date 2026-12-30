# Ambiente: regole di produzione

Approfondimenti di area: `docs/godot/g1/mondo/ART-MONDO.md`, `PROGETTO-TECNICO.md`, `MIDWAY.md`. Qui ciò che deve restare uguale in ogni mappa.

## Mare
- Due onde: lunga d'oceano e corta del vento; schiuma sulle creste solo con vento; scintillio del sole a chiazze, mai a strisce regolari.
- Colore dalla profondità vera del fondale (`oceano/barriera.gd`): blu profondo al largo, turchese sotto i 15 m, onde che rompono sul reef.
- Scie delle navi lunghe e persistenti; colonne d'acqua alte e sottili per i proiettili, larghe per le bombe.
- **Mai** una superficie blu piatta o una texture che si ripete a vista: da 3.000 m non si devono vedere quadretti.

## Isole
- Due famiglie: atolli bassi (reef, laguna, palme) e isole alte vulcaniche (creste, giungla fitta, roccia scura).
- Sempre un segno dell'uomo dove c'è una base: pista, molo, baracche, fumo.
- Vietato: rocce sospese, isolette di sola roccia a blocchi, prato verde uniforme, radure a macchie piatte, righe dritte sul terreno.
- Bordo d'acqua: sabbia bagnata e schiuma, mai un taglio netto fra terra e mare.

## Vegetazione
Irregolare, a chiazze di tre verdi scuri; alberi alti sul profilo delle creste (la sagoma dell'isola deve essere frastagliata). Densità che scende con la distanza senza salti (`piante_raggio`, `piante_densita` nei profili).

## Nuvole
- Cumuli tropicali con base piatta e cima illuminata; ombre sul mare.
- **Al largo, sullo sfondo**, a dare profondità e scala; vicine alla camera solo nelle missioni dove servono da nascondiglio.
- Browser: sagome a carte (`nuvole/sagome/`), mai bordi di quadrato visibili, mai aloni sfocati vicino alla camera. Forward+: volume.

## Strati atmosferici
Ogni inquadratura di volo deve avere almeno tre piani leggibili: primo (proprio aereo, nemico), medio (isola, flotta, nuvole basse), lontano (isole azzurrate, fila di nuvole all'orizzonte). Se mancano, la scena è piatta anche se ogni oggetto è bello.

## Oggetti di scena e lontano
Navi, edifici e cannoni oltre 3.800 m arrivano come sagome (`Pacchetti.LONTANI`): la sagoma deve avere lo stesso tono del modello sotto la stessa aria, così il passaggio non si vede.

## Passaggi fra ambienti
Entrare in una nuvola: visibilità giù, gocce, luce grigia. Cambi di tempo graduali. Passare dal mare aperto all'isola non deve mai far «saltare» colore o dettaglio.

## Controllo
Foto dalle sei tappe del giro (partenza, duello, aeroporto, flotta, mare + menu) a confronto con `VISUAL-QUALITY-CHECKLIST.md`.
