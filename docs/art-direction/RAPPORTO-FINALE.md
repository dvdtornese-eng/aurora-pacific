# Rapporto finale — grafica a livello commerciale (fasi 0-6, 30/12/2026)

## A. Esame della repository
Godot 4.8; browser (unica piattaforma pubblicata) su Compatibility/WebGL 2 con motore ridotto; computer su Forward+, telefoni nativi su Mobile (fermi). Profili `ultra/high/medium/low/mobile/web`; scala 3D dinamica; cielo procedurale con sole vero, aria comune negli shader, mare a shader unico, nuvole a volume (Forward+) o a carte (browser), 30 aerei e 44 navi PBR a tre mappe, 60 shader, HUD con quadranti, menu a carte, pagina web propria con barra vera e guasti gestiti. Dettagli e qualità di partenza: `AUDIT-BASE.md`.
Scoperte principali: aria e cielo piatti nel browser; aereo del giocatore poco nitido da dietro; tre linguaggi nell'HUD; effetti di scala diversa; pagina con carattere e oro diversi dal gioco; in Compatibility 4.8 esistono SSAO semplificato e decal non ancora usati.

## B. Skill
Le 5 skill nuove hanno `disable-model-invocation: true`: **non si caricano da sole** in nessun thread (costo fisso zero); si aprono con `/nome` o le leggono gli agenti indicati.

| Competenza chiesta | Esito | Dove |
|---|---|---|
| game-art-direction, stylized-realism, visual-development, cinematic-composition, color-grading-art-direction, visual-quality-review, game-visual-qa, cross-platform-visual-qa, game-accessibility-visual | **nuova, unite** | `art-direction-review` (+ script `foto-giro.sh`) |
| environment-art, world-building-3d | unite | `godot-render-lookdev` (tecnica) + `docs/art-direction/ENVIRONMENT-ART-GUIDE.md` |
| hard-surface-modeling, vehicle-art, environment-modeling, organic-modeling, retopology-and-uv, pbr-texturing, asset-quality-review, gltf-asset-pipeline | **nuova, unite** | `asset-art-pipeline` (regola Sculta/Blender) |
| substance-painter-workflow | **non necessaria** | non installato, niente acquisti: cottura e pittura in Blender, scritto nella skill |
| godot-rendering-engineering, godot-mobile-rendering, godot-webgl-rendering, advanced-lighting-lookdev, screen-space-effects, real-time-reflections, atmospheric-rendering, ocean-rendering, volumetric-clouds-rendering, terrain-and-landscape-rendering, shader-lookdev, performance-art-budget | **nuova, unite** | `godot-render-lookdev` |
| game-animation-art, vehicle-animation, procedural-animation, camera-cinematography, cinematic-gameplay, motion-design-vfx, spatial-audio-design | **nuova, unite** | `cinematic-feel` |
| web-game-experience, web-game-shell-design, webgl-canvas-presentation, browser-dpr-optimization, web-loading-experience, web-fullscreen-and-input, responsive-game-layout, webgl-performance-profiling, web-audio-lifecycle, web-game-ui-integration | **nuova, unite** | `web-game-experience` |
| API generiche di Godot per 3D, shader, particelle, ottimizzazione, import, camera, export, HUD, telefono | **esistenti e sufficienti** | `shader-basics`, `particles-vfx`, `godot-optimization`, `assets-pipeline`, `camera-system`, `export-pipeline`, `hud-system`, `mobile-development` |
| Foto, prove, misure | **esistenti e sufficienti** | `godot-screenshot`, `godot-headless-harness`, `ccgs-perf-profile`, `ccgs-asset-audit`, `ccgs-soak-test` |
| Disegno di interfacce | **esistenti e sufficienti** | `ui-ux-pro-max`, `design-taste-frontend` |
| Materiali, luce, decal (3D generico) | **esistente e migliorata** | `3d-essentials`: corretto «decal non supportati in Compatibility» (falso da Godot 4.8) in `SKILL.md`, `references/decals.md`, `references/common-pitfalls.md` |

Le skill importate non sono state riscritte: lo strato del progetto sta nelle 5 nuove, così le importate restano aggiornabili.

## C. Documenti
Nuovi: `docs/art-direction/` (12 chiesti + `AUDIT-BASE.md`, `VERTICAL-SLICE.md`, questo rapporto), `docs/rendering/` (5), `docs/web-experience/` (7), `docs/quality/` (3).
Aggiornati: `docs/godot/ART-BIBLE.md` (i capitoli visivi spostati in `art-direction`, restano persone e suono), `docs/godot/README.md`, `docs/godot/g1/mondo/ART-MONDO.md`, `docs/godot/PIANO-GATE.md` (collegamenti), registro delle richieste (riga del 30/12), `CLAUDE.md` (una riga).

## D. Agenti
Riutilizzati tutti i 9 agenti fissi, con una riga che indica la skill giusta: mondo e modelli (render, modelli), effetti (sensazione, render), strumenti (pagina web, misure), campagna (identità dell'interfaccia, filmati), audio (suono nello spazio), guardia (i cambiamenti visivi grandi passano dal direttore artistico).
Nuovo: **`direttore-arte`** (Iride): direzione artistica e controllo visivo, giudica foto prima/dopo e tiene la scena campione; scrive solo nei documenti, mai in `godot/`. Ruoli chiesti e chi li copre: ambiente e mezzi → agente mondo3d; render → mondo3d + strumenti; web → strumenti + campagna (interfaccia); technical artist → mondo3d/effetti con le skill nuove; QA visivo → direttore-arte. Nessun agente per skill.

## E. Vincoli tecnici
- **Renderer**: nel browser niente nebbia a volume, SSR, SSIL, SDFGI, TAA, FXAA, SMAA, compositor, scie delle particelle; 8 bit per canale; 2 sonde di riflesso per mesh. Matrice: `docs/rendering/RENDERER-CAPABILITY-MATRIX.md`.
- **Web**: nessun thread, motore ridotto, tetti di peso e memoria che fermano la pubblicazione, DPR ≤ 2, compilazione degli shader al primo uso.
- **Telefono**: 30 fps fissi su iPhone in battaglia; calore; memoria aperta come limite principale su Safari.
- **Modelli**: niente Substance; Meshy solo da foto e coi crediti rimasti; licenze con condizioni scartate; Sculta per geometria nuova, Blender per correzioni e texture.
- **Rischi di costo**: ogni passata a schermo intero, ogni luce in più, nuvole vicine, MSAA 4x e SSAO nel browser vanno misurati prima.

## F. Che cosa manca davvero (da costruire)
Le sei migliorie della scena campione (`VERTICAL-SLICE.md`); foto della pagina d'attesa nei giri; misure su iPhone, iPad e Android veri; prove di Firefox, Edge, Chrome; scelta su SSAO e decal nel browser dopo misura; densità di texel misurata in Blender.

## G. Scena campione consigliata
Battaglia aperta a Midway, mezzogiorno, 90 secondi lungo le sei tappe dei giri. Obiettivi, migliorie, prove e criteri di accettazione in `VERTICAL-SLICE.md`. Aspetta il sì di chi dirige.

## H. Verifiche
| Cosa | Esito |
|---|---|
| Lettura di codice e configurazione (project.godot, export_presets, profili, cielo.gd, risoluzione.gd, scena_volo.gd, mare.gdshader, vernice.gdshader, tema_ui.gd, pagina.html/css/js, pagina_web.gd, CONTRATTI.md) | fatta |
| Foto di partenza | 3 fogli dei giri del 30/12 (run 52665589782: Safari Mac, WebKit iPhone e iPad di lato), guardati; copie nei file del progetto `aurora-pacifico/grafica-3012/` |
| `foto-giro.sh ultimo /tmp/fg main` | eseguito: 3 fogli scaricati, uscita 0 |
| Capacità dei renderer | verificate sulla documentazione ufficiale di Godot 4.8 |
| Godot in locale, `prova.sh`, giri nel browser | **non eseguiti**: in questo lavoro Godot non è installato e nessun file del gioco è cambiato |
| iPhone, iPad, Android veri | **non provati** |
| Errori noti | nessuno introdotto; nessun file in `godot/` toccato |
