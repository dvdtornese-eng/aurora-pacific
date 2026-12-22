# Isole tropicali (prova «mondo»)

`isole.tscn` (`class_name Isole`): vulcano con creste erose, piana con pista del 1942, spiagge, laguna, barriera con
passi e motu, atollo. Offre `quota(x, z)`; pubblica `fondale_mappa` (RGBA mezza precisione: R quota tra `fondale_quote`,
G distanza dalla costa, **> 0,5 = in mare**, ±512 m; B corallo). Punti notevoli in `dati/luoghi.json`.

## Rifare i dati (seme fisso, meno di 2 minuti in tutto; serve g++ per l'erosione)
    /opt/venv-mondo/bin/python isole/cuoci/cuoci_mappa.py      # quote, rilievo, maschere, fondale, luoghi
    /opt/venv-mondo/bin/python isole/cuoci/cuoci_piante.py     # dove stanno le piante (dopo la mappa; si ferma se sbaglia)
    /opt/venv-mondo/bin/python isole/cuoci/cuoci_texture.py    # texture del terreno

Solo per le foto di lavoro: `--acqua-finta` (senza il mare vero), `--occhio=x,y,z,gx,gy,gz` (sposta la camera).
`anteprima.py uscita.png` in `cuoci/` dà la pianta ombreggiata dell'isola.

## Risorse (da riportare in documenti/RISORSE.md)
| Risorsa | Origine | Licenza | Misura |
|---|---|---|---|
| `texture/*.png` (sabbia, roccia, terra, erba, chioma, rumore) | fatte da `cuoci/cuoci_texture.py` | nostre | 512 e 1024 px, VRAM compressa |
| `dati/*.bin.gz`, `luoghi.json` | fatti da `cuoci/` | nostre | 26 MB circa compressi |
| alberi, cespugli, palme, rocce, hangar, torre | `modelli/` (già del gioco) | vedi CREDITS.md del gioco | |

Tecniche riscritte da articoli: incisione «stream power» implicita (Braun e Willett 2013), riempimento a priorità
(Barnes e altri 2014), erosione a gocce (H. T. Beyer 2015). Nessun codice copiato.
