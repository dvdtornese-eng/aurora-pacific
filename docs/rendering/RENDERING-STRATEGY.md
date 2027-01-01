# Strategia di render

Base: `RENDERER-CAPABILITY-MATRIX.md`. Regole del codice: `godot/CONTRATTI.md` §10-11. Aspetto: `docs/art-direction/`.

## Principio
**Un'identità, tre livelli di costo.** Si progetta per il browser su iPhone; il computer aggiunge qualità (volume, SSAO, ombre più fini), mai un altro aspetto. Il confronto si fa con le stesse inquadrature sui profili `web` e `high`.

## Luce
Un sole, cielo come luce d'ambiente e riflessi (radianza), esposizione calcolata dall'altezza del sole. Niente luci di riempimento; luci dei lampi a numero chiuso (`luci_lampo_max`).

## Ombre
Una luce direzionale con cascate (2 nel web, distanza 600 m); ombre fini sui mezzi solo dove il profilo lo dice (`mezzi_ombre_fini`). Lontano le ombre le danno l'occlusione cotta e l'aria. Ombre delle nuvole sul mare dentro lo shader del mare.

## Materiali
Un materiale condiviso per famiglia (`mezzi/materiali/vernice`, `vetro`, `elica`, `abitacolo`; mare e isole hanno il loro). Due strade nello stesso file con `CURRENT_RENDERER`: nel browser luce semplificata (`browser.gdshaderinc`), niente nebbia di Godot (aria propria). Colori sempre da `colore.gdshaderinc`.

## Complessità degli shader
Il costo per pixel conta più del numero di triangoli nel browser. Regole: letture di texture contate (il mare ha la via `leggero`), conti spostati sul vertice dove l'oggetto è piccolo (l'aria dei mezzi), niente letture dello schermo.

## Ambiente
- **Cielo**: procedurale con tabella cuocita, sole vero, abbaglio e raggi. Da migliorare per primo: strati di foschia e fasce (scena campione).
- **Mare**: shader unico opaco con luce propria, cascate di onde secondo il profilo, scie, schiuma, caustiche, fondale.
- **Nuvole**: volume (Forward+), sagome a carte (browser); la priorità è che le carte non mostrino bordi e che la fila all'orizzonte dia profondità.
- **Terreno e piante**: cuociti, densità per distanza dal profilo.

## Effetti
Particelle a numero chiuso per profilo, fogli animati per fuoco, fumo, flak, acqua; nastri al posto delle scie di particelle nel browser.

## Post-processing
Tonemap ACES, bagliore contenuto (spento nel web), correzioni quasi neutre. Nel browser nessuna passata nuova senza misura; un effetto a schermo si fa con un quadrato a schermo intero o dentro i materiali.

## Risoluzione
Scala 3D dinamica a gradini (`comune/risoluzione.gd`), web da 0,75, mai oltre `pixel_3d_max`; interfaccia sempre a piena risoluzione; DPR del browser limitato a 2. Sui computer TAA + ingrandimento (FSR 1 o MetalFX).

## Bilanci della GPU (obiettivo, da confermare con misure su apparecchi veri)
| Profilo | Obiettivo | Tempo del fotogramma | Note |
|---|---|---|---|
| `web` su iPhone | **30 fps fissi** nella Battaglia aperta (`comune/ritmo.gd` + `pagina.js`) | ≤ 33 ms, p99 entro 33 | la scala 3D scende da sola |
| `web` su iPad e computer | 60 fps | ≤ 16,6 ms | — |
| `medium`/`high` (computer) | 60 fps | ≤ 16,6 ms | — |
| `ultra` | 60 fps su computer forti | ≤ 16,6 ms | — |
La ripartizione per voce (cielo, mare, mezzi, effetti, interfaccia) si misura con `VISUAL-PROFILING-PROCEDURE.md` prima di fissarla `[DA VERIFICARE]`.

## Profili di qualità
I profili esistono già (`godot/profili/*.tres`). Corrispondenza con i livelli chiesti:

| Livello | Profilo | Scala 3D | Ombre | Texture | Effetti / particelle | Riflessi | Nuvole | Antialias | Post |
|---|---|---|---|---|---|---|---|---|---|
| Basso | `low` | 0,8 | 500 m, 2 cascate | metà | 1500, densità 0,6 | cielo | sagome (250) | FXAA (`antialias=1`) | bagliore sì, niente SSAO |
| Telefono/web | `mobile` / `web` | 0,75 | 600 m, 2 cascate | metà (tetto 1024) | 1500, densità 0,75 | cielo, mare proprio | sagome (350) | MSAA 2x in volo | web: niente bagliore |
| Medio | `medium` | 0,85 | 900 m, 2 cascate | piene | 4000 | cielo | volume 0,33 | FXAA | bagliore |
| Alto | `high` | 1,0 (max 3,2 Mpx) | 1500 m | piene | 6000 | + SSR se acceso | volume 0,5 | TAA + FSR/MetalFX | SSAO |
| Ultra | `ultra` | 1,0 (min 0,67) | 2500 m, 4 cascate | piene | 12000 | SSR, SSIL | volume 0,5, 96 passi | TAA | SSAO, SSIL, SSR, nebbia a volume, profondità di campo |

I valori esatti stanno nei file `.tres`: la tabella non li sostituisce. Promessa: stessa identità, non la stessa qualità su ogni piattaforma.
