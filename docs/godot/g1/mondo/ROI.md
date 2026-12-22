# Roi-Namur, 1 febbraio 1942 (mappa `roi`)

Stesso contratto di Midway (`MIDWAY.md`) e libreria di Wake (`WAKE.md`); zero sulla pista di Roi, 9,3969 N 167,4708 E.

| Dove | Che cosa |
|---|---|
| `godot/dati/mappe/roi.json` + `.bin` | 11,52 km di lato, passo 10 m |
| `godot/isole/dati/roi/` | riquadri `roi` (2 m), `ovest` ed `est` (4 m), fondale, piante (circa 3,5 MB) |
| `cuoci/cuoci_roi.py`, `roi_contorni.json` | la cottura e i contorni (Roi e Namur ridisegnate a mano, catene dalle quote) |

Dentro: Roi (circa 1.140 x 1.070 m) spoglia con tre piste di corallo a triangolo, Namur coperta di palme, striscia di sabbia
e strada rialzata, isolotti sulla barriera verso sud-ovest e sud-est, l'isolotto a (-2600, 2600) con «sabbia e tre palme»,
laguna di 30-50 m a sud, oceano a nord.

Punti: `piazzale` è il cemento fra gli hangar; `scivolo_acqua` sta un metro più in là (lo chiede `isole.gd`, a Roi non c'è
scivolo).

## Limiti
Le palme non hanno il cartoncino lontano: oltre il raggio delle piante (900 m sul telefono) Namur è solo dipinta.
Alle ore della missione (alba, sole a 1 grado) tutto è scuro e le righe delle piste a 4.270 m sono tenui.

## Da verificare
Contorni del 1942, misure e posto delle piste, strade, piazzale, piazzole, postazioni, barriera e profondità.

## Prove e foto
`prove/mondo/prova_atolli.gd`. Inquadrature: `roi-alto`, `roi-riga`, `roi-pista`, `roi-namur`, `roi-isolotto`.
