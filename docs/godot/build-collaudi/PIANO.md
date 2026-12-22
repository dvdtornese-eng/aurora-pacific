# Build e collaudi automatici del gioco Godot

Regola di Davide: ogni modifica si prova su iPhone, iPad e Mac, e ogni difetto corretto lascia un controllo automatico.
Qui c'è come lo si fa senza spendere e che cosa resta da provare a mano. Dettagli: `godot/strumenti/collaudi/CONTRATTO.md` e `ricerca-piattaforme.md`.

## Che cosa gira da solo

| Quando | Che cosa | Dove |
|---|---|---|
| ogni modifica a `godot/`, su ogni ramo | struttura, compilazione, prove della logica, script, scene, licenze, segreti, foto e misure in 5 schermi (iPhone e iPad dritti e di lato, Mac), controprove | `godot-prove.yml`, circa 4 minuti |
| ogni modifica a `godot/` su main (sui rami solo se tocca le build) | esportazione da Linux e **avvio vero** su Mac, Windows, simulatori di iPhone e iPad, emulatori Android; una pagina sola con foto e misure | `godot-piattaforme.yml` |

Nessuno dei due pubblica qualcosa o usa chiavi. Il gioco online resta di `pubblica.yml`.

## Risultati veri (22/12)

| Dove | Esito |
|---|---|
| Un Mac vero con M3 Pro, finestra 1440x900 pixel (un quarto dello schermo Retina) | menu 3,1 ms, volo 7,5 ms, folla con 27 aerei 9,1 ms: 109-115 fps per 3 minuti, nessun errore. **Rossi**: memoria video 933 MB su 700, ombre 144 chiamate su 120, strumenti a schermo |
| Lo stesso Mac a schermo pieno, 2880x1800, profilo High, prima della risoluzione che si adatta (bb2807c) | menu 11,1 ms, volo 20,9, folla 24,1: 41-51 fps, con cali a 20 alla fine di ogni battaglia. Lavora la scheda grafica (19-25 ms, fino a 51), non è il calore: per 16 minuti si ripete a ogni partita e la memoria resta ferma (1490 MB). In formato iPhone 2,1 ms, in formato iPad 7,8 |
| L'app per Mac | 903 MB (erano 557: rilievo e materiali dei mezzi a 4096), primo avvio 7,6-9 s (tetto 5: **rosso**) |
| Prima apertura sullo stesso Mac | 32 s con le cache vuote, poi 1,1 s: serve una schermata di attesa. Lo shader baker di Godot 4.8.0 su Metal rende poco (26 s) e dà errori: spento fino alla correzione (Godot 126543 e 123266) |
| Mac di GitHub | vola e combatte nei tre formati. È una macchina virtuale: Metal vi dà attese finte (Godot 124859); in formato Mac resta qualche «timeout waiting for fence» anche senza barriere |
| Windows (GitHub) | si apre, vola, combatte, nessun errore; memoria video 802 MB su 700 (**rosso**) |
| Android telefono e tablet (emulatori) | si aprono, volano, combattono; la scheda finta apre le texture compresse (414 MB invece di 151), quindi la memoria video lì non si giudica `[DA VERIFICARE]` |
| Simulatori di iPhone e iPad (iOS 26.5) | si aprono senza errori; in piedi menu, volo e battaglia fotografati, di lato menu e volo. La battaglia di lato non finiva in 15 minuti (20-45 s a fotogramma: disegna il processore): ora ne ha 25 `[DA VERIFICARE]` |
| iPhone e iPad, app vera | compilata senza firma, 330 MB (erano 363); su un telefono vero **non ancora provata** |
| iPhone sul banco, op3-m1 con 27 aerei (tappa «folla») | scena 33 chiamate su 150, ombre 2 su 40, memoria video 196 MB su 320; **rossi** i comandi a schermo (421 chiamate su 60) e i nodi (2071 su 2000) |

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
godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh                # il gioco sull'iPhone collegato al Mac (doppio clic: gioco-su-iphone.command)
godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh --prepara      # compila in anticipo, senza account né telefono
godot/strumenti/collaudi/piattaforme/installa-su-iphone.sh --lunga 30     # foto, misure e 30 minuti di volo sull'iPhone vero
node godot/strumenti/collaudi/collauda.mjs foto --formati mac --lunga 16   # la battaglia ricomincia da sola: fps al minuto (serie) e al secondo (traccia)
node godot/strumenti/collaudi/collauda.mjs foto --formati mac --piano prove/prestazioni/pesi.json --misura 20   # quanto costa ogni parte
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

