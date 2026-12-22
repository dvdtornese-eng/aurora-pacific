# G0, Godot, Blender e piattaforme

Verificato sul web il 22/12/2026.

## Versioni

- **Godot 4.8 stabile esiste**, dal 10/12/2026: [archivio ufficiale](https://godotengine.org/download/archive/), [release](https://github.com/godotengine/godot/releases/tag/4.8-stable).
- **Blender 5.3 esiste** (5.3.1 dell'8/12/2026). La versione a lungo supporto è la 5.2.

## Che cosa può fare Godot, per piattaforma

| | Desktop (Forward+) | iPhone, iPad, Android (Mobile) | Browser (Compatibility) |
|---|---|---|---|
| Nebbia volumetrica, SDFGI, SSR, SSAO, TAA, FSR2 | sì | no | no |
| Metal, Vulkan, Direct3D 12 | sì | Metal, Vulkan | solo WebGL2 |
| Profondità di campo, scie di particelle | sì | sì, con costo | no |
| GDScript | sì | sì | sì |

**Conseguenza:** il gioco Godot dentro il browser dell'iPhone verrebbe **più povero di quello di oggi**. Restano aperti problemi noti su iOS: [blocco dopo 10-30 minuti di suoni](https://github.com/godotengine/godot/issues/116750), [SubViewport su Safari](https://github.com/godotengine/godot/issues/98325), [schermo congelato](https://github.com/godotengine/godot/issues/126426). La qualità che chiede la direttiva su iPhone passa da **un'app vera**.

## Che cosa serve

| Per | Serve | Costo |
|---|---|---|
| Provare sul proprio iPhone | Mac con Xcode, account Apple gratuito; [l'app scade dopo 7 giorni](https://developer.apple.com/help/account/basics/about-your-developer-account) e si reinstalla | 0 |
| TestFlight e App Store | Apple Developer Program | 99 USD l'anno |
| Google Play | account sviluppatore | 25 USD una volta |
| Steam | Steam Direct | 100 USD a gioco, restituiti dopo 1.000 USD di vendite |

Sul Mac oggi: Xcode 27.3 con i simulatori iOS, Blender 5.3.0, **Godot 4.7.2 (non 4.8) senza i pacchetti di esportazione**, nessun account Apple dentro Xcode, nessun Android SDK. Nel cloud Godot 4.8 si scarica dal sito delle release e funziona, foto comprese.

## Componenti da valutare in G1 e G2

| Componente | Licenza | Giudizio |
|---|---|---|
| Jolt | integrato e predefinito dalla 4.6 | usare |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) 1.1 | MIT | provare; su mobile è sperimentale |
| EffekseerForGodot4 | MIT | provare; gli effetti vanno risalvati dai `.efkproj` |
| SunshineClouds2 (nuvole volumetriche) | MIT | solo desktop; sul telefono nuvole più semplici |
| Oceani open source (RealisticEnvironments, crest-godot, ocean3d-lite) | MIT | riferimento; partire dalle nostre formule |
| [GodotSteam](https://godotsteam.com/) | MIT | in G7 |
| GodotApplePlugins (Accedi con Apple, Game Center) | MIT | in G5-G6 |
| JSBSim | LGPL 2.1 | sconsigliato: licenza problematica su App Store e troppo per un volo accessibile |
| godot-simplified-flightsim | MIT | riferimento per il profilo realistico |

Limite da conoscere: oltre 32-65 km dall'origine i numeri a precisione singola tremano. Si sposta l'origine sul giocatore, senza ricompilare Godot.
