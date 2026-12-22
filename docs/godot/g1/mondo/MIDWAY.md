# Midway, 4 giugno 1942 (`godot/isole/`, `godot/dati/mappe/`)

## File
| Dove | Che cosa |
|---|---|
| `dati/mappe/midway.json` + `midway.bin` | contratto, sezione 6: 12,8 km di lato, 1600 x 1600 campioni (8 m), interi a 16 bit fra -60 e 20 m. Piste (rettangoli), punti notevoli, strade, piazzale, barriera, canale |
| `isole/dati/midway/*.bin` | compressi con gzip: isole a 2 m (quote e maschere), fondale per il mare (1024 x 1024), piante, riquadri dove la corona affiora |
| `isole/isole.gd`, `griglia_quote.gd` | `Isole.quota(x, z)`, `imposta_mappa(id)`, `fondale_rettangolo`, `fondale_quote` |
| `isole/terreno.gd` + `.gdshader` | piastrelle a quadtree, un solo shader per isole e corona |
| `isole/piante.gd` + `pianta.gdshader` | casuarine, scaevola, erba secca, palme, blocchi di corallo |

Rifare i dati (seme fisso, da `godot/`, un paio di minuti; serve scrivere in `isole/dati` e `dati/mappe`):

    /opt/venv-mondo/bin/python isole/cuoci/cuoci_midway.py
    /opt/venv-mondo/bin/python isole/cuoci/cuoci_texture.py

`cuoci/contorni.py` rifà i contorni delle isole solo se si ha il mosaico delle quote; la cottura legge il json già pronto.

## Coordinate e geografia
Origine 28,2075 N 177,35 O (canale fra le isole), x est, z sud, metri.
- Sand Island circa 2,3 x 2,1 km fra x -3690 e -1375; collinetta di 12,5 m in (-2900, -430); idroscalo a sud-est con piazzale e scivolo.
- Eastern Island triangolare, circa 1,9 x 1,5 km, 2-4 m; tre piste d'asfalto larghe 91 m, lunghe 1615, 1372 e 990 m, piane a 3 m.
- Spit, lo scoglio vicino all'origine.
- Corona quasi circolare di raggio 5,3 km, centro (-900, -3200): emersa a nord e a est, aperta e più fonda a ovest; laguna 2-15 m con secche; canale dragato largo 91 m da sud (almeno 9 m).

## Da verificare
Contorni del 1942 di Sand (disegnati a mano sopra le quote del 2000: tolti l'allungamento a sud-ovest e i riempimenti a nord e nord-est);
larghezza nord-sud di Sand (viene circa 2 km contro 1,6 attesi); orientamento e posto delle tre piste (per far stare la nord-ovest
l'isola è stata allargata dove serve); profondità di laguna, corona e scarpata; strade, piazzole, piazzale; posto della collinetta.

## Per le altre aree
- Niente edifici: hangar, serbatoi, centrale, mensa, comando si posano sui punti di `midway.json` (spianati).
- Il mare legge `fondale_mappa`; `Oceano` (GDScript) deve prendere rettangolo e quote da `Isole.fondale_rettangolo` = (-7300, -9500, 12800, 12800) e `Isole.fondale_quote` = (-60, 20), non da ProjectSettings.
- La simulazione legge `midway.bin` (formula nel campo `nota` del json). Sulle piste coincide col disegno entro 10 cm; sulla riva può differire per il passo di 8 m.

## Prove
`strumenti/prova.sh mondo` (`prove/mondo/prova_isole.gd`): contratto, piste, quote di terra e mare, niente punte o gradini, piante
solo sulla terra (mai piste o strade), erba sotto 0,9 m, casuarine solo su Sand fra 11 e 19 m, origine mobile, triangoli, fondale.
Inquadrature: `midway-arrivo`, `eastern-campo`, `eastern-radente`, `eastern-suolo`, `sand-idrovolanti`, `sand-basso`, `barriera-nord`.
