# Mezzi: aerei e navi

Il percorso tecnico è in `docs/godot/PIPELINE-MODELLI.md`, nomi, tetti e file in `godot/CONTRATTI.md` §7. Qui come devono **apparire**.

## Principio
Un aereo è una macchina progettata e costruita: si deve capire come si apre, dove si sale, dove esce il fuoco. Ogni pezzo visibile ha una ragione storica. Proporzioni dalle quote vere (apertura e lunghezza entro l'1,5%: lo script si ferma se no).

## Parti
| Parte | Deve avere | Difetti tipici da respingere |
|---|---|---|
| Ali | spessore vero del profilo, bordo d'uscita sottile, alettoni e flap staccati con perno sulla cerniera, punte arrotondate a segmenti | ali «a tavola», bordi spessi, fessure aperte a riposo |
| Fusoliera | sezione corretta (tonda, ovale, a goccia), linee dei pannelli nelle normali | ammaccature (manca la mappa delle normali), scaglie sul fianco |
| Cabina e tettuccio | vetro separato (`vetro.gdshader`) con riflesso, telaio, cabina 3D | vetro opaco o a specchio, interno vuoto visibile |
| Motori ed eliche | cofano col suo colore, scarichi anneriti, elica a pale vere da vicino e disco (`elica_disco.gdshader`) in moto | disco opaco, elica ferma a motore acceso |
| Carrello | vani chiusi dentro, gambe e ruote in scala, animazione `carrello` | sfondo visibile attraverso il vano, carrello fuori in volo |
| Armi | canne visibili dove sparano davvero (il fuoco esce dalle canne) | fuoco che nasce dal centro dell'aereo |
| Insegne | strato separato (livree storiche come pacchetti), nitide a 200 m | insegne sgranate o nella posizione sbagliata |
| Danni | pezzi che si staccano (`Pezzo_ala_*`, `Pezzo_coda`), fumo dal punto colpito, edifici con `Rovina` | danni dipinti fissi |

## Usura
Vernice stinta sopra e più pulita sotto; scarichi neri lungo la fusoliera dietro il motore; graffi dove si sale (radice dell'ala, sotto la cabina); sale e polvere. Usura uguale fra mezzi della stessa epoca. **Niente bagliore metallico sulle ali**: il metallo nudo è raro, opaco, solo dove la vernice manca.

## Scala e confronto
Ogni mezzo nuovo si fotografa accanto a uno già approvato della stessa famiglia (caccia con caccia, nave con nave) a pari distanza: stessa nitidezza, stessa usura, stessa luce. Foto con `godot/prove/modelli/foto.gd` (pose fisse, e in battaglia con `--gioco`).

## Lontano
La versione `_lontano` (una mesh, un materiale) deve avere lo stesso tono e la stessa sagoma: il cambio a `lontano_da` non si deve vedere.

## Navi
Linea del ponte e sovrastruttura riconoscibili; scafo con la linea di galleggiamento, scia e onda di prua; ponte di volo con le sue strisce e numeri dove storici. Tetto e catena in `docs/godot/PIPELINE-MODELLI.md` e nelle note sulle navi rifatte in Blender.

## Mai
Modelli «a blocchi», controfigure non dichiarate, modelli con licenze con condizioni (si rifanno: quale attrezzo usare sta in `.claude/skills/asset-art-pipeline/SKILL.md`).
