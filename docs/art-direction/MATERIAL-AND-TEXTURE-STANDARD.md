# Materiali e texture

## Flusso PBR (metallo-ruvidità)
Tre mappe per mezzo, nomi fissi (le mette `godot/mezzi/viste/vestito.gd` dal nome del materiale; i `.glb` non contengono immagini):

| File | Contenuto | Regole |
|---|---|---|
| `<id>_colore.webp` | albedo, sRGB | nessuna luce o ombra dipinta; nero più scuro ~`#1A1A1A`, bianco più chiaro ~`#EDEDED` |
| `<id>_orm.webp` | R occlusione, G ruvidità, B metallo (lineare) | ruvidità che varia (sporco, consumo) è il dettaglio principale; metallo 0 sulla vernice, 1 solo sul metallo nudo |
| `<id>_normali.webp` | normali tangenti (convenzione OpenGL, Y+ come Godot) | pannelli, rivetti, ammaccature fini; `compress/normal_map=1` |

Materiali condivisi in `godot/mezzi/materiali/`: `vernice` (aerei, navi, mezzi), `vetro`, `elica`, `elica_disco`, abitacolo. Un mezzo nuovo usa questi, non un materiale suo. Nel browser la luce dei mezzi la calcola `browser.gdshaderinc` (Compatibility): un cambio alla vernice si guarda sui due renderer.

## Risoluzione
| Mezzo | Computer | Telefono / browser | Tetto nel `.import` |
|---|---|---|---|
| Aereo del giocatore | 4K dove serve | 1K-2K (`_telefono` dove esiste) | 1024 per rilievo e materiali (script `rilievi.mjs`) |
| Altri aerei, navi | 2K | 1K | 1024 |
| Edifici, cannoni | 1K | 512 | 512 |

**Densità di texel coerente**: a pari distanza due mezzi devono avere la stessa nitidezza. Riferimento: ~10 px per cm² sull'aereo del giocatore a 2K `[DA VERIFICARE con misura in Blender]`, gli altri in proporzione alla misura vera.

## Compressione
- In `.import`: `compress/mode=2` (VRAM); ETC2/ASTC attivi (`textures/vram_compression/import_etc2_astc=true`). Le texture estratte da un `.glb` nascono non compresse e pesano cinque volte: il controllo le ferma.
- Su iPhone pesa la misura dell'immagine aperta in memoria, non il download: si riduce il lato, non la qualità del file.
- Immagini con misure nascoste (es. `interfaccia/campagna/carta.png`) sempre senza perdita.

## UV
Nessuna sovrapposizione dove c'è usura diversa; parti simmetriche possono condividere UV solo se le insegne stanno nello strato a parte; margine di 8 px fra isole a 2K; cuciture nascoste sotto e dietro.

## Atlanti e riuso
Un mezzo = un set di tre mappe. Atlanti solo per oggetti piccoli e numerosi (casse, barili, attrezzi di ponte). Le livree storiche cambiano solo `_colore` e arrivano come pacchetto separato.

## Memoria (tetti che fermano la pubblicazione)
Vedi la tabella di `godot/CONTRATTI.md` §11: un aereo con la livrea di serie 7,5 MB da scaricare e 11,5 MB aperto, una nave grande 7,6/9 MB, un edificio 2,8/3,1 MB. Si alleggerisce la risorsa, mai il tetto.

## Controllo
`node godot/strumenti/pacchetti/rilievi.mjs --scrivi` dopo ogni modello nuovo, poi `godot/strumenti/prova.sh`; skill `ccgs-asset-audit` per pesi, nomi e crediti.
