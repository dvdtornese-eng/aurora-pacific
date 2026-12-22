# G0, area mondo 3D, effetti, danni visibili, camere e trailer

Base letta: main `4684658`. Percorsi sotto `app-sorgenti/aurora-squadron/pacifico/src/`. File per file in `moduli.csv`, modelli in `modelli.csv`. Le classi valide sono quelle dei CSV; qui sono riassunte per sistema.

## Mondo e disegno

| Sistema | File | Classe | Verso Godot |
|---|---|---|---|
| Scena e ciclo di disegno | `scena.js` (2.328 righe, `creaScena` circa 1.650) | C | riferimento: scene e nodi separati |
| Inquadratura e scala | `inquadratura.js`, `scala.js` | B | numeri da copiare, codice da riscrivere |
| Post-produzione | bloom, tono Neutral, MSAA/SMAA | B | `Environment` di Godot |
| Mare | FFT già cotta più 2 onde, Fresnel, barriera dal fondale | B | formule nello shader Godot, riflessi da aggiungere |
| Isole e piante | `grafica/terra.js` (1.452), `grafica/sottobosco.js` | C | heightmap e MultiMesh, edifici da rifare |
| Nuvole e meteo | `grafica/nuvole.js`, `grafica/meteo.js` | B | forme riusabili; volumetriche sui PC |
| Navi e aerei in scena | `nemici3d.js` (1.651), `flotta.js` | C `nemici3d.js`, B `flotta.js` | nodi con LOD |
| Dettagli navi, uomini, jeep, edifici, basi | `dettagli-navi.js`, `uomo.js`, `lso.js`, `vita-ponte.js`, `basi.js`, `terra.js` | C | sono modelli costruiti in codice, vietati |
| Cabine | 13 immagini 2D webp 2477×2084 | C | cabina 3D vera |
| Hangar 3D | `grafica/hangar3d.js` | C | scena Godot nuova, stessa idea |
| Accorgimenti da browser (ritaglio, riduci, occlusione, posa-nave, taglio, cache-vecchia) | `grafica/` | D | Godot li fa da solo |

**Assenti oggi:** occlusione ambientale, profondità di campo in volo, motion blur, illuminazione globale, riflessi di scena, ombre a cascata. Livelli grafici: 3 (High, Medium, Low) contro i 5 chiesti.

## Effetti e danni visibili

| Sistema | File | Classe | Verso Godot |
|---|---|---|---|
| Esplosioni, fumo, fuoco, spruzzi | `grafica/effetti.js` (C), `grafica/fiamme.js` (B) | C e B | si tengono **ricette, tempi, colori e quantità**, il codice si riscrive in `GPUParticles3D` |
| Nastri, scie, traccianti | `grafica/nastri.js`, `grafica/traccianti.js` | B | idem; attenzione, le scie di particelle non esistono nel Godot per browser |
| Effetti Effekseer: scoppio, colpo, flak | `grafica/fx/effetti/*.efkproj` | B i progetti, D i `.efk` | rigenerare `.efkefc` dai `.efkproj` con il plugin EffekseerForGodot4 (compatibilità con 4.8 `[DA VERIFICARE]`) |
| Motore Effekseer web | `grafica/fx/vendor/`, `fx/effekseer.js` | D | lo sostituisce il plugin |
| Rottami con Jolt | `grafica/rottami.js` | B | Jolt è già dentro Godot |
| Danni sul modello | `grafica/danni-aereo.js` (B), `grafica/superfici.js` (C) | B e C | maschere nello shader, pezzi tagliati nel `.glb` |
| Scossa, camere, kill cam | `replay-cam.js`, `killcam.js`, `cine-lancio.js`, `insegui.js` | B | tempi e curve da copiare |

Limiti di oggi: tutte le particelle sono calcolate dal processore; non sono morbide dove toccano acqua e terra; gli scoppi non illuminano la scena; esplosioni e fuoco sono buoni per il web, lontani da un gioco commerciale.

Difetti verificati:
1. Il gruppo additivo `fuoco` (`effetti.js:235-240`) non viene mai lanciato: codice morto.
2. I rottami non nascono quando è attiva la cinepresa (`scena.js:1356`).
3. Nessuna gestione della perdita del contesto grafico (`webglcontextlost`): se iOS la toglie, lo schermo resta fermo.
4. Le cabine occupano circa 20 MB l'una in memoria e non si liberano (`hud.js:851-855`).

## Materiali, texture, shader, animazioni

- **Shader:** 25 file hanno codice GLSL scritto a mano (mare, nuvole, terra, meteo, vetri, elica, fiamme, nastri). Le formule di mare, nuvole, atmosfera e fiamme si portano nel linguaggio degli shader di Godot, che è molto simile; gli agganci interni a three.js no.
- **Texture:** 13 modelli hanno colore 2048 più normali e rugosità 1024; 30 hanno un atlante da 1024; 18 non hanno texture (colori nei vertici o solo forma). Per un gioco nativo sono poche: si riparte dagli originali 2K e 4K.
- **Materiali:** 59 modelli su 71 hanno un solo materiale. Vetro, metallo nudo, gomma e tela vanno separati, altrimenti riflettono tutti allo stesso modo.
- **Animazioni:** nessuno dei 71 modelli ne contiene. Solo i due piloti hanno uno scheletro (13 ossa). Eliche, carrelli, flap e teste si muovono da codice. Per Godot servono parti staccate con il perno giusto e animazioni vere per piloti ed equipaggi.

## Trailer

`apertura/` (3.750 righe) è classe C. Dura 36 secondi più la dissolvenza, con 17 inquadrature (`copione.js:19`); la direttiva ne vuole al massimo 15. Gli aerei seguono un copione a mano e si vedono effetti e azioni che nel gioco non ci sono: va rifatto con il motore e i modelli veri. Si tengono la fonica e l'idea delle inquadrature.

## Misure (qualità, scene di riferimento)

| Scena | iPhone in piedi, media | iPhone di lato, media | PC, alta |
|---|---|---|---|
| Limite | 250.000 triangoli, 150 chiamate | uguale | 450.000 triangoli, 220 chiamate |
| Dogfight | 181.099 / 100 / 173 MB | 187.653 / 101 / 176 MB | 259.615 / 105 / 369 MB |
| Eastern | 220.383 / **155** / 197 MB | 226.095 / **165** / 217 MB | 323.375 / 182 / 451 MB |
| Flotta | 94.054 / 58 / 228 MB | 150.558 / 59 / 233 MB | 139.408 / 61 / 486 MB |

Eastern su iPhone è fuori limite. Rispetto al 16/12 (dogfight 113.803 / 81 / 164 MB, Eastern 129.120 / 134 / 168 MB) le reintroduzioni hanno appesantito tutto. Il controllo automatico che doveva avvisare, `avviso-disegni.yml`, chiama uno script che non esiste ed è sempre verde.

Fluidità vera (MacBook Pro M3 Pro, Chrome, 2880×1800, 20 secondi, **a batteria e con altri lavori in corso, da rifare**): alta 60 fps, media 120 fps (tetto dello schermo). Su iPhone non è mai stata misurata.

## Modelli

73 file: 4 B, 40 C, 29 D, nessun A. I modelli di gioco sono versioni alleggerite: aerei del giocatore circa 20.000 triangoli con texture 2048, senza parti mobili; aerei in battaglia 5-8.000; navi 4-14.500 con texture 1024.

Gli **originali** ci sono e sono molto più ricchi. Sul Mac di Davide sono stati trovati quelli di tutti gli aerei del giocatore, delle navi Meshy, dei piloti (con scheletro da 24 ossa), dell'hangar e della torre: da 140.000 a 2 milioni di triangoli, texture 2K e 4K. Tre stanno solo su iCloud (P-51D, G4M, Zero verde nemico, circa 1 milione di triangoli e 8K secondo i crediti). Non si trovano gli originali dei 13 modelli Sketchfab.

**Fuori epoca o teatro, da togliere:** Pantsir-S1 (missilistico russo del 2012), Tiger II, Flakvierling tedesco, T-28 del dopoguerra, Shinden mai entrato in servizio, incrociatore italiano Trento usato come giapponese, nave «Aki» di fantasia, Rustwing Relic, J-Fight, M71 `[DA VERIFICARE]`.

**Mancano per una campagna credibile:** F4F Wildcat (oggi lo fa un P-47), P-40, TBD Devastator, PBY Catalina, B-26, Ki-43, H8K; portaerei distinte (Akagi, Kaga, Soryu, Yorktown, Enterprise, Hornet), incrociatori Mogami e Tone, corazzata Kongo, caccia Kagero, incrociatori USA, petroliere e trasporti; Type 96 da 25 mm, Type 89, Bofors, Oerlikon, Type 95, veicoli di base.
