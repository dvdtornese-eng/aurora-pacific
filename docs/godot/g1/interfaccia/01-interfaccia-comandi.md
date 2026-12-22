# 01 · Interfaccia e comandi: che cosa si recupera e come rifarlo in Godot 4.8

Analisi e progetto, nessun codice. Controllo del 22/12/2026. PAC = `app-sorgenti/aurora-squadron/pacifico/`; percorsi senza prefisso = dentro PAC.
«Verificato» = letto nel codice o nella documentazione 4.8 (raw.githubusercontent.com/godotengine/godot-docs, ramo 4.8). Nulla è stato eseguito in Godot né su un dispositivo.
Classi: **A** riutilizzabile, **B** dopo miglioramenti, **C** da ricostruire, **D** da eliminare.

## HUD su iPhone e iPad: poche cose (22/12, prova di Davide)

Davide, dopo la prima partita: «troppo caos dentro lo schermo, troppi pulsanti […] quei 3 quadranti, mettili magari attaccati tipo in
semicerchio sulla mappa […] se io clicco sulla mappa si ingrandisce e si ingrandiscono anche i 3 pannellini». Questa parte vale più delle
tabelle qui sotto, che descrivono il gioco web di partenza.

- **Tasti col dito:** FUOCO, TURBO, pausa, e la bomba solo quando è appesa. Carrello, flap, freno e rallentamento li fa l'aereo
  (`ComandiVolo.automatico`), lo sparo pure (`fuoco_automatico`, si spegne in Impostazioni → Comandi). Niente tasto per le visuali e per gli
  ordini: restano su controller e tastiera. Doppio tocco = schivata, trascinare un dito libero = guardarsi attorno.
- **Mappa e quadranti:** un pezzo solo, nell'angolo in alto dalla parte opposta al pollice che pilota (su Mac in basso a sinistra). Tocco sulla
  mappa, M o N, CREATE/VIEW sul controller: tutto cresce di 1,6 volte (Mac 1,5) in 0,16 s. Sul telefono, da piccoli, i quadranti hanno solo lancetta e numero.
- **Segni:** col tocco un riquadro al bersaglio e uno a chi attacca, al massimo quattro segnetti nemici e due amici, una freccia per i nemici e una
  per l'obiettivo. Sotto i 400 m niente sopra chi si insegue, su nessun dispositivo: resta il punto d'anticipo.
- **Colpo a segno:** quattro trattini attorno al mirino e un suono secco (`a_segno`); per l'abbattimento trattini rossi e un suono pieno (`abbattuto`).
- **Radio:** «orribile» quando usciva al centro (Davide, 22/12). Sta di lato, sotto l'obiettivo: tre righe al massimo, 11–13 punti, senza fondo,
  carattere stretto (Barlow Semi Condensed). Il terzo di mezzo dello schermo resta vuoto da ogni pezzo dell'HUD, allarmi compresi
  (`prova_radio_sottotitoli`, `prova_niente_scritte_in_faccia_al_giocatore`).
- Prove: `prova_hud_segni` (pochi segni, bersaglio scoperto, frecce fuori dalla radio), `prova_hud_missioni` (pochi pulsanti), `prova_comandi`
  (mappa, automatico), `prova_audio_volo` (suoni), giro `volo` di `prova-web.mjs` (tocco vero sulla mappa). Foto: `misura_hud.tscn -- --foto=CARTELLA`.

- **Sempre dove andare** (22/12): se per due secondi non c'è un segno da seguire, ne compare uno solo, con la distanza (`Obiettivi.riserva`): il centro della
  zona per chi ne è uscito, i nemici dell'obiettivo ovunque siano, chi si scorta, il capo, la pista. Sparisce appena c'è altro. Non indica mai chi se ne va
  né chi non si sa ancora chi è: in op2-s2 tace apposta.

## In breve
- Si recuperano **logica, numeri, testi, disposizioni**; il disegno (HTML/CSS/canvas 2D) si rifà tutto con `Control`.
- Contratto da non toccare: `{sx, sy: interi −100..100, b: bit}` (`src/sim/volo.js:34`, `src/comandi.js:275`).
- Hangar: già scena 3D vera (`src/grafica/hangar3d.js`); in Godot diventa una scena a sé.
- Riferimento: Direttiva 2.0 di Davide, §13 (interfaccia e hangar); hangar sempre scena 3D.

## 1. Schermate di oggi
| Schermata | Dove (file:riga) | Mostra | Cl. | Scena Godot |
|---|---|---|---|---|
| Caricamento e trailer | `index.html:97,478`; `src/apertura/apertura.js:57` | laguna, %, trailer, SKIP | B | `avvio/apertura.tscn` |
| Menu principale | `index.html:111-260` | marchio, scelta aereo, FLY e voci, avvisi | B | `menu/menu.tscn` |
| Scelta aereo nel menu | `index.html:177`; `menu.js` ~620-660 | frecce, sigla, lucchetto | B | componente `scelta_aereo` |
| Schede campo, hangar, pilota, radar | `index.html:216-260` | modalità, dati, grado, carta | B | pannelli del menu |
| Hangar | `index.html:268`; `menu.js:443,535` | sala 3D, aereo, vernice, carico, dati | B | `hangar/hangar.tscn` |
| Dettagli aereo | `menu.js:376` | prestazioni, sblocco | B | pannello sull'hangar |
| Carico (armi, nastro, pilota, livrea) | `menu.js:1172` | scelte del prossimo volo | B | pannello sull'hangar |
| Medaglie 3D | `menu.js` `impostaBacheca`; `src/grafica/bacheca.js` | bacheca al posto dell'aereo | B | nodo dell'hangar |
| Campagna, fronte | `menu.js:992,1057`; `src/fronte.js` | capitoli, stelle, dieci isole | B | `campagna/mappa.tscn` |
| Briefing missione | `menu.js:1274` | testo, zona, obiettivi, sfide, squadra | B | `campagna/briefing.tscn` |
| Briefing generico | `index.html:310` | un paragrafo lungo | C | scheda breve, o via radio |
| Scuola, Sopravvivenza | `menu.js:857,887` | lezioni; classifica e via | B | pannelli «missione» |
| Impostazioni (volo, lingua, comandi, video, audio) | `index.html:390-444`; `main.js:200-400` | vedi §3 | B | `comune/impostazioni.tscn` |
| Controlli (aiuto) | `index.html:316-389` | tasti per dispositivo | C | generato dall'InputMap |
| HUD | `index.html:32-88`; `src/hud.js:240` | §2 | C | `volo/hud.tscn` |
| Scheda della scuola | `index.html:61`; `main.js:1175` | passo, tasti, barra | B | nodo dell'HUD |
| «Click to fly» | `index.html:30`; `main.js:750` | attesa del blocco mouse | D | non serve |
| Pausa | `main.js:961-1050`; `menu.js:1325` | RESUME, RESTART, obiettivi, foto, MAIN MENU | B | `volo/pausa.tscn` |
| Conferma uscita | `index.html:461` | STAY / MAIN MENU | A (flusso) | finestra di conferma |
| Epilogo | `index.html:494`; `main.js:1540` | timbro, stelle, salto col tocco | B | `volo/epilogo.tscn` |
| Debriefing (e sopravvivenza) | `menu.js:1335` | comandante, stelle, numeri, punti, medaglie | B | `esito/debriefing.tscn` |
| Libretto del pilota | `menu.js:690` | grado, trofei, diario, replay, profilo, file | B | `carriera/libretto.tscn` |
| Accesso mancante | `menu.js:912`; `index.html:452` | invito a entrare su tornil.it | C | `account/accesso.tscn` (servizi) |
| Crediti | `index.html:468` | un solo paragrafo enorme | C | lista generata da un file dati |
| Kill cam, riprese ponte | `index.html:535`; `src/killcam.js`, `src/cine-lancio.js` | bande e riga | B | `cinema/bande.tscn` |
| Filmati, cinegiornale | `src/filmati.js`, `src/cinegiornale.js` | mappa SVG, radio, schede | B (testi A) | `cinema/*.tscn` |
| Replay, foto | `index.html:506-534`; `src/replay-cam.js`, `src/foto.js` | barra, filtri, scatto, salva | B | `volo/replay.tscn`, `volo/foto.tscn` |
| Avvisi web (versione nuova, schermata Home, installa) | `index.html:155-163` | solo browser | D | non servono nell'app |

**Rispetto a G6, oggi manca:** un vero «game over» (solo «MISSION FAILED» nel debriefing); una selezione missione fuori dalla campagna oltre alle due modalità; una schermata di progressione unica (è sparsa fra libretto, hangar, campagna); una schermata account (c'è solo l'invito, l'accesso è del sito); una schermata iniziale distinta dal menu. Gli sblocchi sono tutti aperti (`src/carriera.js:39`, `SBLOCCA_TUTTO = true`): i lucchetti vanno provati spegnendolo.
Traduzioni: A nei contenuti (7 lingue, `src/lingua/`), C nel meccanismo (§8).

## 2. HUD
Regola (blocco 44, `strumenti/prova-regressioni.mjs:1435-1451`; decisione di Davide 16 e 18/12): **niente scritte sopra la scena**, solo contatori, strumenti, barre, pulsanti, radio, scheda scuola, numeri accanto a frecce e anelli.

Ancore: tutto sotto un `MarginContainer` «AreaSicura». Margine = max(area sicura, valore in tabella). pt = punto iOS.

| Elemento | iPhone in piedi (390×844) | iPhone di lato (844×390) | iPad / desktop | Nodo |
|---|---|---|---|---|
| Contatori nemici/terra/tempo, righe missione, GUNS, salute | alto sx, a capo, larg. ≤ schermo − 172 | alto sx, in fila | alto sx | `HFlowContainer` + `ProgressBar`, TOP_LEFT |
| Carico B/C/R, carburante e munizioni (solo dove esistono) | sotto i contatori | idem | idem | `VBoxContainer` nella stessa colonna |
| Visuale, musica, pausa | alto dx | alto dx | alto dx | `HBoxContainer` TOP_RIGHT |
| Radio (3 righe) | sopra la minimappa, sopra i pulsanti se stretto | basso sx | 34/42 caratteri, ≤62% larghezza (`hud.js` `zonaChat`) | `VBoxContainer` di `Label`, BOTTOM_LEFT |
| Minimappa (r = 64; grande 100-124; tocco o N) | sopra i quadranti | basso sx | basso sx | `SubViewport` o `_draw()` in `TextureRect` |
| Anemometro, bussola, altimetro | tre da r=27 a sx di BOOST | r=34 in basso al centro | r=46 in basso al centro | `Control` con `_draw()`, BOTTOM_CENTER / BOTTOM_LEFT |
| Collimatore, frecce, anelli, segnali | sulla scena | idem | idem | `Control` a tutto schermo, `Camera3D.unproject_position` |
| Posto mitragliere | centro − 104 | idem | idem (tasto H) | `Button` CENTER |
| Scheda scuola | alto centro `[DA VERIFICARE posizione]` | idem | idem | `PanelContainer` CENTER_TOP |
| Stick a comparsa | dove tocca il pollice | idem | solo tocco | `Control` disegnato |
| Pulsanti | basso dx | basso dx, armi in fila | solo tocco | §3 |

- Cabina: oggi immagine 2D sopra la scena (`src/grafica/cabine/*.webp`, `hud.js` `cabinaSotto`): `TextureRect` sotto l'HUD; cabina 3D o no lo decide l'area modelli.
- Mancini: invertire le ancore di pulsanti, radio e minimappa, **non** specchiare con scala negativa (`stile.css:107-108`).
- Area sicura: `DisplayServer.get_display_safe_area()` è implementata su Android, iOS e macOS; altrove dà l'area usabile. Il rettangolo è in pixel fisici: va diviso per la scala e ricalcolato a ogni `size_changed`. `get_display_cutouts()` non c'è su iOS.
- Unità: stretch `disabled` e `content_scale_factor = DisplayServer.screen_get_scale()`, così 1 unità = 1 pt (metodo disponibile su iOS). `[DA VERIFICARE su iPhone]`; va scelto prima di disegnare.
- HUD oggi disegnato a `dpr ≤ 2` (`hud.js:364`): in Godot alla risoluzione nativa.

## 3. Comandi

### 3.1 Azione → ingressi
| Azione (InputMap) | Bit | Touch | Mouse | Tastiera (codici fisici) | Controller | Note |
|---|---|---|---|---|---|---|
| virata / beccheggio (`sx`,`sy`) | — | stick a sx; inclinazione | cloche | A D W S, frecce | levetta sx (avanti = picchiata) | tastiera: ±100 subito, vince su tutto |
| fuoco | 1 | FIRE (tenuto) | sinistro | Spazio, J | A, RB | |
| turbo | 2 | BOOST | — | Shift, K | RT > 0,4 | |
| freno | 4 | BRAKE | — | Q, Ctrl, L | LT > 0,4 | ignorato se c'è turbo |
| manovra | 32 | EVADE; doppio tocco a dx | destro | E, R | X | vale un passo |
| carrello | 1024 | GEAR (quota sul suolo < 350 m) | — | G | Y | un passo |
| ordine gregari | 2048 | ordine (COVER…) | — | T | LB | un passo |
| bomba / grappolo / razzi | 4096 / 8192 / 16384 | tre tasti col numero | — | 1 2 3 (anche tastierino) | croce su / sx / dx | un passo |
| visuale avanti / indietro | — | VIEW (tocco; ≥600 ms = dietro), occhio | — | V, C | croce giù, R3 | non entra nel comando |
| guardare dietro | — | LOOK BACK (tenuto) | centrale | B | B (tenuto) | idem |
| posto mitragliere | 3 bit dal 15 (volo.js:35) | pulsante col numero | clic sul pulsante | H | L3 | |
| carta tattica | — | tocco breve sulla minimappa | — | N | — | manca sul controller |
| pausa | — | ❚❚ | — | Esc, P | Start | |
| musica / schermo intero | — | ♪ / impostazioni | ♪ | M / F | — | |

Bit di stato a ogni passo: FACILE 8 (opzione), AUTOFUOCO 16 (aiuto ≠ Hard, `main.js:190`), PUNTA 128 (comanda il mouse). DIFFICILE 64 non lo manda l'interfaccia (lo decide la missione, `volo.js:384`).

### 3.2 Costanti da copiare (verificate)
| Cosa | Valore | Fonte |
|---|---|---|
| curva touch, inclinazione, levetta | zona morta 0,06; `t=(|v|−0,06)/0,94`; `0,35t+0,65t²` col segno, **per asse** | `comandi.js:338-343` |
| stick touch | raggio pieno 64 pt; il centro segue oltre 80 (×1,25); disegno 128, pomello 54 | `comandi.js`, `stile.css:100-102` |
| zona stick | 60% sinistro (mancini: dal 40% in poi) | `comandi.js` pointerdown |
| doppio tocco | < 320 ms e < 70 pt | idem |
| mouse bloccato | corsa 0,3 del lato corto (min 120 px); zona morta **radiale** 0,05; evento tagliato a ±120; salto isolato scartato se >40 e >8×(media+2), media 0,3 | `mira.js` |
| mouse libero (ripiego) | corsa 0,35; min 120 | `comandi.js:28-32` |
| inclinazione | virata piena 32°, beccheggio 22°; piatto se hypot(x,y)<0,3; ricentra con tocco <250 ms e <10 pt e a volo fermo | `comandi.js` |
| autofuoco | solo il bit 16: coni e portata stanno nella simulazione | |
| vibrazione | Full 1, Light 0,5, Off 0; sparo col controller 0,12 ogni 120 ms; eventi 0,12-1 per 12-500 ms | `comandi.js:18`, `main.js:1753-1944` |
| arrotondamento | `Math.round`: i mezzi vanno verso +∞; `round()` di GDScript va via da zero → usare `floori(x*100+0.5)` | `comandi.js:275` |

**Opzioni CONTROLS:** Vibration (Full/Light/Off), Button size (0,85 / 1 / 1,18; di lato mai oltre 1, `main.js` ~375), Left-handed, Tilt steering. In FLIGHT: Easy flight, Invert up/down, Aim help (Easy/Medium/Hard, parte Medium). Chiavi nuove, stessi significati.

### 3.3 Traduzione in Godot
- Autoload `Comandi` con un solo `leggi(delta) -> Dictionary`; simulazione e registro non sanno da dove viene. Ordine di precedenza come oggi: controller/tocco/mouse, poi la tastiera sovrascrive gli assi.
- InputMap: azioni della tabella, tasti per **codice fisico** (AZERTY), `deadzone` 0 e curva nostra. «Un passo»: coda a bit, svuotata dal primo passo di simulazione (`_physics_process`).
- Controller: indici Godot diversi dal browser. `JOY_BUTTON_A=0, B=1, X=2, Y=3, START=6, LEFT_STICK=7, RIGHT_STICK=8, LEFT_SHOULDER=9, RIGHT_SHOULDER=10, DPAD=11..14`; grilletti sono assi 4 e 5.
- Tocco: `InputEventScreenTouch/Drag`, un dito per `index`. I `Button` normali seguono solo il mouse emulato (un dito): in volo serve un `Control` «PulsantiTocco» che gestisce gli indici (turbo + fuoco + stick insieme). Gli eventi emulati si riconoscono con `device == InputEvent.DEVICE_ID_EMULATION` e in volo si ignorano.
- Rilasciare tutto su perdita di fuoco, pausa e `NOTIFICATION_APPLICATION_PAUSED` (oggi `blur`).
- Mouse: `Input.mouse_mode = MOUSE_MODE_CAPTURED`, usare `screen_relative` (non `relative`, che dipende dalla scala). Corsa calcolata nella stessa unità; su Retina `[DA VERIFICARE]`.

### 3.4 Che cosa si risolve rispetto a Safari su iPhone
| Oggi | Godot nativo | Stato |
|---|---|---|
| Niente `navigator.vibrate`: trucco dell'interruttore (`comandi.js` `tocIos`) | `Input.vibrate_handheld(ms, forza)` su iOS (durata da iOS 13) | documentato; resa `[DA VERIFICARE]` |
| Barre di Safari, avviso «Add to Home Screen» | app a tutto schermo (`display/window/ios/hide_status_bar`, `hide_home_indicator`) | documentato |
| Gesti di sistema durante il gioco | `ios/suppress_ui_gesture` (ha effetto solo se l'indicatore Home non è nascosto) | documentato |
| Permesso del sensore chiesto nel tocco | `Input.get_gravity()` su iOS | assi rispetto allo schermo e permessi `[DA VERIFICARE]` |
| Blocco del puntatore incerto su iPad | `MOUSE_MODE_CAPTURED` | iPad col trackpad `[DA VERIFICARE]` |
| Controller solo se il browser lo espone | `get_connected_joypads`, `start_joy_vibration` | vibrazione pad su iOS `[DA VERIFICARE]` |

Se restasse anche una versione web, lì i limiti di Safari restano (`vibrate_handheld` non è supportato).

## 4. Hangar: scena 3D (regola di Davide: MAI un menu 2D)
Fonte: `DECISIONI-DAVIDE.md` «Hangar = scena 3D vera», blocco 55 (`prova-regressioni.mjs:1615`).
```
Hangar (Node3D)
 ├ WorldEnvironment (soffitto scuro, portone chiaro, nebbia 0,004; ReflectionProbe per le vernici)
 ├ Capannone (edificio-hangar.glb; scala = max(1,6; apertura×0,075; distanza camera))
 ├ Pavimento, Pedana (decalcomanie), OmbraMorbida
 ├ Luci: 3 SpotLight3D (la prima con ombra), portone, retro, Pulviscolo (GPUParticles3D)
 ├ PostoAereo (istanza dell'aereo, carrello giù, tre punti)   ├ Bacheca
 ├ Perno/Camera3D   └ CanvasLayer → UIHangar
```
- **Camera** (numeri da `HANGAR`, `hangar3d.js`): campo 44° di lato / 58° in piedi; quota 1,8 + 0,09×distanza; giro 0,16 rad/s, fermo 2,6 s dopo un tocco; mai oltre il 55% della mezza sala (se serve si allarga il campo, max 80°); parte di tre quarti davanti. Con «riduci movimento» non gira.
- **Entrata/uscita:** il vecchio esce di lato in 0,34 s (accelera), il nuovo entra dall'altra parte in 0,6 s (frena), verso dato dalle frecce (`scena.js` `hangarEsce/Entra/Monta`). Caricare il modello con `ResourceLoader.load_threaded_request` e scambiare quando è pronto.
- **Gesti:** trascinare sull'aereo = girarlo (0,012 rad per punto); freccia o scorrimento sul bordo (>50 pt) = cambiare aereo; pinch = zoom (nuovo, da approvare).
- **Sopra la scena restano solo:** chiudi (si deve poter uscire), ◀ nome ▶ con lucchetto (identità dell'aereo), campioni di vernice (effetto immediato), carico CLEAN/ROCKETS/BOMBS/BOTH (solo se il volo lo prevede), pulsante grande (VOLA / BRIEFING / MAPPA), un «i» che apre dati, pilota e nastro. Barre delle prestazioni, testo e medaglie passano dietro «i»: oggi il pannello arriva al 58% dell'altezza (`stile.css:1053`). Proposta: ≤35% in piedi.
- Livrea: tinta sul materiale (`albedo_color` su copia del materiale); carico: nodi agganciati ai punti d'attacco (servono i punti dall'area modelli).
- Si riusa: GLB dell'edificio e degli aerei (A), numeri di camera/transizioni/posa (A), flusso «da dove vengo» di `viaGarage` (A). Texture procedurali di cemento, pedana e ombra: esportarle una volta in PNG (B). Shader del cielo e coni di luce: riscrivere (C).

## 5. Stile anni '40 e Theme
| Ruolo | Colore oggi | Fonte | Contrasto (calcolato) |
|---|---|---|---|
| fondo | `#0d1418` | `stile.css:9` | |
| testo | `#f2e6c8` | `:10` | 14,98 sul fondo |
| secondario | `#8da2a8` | `:10` | 6,96 sul fondo; **2,04 su blu `#3f6f8c`: vietato** |
| accento, via | `#ffb53d`, `#ffc957→#e3920f` | `:10`, `:212` | testo `#0f1a20`: 11,56 / 7,05 |
| nemico, danno | `#ff5a3d` | `:10` | 6,0 |
| acciaio | `#3e5866→#1d2d36` | `:209` | crema su `#1d2d36`: 11,39 |
| strumenti | ottone `#b8925a`, crema `#efe4c4`, quadrante `#15130f`, lancetta `#ff9a2e` | `hud.js:34` | |

Vincolo di Davide (9/12, commento in `stile.css` ~208): **niente marrone o rosso dominante, niente ruggine**.

| Carattere | Uso | Licenza (repo `google/fonts`, `ofl/…/OFL.txt`, 22/12/2026) | Testo nel repo |
|---|---|---|---|
| Stardos Stencil | radio, nomi | OFL 1.1, nome riservato «Stardos» | sì |
| Courier Prime | radio | OFL 1.1 | sì |
| Barlow Semi Condensed | radio in volo | OFL 1.1 | sì (`LICENZA-barlow.txt`) |
| Saira Stencil One | titoli | OFL 1.1 | **no** |
| Chakra Petch | interfaccia | OFL 1.1 | **no** |
| IBM Plex Mono | briefing | OFL 1.1, nome riservato «Plex» | **no** (`CREDITS.md:111` cita un file che non c'è) |
| Noto Sans JP ridotto | giapponese | OFL 1.1 | **no** |

La OFL permette di includere i caratteri in un'app (anche venduta), non di venderli da soli; vanno portati copyright e licenza (schermata Crediti). Un file modificato (sottoinsieme) non può usare un eventuale nome riservato. Godot legge TTF, OTF, WOFF, WOFF2: i file si riusano. Georgia (`hud.js:35`, cinegiornale) è di sistema: **sostituire**. Proposta: 3 famiglie (Saira Stencil titoli, Chakra Petch interfaccia, Courier Prime radio e documenti), Noto JP come riserva; togliere IBM Plex Mono e Stardos.

**Theme unico** `tema/aurora.tres`: `default_font`, `default_font_size = 17`; variazioni `PulsanteVia`, `PulsanteLamiera`, `PulsanteTondo`, `PannelloCarta` (documenti), `PannelloAcciaio`, `ContatoreHUD`, `RigaRadio`; `StyleBoxTexture` a nove riquadri per lamiera con ribattini; colori in un solo script `tema/colori.gd` (anche per i `_draw`).
**Buttare:** `ruggine.webp` (non usata, solo citata a `stile.css:195`), le gradazioni CSS copiate, il marchio SVG con filtri (ridisegnarlo o esportarlo), Georgia. **Tenere:** `lamiera.webp` (B), icone e sagome (rifarle in SVG), mappa SVG dei filmati.

**Regole misurabili (proposta, controllabili da test):**
| Regola | Soglia |
|---|---|
| area toccabile | ≥ 44×44 pt; in volo ≥ 56, FIRE ≥ 96; stacco ≥ 8 pt |
| testo a 390 pt di larghezza | corpo ≥ 15, secondario ≥ 13, etichette HUD ≥ 12, mai sotto 11 |
| contrasto | testo ≥ 4,5:1; testo ≥ 24 pt e icone ≥ 3:1; HUD con contorno scuro di 2 pt |
| schermo | nulla fuori dall'area sicura a 390×844, 844×390, 820×1180, 1180×820, 1440×900 |
| lingue | zero testi tagliati nelle 7 lingue |
| comandi senza tocco | ogni schermata percorribile con sole frecce/croce, fuoco visibile |

## 6. Albero, autoload, flusso
| Autoload | Compito | Non fa |
|---|---|---|
| `Comandi` | ingressi → `{sx,sy,b}`, dispositivo in uso, vibrazione | regole |
| `Impostazioni` | opzioni su `user://`, segnale `cambiata` | |
| `Navigatore` | pila delle schermate, «indietro» unico | |
| `Profilo` (area servizi/campagna) | carriera, sblocchi, salvataggio | disegno |
| `Audio` (doc. audio) | suoni d'interfaccia, musica | |

```
Principale
 ├ Mondo3D (volo)  |  Hangar (SubViewport solo se deve stare dentro un pannello; di norma scena intera)
 ├ CanvasLayer 1: HUD → AreaSicura
 ├ CanvasLayer 2: PulsantiTocco
 ├ CanvasLayer 3: Schermate (menu, pausa, debriefing…)
 └ CanvasLayer 4: Cinema (bande, filmati, transizioni, radio dei filmati)
```
Flusso: Avvio → Menu ⇄ Hangar; Menu → Campagna → Briefing (⇄ Hangar) → [Filmato] → Volo ⇄ Pausa → Epilogo → Debriefing → (Ripeti | Prossima | Campagna) → [Cinegiornale]. Impostazioni, controlli, crediti si aprono sopra senza perdere il posto. La pausa ferma l'albero (`process_mode`).

**Regola:** l'interfaccia **legge lo stato e manda comandi, non decide**. `StatoVolo` (sola lettura) porta i valori già decisi: `mostra_carrello`, `armi{}`, `famiglia_carico`, `ordine`, `missione_aperta`, `motivo_blocco`. Oggi si decide nell'interfaccia: carrello sotto 350 m (`main.js:1996`), famiglia del carico (`menu.js:1262`), voci di carico (`menu.js:1238`), accesso campagna (`menu.js:208`): spostarli in simulazione/campagna.
Aggiornare i nodi HUD solo quando il valore cambia (come oggi in `aggiornaHud`, `main.js:1973`).
**Interfacce richieste agli altri:** eventi di simulazione (per radio, vibrazione, cinema); posizioni dei bersagli e Camera3D; dati missione e carriera; modelli con punti d'attacco e carrello; testi a chiave; replay dal registro.

## 7. Pacchetti di lavoro (in ordine; nessuna data)
Prove: `godot --headless --path … -s res://prove/x.gd` (uscita 0/1); immagini con `xvfb-run`. Safari/iPhone veri restano a parte.
| # | Pacchetto | Grandezza | Fatto quando | Prova automatica |
|---|---|---|---|---|
| 1 | Unità in pt, area sicura, Theme, caratteri e licenze | M | 5 risoluzioni con area sicura finta senza sbordi | rettangoli di ogni Control; contrasto delle coppie del Theme |
| 2 | `Comandi` (tastiera, mouse, controller) | M | stessi `{sx,sy,b}` del JS | ingressi registrati dal JS → confronto passo per passo, 0 differenze |
| 3 | Tocco multidito e inclinazione | M | fuoco+turbo+stick insieme; mancini; 3 grandezze | eventi touch sintetici; vettori di gravità finti |
| 4 | HUD e radio | G | tutto §2 nei 5 formati | elenco nodi permessi (come blocco 44); zero sovrapposizioni |
| 5 | Navigatore, menu, pausa, impostazioni | G | ogni percorso con sole frecce; opzioni salvate | visita di tutte le schermate, ritorno al via |
| 6 | Hangar 3D | G | cambio aereo, vernice, carico; nessun carico nel Dogfight | stato dei nodi per ogni aereo; foto di confronto |
| 7 | Campagna, briefing, epilogo, debriefing, libretto | G | numeri uguali al JS su voli campione | dati finti → testi attesi |
| 8 | Lingue | M | 7 lingue, chiavi complete, niente testi tagliati | chiavi mancanti = 0; misura delle `Label` |
| 9 | Replay, foto, kill cam, filmati, cinegiornale | M-G | saltabili con tocco, Invio, A | salto e ritorno allo stato giusto |
| 10 | Prove su iPhone vero | S | vibrazione, inclinazione, area sicura, 44 pt confermati | lista manuale (non automatizzabile qui) |

Dipendenze: 1 → 4,5,6; 2 → 3,4; 7 aspetta l'area campagna.

## 8. Difetti di oggi da non riportare
| Difetto | Dove |
|---|---|
| La luce «portone» dell'hangar non viene mai aggiunta: `scena.add(portone, …)` è finito dentro il commento (la scena è stata tarata senza) | `src/grafica/hangar3d.js:241` |
| Tocchi sotto 44 pt: occhio/musica/pausa 40; VIEW 40; chiudi 38 (32 di lato); vernici 38 (34); chip 38 (32); frecce hangar 38 di lato; barra replay alta 32 | `stile.css:52,187,390,1037,1045,1128-1139,1403` |
| Testi da 7 a 9,5 px (armi 7,5) | `stile.css:144` e altri; `stile-40.css` |
| Aiuto incompleto: mancano H e L3 (posto mitragliere), J K L Ctrl R | `index.html:316-375` contro `comandi.js`, `main.js:1369` |
| Carta tattica senza tasto sul controller | `main.js:1372`, `leggiTastoVisuale` |
| Mancini ottenuti specchiando il blocco e ri-specchiando le scritte | `stile.css:107-108` |
| Traduzione che osserva il DOM e riconosce frasi inglesi con espressioni regolari: in Godot chiavi + `tr()` con segnaposto | `src/lingua.js:54-165` |
| Regole decise dall'interfaccia (§6) | `main.js:1996`, `menu.js:208,1238,1262` |
| HUD limitato a 2× di densità | `hud.js:364` |
| Caratteri senza testo di licenza, percorso citato inesistente | `CREDITS.md:111-112,333`; `public/font/` |
| Crediti e aiuto scritti a mano dentro l'HTML (si disallineano) | `index.html:316-468` |

## 9. Da decidere (Davide) e limiti
- Servono sia app installata sia versione nel browser (niente account Apple a pagamento, 22/12): nel browser niente vibrazione e area sicura da calcolare a parte.
- Ridurre a 3 caratteri e spostare i dati dell'hangar dietro «i»: cambia l'aspetto.
- Il verso dell'inclinazione e la sensibilità vanno provati col telefono in mano.
- Non letti per intero: `menu.js`, `hud.js`, `scena.js`; `prova-dispositivi-browser.mjs` e `prova-comandi-browser.mjs` solo nelle parti di controllo. Nessuna schermata è stata vista a video.
