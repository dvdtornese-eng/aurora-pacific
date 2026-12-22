# Wake, 11 dicembre 1941 (mappa `wake`)

Stesso contratto e stessi pezzi di Midway (`MIDWAY.md`); zero sulla pista, 19,2825 N 166,6367 E.

| Dove | Che cosa |
|---|---|
| `godot/dati/mappe/wake.json` + `.bin` | 8,96 km di lato, passo 10 m |
| `godot/isole/dati/wake/` | riquadri `nord`, `sud`, `wilkes` a 3 m, fondale, piante (circa 5,5 MB) |
| `godot/isole/cuoci/atollo.py` | parti comuni alle mappe nuove (Midway resta com'era) |
| `cuoci/cuoci_wake.py`, `wake_contorni.json` | la cottura; i contorni si rifanno con `contorni_atolli.py` (servono le tessere in npz) |

    /opt/venv-mondo/bin/python isole/cuoci/cuoci_wake.py      # da godot/, meno di un minuto, stessi byte a ogni giro

Dentro: V aperta a nord-ovest con Wilkes e Peale staccate, canale nuovo di Wilkes a metà, laguna di 1-5 m, barriera e subito
il fondo, quota massima 6 m, una pista di corallo di 1.505 x 60 m, base Pan American su Peale, strade, piazzole, batterie,
macchia bassa, alberelli (cespugli grandi), sassi sulle spiagge dell'oceano, niente palme.

La pista ha `"tipo": "corallo"`: la dipinge la maschera delle strade, non lo shader dell'asfalto (serve che `isole.gd` la salti).

La spiaggia sud vera sta a (-300, 409): la missione `op1-m2` la mette ancora a z = 650, cioè in mare.

## Da verificare
Lunghezza, orientamento e posto della pista; canali; strade, campi, piazzole, batterie, base Pan American; larghezza della
barriera e fondali. Le coste vengono dall'SRTM di oggi (mosaico Terrain Tiles).

## Prove e foto
`prove/mondo/prova_atolli.gd`. Inquadrature (chiave `"mappa"`): `wake-alto`, `wake-pista`, `wake-laguna`, `wake-peale`.
