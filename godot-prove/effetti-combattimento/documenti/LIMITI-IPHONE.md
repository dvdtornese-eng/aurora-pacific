# Limiti per gli effetti su iPhone (Godot 4.8-stable, Mobile su Metal)

Ricerca del 21/12/2026, nessuna misura su iPhone. **certo** = letto nel codice o nella documentazione; **probabile** = dedotto; **[iPhone]** = da verificare su iPhone. Nei punti, se non è scritto altro, è certo. Sigle in fondo.

| Regola | Numero | Perché | Fonte | Certezza |
|---|---|---|---|---|
| Forza massima del colore | 2,0 | schermo RGB10A2, valori divisi per 2 | FM, RB | certo |
| Bagliore: `glow_hdr_scale` più basso | circa 1 (soglia 1,0) | con 2 (predefinito) un fuoco a 2,0 prende solo metà bagliore | BL, ENV | calcolo certo, resa [iPhone] |
| Materiali che leggono profondità o schermo | 0 | spezzano il passaggio | FM | certo |
| Luci per oggetto | 8 omni + 8 spot | limite fisso | LUCI | certo |
| Decal per oggetto | 8 | le altre spariscono, non scelte per distanza | FM, CULL | certo |
| FogVolume | 0 | solo Forward+ | NEBBIA | certo |
| `custom_aabb` sui MultiMesh | sempre | lo shader muove i vertici | MS | certo |
| `set_instance_*` insieme a `set_buffer` | mai | rilettura dalla GPU, doppio invio | MS | certo |
| Interpolazione fisica sui nodi effetto | spenta | mescola anche i dati di nascita | MI | certo |
| `instance uniform` | ≤16; ≤4096 oggetti (65536/16) | posti riservati | SH, MAT | certo |
| Texture array | VRAM + alta qualità: 2048² = 5,33 MiB a strato (21,33 non compressa) | ASTC 4x4 | IMG | certo |
| Sovradisegno trasparente | media ≤2,5 schermi, picco ≤6 | le trasparenze si pagano tutte | APPLE; 2,5: GES (blog) | stima |
| Lampi | ≤3 al secondo | epilessia | WCAG | certo |

## 1. Renderer Mobile
- Oltre 2,0 si taglia (con HDR 2D: RGBA16F, senza tetto). `tonemap_white` ≤2; per il bagliore ENV suggerisce soglia 0,9 e intensità 1,5. `prova/palco.gd` usa 1,0 e 0,55. Soglia 0,9 fa brillare anche le superfici al sole.
- `DEPTH_TEXTURE`/`SCREEN_TEXTURE`: solo nei fotogrammi in cui l'oggetto è visibile la GPU salva colore e profondità, copia quello che serve e riapre un passaggio; per lo schermo crea anche le mipmap. A 3 milioni di punti e 4 byte ogni salvataggio o rilettura vale ~12 MB (stima). Col bagliore acceso il colore si salva comunque. La **distorsione** legge lo schermo: stesso costo.
- Le 8 luci sono le più vicine al **centro** dell'oggetto (distanza ÷ raggio×energia): su un mare fatto di una maglia sola, uno scoppio lontano dal centro può restare senza luce.

## 2. MultiMesh (20 float)
- `set_buffer` ricarica tutto a ogni chiamata. `set_instance_*` tiene una copia in CPU e invia blocchi da 512 istanze (o tutto, se sono tanti). (MS)
- Colore e dati custom: 32 bit su Mobile, **16 bit** su Compatibility (a 1024 s il passo è 1 s): lì il tempo di nascita va nei 12 float della trasformazione. (MM, GL)
- Le istanze **non** si ordinano: escono nell'ordine del buffer. Tra oggetti: `render_priority`, poi distanza dal centro dell'AABB. Con AABB enormi l'ordine non segue più l'effetto: `set_sorting_use_aabb_center(false)` e nodo sul punto dell'effetto. (FM, VI)

## 3. GPUParticles3D: scelta confermata, con riserve
- Ogni emettitore registra un passaggio di calcolo, uno di copia e uno se ordina per profondità (PS).
- Indietro non va (`speed_scale` 0–64). In avanti si può saltare (`use_fixed_seed` + `request_particles_process`), risimulando. (GP)
- Segnalati: #126383 e #126738 (Metal 4.8), #122005 (primo fotogramma, 4.7.1), #126089 (Android). Non ho trovato un difetto solo iOS delle particelle.
- Si perde: ordinamento per particella, collisioni. Il vantaggio di velocità **non è misurato**.

## 4. Shader senza scatti
- Dalla 4.4: ubershader e precompilazione (PIPE). A mano: in caricamento mettere in scena **ogni** effetto, con la sua luce e le impostazioni finali; il 2D non si precompila.
- In 4.8 la cache delle pipeline Metal è **disattivata** (MTL): scaldare a ogni avvio.
- Accendere **Shader Baker** nell'esportazione iOS (spento di partenza, serve l'editor su Mac). Il difetto #124088 è corretto in 4.8 (#125864).
- Le specialization constants le usa il motore (numero di luci, MultiMesh), non i nostri shader (probabile). `instance uniform`: niente texture né array. Array uniform: 16 byte per elemento (usare `vec4`), senza valore di partenza. (SH)
- Provare iOS con 4.8, non 4.7: un difetto Metal sulle trasparenze (#124186) è corretto lì (#124341).

## 5. Texture
- Il nostro foglio (2 strati 2048²) = 10,7 MiB; i sei fogli = 64 MiB (256 se non compressi). 1024² = 1,33 MiB a strato. (IMG)
- Per gli array il valore di partenza è «Lossy» = **non compressa** in memoria: impostare VRAM e `high_quality`. In automatico le mappe RG diventano ASTC 6x6. (TA)
- Gli array **non hanno `size_limit`** e Godot non ha importazioni per piattaforma: per i profili bassi servono file separati. Lo streaming delle texture non copre gli array.
- 16 campionatori: su A13+ Metal ne dà 1024 (MTLP).

## 6. Sovradisegno e precisione
- Apple non pubblica un tetto. La rimozione delle superfici nascoste non vale per le trasparenze; salvare e rileggere è il grosso della banda; meglio i 16 bit (APPLE).
- Uno strato a schermo pieno: 2556×1179 = 3,0 milioni di punti; con `scala_3d` 0,75 = 1,7 (calcolo).
- `mediump`/`lowp` nei nostri shader: su Metal **non fanno nulla** (SPIRV-Cross per MSL ignora RelaxedPrecision) (probabile). La luce del motore usa già i 16 bit.

## 7. EffekseerForGodot4
1.80.7 (9/8/2026, pre-release; stabile 1.80.5.1), MIT, iOS sì, compilato per 4.6+; 4.8 e Mobile non dichiarati. Particelle morbide e distorsione leggono profondità e schermo. (EFF) **Giudizio: non ci serve; semmai una prova isolata.**

## 8. Accessibilità
- Lampo: variazione di luminanza ≥10% e ritorno (parte scura sotto 0,80), o rosso saturo. Ammesso oltre 3/s solo sotto 0,006 steradianti (su iPhone a 30 cm ~6% dello schermo, stima). (WCAG)
- Con «Riduci movimento» limitare zoom e moto periferico; con «Attenua luci lampeggianti» (`MADimFlashingLightsEnabled`) ridurre i lampi (HIG, FLASH). Scossa regolabile fino a zero (XAG). Mai scrivere «sicuro per epilettici» (GAG).
- Godot **non legge queste impostazioni su iOS** (solo Android, macOS, Windows): opzioni nel gioco più un piccolo plugin. (DS)

## Da verificare sull'iPhone vero (in ordine; il simulatore non fa girare Mobile, #126451)
1. **Memoria e fotogrammi con 4.8**: la modalità «Barriers» di Metal aggiunge 300–800 MB su un iPhone 14 (segnalazione di un utente, #126738). Confrontare con `DEVICECTL_CHILD_GODOT_MTL_SYNC_MODE=none`. Non è un'impostazione del progetto.
2. Scena peggiore (più scoppi vicini): tempo GPU in Xcode, anche dopo 10 minuti di caldo.
3. Primo scoppio dopo installazione pulita: scatti e contatori delle pipeline.
4. Bagliore, soglia e scala.
5. Bande nel fumo scuro (10 bit dimezzati).
6. Luce degli scoppi sul mare.
7. Effetto di `mediump`; lettura di «Riduci movimento».

## Sigle
G = https://github.com/godotengine/godot/blob/4.8-stable/ · R = G+servers/rendering/renderer_rd/ · D = https://github.com/godotengine/godot-docs/blob/master/tutorials/ (10/12/2026) · #N = https://github.com/godotengine/godot/issues/N (o /pull/N)
- FM R+forward_mobile/render_forward_mobile.cpp · RB, MS R+storage_rd/render_scene_buffers_rd.cpp, mesh_storage.cpp · PS, MAT R+storage_rd/particles_storage.cpp, material_storage.cpp · BL R+shaders/effects/blur_raster.glsl
- CULL, MI G+servers/rendering/renderer_scene_cull.cpp, storage/mesh_storage.cpp · SH G+servers/rendering/shader_compiler.cpp, D+shaders/shader_reference/shading_language.rst
- ENV, MM, GP, VI, DS G+doc/classes/ Environment, MultiMesh, GPUParticles3D, VisualInstance3D, DisplayServer (.xml) · GL G+drivers/gles3/storage/mesh_storage.cpp
- MTL, MTLP G+drivers/metal/rendering_device_driver_metal.cpp, metal_device_properties.cpp · TA G+editor/import/resource_importer_layered_texture.cpp
- LUCI, NEBBIA, PIPE, IMG D+3d/lights_and_shadows.rst, 3d/volumetric_fog.rst, performance/pipeline_compilations.rst, assets_pipeline/importing_images.rst (streaming: rendering/texture_streaming.rst)
- APPLE https://developer.apple.com/videos/play/wwdc2020/10632
- GES https://gessura.com/polycount-budgets
- EFF https://github.com/effekseer/EffekseerForGodot4/releases
- WCAG https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html
- HIG https://developer.apple.com/design/human-interface-guidelines/accessibility · FLASH https://developer.apple.com/documentation/mediaaccessibility/flashing-lights
- XAG https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/117 · GAG https://gameaccessibilityguidelines.com/avoid-flickering-images-and-repetitive-patterns
