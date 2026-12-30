# Midway, 4 giugno 1942 (`godot/isole/`, `godot/dati/mappe/`)

## File
| Dove | Che cosa |
|---|---|
| `dati/mappe/midway.json` + `midway.bin` | contratto, sezione 6: 12,8 km di lato, 1600 x 1600 campioni (8 m), interi a 16 bit fra -60 e 20 m. Piste (rettangoli), punti notevoli, strade, piazzale, barriera, canale, piazzole di dispersione, postazioni, trincee |
| `isole/ombra.gdshaderinc` | la luce sulla terra sotto le nuvole, uguale per terreno e piante |
| `isole/dati/midway/*.bin` | compressi con gzip: isole a 2 m (quote e maschere), fondale per il mare (1024 x 1024), piante, riquadri dove la corona affiora |
| `isole/isole.gd`, `griglia_quote.gd` | `Isole.quota(x, z)`, `imposta_mappa(id)`, `fondale_rettangolo`, `fondale_quote` |
| `isole/terreno.gd` + `.gdshader` | piastrelle a quadtree, un solo shader per isole e corona |
| `isole/piante.gd` + `pianta.gdshader` | casuarine, scaevola, erba secca, palme, blocchi di corallo |

Rifare i dati (seme fisso, da `godot/`, un paio di minuti; serve scrivere in `isole/dati` e `dati/mappe`):

    /opt/venv-mondo/bin/python isole/cuoci/cuoci_midway.py
    /opt/venv-mondo/bin/python isole/cuoci/cuoci_texture.py

`cuoci/contorni.py` rifà i contorni delle isole solo se si ha il mosaico delle quote; la cottura legge il json già pronto.

## Vegetazione e campo usato
- La macchia nasce in `Suolo` (cuocitore): rumori a bande che si ripetono solo ogni 5 km (con lati corti si vedeva la stessa
  macchia «a timbro»), fascia fitta dietro la duna, radure, cespugli singoli al bordo. La maschera e i cespugli veri vengono
  dagli stessi punti.
- Maschere: R distanza dalla costa, G macchia (0,78 cespuglio rado, 1 folto), B strade, spiazzi, sentieri e tracce di ruote,
  A sopra metà erba secca e sotto metà terra consumata.
- Nel json: `piazzole` (centro x, quota, z; `raggio`; `uscita` verso la pista; `terrapieno`), `postazioni` (x, quota, z:
  anello di sacchi di raggio 5,5 m), `trincee` (spezzate x, z). Terrapieni (2,2 m), sacchi (1 m) e trincee (0,9 m) sono
  quote vere in `midway.bin` e nelle isole; la simulazione, a passi di 8 m, li vede arrotondati.
  Posti di piazzole, postazioni, trincee e sentieri `[DA VERIFICARE]`: sono verosimili, non presi da una pianta del 1942.
- Casuarine: il modello è una latifoglia; la forma a pennacchio e gli aghi li fa `pianta.gdshader`. Servirebbe da Meshy (o da
  una scansione CC0) una Casuarina equisetifolia vera: 12-18 m, punta, rami sottili ricadenti, aghi su cartoncini stretti,
  tronco grigio chiaro, con una versione da 300 triangoli.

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

## Isole attorno (solo Battaglia aperta, rifatte il 29/12)
Seconda mappa `midway_isole` (inventata, 41 km, passo 40 m, `isole/cuoci/cuoci_midway_isole.py`) sovrapposta a Midway quando lo
scenario ha `ambiente.contorno`. La grande isola nemica (`base_nord`, due piste incrociate) sta a 13 km, più l'avamposto
`base_ovest` e quello americano `base_est`; vulcano, cono, monti e isolette stanno fuori o sul confine (centro -5000, -5500,
raggio 10500, tetto 15000 piedi: li scrive `dati/modi/midway.json`).
Riva: dove si vola basso le quote sono a 8 m (`quote_<area>.bin`, uguali a quelle che si urtano tranne presso la riva), le
piastrelle di costa vicine hanno celle di 10 m (`TerrenoAlto._infittisci`) e il mare legge un fondale fitto in quattro riquadri
(`fondale_vicino.bin`, WebP). Edifici e cannoni delle basi: l'elenco è `EDIFICI` e `CANNONI` nel cuoco, che controlla che
poggino in piano e che la riva non avanzi nel mare della flotta. La simulazione prende la quota più alta, l'IA scansa i monti
(`monte_davanti`, `aggira`). Prova `mondo/prova_midway_isole`.
Nel copione le misure dei rumori si danno in metri e `Campo` vuole cicli per mattonella: fino al 29/12 erano scambiati e la costa era un setaccio di
pozzette (sabbia larga 250 m, isole ovali). `LOBI_NORD` dà la forma dell'isola nemica, `ISOLOTTI` gli isolotti bassi. Il mare legge la mappa della barriera solo
dentro il rettangolo di Midway: fuori, il bordo ripetuto metteva schiuma a macchie su ogni bassofondo.
Dal 29/12 pomeriggio il cuoco fa anche creste frattali a più ottave ed erosione del filo d'acqua sui rilievi (seme fisso: due cotture
danno file identici) e la riva sale piano. Dal 30/12 niente blocchi di pietra posati: le torri di roccia in mare sono isolette e isolotti
fatti come gli altri (`ISOLETTE`, `ISOLOTTI`), e sui pendii non ci sono più sassi (restavano a mezz'aria).

## Per le altre aree
- Niente edifici: hangar, serbatoi, centrale, mensa, comando si posano sui punti di `midway.json` (spianati).
- Il mare legge `fondale_mappa`; `Oceano` (GDScript) deve prendere rettangolo e quote da `Isole.fondale_rettangolo` = (-7300, -9500, 12800, 12800) e `Isole.fondale_quote` = (-60, 20), non da ProjectSettings.
- La simulazione legge `midway.bin` (formula nel campo `nota` del json). Sulle piste coincide col disegno entro 10 cm; sulla riva può differire per il passo di 8 m.

## Prove
`strumenti/prova.sh mondo` (`prove/mondo/prova_isole.gd`): contratto, piste, quote di terra e mare, niente punte o gradini, piante
solo sulla terra (mai piste o strade), erba sotto 0,9 m, casuarine solo su Sand fra 11 e 19 m, origine mobile, triangoli, fondale.
La prova controlla anche: macchie di tante misure (cespugli, 20-90 m, oltre 150 m), cespugli veri dentro la macchia dipinta,
piazzole, terrapieni e trincee alle quote giuste, dati sotto 16 MB, al massimo 8 letture di texture.
Inquadrature: `midway-arrivo`, `eastern-campo`, `eastern-radente`, `eastern-suolo`, `eastern-piazzole`, `sand-idrovolanti`,
`sand-basso`, `sand-alto`, `sand-casuarine`, `midway-spiaggia`, `barriera-nord`.
