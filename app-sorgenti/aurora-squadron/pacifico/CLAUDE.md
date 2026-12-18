# Aurora Squadron: Pacific 1942 — guida corta per chi lavora al gioco

Leggi **solo questo** all'inizio; gli altri documenti si aprono se servono (sono grandi: cerca con grep, non leggerli per intero).

## Comandi (dalla radice del repo)
- `npm ci` una volta; `npm run dev` per provare; `npm run build` = controlli + prova-regressioni + compilazione (esce in `dist/`).
- Simulazione: `node app-sorgenti/aurora-squadron/pacifico/prova.mjs` (determinismo) e `strumenti/prova-*.mjs` senza `-browser` (secondi).
- Prove nel browser (`prova-*-browser.mjs`): servono la build e Playwright (trovato da `strumenti/comune.mjs`: `$PLAYWRIGHT`, il pacchetto del repo, o `/opt/node-tools` nel cloud), UNA alla volta, lente (SwiftShader); metti `?intro=0&test=1` nell'URL. Elenco: `strumenti/INDICE.md`.

## Agenti fissi e proprietà dei file (17/12) — LEGGI
Otto agenti fissi in `.claude/agents/` (Icaro volo, Marte combattimento, Atlante mondo 3D, Vulcano effetti e animazioni, Eco audio, Menu interfaccia e campagna, Officina build, Guardia rilascio). Ognuno lavora SOLO nei suoi file (`PROPRIETA.json`, `ARCHITETTURA.md`); le regole comuni sono in `.claude/REGOLE-AGENTI.md`. `npm run build` ferma la pubblicazione se un file di `src/` non ha proprietario, se la prova-regressioni fallisce o se la build non è identica quando il repo è spostato in un'altra cartella (`controlla-portabilita.mjs`). Percorsi degli strumenti: `strumenti/comune.mjs`, mai percorsi assoluti.

## Decisioni e richieste di Davide (da non perdere, anche per ripartire da zero)
- Lavoro da studio professionale, niente pezze: ogni difetto corretto lascia un controllo automatico (prova-regressioni). Non fermarsi a metà: implementato → provato → verificato → pubblicato. Davide autorizza a pubblicare su main (repo pubblico, Actions gratis) senza chiedere.
- Gli aerei e il mare PIACCIONO: non peggiorarli. Da migliorare molto (17/12): terreno e isole (anche sullo sfondo), montagne, navi e texture delle navi, texture e aspetto dei piloti. Navi e portaerei SOLO del 1942 (alcune portaerei erano moderne: ponte angolato). Proporzioni stabili di aerei e vegetazione: niente erba più alta di alberi o aerei, mai erba su portaerei, navi, piste.
- Effetti (esplosioni, fumo dai rottami, spruzzi): oggi «cubetti di un solo colore»; devono essere particelle vere e a strati. Trailer: animazioni degli aerei da rifare (sembrano immobili); il pilota non muove né alza le mani, solo gira un po' la testa e muove la bocca; niente bombe né missili sotto gli aerei nel trailer e nel menu: i carichi solo nelle missioni che li richiedono.
- Scie dalle ali: solo con manovre che le giustificano (giocatore e nemici), mai sempre.
- Gregari: sempre un po' più avanti del giocatore e visibili; devono eseguire gli ordini e mostrarlo (frecce/indicatori). Indicatori e frecce a schermo proiettati in profondità davanti all'aereo, mai in primo piano a coprirlo. Addestramento breve (1-2 minuti).
- Rifornimento e munizioni cambiano con la difficoltà. Navi che si attraversano: vietato, con controllo automatico. Audio: molto da migliorare (modellare, campionare, mixare). La giocabilità si rifinisce DOPO aver stabilizzato la grafica.
- Mondo 3D (17/12, regole 110): portaerei americana = scafo anni '40 specchiato (niente supercarrier moderni, mai F-35); erba max 1,3 m × 2 m e solo a terra, mai su navi o in mare (`senzaNave`); scena bianca = nebbia «latte», foschia e alone del sole ridotti, mai oltre il bianco. Controlli: `strumenti/prova-mondo3d.mjs` (nella build) e `foto-mondo-browser.mjs SOLO=contrasto`. Bruciato a terra: chiazze nere dopo ogni scoppio sulla terra (`bruciatoAScoppio` in segni-guerra.js, max 60, chiamato da `lampi` in scena.js); bosco = chiome nello shader del suolo (terra.js). Navi: pittura «kure» e usura in `grafica/pittura-navi.js` + `luce.usura` in flotta.js. Qualità media si prova nel cloud con finestra piccola: `QUAL=media LARGO=640 ALTO=360 SOLO=contrasto` (a 1280×720 non finisce); il bianco di Davide NON si riproduce dal sole basso: [DA VERIFICARE] sul Mac, forse dentro una nuvola.
- Proporzioni aerei (17/12, Atlante): ogni aereo ha le misure vere (apertura, lunghezza, altezza, elica) in `strumenti/controlla-forma.mjs`, che ferma la build se un modello se ne allontana (apertura ±3%, lunghezza ±5%, elica ±8%, battaglia ±8%). Se un modello di Meshy è sbagliato si usa `forma: {x, z}` nella scheda (`src/forma-aerei.js`) e `strumenti/forma-aereo.mjs` riscrive il .glb; per i nemici `LUNGO_BATTAGLIA`. SBD, Zero e TBF corretti; eliche ridotte al vero. Camera da dietro: `prova-aerei-dietro-browser.mjs W H` (SOLO=sbd,tbf) su desktop, iPhone e iPad, larghezza entro ±15% del P-51D. Foto: `foto-aerei.mjs`, `foto-battaglia.mjs`. Davide (17/12): ogni modifica va provata su Mac, iPhone e iPad (anche verticale).
- Portabilità: spostare la cartella non deve cambiare il gioco (controllo automatico nella build).

## Regola di Davide (17/12): OGNI modifica va provata su Mac/desktop, iPhone e tablet
Ogni cambiamento (grafica, interfaccia, audio, comandi, prestazioni) deve funzionare su Mac/desktop, iPhone (in piedi e di lato) e iPad/tablet (in piedi e di lato), a tocco e a mouse. Prima di pubblicare: `npm run build` poi `npm run prova-dispositivi` (`strumenti/prova-dispositivi-browser.mjs [iphone|ipad|desktop]`): console senza errori, nulla fuori schermo né sovrapposto (HUD, pulsanti), chiamate di disegno, passi/s, service worker. Motori: WebKit (Safari) se installato, altrimenti Chromium col profilo del dispositivo (`motoriProva()` in `strumenti/comune.mjs`, che dice quale ha usato). WebKit nel cloud di Claude NON si installa (download bloccato dalla rete): si prova nel workflow GitHub (`pubblica.yml`, installa WebKit) e sul Mac di Davide; finché non è visto su Safari vero scrivi `[DA VERIFICARE su Safari]`. Nuove posizioni dell'HUD: mai offset fissi sotto blocchi che possono andare a capo (usa `--sx-fondo`, vedi main.js).

## Mappa
- `src/sim/` simulazione deterministica, niente three.js (volo, nemici, armi, missioni, mondo, navi). Se cambia una regola: nuovo numero `VERSIONE_REGOLE` in `src/registro.js` e riga in `REGOLE-STORIA.md` (**mai** commenti lunghi su quella riga).
- `src/main.js` ciclo e HUD · `src/scena.js` camera e aereo · `src/nemici3d.js` disegno nemici/navi · `src/menu.js`, `src/hangar.js` menu · `src/grafica/` mare, cielo, terra, effetti · `src/audio/`, `src/musica/` suoni · `src/lingua/` testi (6 lingue) · `src/aerei/` una scheda per aereo · `src/modelli/` GLB.
- Testi in italiano semplice; font e librerie in locale; risorse nuove in `CREDITS.md`; non verificato = `[DA VERIFICARE]`.

## Documenti (grandi: apri solo la sezione che serve)
- `STATO-PROGETTO.md` (stack, cartelle, prove; datato 6/12, fidati del codice) · `PIANO-MASTER.md` (fasi e registro) · `PASSAGGIO-PROGETTO.md` (regole di Davide, trappole) · `REGOLE-GRAFICA.md` (leggi prima di toccare la grafica) · `AGGIUNGERE-UN-AEREO.md` · `ALBERI.md` · `REGOLE-STORIA.md` (storia dei numeri delle regole) · `CREDITS.md` (licenze).

## Git
Prima del push `git fetch` e rebase, mai forzare `main`; se il numero `VERSIONE_REGOLE` è già preso prendi il successivo.
