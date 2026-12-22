# G0, stato di ogni funzione del gioco web

Stati della direttiva: **Non iniziata**; **In sviluppo**; **Implementata** (il codice c'è, nessuna prova automatica trovata); **Testata** (una prova automatica verde la copre); **Verificata** (vista girare in questo audit su una build vera, in Chromium); **Bloccata** (aspetta altro).
Nessuna funzione è stata provata in questo audit su un iPhone vero.

| Funzione | Stato | Come lo so |
|---|---|---|
| Build e pubblicazione | Verificata | build verde due volte il 22/12; ultima pubblicazione del 19/12 riuscita |
| Menu e avvio del volo, 5 formati di schermo | Verificata | `prova-dispositivi`, 67 controlli, foto guardate |
| Volo arcade | Testata | prove nella build |
| Volo realistico e personalizzato | Non iniziata | nessun codice |
| Decollo, atterraggio, portaerei | Testata | `prova-atterraggio`, `prova-portaerei`, prove del gancio |
| Mare, isole, cielo | Verificata | foto del volo guardate |
| Meteo e notte | Testata | `prova-tempesta`, `prova-luce-aria`, `prova-onda` |
| Nuvole volumetriche, riflessi, illuminazione globale | Non iniziata | nessun codice |
| Mitragliatrici, bombe, razzi | Testata | `prova-armi`; comandi a schermo provati solo in parte nel cloud |
| Siluri del giocatore | Testata | carico disponibile, ma nessuna missione li richiede |
| IA dei nemici | Testata | prove dell'abilità e del cervello |
| Gregari | In sviluppo | `prova-gregari` rossa; assenti in 80 missioni su 100 |
| Mitraglieri dei bombardieri | Testata | `prova-difesa-bombardieri` |
| Danni ad ala, salute, carrello | Testata | `prova-danni` |
| Danni al motore, incendio progressivo, paracadute, collisioni tra aerei | Non iniziata | nessun codice |
| Esplosioni, fumo, traccianti, scie, rottami | Testata | `prova-fx-aria` e misure delle scene |
| Navi, manovre, affondamenti | Testata | `prova-navi-manovre`, `prova-flotta-intercetta` |
| Sommergibili, sbarchi | Bloccata | aspettano i modelli Meshy |
| Campagna, 100 missioni | Testata | dati e regole; contenuto da rivedere con le fonti |
| Ricognizione, pattugliamento, difesa di una base, bombardamento in quota | Non iniziata | 0 missioni |
| Sopravvivenza e sfida del giorno | Testata | prove nella build |
| Scuola di volo | Testata | `prova-scuola` |
| Carriera, gradi, medaglie | Testata | `prova-carriera`; lo sblocco è tutto aperto per le prove |
| Hangar 3D e carichi | Testata | `prova-hangar`; non guardato in questo audit |
| Cabine | Implementata | foto 2D, da rifare in 3D |
| Replay, kill cam, modo foto | Testata | `prova-foto`, `prova-insegui` |
| Clip video | Implementata | nessuna prova trovata |
| Trailer | Implementata | dura 36 secondi, da rifare |
| Suoni e musica | Testata | prove nella build; ascolto non fatto in questo audit |
| Voci radio in volo | Non iniziata | oggi solo testo |
| Lingue, inglese più 6 | Testata | controlli nella build; 75 frasi con doppia traduzione italiana |
| Comandi touch, tastiera, mouse | Testata | `prova-dispositivi` |
| Controller | Implementata | non provato in questo audit |
| Salvataggio nell'account del sito | Implementata | codice letto, server vero non provato |
| Classifica locale | Implementata | dentro la carriera |
| Classifiche online nel gioco | Non iniziata | il gioco non chiama il servizio |
| Gestione dell'account nel gioco | Non iniziata | nessuna schermata |
| Safari su iPhone | Testata | motore WebKit 27.2 su Linux, nell'ultima pubblicazione; Safari vero no |
| Fluidità su iPhone | Non iniziata | mai misurata |
| App iPhone, iPad, Android, Mac, Windows, Steam | Non iniziata | è il lavoro con Godot |
