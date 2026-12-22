# JSBSim come motore di volo: valutazione (21 dicembre 2026)

**Raccomandazione: non mettere JSBSim nel gioco. Tenere il modello proprio e usare JSBSim solo come banco di confronto sul computer.** Non è un parere legale.

## Misure
Container Linux, Xeon 2,3 GHz, JSBSim 1.3.3. **Nessuna prova su iPhone o Android.** Dettagli in `jsbsim-p51d.json`.

P-51D, 3864 kg, 67 inHg:

| Misura | Valore |
|---|---|
| Velocità massima a 0 / 3000 / 7600 m | 546 / 679 / 717 km/h |
| Salita iniziale | 21,4 m/s |
| Stallo pulito (CAS) | 174 km/h |
| Rollio a 250 / 350 / 450 / 600 km/h | 60 / 91 / 114 / 142 °/s |
| Virata sostenuta a 300 m | 14,8 s a 405 km/h |
| Raggio minimo istantaneo | 263 m |

Stranezze del modello: a 3000 m i 75 inHg danno meno velocità dei 67; il rollio cresce sempre perché manca lo sforzo sulla barra; la portanza ha un avvallamento tra 11° e 15°. Non ho confrontato i numeri con prove storiche.

| Costo (`strumenti/jsbsim-costo.py`) | Valore |
|---|---|
| Un passo a 120 Hz | 38–57 µs |
| 24 aerei | 110–165 ms per secondo di gioco (11–17% di un nucleo); 40 aerei circa 18–28% |
| Memoria / caricamento per aereo | circa 0,6 MB / 4–5 ms |

## Licenza
- **Libreria: LGPL 2.1 o successiva** ([COPYING](https://github.com/JSBSim-Team/jsbsim/blob/master/COPYING), intestazioni dei sorgenti).
- Il punto 6 permette un gioco chiuso, ma chiede: avviso e copia della licenza, permesso di modificare e di fare ingegneria inversa per il debug, e **o** sorgente della libreria più i file oggetto per ricollegare il gioco (6a), **o** libreria condivisa sostituibile (6b).
- **App Store:** su iOS l'utente non può sostituire la libreria nell'app firmata. Un collaboratore del progetto JSBSim scrive che vede come unica via il 6a: consegnare file oggetto e libreria ([discussione 1171](https://github.com/JSBSim-Team/jsbsim/discussions/1171)). Godot sa trasformare una `.dylib` in framework ([codice](https://github.com/godotengine/godot/blob/master/editor/export/editor_export_platform_apple_embedded.cpp)), ma questo da solo non dimostra la conformità. Compatibilità con le condizioni di Apple: `[DA VERIFICARE]` con un legale.
- **Google Play, Steam, desktop:** con libreria dinamica è la strada usuale; per il plugin Unreal il manutentore indica l'uso commerciale con collegamento dinamico ([discussione 631](https://github.com/JSBSim-Team/jsbsim/discussions/631)).
- **I file degli aerei sono un'altra cosa.** [p51d.xml](https://github.com/JSBSim-Team/jsbsim/blob/master/aircraft/p51d/p51d.xml): «This simulation model is not endorsed by the manufacturer. This model is not to be sold.» **Non va messo in un gioco a pagamento** (né copiato nelle nostre tabelle) senza permesso scritto dell'autore. La stessa frase compare in 40 cartelle di aerei del pacchetto.

## Godot 4.8 e piattaforme
| Integrazione | Stato |
|---|---|
| [GodotJSBSim](https://github.com/lewhfree/GodotJSBSim) | Aggiornata 21/09/2026, di un solo autore; provata con Godot 4.5–4.7. Windows, Linux, macOS, Android dichiarati; **niente iOS**. Android definito «janky» (arrangiato); la voce release punta alla libreria debug |
| [jsbgodot](https://github.com/chunky/jsbgodot) | Ferma dal 2021, Godot 3 |

- Android: NDK, CMake con intestazioni forzate, poi SCons ([istruzioni](https://github.com/lewhfree/GodotJSBSim/blob/main/docs/ANDROID.md)).
- iOS: compilare JSBSim e il ponte con Xcode, scrivere le voci `ios.*`, includere i file XML. Mai provato, che io abbia trovato; le [prove automatiche](https://github.com/JSBSim-Team/jsbsim/blob/master/.github/workflows/cpp-python-build.yml) non compilano per iOS né Android.
- Web: Godot richiede GDExtension compilate apposta e isolamento cross-origin ([guida](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html)); nessun ponte Godot lo offre. [JSBSim.js](https://github.com/csbrandt/JSBSim.js) è un vecchio porting (2022).
- Godot 4.8 e dispositivi veri: `[DA VERIFICARE]`.

## Aerei del Pacifico
Nel pacchetto JSBSim c'è solo il P-51D (BETA), più un B-17 (ALPHA). F4U, A6M, F6F, SBD, TBF mancano. In FlightGear:

| Aereo | Motore di volo | Licenza, qualità |
|---|---|---|
| [A6M2](https://wiki.flightgear.org/Mitsubishi_A6M_Zero) | YASim e JSBSim (il file JSBSim è ALPHA) | GPLv2+, «early production» |
| [F4U](https://wiki.flightgear.org/F4U) | YASim | «early production»; licenza del pacchetto `[DA VERIFICARE]` |
| [F6F](https://github.com/FGMEMBERS/F6F-Hellcat), [TBM](https://github.com/FGMEMBERS/TBM-Avenger) | YASim | GPLv2, copie ferme al 2019 e 2015 |
| SBD | non trovato | `[DA VERIFICARE]` |

GPL non è adatta a un gioco chiuso.

## Ripetibilità
Stessa macchina: risultato identico tra due istanze e tra due processi. **Tra piattaforme non è garantita:** il codice usa seni, coseni e potenze della libreria di sistema e la compilazione non fissa `-ffp-contract=off` ([CMakeLists](https://github.com/JSBSim-Team/jsbsim/blob/master/CMakeLists.txt)). Viola la regola 2 del nostro contratto. Replay da iPhone a PC: `[DA VERIFICARE]`, rischio alto.

## Alternative
| Scelta | Licenza, piattaforme, stato | Nota |
|---|---|---|
| [YASim](https://wiki.flightgear.org/YASim) | GPL, dentro FlightGear | Ricava il volo dalla geometria, va molto ritoccato. Esclusa |
| [Godot Aerodynamic Physics](https://github.com/addmix/godot_aerodynamic_physics) | MIT; Windows, Linux, macOS, Android, niente iOS pronto; aggiornato 21/12/2026 | Superfici su corpi fisici di Godot |
| [Aircraft plugin](https://github.com/wmigor/godot-aircraft-plugin) | MIT; solo GDScript; 31/08/2026 | Basato su VehicleBody3D |
| C++ nostro in GDExtension | nostra | Da fare se GDScript costa troppo; va compilato per ogni piattaforma |

I due addon dipendono dalla scena e dalla fisica di Godot: il contratto chiede un nucleo senza nodi e ripetibile.

## Confronto
| Voce | JSBSim | Modello proprio |
|---|---|---|
| Realismo | Alto come metodo; dipende dal file | Quello che gli diamo; va dimostrato con i dati |
| Accessibilità (Arcade, aiuti) | Aiuti da scrivere sopra | Progettata dentro |
| Danni per parte | Non pronti: il P-51D ha coefficienti dell'aereo intero | Diretti |
| CPU | Misurata sopra; non alleggeribile per aerei lontani senza un secondo modello | GDScript: la misura `prove/prova_costo.gd` |
| Licenza | LGPL; aerei a parte | Nostra |
| Piattaforme | iOS e Web da costruire | Tutte quelle di Godot |
| Messa a punto | Un file e un pilota automatico per ogni aereo, da zero per quelli giapponesi e navali | Poche schede per aereo |

## Quando cambierei idea
Tutte queste insieme: si vuole una modalità simulazione per pochi aerei; il modello proprio non riesce a riprodurre i dati storici; si hanno aerei con licenza adatta (scritti da noi); un legale approva iOS; una prova su iPhone mostra costo accettabile.

## Uso come banco di confronto
Sì: fuori dal gioco non si distribuisce nulla. Serve a controllare che salita, virata e stallo del modello proprio abbiano forma e ordine di grandezza sensati. **Non è la verità storica:** il riferimento restano le prove di volo dell'epoca (`fonti-storiche.md`).
