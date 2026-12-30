# Build e collaudi automatici del gioco Godot

Regola di Davide: ogni modifica si prova su iPhone, iPad e Mac, e ogni difetto corretto lascia un controllo automatico.
Qui c'è come lo si fa senza spendere e che cosa resta da provare a mano. Dettagli: `godot/strumenti/collaudi/CONTRATTO.md` e `ricerca-piattaforme.md`.

## Che cosa gira da solo

| Quando | Che cosa | Dove |
|---|---|---|
| ogni modifica a `godot/` su main; dai rami a mano | struttura, compilazione, prove della logica, **partita coi pollici con le soglie**, script, scene, licenze, segreti, controprove, un telefono con OpenGL; **il gioco nel browser**: la pagina di tornil.it coi suoi pacchetti, aperta e giocata in Chromium, WebKit e Safari vero | `godot-prove.yml` (a mano si può scegliere «solo: browser») |
| **prima di andare online**, dal ramo di chi unisce o consegna: `godot/strumenti/collaudi/candidato.sh` | tutto ciò che serve per pubblicare, su una dozzina di macchine insieme: prove in cinque parti, controlli, pesi dei pacchetti, ogni missione coi soli suoi file, partita coi pollici, sei browser. Se è verde resta la pagina pronta; quando gli stessi file arrivano su main le prove non si rifanno | `godot-prove.yml`, solo = consegna |
| ogni notte | le stesse prove di main da capo, importazione da zero compresa | `godot-prove.yml` |
| a mano, solo = tutto (ferme finché Davide non richiede le app) | foto e misure coi disegni delle app in 5 schermi (iPhone e iPad dritti e di lato, Mac) | `godot-prove.yml` |
| **in pausa dal 22/12** (prima la webapp, decisione di Davide) | esportazione da Linux e avvio vero su Mac, Windows, simulatori di iPhone e iPad, emulatori Android | `godot-piattaforme.yml`, solo a mano |

Nessuno dei due pubblica qualcosa o usa chiavi. Il gioco online resta di `pubblica.yml`.

## Pubblicare il gioco in Godot e tornare indietro

`godot-web-pubblica.yml` parte a ogni push di `godot/` su main: esporta, controlla che menu e Battaglia aperta si aprano (dai pacchetti e in un browser)
e carica con `godot/strumenti/web/carica.mjs`. La prova completa gira intanto in `godot-prove.yml`. I file della versione di prima restano sul sito (le
ultime 3): per rimetterla, lanciare a mano il workflow con «torna_indietro» (un minuto). Lanciato da un altro ramo non carica: dice che cosa farebbe.
Il collegamento FTP è di `basic-ftp`, versione fissata in `godot/strumenti/web/package.json` (in locale: `npm ci --prefix godot/strumenti/web`).
Ad alcune macchine di GitHub il server non risponde: il caricamento esce con 3 senza toccare niente e il workflow rifà il lavoro da un'altra (fino a tre).

## Il gioco nel browser

`prova-browser.mjs` fa ciò che fa chi gioca: apre la pagina, aspetta il menu, tocca «Vola» dove lo vede (lo riconosce dal colore), aspetta lo scarico e il briefing,
tocca ancora «Vola», vola. Diventa rossa se c'è un errore nella console, una foto vuota, la pagina che riparte da capo, o un numero sopra i tetti «web» di `tetti.json`.

| Misura del 22/12 | Chromium e WebKit (senza scheda grafica) | Safari 27.2, Mac virtuale di GitHub |
|---|---|---|
| Percorso intero | senza errori: iPhone, iPad e Mac in Chromium, iPhone e iPad di lato in WebKit | senza errori e con le foto: menu, tocco su «Vola», briefing, Pearl Harbor, Midway (a4cb8ca2) |
| Da scaricare | 65 MB per il menu, 90-94 con la prima missione (prima 153) | uguale |
| Apertura fino al menu | 13-17 s (prima 43-51) | 25 s (80 la mattina) |
| Memoria | WebAssembly 227-328 MB, texture 66-145 MB | WebAssembly 190-273 MB, texture 108-136 MB; il processo della pagina 593 MB nel menu, 879 in missione |
| Fotogrammi al secondo | non valgono | 59 nel menu, 30-33 in volo (scheda grafica virtuale) |
| Shader nati in volo | 0; due volte 5-6 su iPhone in piedi, le scie di fumo (le segue l’interfaccia) | 0 |
| Triangoli | Midway 21-74 mila, Pearl Harbor 88-230 mila (la mattina fino a un milione: ombre e doppio passaggio) | Midway 74 mila |

I tempi per fotogramma di queste macchine non valgono: iPhone e iPad veri sono ancora **da provare**.
**Sul Mac di Davide** (M3 Pro, scheda grafica vera, versione 19ad4b78): percorso intero senza errori nell'iPhone 18 Pro simulato (iOS 27.3) e in Safari.
Menu in 33 e 11 s, 58 e 60 fotogrammi al secondo in volo, pagina 704 e 951 MB. Da «Vola» al briefing 27 e 23 s la prima volta, 8 e 5 la seconda: il sistema
ricorda gli shader. La velocità è quella del Mac, non di un telefono. Nel simulatore il viso del pilota è quasi al buio: su un iPhone vero **da verificare**.
Nei simulatori di iPhone e iPad dei Mac di GitHub il gioco non arriva al menu: al primo disegno dell'interfaccia si ferma la scheda grafica virtuale
(AppleParavirtGPU, dal registro della caduta, sei volte su sei). Un iPhone vero e un Mac fisico non hanno quel pezzo: la prova esce con 2, «non verificato»,
e su GitHub si lancia solo a mano. Su un Mac fisico: `prova-browser.mjs --motore aperto --formati iphone` (o `mac`), nel Safari di tutti i giorni, senza permessi.

## Risultati veri delle app (22/12)

| Dove | Esito |
|---|---|
| Un Mac vero con M3 Pro, finestra 1440x900 pixel (un quarto dello schermo Retina) | menu 3,1 ms, volo 7,5 ms, folla con 27 aerei 9,1 ms: 109-115 fps per 3 minuti, nessun errore. **Rossi**: memoria video 933 MB su 700, ombre 144 chiamate su 120, strumenti a schermo |
| Lo stesso Mac a schermo pieno, 2880x1800, profilo High, **prima** (bb2807c) | 41-51 fps con cali a 20 in ogni battaglia. Lavora la scheda grafica (19-25 ms, fino a 51), non è il calore: si ripete a ogni partita e la memoria resta ferma |
| Lo stesso, **dopo** la risoluzione che si adatta (0e327c5) | **58-63 fps in ogni minuto, per 16 minuti**. Rossi: 14 blocchi da 130 ms, uno a ogni cambio di scala; 3D a metà risoluzione per due terzi del tempo; memoria video 1365 MB su 700; triangoli 663 mila su 450 mila |
| Chi ingrandisce il 3D (95fd29b), stesso Mac, op3-m1 «picco», ms della scheda a scala 0,85 / 0,75 / 0,67 | MetalFX semplice + TAA **30,8 / 26,2 / 22,0**, FSR 1 + TAA quasi uguale, MetalFX nel tempo e FSR 2 3-4 ms in più; MetalFX nel tempo ferma il gioco 110-120 ms a ogni cambio di scala, gli altri 20-30. Scelti MetalFX semplice su Apple e FSR 1 altrove (65e161af) |
| Quanto trema l'immagine in volo (`tremolio.json`, Linux, scala 0,67, mare lontano) | semplice + TAA 0,6; FSR 1 + TAA 2,2 (la nitidezza rinforza la grana, i bordi delle nuvole restano fermi); FSR 2 2,2; senza TAA 2,6 e puntini bianchi sui bordi delle nuvole |
| Chi occupa la scheda, a scala 0,79 | nuvole volumetriche 6,5 ms su 19,7 in battaglia e 18,4 su 31,4 dentro una nuvola grande (op3-m1 a 0:55); MetalFX temporale 6,5; tutto il resto 6-7. Aerei, navi, isole, ombre, strumenti: quasi zero |
| L'app per Mac | 903 MB (erano 557: rilievo e materiali dei mezzi a 4096), primo avvio 7,6-9 s (tetto 5: **rosso**) |
| Prima apertura sullo stesso Mac | 32 s con le cache vuote, poi 1,1 s: serve una schermata di attesa. Lo shader baker di Godot 4.8.0 su Metal rende poco (26 s) e dà errori: spento fino alla correzione (Godot 126543 e 123266) |
| Mac di GitHub | vola e combatte nei tre formati. È una macchina virtuale: Metal vi dà attese finte (Godot 124859); in formato Mac resta qualche «timeout waiting for fence» anche senza barriere |
| Windows (GitHub) | si apre, vola, combatte, nessun errore; memoria video 802 MB su 700 (**rosso**) |
| Android telefono e tablet (emulatori) | si aprono, volano, combattono; texture 484 MB contro 160 dei simulatori Apple con gli stessi file: è la scheda finta che tiene aperte le texture compresse (`texture_peso` 5, dovrebbe essere 1), quindi lì la memoria video non si giudica. **Rosso**: pulsanti più piccoli di un dito sul telefono (87 pixel su 115) |
| Simulatori di iPhone e iPad (iOS 26.5) | giro completo nei due versi: menu, volo e battaglia (disegna il processore, 20-45 s a fotogramma: 25 minuti in tutto). **Rosso**: un errore dei segni dei danni, solo con OpenGL |
| iPhone e iPad, app vera | compilata senza firma, 361 MB, 225 da scaricare; su un telefono vero **non ancora provata** |
| iPhone sul banco, op3-m1 con 27 aerei (tappa «folla», c9fb96f7) | 64 chiamate in tutto: scena 60 su 150, ombre 3 su 40, **strumenti a schermo 1** (erano circa 600); **rossi** i nodi, 2093 su 2000: 1383 sono gruppi di piante (`nodi.json`) |
| Hangar, a ogni aereo mostrato e all'apertura | il gioco si ferma 0,6-0,75 s su un computer: `aereo_hangar.gd` prova 96 direzioni su ogni vertice. Passato all'interfaccia |

**Memoria video a 2880x1800** (`memoria.json`, Linux, scala 3D 0,79): 893 MB, di cui texture, modelli ed effetti 214 e tele dello schermo 439. Si liberano: antialias nel
tempo 74, ingrandimento FSR 1 64, bagliore 41, atlante delle ombre delle luci 32 (in volo nessuna luce ha ombre: si può togliere), SSAO 27; a metà scala 220.

**Memoria video, profilo alto a 1440x900** (Linux, 517 MB): effetti a schermo 57, altri buffer dello schermo 46, isole 44, cielo 35, ombre del sole 32, oceano 22,
nuvole 14, texture di aerei e navi circa 95, il resto è del motore. Metal tiene per sé 200-400 MB in più, che non sono contenuti del gioco: fra computer diversi si
confrontano `memoria_texture_mb` e `memoria_buffer_mb`, non il totale.

**Peso**: ogni app porta solo il formato di texture della sua scheda grafica (BC sui computer, ETC2/ASTC sui telefoni). `piattaforme/peso-telefono.mjs` toglie dalle app
per telefono le texture che hanno già la versione `_telefono` (66); `controlli` diventa rosso se l'elenco non è in ordine (`--scrivi` lo aggiorna).

## Tre regole del banco

1. **Il gioco non contiene il collaudo.** Il motore di prova entra solo in una copia del progetto. L'app per i giocatori si esporta senza.
2. **Mai verde per mancanza di prove.** 0 = verde, 1 = difetto, 2 = non ho potuto verificare.
3. **Ogni controllo sa diventare rosso.** Le controprove guastano un progetto apposta: tasto sotto la tacca, suono muto, script rotto, modello senza licenza.

## Comandi

```bash
godot/strumenti/prova.sh                                                  # struttura e logica
node godot/strumenti/collaudi/collauda.mjs tutto --progetto gioco         # controlli, foto, misure, giudizio
node godot/strumenti/collaudi/collauda.mjs giudica --approva menu         # le foto di oggi di quella tappa diventano il riferimento (dopo averle guardate)
node godot/strumenti/pacchetti/confeziona.mjs --in godot-prove/pacchi/web  # il gioco per il browser, tagliato in pacchetti
node godot/strumenti/web/impacchetta.mjs --da godot-prove/pacchi/web --in godot-prove/pacchi/pagina-web --versione prova
node godot/strumenti/collaudi/giocata.mjs   # quattro partite coi pollici in 40 s: colpi a segno, primo abbattuto, sorpassi, tasti (difetti di Davide del 22/12)
godot/strumenti/collaudi/giro.sh CARTELLA [missione:seme …]   # le missioni intere col pollice finto (tutte, senza elenco): dice quali si perdono o si svuotano
node godot/strumenti/collaudi/piattaforme/prova-browser.mjs --formati iphone,iphone-lato,ipad,mac   # la pagina, giocata; --motore webkit | safari
godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh                # il gioco sull'iPhone collegato al Mac (doppio clic: gioco-su-iphone.command)
godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh --prepara      # compila in anticipo, senza account né telefono
godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh --lunga 30     # foto, misure e 30 minuti di volo sull'iPhone vero
node godot/strumenti/collaudi/collauda.mjs foto --formati mac --lunga 16   # la battaglia ricomincia da sola: fps al minuto (serie) e al secondo (traccia)
node godot/strumenti/collaudi/collauda.mjs foto --formati mac --piano prove/prestazioni/pesi.json --misura 1   # quanto costa ogni parte
```

Nelle tappe la risoluzione del 3D sta ferma (`Risoluzione.viva = false`), altrimenti foto e misure cambierebbero da un giro all'altro; nella prova lunga è viva, come per chi gioca.

Le tappe da fotografare e misurare stanno in `godot/prove/prestazioni/piano.json`: chi aggiunge una schermata o una scena aggiunge la sua tappa.

## I controlli del gioco web che passano in Godot

`godot/strumenti/collaudi/registro/difetti.json` raccoglie 215 difetti già corretti nel gioco web, ognuno con il controllo che lo tiene fermo: 212 vanno portati, 3 non servono più.
Priorità 1: 66 (HUD e tacca, danni, mira, abbattimenti, audio su iPhone, salvataggi). Per area: volo 33, combattimento 32, mondo 44, effetti 21, audio 8, campagna 60, strumenti 7, rilascio 10.
Chi porta un sistema porta le sue voci e scrive `portato` con il nome della prova. `controlla-registro.mjs --gate G2` resta rosso finché manca una voce di priorità 1.

## Che cosa può dire solo un dispositivo vero

| | Perché |
|---|---|
| fps, calore, batteria | le macchine di GitHub disegnano col processore o con una scheda virtuale: lì i tempi non si giudicano |
| Metal su iPhone e iPad | nel simulatore Godot disegna solo con OpenGL |
| audio di iOS (tasto silenzioso, telefonata, cuffie), tocco con più dita, tasti della tacca vera | il simulatore non li ha |
| schede Android e Windows vere | l'emulatore e Windows di GitHub usano schede finte |

I tetti di `prestazioni/tetti.json` sono **ipotesi** finché non arrivano le misure di G2 sull'iPhone di Davide. Godot 4.8 non dà temperatura e batteria: il calore si vede dal calo dei fotogrammi in 30 minuti.

## iPhone senza account a pagamento

Con l'account Apple gratuito l'app dura 7 giorni, su al massimo 3 dispositivi. Serve una volta sola: accedere in Xcode, accendere la Modalità sviluppatore sull'iPhone, autorizzare l'app.
Il foglio passo per passo per Davide è un documento del progetto, non sta qui.
Le installazioni gratuite usano un identificativo a parte (`…casa`): quello definitivo resta libero per l'App Store, se un giorno Davide cambierà idea.

