# Decisioni di Davide: i dettagli (Aurora Squadron: Pacific 1942)

`CLAUDE.md` tiene solo le regole in breve (e deve restare sotto 4 KB: lo controlla la build). Qui stanno i dettagli che non ci entrano. Le richieste di Davide per area (17/12) sono nei «Compiti» di ogni agente in `.claude/agents/`; come si prova su ogni dispositivo è in `.claude/REGOLE-AGENTI.md`.

## Hangar = scena 3D vera (18/12, regola di Davide, da non dimenticare)
- Davide: «l'hangar non è un menu di Windows, è un hangar 3D: switchi partita, entri in una scena 3D in cui c'è l'hangar con l'aereo che cambia quando lo cambi, e lì personalizzi l'aereo». Quindi: edificio (il Meshy `edificio-hangar.glb`), pavimento, luci e l'aereo scelto al centro, sempre dentro la scena 3D (`src/grafica/hangar3d.js`, usata da `scena.js` quando l'hangar è aperto). MAI un foglio o un menu 2D con l'aereo su cielo e mare.
- Cambiando aereo (frecce, tasti, tocco di lato) l'aereo di prima esce e quello nuovo entra nella stessa scena. La livrea (PAINT) si sceglie lì e si vede subito sull'aereo.
- Carichi: gli aerei partono SEMPRE senza equipaggiamento. Razzi e bombe sono un'eccezione: solo in alcune missioni della campagna (quelle d'attacco, decise dalla campagna) e in OPEN BATTLE. Nel Dogfight e nelle missioni d'aria nessun carico, nessun tasto del carico nell'hangar (`famigliaOra()` nullo).
- Controllo nella build: `strumenti/prova-regressioni.mjs` (blocco «hangar 3D») e `strumenti/prova-hangar3d-browser.mjs`: l'hangar usa il Meshy dell'edificio, la scena è separata dal mondo, i tasti del carico non compaiono nel Dogfight.

## Mondo 3D (17/12, regole 110)
- Portaerei americana = scafo anni '40 specchiato (niente supercarrier moderni, mai F-35).
- Erba max 1,3 m × 2 m e solo a terra, mai su navi o in mare (`senzaNave`).
- Scena bianca = nebbia «latte»: foschia e alone del sole ridotti, mai oltre il bianco.
- Bruciato a terra: chiazze nere dopo ogni scoppio sulla terra (`bruciatoAScoppio` in `segni-guerra.js`, max 60, chiamato da `lampi` in `scena.js`). Bosco = chiome nello shader del suolo (`terra.js`).
- Navi: pittura «kure» e usura in `grafica/pittura-navi.js` + `luce.usura` in `flotta.js`.
- Controlli: `strumenti/prova-mondo3d.mjs` (nella build) e `foto-mondo-browser.mjs SOLO=contrasto`. Qualità media nel cloud con finestra piccola: `QUAL=media LARGO=640 ALTO=360 SOLO=contrasto` (a 1280×720 non finisce). Il bianco visto da Davide NON si riproduce dal sole basso: [DA VERIFICARE] sul Mac, forse dentro una nuvola.
- **Dopo il ripristino (18/12, regole 113)**: tornati portaerei d'epoca (ascensore, uomini, aerei parcheggiati e filmati sul ponte stretto, controllati in `prova-mondo3d`), erba in scala, alone del sole e foschia ridotti, velo grigio in nuvola, navi d'epoca (kure, usura), dettagli delle navi, Fletcher. ANCORA FUORI: bosco nello shader, bruciato a terra, roccia a strati, nebbia «latte» in nuvola e nebbia bassa (`luce-aria.js`); commit e stato in `REINTRODUZIONE.md`. Le righe sopra che li nominano valgono quando rientrano.

## Proporzioni degli aerei (17/12, Atlante)
- Ogni aereo ha le misure vere (apertura, lunghezza, altezza, elica) in `strumenti/controlla-forma.mjs`, che ferma la build se un modello se ne allontana (apertura ±3%, lunghezza ±5%, elica ±8%, battaglia ±8%).
- Se un modello di Meshy è sbagliato: `forma: {x, z}` nella scheda (`src/forma-aerei.js`) e `strumenti/forma-aereo.mjs` riscrive il .glb; per i nemici `LUNGO_BATTAGLIA`. SBD, Zero e TBF corretti; eliche ridotte al vero.
- Camera da dietro (18/12, sostituisce la regola del 17/12 e `prova-aerei-dietro-browser.mjs`, che non ci sono più): `src/inquadratura.js` tiene l'aereo INTERO nel rettangolo sicuro dello schermo in orizzontale (telefono di lato, iPad, Mac); i caccia non si muovono, B-25/G4M/C-47 arretrano. Controllo nella build: `strumenti/prova-inquadratura.mjs`; sul browser: `PROVA_AEREO=c47 npm run prova-dispositivi`.

## Niente scritte a schermo in volo (16/12 e 18/12)
- Davide: «basta tutte ste scritte sovrascritte a schermo, dai solo le informazioni rilevanti per il gioco e falle via radio». Sopra la scena restano solo contatori, strumenti, barre, pulsanti, minimappa, la scheda della scuola e i numeri accanto a frecce e anelli (la freccia di bordo porta anche il tipo: ZERO, BOMBER…). Tutto il resto (consigli, avvisi dei comandi, corazzata, rientro alla base) lo dice la radio: `radio.istruzione(frase, tempo)` per le frasi di istruzione, `radio.di(tipo, tempo)` per gli eventi.
- Cartelli tolti: `#messaggio`, `#consiglio`, `#rtb`, `#marca-obiettivo`, il nome sugli anelli dei segnali. Un cartello nuovo sopra la scena fa fermare la build: `prova-regressioni.mjs` blocco 44 (elenco `PERMESSI_HUD`/`PERMESSI_TASTI`: si aggiunge un id solo se è uno strumento vero, scrivendo perché) e, nel browser, `prova-dispositivi-browser.mjs`.

## Dogfight pulito, carichi solo nell'eccezione, hangar 3D (18/12, regole 127 e 134)
- Davide: «nel dogfight non prevedere atterraggio, prevedi ammo infinite» e poi «nel dogfight non ci sono razzi, non ci sono bombe, non c'è niente. Razzi e bombe sono un'eccezionalità: solo in alcune partite della campagna dove tu lo prevedi, dopodiché non servono». Quindi: il **Dogfight** e le missioni senza `attacco` (70 su 100) volano con le sole mitragliatrici, **colpi infiniti**, **niente carburante né atterraggio**, nessun razzo, nessuna bomba (`famigliaCarico` in `sim/armi.js` = null, `s.ord` nullo, `s.carb`/`s.cartucce` a −1). Bombe e razzi esistono solo nelle missioni d'attacco (`attacco: true`, 30 su 100) e nell'OPEN BATTLE (che parte pulita, si carica nell'hangar). Non si reintroducono carichi, tasti o conti nel Dogfight.
- Davide: «l'hangar non è un menu di Windows, è un hangar 3D»: si passa a una scena 3D con il vero hangar, l'aereo cambia quando lo cambi e lo personalizzi lì (carico solo dove previsto, nastro, pilota, livrea). È in lavorazione nel thread «Rifare l'hangar come scena 3D» (scena.js, menu.js, stile-40.css): niente schede e menu da finestra al suo posto.
- Controlli nella build: `prova-regressioni.mjs` blocco «DOGFIGHT SENZA CARICHI» (sim, tasti, hangar, menu) e blocco «DOGFIGHT SENZA ATTERRAGGIO» (colpi infiniti); `prova-hangar.mjs` sezioni 2 e 7.
