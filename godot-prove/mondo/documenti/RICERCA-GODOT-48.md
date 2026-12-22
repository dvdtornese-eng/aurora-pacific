# Ricerca: cosa permette la grafica di Godot 4.8 (soprattutto su iPhone)

Ricerca del 21/12/2026. Godot 4.8 stabile è del 10/12/2026 [F3]. Nessuna prova su un telefono: è tutto da fonti.
`[F..]` = fonte (indirizzo e data in fondo). `[DA VERIFICARE]` = non confermato. "Parere" = valutazione nostra.

## I 10 fatti che cambiano il progetto

1. **Su iPhone si usa il renderer Mobile**, che non ha SSAO, SSR, SSIL, SDFGI, VoxelGI, nebbia volumetrica, TAA, FSR 2 [F1]. Riflessi del mare, foschia, nuvole e ombre di contatto vanno nei nostri shader.
2. **Il colore è a 10 bit (RGB10A2): la luminosità si ferma a circa 2,0** [F2][F4]. "HDR 2D" passa a 16 bit ma costa banda [F2].
3. **Per disegnare a risoluzione ridotta e ingrandire, su iPhone restano il bilineare e MetalFX spaziale**: FSR 1, FSR 2 e MetalFX temporale non valgono in Mobile [F5]. Nel progetto iOS esportato MetalFX può non essere collegato (bug visto in 4.7.2, rimedio a mano in Xcode) [F6].
4. **Leggere `screen_texture`/`depth_texture`, il bagliore e la profondità di campo costano**: spezzano il lavoro "a tessere" della GPU [F2]. Il mare che li usa va provato sul telefono.
5. **Shader baker su iOS: lasciarlo spento.** In 4.8 un iPad con A12Z va in crash all'avvio se è acceso (issue aperta) [F9]; e in 4.8 probabilmente non produce nemmeno i file compilati [F10].
6. **Di base il gioco gira a 120 fps sui ProMotion** e scalda [F14][F15]. Conviene `display/window/ios/allow_high_refresh_rate=false` (60 fps) o un tetto scelto.
7. **Mappe da 30-60 km: precisione singola + "origine mobile"** (si sposta il mondo, non l'aereo). `precision=double` chiede di ricompilare editor e modelli di esportazione e pesa sui telefoni; gli shader restano comunque a precisione singola [F27].
8. **Terrain3D (MIT) va con 4.8, ma iOS/Metal non è garantito** [F18][F19]. Parere: per isole viste dall'aereo, griglia o clipmap nostra.
9. **Non abbiamo trovato un benchmark pubblicato di un gioco 3D di volo/oceano su iPhone.** La prima cosa è misurare un prototipo sul telefono vero.
10. **Novità 4.8 utili:** nodo Trail3D (scie, anche su Mobile) e caricamento graduale delle texture (sperimentale) [F3][F7][F8]. **Web:** solo renderer Compatibility, niente WebGPU [F1][F28].

## 1. Renderer Mobile contro Forward+ [F1] (dove non è indicato altro)

| Funzione | Mobile | Forward+ | Note / limiti |
|---|---|---|---|
| Ombre del sole a cascate (PSSM 2 o 4) | sì | sì | [F11] |
| Ombre morbide PCSS dal sole | **no** | sì | da omni/spot: sì in entrambi |
| Ombre di contatto (nuove in 4.8) | **no** | sì | [F3] |
| SSAO, SSIL, SSR, SDFGI, VoxelGI | **no** | sì | SSAO c'è anche in Compatibility |
| LightmapGI | sì | sì | si "cuoce" solo nell'editor |
| Nebbia a distanza e a quota | sì | sì | |
| Nebbia volumetrica e quindi FogVolume | **no** | sì | FogVolume ne fa parte (deduzione) |
| TAA, FSR 2, MetalFX temporale | **no** | sì | [F5] |
| MetalFX spaziale | sì | sì | solo Metal [F5][F6] |
| MSAA 3D, SMAA, FXAA, SSAA | sì | sì | |
| Bagliore (glow) | sì | sì | dal 4.6 miscela "Screen", prima del tonemap [F12]; formato interno dei livelli [DA VERIFICARE] |
| Correzione colore (LUT) | sì | sì | va spenta se si usa l'uscita HDR [F13] |
| Profondità di campo | sì | sì | su Mobile passata a pixel, costosa [F2] |
| CompositorEffect, compute shader | sì | sì | compute "con penalità sui telefoni vecchi" |
| `screen_texture`, `depth_texture` | sì | sì | vedi fatto 4 |
| `normal_roughness` | **no** | sì | |
| Buffer colore | RGB10A2 (RGBA16F con HDR 2D) | RGBA16F | profondità 24 bit contro 32; z-fighting a grande distanza da provare [DA VERIFICARE] |
| Luci per mesh | 8 omni + 8 spot, 256 in vista | 512 per cluster | 8 direzionali; limiti fissi [F11] |
| Decal | sì, 8 per superficie | sì | |
| ReflectionProbe | 8 per mesh | 64 (fino a 256) | |
| GPUParticles3D, scie di particelle, Trail3D | sì | sì | Trail3D: colori dei vertici limitati a 0-1 [F8] |
| Texture streaming (4.8, sperimentale) | sì | sì | solo 3D, texture importate come "Streamed" [F7] |
| Occlusion culling | sì | sì | su grandi spazi aperti rende poco: meglio LOD e distanze di visibilità [F16] |
| Visibility range (HLOD) | sì | sì | su ogni GeometryInstance3D [F16] |
| MultiMesh | sì | sì | un solo disegno, niente culling/LOD per singola copia; il limite di luci vale per tutto il blocco [F17] |
| Risoluzione variabile (VRS) | inutile su iPhone | | le GPU Apple non erano supportate (nota del 2023) [F20] [DA VERIFICARE] se cambiato |
| Risoluzione dinamica automatica | no | no | si può cambiare `scaling_3d_scale` da codice [F2] |
| Uscita HDR | sì (iOS con Metal) | sì | non compatibile con tonemap Filmic/ACES [F13] |

Sul limite 2,0 c'è una segnalazione contraria (buffer a 10 bit anche con HDR 2D, 2025) [F21] [DA VERIFICARE].

## 2. iOS

| Tema | Cosa si sa |
|---|---|
| Driver | Metal nativo (Metal 4 su iOS 26+, altrimenti Metal 3); MoltenVK come riserva [F2] |
| Minimi | iOS 15 (Vulkan), iOS 16 (Metal); chip A12 per Mobile/Forward+, consigliato A14 [F22][F23] |
| Impostazione renderer | su telefono vale `rendering_method.mobile`, non `.ios` [F24] |
| Shader | dal 4.4 ubershader e precompilazione pipeline; non cambiare MSAA e simili durante il gioco [F25] |
| 120 Hz | attivi di base; in Risparmio energetico lo schermo va a 60 [F14][F15] |
| Memoria | Apple non pubblica il limite per app; c'è il permesso "increased memory limit" [F29]. Misure di terzi (non Godot): iPhone 8 GB circa 3,4 GB senza, 6,1 con [F30] |
| Dimensione app | nessun numero affidabile trovato [DA VERIFICARE]; si riduce ricompilando i modelli di esportazione [F31] |
| Calore | nessuna misura in gradi trovata; leve: 60 o 30 fps, ombre semplici, `scaling_3d_scale` [F14] |

**Problemi noti (GitHub, stato al 21/12/2026)**

| Issue | Cosa | Stato |
|---|---|---|
| #125691 [F9] | baker acceso: crash/shader rifiutati su A12/A13 | **aperta** |
| #126451 [F32] | simulatore iOS 27.2: Mobile non parte | aperta [DA VERIFICARE]; provare su telefono vero |
| #126101 [F33] | crash alla chiusura forzata (4.8 rc) | corretta prima di 4.8 |
| #124186 [F34] | disegno errato con Metal (4.7) | corretta in 4.8 |
| #125478 | immagine bloccata su iPhone 120 Hz (4.7) | corretta in 4.8 [F35] |
| #125103 [F36] | descrittori di file persi (4.6/4.7) | in 4.8 [DA VERIFICARE] |
| #124068 [F6] | MetalFX non collegato | chiusa senza correzione; in 4.8 [DA VERIFICARE] |

Evitare C# su iOS: esportazione sperimentale [F37].

**Per esportare:** un Mac con Xcode, i modelli di esportazione, Team ID e Bundle ID [F37]. Invio ad App Store: oggi Xcode 26+, da aprile 2027 Xcode 27 [F38]. Programma sviluppatori 99 USD l'anno [F39]. Gratis si prova sul proprio telefono: l'app scade dopo 7 giorni, niente TestFlight [F40].

## 3. Prestazioni pubblicate

M = misura pubblicata, D = dichiarazione, V = voce. Quasi tutte in 2D o non paragonabili al nostro gioco.

| Tipo | Dispositivo | Cosa | Numero | Fonte |
|---|---|---|---|---|
| M | iPhone 13 Pro, 4.7.2 e 4.8 | 3D, oggetti mossi da GDScript, Mobile | 9.500 a 120 fps; 16.200 a 60 | [F15] |
| M | iPhone 14 Pro | app 2D | Mobile 118,9 fps (p95 8,8 ms); Compatibility circa 66 | [F24] |
| M | iPhone 16 Pro Max, 4.7.2 | puzzle 2D, primo avvio col baker | da 5,25 a 1,79 s (ma interfaccia vuota su installazioni nuove) | [F42] |
| M | Galaxy A15 | stesso gioco 2D | da 17 a 53 fps togliendo shader del cielo e bagliore | [F42] |
| M | iPhone SE 2020, 4.7 | 2D, sprite a 60 fps | 256.000 (test di un concorrente) | [F43] |
| M | Pixel 8 Pro | demo 3D, Mobile | da 33 a 43 fps ottimizzando gli shader | [F44] |
| M | telefono Android, 1440x3168 | mondo 3D, una sola lettura | 54 fps con blocchi di 130-148 ms | [F45] |
| D | Android (vari) | sparatutto 3D, Compatibility | 60-120 fps (obiettivi per fascia) | [F46] |
| D | iPhone 15 Pro Max | villaggio 3D | telefono caldo a 120 fps; i ms sono misurati su Mac | [F14] |

Nota: in una versione non precisata il driver Metal dava tempo GPU = 0; misurare con Xcode/Instruments [F14].

## 4. Terreno

| Scelta | Versione / licenza | iOS, Mobile | Giudizio (parere) |
|---|---|---|---|
| Terrain3D 1.1.0 (30/10/2026) | Godot 4.5-4.8+, MIT, C++ (GDExtension), fino a 65,5 km, 32 texture, 10 LOD [F18] | Mobile Vulkan pieno; Metal "non chiaro"; iOS "risulta funzionare" (dato vecchio, 4.2), libreria forse da compilare [F19] | utile per modellare e confrontare |
| Nostro (mesh per isola o clipmap) | nostro | solo ciò che usiamo | **consigliato**: isole viste dall'alto, poco terreno, niente dipendenze native |

## 5. Oceano, nuvole, cielo, effetti (solo per confronto)

| Tema | Progetto (licenza) | Stato | Mobile/iOS |
|---|---|---|---|
| Oceano FFT | 2Retr0/GodotOceanWaves (MIT) [F47] | 2024, errori aperti su 4.4/4.7.1 | pensato per PC |
| Oceano+cielo | itzMeerkat/Godot-RealisticEnvironments (MIT) [F48] | Godot 4.8 | solo Forward+ |
| Oceano | EthanCS/crest-godot (MIT) [F49] | 4.6, C# | Mobile dichiarato; C# da evitare su iOS |
| Nuvole | Bonkahe/SunshineClouds2 (MIT) [F50] | 2.7, aggiornato 27/09/2026, supporto Metal | Mobile [DA VERIFICARE]; da alleggerire |
| Nuvole | BinarySemaphore/clouds_little_planets (MIT) [F51] | 4.6+, compositor | [DA VERIFICARE] |
| Cielo | TokisanGames/Sky3D (MIT) [F52] | 2.1 (maggio 2026), GDScript | Mobile e Compatibility dichiarati |
| Effetti | EffekseerForGodot4 (MIT) [F53] | stabile 1.80.5.1 (07/2026); 4.8 non dichiarato | libreria iOS arm64 inclusa; i demo sono CC-BY |
| Effetti | GPUParticles3D + Trail3D (nel motore) [F8] | 4.8 | sì; parere: partire da qui |

## 6. Coordinate grandi [F27]

| Distanza dall'origine | Passo del numero (singola) | Consiglio della documentazione |
|---|---|---|
| 4-8 km | circa 0,5 mm | limite per terza persona |
| 16-32 km | circa 1,9 mm | limite per vista dall'alto |
| 32-65 km | circa 3,9 mm | limite per qualunque 3D |

- Parere: mappa 60 km centrata (±30 km) da sola non basta per aerei visti da vicino: origine mobile (spostare tutto ogni pochi km).
- Mare e nuvole: nello shader usare coordinate relative alla camera e onde "avvolte" (modulo del periodo); anche con la doppia precisione gli shader restano in singola [F27].
- Attenzione a GPUParticles3D con coordinate non locali e al mapping triplanare lontano dall'origine [F27].

## 7. Web

Con 4.8 il web usa **solo il renderer Compatibility** (WebGL 2); niente Mobile né Forward+, niente WebGPU ufficiale [F1][F28].

## Da provare subito sul telefono (parere)

1. Mare a tutto schermo con e senza lettura di profondità/schermo; bagliore acceso e spento.
2. 60 fps con `scaling_3d_scale` 1,0 / 0,75 / MetalFX spaziale; 10 minuti di gioco per il calore.
3. Ombre del sole a 2 cascate; z-fighting con camera che vede a 40 km.
4. Primo avvio e scatti alla prima esplosione (baker spento, "riscaldamento" degli effetti).

## Fonti (senza data di pubblicazione = lette il 21/12/2026)

- [F1] https://docs.godotengine.org/en/4.8/tutorials/rendering/renderers.html
- [F2] https://docs.godotengine.org/en/4.8/engine_details/architecture/internal_rendering_architecture.html
- [F3] https://godotengine.org/releases/4.8 e https://raw.githubusercontent.com/godotengine/godot/4.8-stable/CHANGELOG.md (10/12/2026)
- [F4] https://docs.godotengine.org/en/4.7/classes/class_environment.html
- [F5] https://raw.githubusercontent.com/godotengine/godot/4.8-stable/servers/rendering/renderer_viewport.cpp
- [F6] https://github.com/godotengine/godot/issues/124068 (01/10/2026)
- [F7] https://docs.godotengine.org/en/4.8/tutorials/rendering/texture_streaming.html
- [F8] https://docs.godotengine.org/en/4.8/tutorials/3d/using_trail_3d.html
- [F9] https://github.com/godotengine/godot/issues/125691 (21/11/2026, commento 13/12/2026)
- [F10] https://github.com/godotengine/godot/pull/126543 (unita il 16/12/2026, per la 4.9)
- [F11] https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html
- [F12] https://github.com/godotengine/godot/pull/110671 (15/10/2025)
- [F13] https://docs.godotengine.org/en/stable/tutorials/rendering/hdr_output.html e https://godotengine.org/article/hdr-output-arrives-in-godot-4-7/ (23/04/2026)
- [F14] https://ahmetbalaman.com/en/blog/godot-mobile-game-performance-iphone-overheating-en/ (24/09/2026)
- [F15] https://shipth.is/docs/guides/godot-120-fps-mobile
- [F16] https://docs.godotengine.org/en/stable/classes/class_occluderinstance3d.html
- [F17] https://docs.godotengine.org/en/stable/classes/class_multimesh.html
- [F18] https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable (30/10/2026)
- [F19] https://terrain3d.readthedocs.io/en/latest/docs/platforms.html
- [F20] https://docs.godotengine.org/en/stable/tutorials/3d/variable_rate_shading.html
- [F21] https://github.com/godotengine/godot/issues/108757 (18/07/2025)
- [F22] https://docs.godotengine.org/en/4.8/about/system_requirements.html
- [F23] https://github.com/godotengine/godot/pull/114098 (minimo A12 per Mobile/Forward+)
- [F24] https://ballioz.com/blog/godot-ios-metal-120hz (17/11/2026)
- [F25] https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html
- [F27] https://docs.godotengine.org/en/stable/tutorials/physics/large_world_coordinates.html e https://godotengine.org/article/emulating-double-precision-gpu-render-large-worlds (17/10/2022)
- [F28] https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html
- [F29] https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit
- [F30] https://github.com/seedds/nxnative/issues/147 (11/2026)
- [F31] https://docs.godotengine.org/en/stable/engine_details/development/compiling/optimizing_for_size.html
- [F32] https://github.com/godotengine/godot/issues/126451
- [F33] https://github.com/godotengine/godot/issues/126101 (12/2026)
- [F34] https://github.com/godotengine/godot/issues/124186
- [F35] https://github.com/godotengine/godot/issues/125478 e PR /pull/121392
- [F36] https://github.com/godotengine/godot/issues/125103
- [F37] https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html
- [F38] https://developer.apple.com/app-store/submitting/
- [F39] https://developer.apple.com/programs/whats-included
- [F40] https://developer.apple.com/help/account/basics/about-your-developer-account
- [F42] https://glitchless.gg/starlift-case-study.md (10/2026, gioco di chi scrive)
- [F43] https://buoy.gg/blog/engine-race-iphone (16/10/2026)
- [F44] https://developer.arm.com/community/arm-community-blogs/b/mobile-graphics-and-gaming-blog/posts/optimizing-3d-scenes-in-godot-on-arm-gpus-part-2 (10/07/2025)
- [F45] https://www.organokov.com/blog/aava-game (29/11/2026)
- [F46] https://wirefrag.com/blog/02-hunting-the-8ms-budget/ (16/11/2026)
- [F47] https://github.com/2Retr0/GodotOceanWaves
- [F48] https://github.com/itzMeerkat/Godot-RealisticEnvironments
- [F49] https://github.com/EthanCS/crest-godot
- [F50] https://github.com/Bonkahe/SunshineClouds2 (ultimo invio 27/09/2026)
- [F51] https://github.com/BinarySemaphore/clouds_little_planets
- [F52] https://github.com/TokisanGames/Sky3D
- [F53] https://github.com/effekseer/EffekseerForGodot4
