# Studio delle missioni (il «laboratorio»)

La carta per creare e cambiare missioni e scenari senza scrivere codice (richieste di Davide del 23/12). Non fa parte del gioco e non
viene pubblicato. Che cosa si può già cambiare, che cosa manca e come una missione arriverà online: `docs/godot/STUDIO.md`.

```bash
node laboratorio/lab.mjs apri                     # la pagina su http://127.0.0.1:8765/
node laboratorio/lab.mjs controlla tutti          # navi a terra, edifici in mare, nomi e modelli che non esistono
node laboratorio/lab.mjs controlla bozze/x.json   # anche il controllo del gioco e la prova automatica
node laboratorio/lab.mjs forze modi/midway.json   # chi c'è, e in quanti minuti arriva ogni ondata
node laboratorio/lab.mjs foto modi/midway.json carta.png [--zona=x,z,raggio]
node laboratorio/prova.mjs [--pagina]             # le prove (--pagina: la pagina nel browser vero)
```

## Come si lavora

- Si apre una missione o uno scenario del gioco: **non si scrive mai sopra**. «Salva come copia» (o «Copia») crea una bozza in
  `laboratorio/bozze/`, e da lì in poi si cambia quella.
- **Nuova**: una missione (o una partita singola) da zero. Si scelgono la mappa, il tuo aereo, **che cosa c'è da fare** (abbattere,
  scortare i bombardieri, difendere una nave o l'aeroporto, affondare, colpire a terra, atterrare, appontare), i nemici, quanti e
  quanto bravi, i compagni, l'ora, il tempo e il nome; si vedono solo gli obiettivi possibili su quella mappa con quell'aereo. Poi
  la si cambia come le altre. Campagna, capitolo e numero la mettono in ordine nel menu.
- **Campagne**: le tue missioni in ordine, campagna per campagna (su, giù, togli, aggiungi, rinomina, «Salva l'ordine»).
  «Pubblica» e «Ritira» passano da `regia/missioni/` in questa repo, con una conferma su GitHub (`node laboratorio/prova-campagne.mjs`).
- **Col dito** (telefono): un oggetto si sposta solo dopo averlo toccato; trascinando altrove si gira la carta, con due dita si
  stringe e si sposta.
- **Sul telefono diritto** il pannello sotto la carta si allarga col tasto in cima (e da solo quando si scrive).
- **Area di volo**: mettendo qualcosa poco più in là del cerchio tratteggiato l'area si allarga (fino a 26 km dal centro).
- **Barra degli strumenti**: nave, aeroporto, edificio, contraerea, caccia, bombardieri, partenza, punto, gomma (negli scenari di
  battaglia anche flotta e mezzi a terra). Per i bombardieri si toccano sulla carta da dove partono e che cosa colpiscono.
- **La missione** (a destra, senza niente di scelto): titolo, ora, tempo, foschia, vento, bravura e numero dei nemici, quanti ti
  attaccano insieme, benzina, contraerea, mappa.
- **Gli obiettivi** (`obiettivi.mjs`): il primo c'è sempre, fino a cinque in più. Di ognuno: che cosa (abbattere, affondare,
  distruggere, difendere, arrivare, resistere, posarsi), chi o dove, quanti, le parole, se serve per vincere. «Tutti i nemici»
  comprende anche quelli messi dopo.
- **Sposta tutto** (nella barra): un tocco e tutta la partita ricomincia da lì, con le stesse distanze. Chi vola resta sopra i monti.
- **La radio** (in fondo a «La missione»): «Aggiungi una frase» (chi parla, al massimo 16 parole, quando: dopo un po' di secondi,
  quando cadono nemici, quando ti avvicini a qualcosa, quando un obiettivo è deciso). Si riscrivono anche le frasi del gioco. Le
  frasi tue o riscritte si leggono soltanto: la voce registrata diceva altro.
- **Il filmato d'apertura**: nessuno, quello della missione di partenza, o fino a quattro riprese scelte (di chi, da dove, quanti
  secondi). Finisce sempre sul tuo aereo e passa ai comandi.
- **Prova** (e ogni salvataggio di una missione): il controllo del gioco, lo stesso delle 80 missioni, e la prova automatica con i
  piloti di prova. Errori = il gioco non la saprebbe leggere. Avvisi = come va a finire (per esempio «un giocatore medio perde»).

## La battaglia aperta di Midway

Si apre «scenario midway», si cambia (flotte, edifici, contraerea, ronde, ondate) e si salva come copia. «Gioca» fa partire la
battaglia aperta del gioco con quello schieramento; «Pubblica» la mette fra le tue missioni. La battaglia aperta di tutti resta
quella di `godot/dati/modi/midway.json`. Non c'è la prova automatica: con un errore dei controlli non si gioca né si pubblica.

## Su tornil.it

`/apps/aurora-pacific-3d/studio/`, solo per l'amministratore. La costruisce `online/pubblica.mjs` e la carica
`.github/workflows/studio-pubblica.yml`: è la stessa pagina, con `online/fonte.mjs` al posto di `fonte.mjs`. I dati del gioco
stanno dentro la pagina, il controllo delle missioni gira nel browser (`online/controlla.mjs` verifica che dica le stesse cose),
le bozze le tiene il sito (repository `tornil`, azioni `studio.*`). «Gioca» apre il gioco con la bozza,
senza salvare progressi. Ci si arriva anche dal menu del gioco (tasto con la matita, solo se il sito apre lo studio), e
«‹ Gioco» torna indietro. Lo stesso tasto del menu elenca le missioni pubblicate (`godot/interfaccia/conto/studio.gd`) e le fa
volare. `online/prova-pagina.mjs` la prova in Chromium e WebKit con un sito finto, prima di pubblicarla.

## Cose da sapere

- Salvare cambia solo le righe toccate: il resto del file resta com'era scritto.
- Ciò che la barra aggiunge a una missione rispetta le regole del formato (formato, nomi dei posti, aerei divisi fra i bersagli,
  batterie che si accendono): lo controllano le prove su tutte le missioni.
- In una missione si mette solo dentro l'area di volo.
- Le ondate di uno scenario non hanno un posto sulla carta: si scelgono dall'elenco. I loro minuti sono una stima a volo dritto.
- I file: `strumenti.mjs` (la barra), `regole.mjs` (le impostazioni della missione), `gioco.mjs` (il controllo del gioco),
  `modello.mjs` (che cosa c'è sulla carta), `nuova.mjs` (la missione da zero), `disegno.mjs`, `app.mjs` (la pagina),
  `json.mjs` (riscrivere senza rovinare).
