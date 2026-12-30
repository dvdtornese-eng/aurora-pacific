# Accettazione di un modello (mezzo, edificio, cannone)

Si compila per ogni modello nuovo o rifatto, insieme alla lista generale `docs/art-direction/VISUAL-QUALITY-CHECKLIST.md`. Procedimento: skill `asset-art-pipeline`.

## Geometria
- [ ] Misure vere entro l'1,5% (apertura, lunghezza, altezza); muso −z, y in alto, 1 unità = 1 m.
- [ ] Sagoma riconoscibile in nero a 1 km, di profilo e da sotto.
- [ ] Parti mobili coi nomi di `godot/CONTRATTI.md` §7, perno sulla cerniera, nessuna fessura a riposo e a fine corsa.
- [ ] Vani del carrello e della cabina chiusi: nessuno sfondo visibile attraverso.
- [ ] Triangoli entro il tetto (vicino telefono/computer, lontano).

## UV e texture
- [ ] Tre mappe `_colore`, `_orm`, `_normali`; nessuna luce dipinta nel colore.
- [ ] Nitidezza pari a un mezzo approvato della stessa famiglia alla stessa distanza.
- [ ] Nessuna cucitura visibile dai punti di vista del gioco; insegne nitide a 200 m.
- [ ] Texture compresse (`compress/mode=2`, normali `normal_map=1`), tetto 1024 (512 edifici) scritto da `rilievi.mjs`.

## Materiali
- [ ] Materiali condivisi (`vernice`, `vetro`, `elica`…), nessun materiale nuovo senza motivo.
- [ ] Usura coerente con l'epoca; niente bagliore metallico sulle ali.
- [ ] Corretto su Compatibility (browser) e su Forward+.

## Versione lontana e danni
- [ ] `_lontano` con stessa sagoma e stesso tono; cambio a `lontano_da` invisibile.
- [ ] Pezzi che si staccano e rovina (edifici) presenti; rottami ricalcolati (`frantuma.gd`, `scatole.gd`, `prova_rottami` verde).

## Peso e licenza
- [ ] Peso da scaricare e aperto entro i tetti (`CONTRATTI.md` §11).
- [ ] Licenza e autore in `RISORSE.json`; riconoscimenti aggiornati; nessuna licenza con condizioni oltre al credito.

## Foto da allegare
Pose fisse di `prove/modelli/foto.gd` e una in battaglia, accanto a un mezzo approvato; profilo `web` e `high`.
