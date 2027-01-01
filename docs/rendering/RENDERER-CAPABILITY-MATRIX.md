# Matrice delle capacità dei renderer (Godot 4.8)

Fonte: documentazione ufficiale 4.8, «Overview of renderers» (https://docs.godotengine.org/en/4.8/tutorials/rendering/renderers.html), «List of features», note di rilascio 4.8 (decal in Compatibility); consultate il 30/12/2026 e ricontrollate l'1/1/2027. Colonna «Qui»: che cosa fa oggi il gioco (codice in `godot/cielo/cielo.gd`, `comune/risoluzione.gd`, `profili/`).

Configurazioni che contano: **Web = Compatibility (WebGL 2)**, l'unica pubblicata; computer = Forward+ (Mac, Windows, Linux, Steam in futuro); telefoni nativi = Mobile (fermi). Non sono stati provati su apparecchi veri i telefoni nativi né Android `[DA VERIFICARE]`.

| Funzione | Compatibility (web) | Mobile | Forward+ | Qui | Alternativa nel browser |
|---|---|---|---|---|---|
| Nebbia di profondità e altezza | sì | sì | sì | sì, con colore dall'aria comune | — |
| Nebbia a volume | **no** | no | sì | solo Forward+ (profilo) | aria calcolata negli shader (`aria.gdshaderinc`) |
| Tonemap | sì | sì | sì | ACES | — |
| Bagliore (glow) | sì | sì | sì | spento nel profilo `web` | emissione >1 nei materiali, abbaglio del sole nello shader |
| Correzioni (adjustment) | sì | sì | sì | spente nel web senza bagliore: la curva la mettono i materiali, e **il cubo colore di `toni.bin` nel browser non si applica** | colore deciso dentro i materiali |
| SSAO | sì (semplificato, dal 4.6) | **no** | sì | solo Forward+ | **da misurare** sul telefono; oggi occlusione cotta nelle mappe `_orm` |
| SSIL, SDFGI, VoxelGI | no | no | sì | profilo alto | cielo come luce d'ambiente |
| SSR | no | no | sì | profilo alto | riflesso calcolato nel mare (`mare.gdshader`) |
| Sonde di riflesso | 2 per mesh | 8 per mesh | senza limite pratico | radianza del cielo | radianza del cielo |
| Decal | sì dal 4.8 (8 per superficie, 64 per vista) | 8 per superficie | sì | non usati | fori e bruciature dei mezzi (da provare) |
| Ombre direzionali | sì (senza PCSS) | sì (senza PCSS direzionale) | sì, PCSS | Forward+/Mobile: atlante 4096/2048. **Nel web spente** (`Cielo.sole_con_ombre`: aerei slavati e disegnati due volte) | sagome a cartoncino sotto gli aerei (`cielo/ombre_aerei.gd`); sui mezzi solo il passaggio luce-ombra e l'occlusione cotta |
| Ombre di contatto (4.8) | no | no | sì | no | — |
| MSAA 3D | sì, senza alpha to coverage | sì | sì | 2x in volo col profilo `web` (`antialias=2`, `scena_volo.gd`) | 4x sul computer da misurare; foglie con alpha scissor restano seghettate |
| FXAA / SMAA | **no** | sì | sì | FXAA con `antialias=1` (profili `low`, `medium`) | — |
| TAA / FSR2 | no | no | sì | TAA + FSR/MetalFX con `antialias>=3` | scala 3D + bilineare |
| Scala 3D / SSAA | sì | sì | sì | gradini 1,0→0,5, web da 0,75 | — |
| Debanding | **no** (tabella «Other features» di «Overview of renderers») | sì | sì | chiesto in `cielo.gd` (nel web non fa niente) | dithering nello shader del cielo |
| Filtro anisotropo | sì | sì | sì | web 2x (`anisotropic_filtering_level.web=1`), altrove il predefinito 4x | 16x costa letture di texture per pixel: non nel telefono |
| Sfocatura di movimento | **no**: Godot non ce l'ha in nessun renderer | no | no (solo con un effetto scritto a mano) | no | nessuna: servirebbe una passata a schermo |
| Profondità di campo | no | sì | sì | solo lontanissimo, Forward+ | — |
| Post a quadrato intero | sì | sì | sì | — | via per un post nel browser |
| CompositorEffect | **no** | sì | sì | nuvole a volume (Forward+) | sagome a carte |
| Particelle GPU | sì | sì | sì | sì | — |
| Scie e collisione SDF delle particelle | no | sì | sì | — | nastri di `effetti/nastri/` |
| Shader di calcolo, `RenderingDevice` | **no** | sì | sì | vietato scriverne il nome come tipo | `ClassDB` + `call` |
| Precisione del colore | RGBA8 | RGB10A2 | RGBA16F | — | dithering, niente sfumature lunghe e scure |
| Profondità | 24 bit, niente Z inversa | 24 bit, Z inversa | 32 bit, Z inversa | il mare si arretra a passi (`passi_profondita`) | — |
| Costo | base basso, cresce molto con pixel e oggetti | medio/medio | base alto, cresce poco | — | pochi oggetti, pochi pixel |

## Che cosa ne segue
1. L'identità deve nascere dentro gli shader (aria, sole, mare, nuvole a carte), non dal post-processing: è l'unica via che vale nel browser.
2. Possibilità aperte nel browser, da misurare prima: SSAO semplificato, decal, MSAA 4x sui computer.
3. Ogni tecnica «solo Forward+» deve avere la sua versione browser con lo stesso aspetto, o non si usa.
