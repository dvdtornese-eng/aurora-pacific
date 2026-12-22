# Mare, cielo, nuvole e isole: progetto tecnico (bozza, 22/12)

Direttiva 2.0, sezioni 5, 6 e 19. L'aspetto da raggiungere è in `ART-MONDO.md`; le quattro mappe hanno il loro documento
(`MIDWAY.md`, `WAKE.md`, `ROI.md`, `OAHU.md`). Qui: com'è fatto, che cosa cambia fra i profili, che cosa è misurato e che cosa no.

## 1. Regole comuni
- **Una sola fonte.** `comune/stato_mondo.gd` (`Mondo`) tiene ora, tempo, vento, sole, origine. Tutti leggono da lì o dalle
  variabili globali degli shader che scrive lui. Stessa ora, stesso livello e stesso secondo danno la stessa immagine: servono alle
  foto di prova e al replay.
- **Un'aria sola.** `comune/aria.gdshaderinc` colora la distanza per mare, isole, nuvole e materiali standard. Così l'orizzonte non
  ha strisce fra una cosa e l'altra.
- **Origine mobile** a scatti di 1024 m: onde e rumori hanno lati che la dividono, quindi allo scatto l'immagine non cambia
  (`scatta.sh --scatto` lo controlla, differenza media ammessa 1,2 su 255).
- **Due renderer.** Ultra, Alto e Medio usano Forward+; Basso e Mobile il renderer Mobile. Ogni shader va guardato in tutti e due:
  `prova.sh` non compila gli shader sulla scheda grafica.
- **Rovesci.** `Mondo.tempo_qui(quanto, livello, foschia)` cambia aria, luce e pioggia di chi guarda; livello e foschia veri, nuvole
  e simulazione restano fermi.

## 2. Come funziona ogni parte
| Parte | Tecnica | Note |
|---|---|---|
| Mare (`oceano/`) | anelli concentrici che seguono la camera, onde FFT cotte in 2 o 3 cascate, morfosi fra gli anelli, una gonna piatta fino all'orizzonte vero | opaco, non legge lo schermo: costa poco sul telefono. Colore dell'acqua per profondità dalla `fondale_mappa`; frangenti sul ciglio della barriera; scie e baffi per 8 navi |
| Cielo (`cielo/`) | atmosfera precalcolata in una tabella 256 x 128, disco del sole, stelle e luna, correzione colore per momento, foschia legata alla quota | sole nella posizione vera per data, ora e luogo (`sole_vero.gd`, scarto sotto 0,6 gradi in otto date) |
| Nuvole del computer (`nuvole/volume/`) | raggi in un campo di 16 forme cotte e due rumori, calcolo in compute shader, mezzi punti per fotogramma a scacchiera, storia riproiettata, composizione legata alla profondità | l'immagine delle nuvole ha una misura sua (Alto: al più 520.000 punti), non dipende dalla risoluzione che si adatta |
| Nuvole del telefono (`nuvole/sagome/`) | le stesse 16 forme fotografate di lato, da 32 gradi e dall'alto, su cartelli che seguono il contorno; una chiamata | tetto agli strati sovrapposti: 1,35 schermi per le grandi |
| Disposizione (`nuvole/meteo.gd`) | una sola per tutte e due e per il gioco: `densita(punto)`, ombre sul mare | un quadrato di 32 km che si ripete e va col vento |
| Isole basse (`isole/terreno.gd`) | piastrelle a quadtree, quote a 2 m, uno shader per isole e corona | piste e piazzole spianate, uguali per disegno e simulazione |
| Isole alte (`isole/terreno_alto.gd`) | come sopra con quote pubbliche (USGS, SRTM), foresta a chiome lontane | Oahu si vede da 40 km |
| Vegetazione (`isole/piante.gd`) | gruppi per specie, cella e distanza; lontano cartoncini con la foto dell'albero vero | niente alberi costruiti in codice |

## 3. Profili
| | Ultra | Alto | Medio | Basso | Mobile (iPhone) |
|---|---|---|---|---|---|
| Renderer | Forward+ | Forward+ | Forward+ | Mobile | Mobile |
| Scala del 3D | 1,0 (min 0,67) | 1,0 (min 0,5) | 0,85 | 0,8 | 0,75 |
| Passo del mare | 0,5 m | 1 m | 1,5 m | 2 m | 2 m |
| Cascate di onde | 3 | 3 | 3 | 2 | 2 |
| Nuvole | volumetriche, 96 passi | volumetriche, 56 | volumetriche, 40 | sagome, 250 | sagome, 350 |
| Passo del terreno | 2 m | 4 m | 6 m | 8 m | 6 m |
| Raggio delle piante | 3 km | 1,8 km | 1,2 km | 700 m | 900 m |
| Erba | 250 m | 120 m | 60 m | no | no |
| Ombre | 2,5 km, 4 mappe | 1,5 km | 900 m, 2 mappe | 500 m, 2 | 600 m, 2 |
| Gocce di pioggia | 12.000 | 8.000 | 5.000 | 2.500 | 3.000 |

## 4. Misurato davvero
**Mac di Davide (M3 Pro), sola scena del mondo, 1920 x 1080, prima versione delle nuvole.** Millisecondi della scheda grafica, intervallo
fra le inquadrature di prova (mediana della più leggera, 95° percentile della più pesante):

| Ultra | Alto | Medio | Basso | Mobile a 2532 x 1170 |
|---|---|---|---|---|
| 8,6 - 20,9 | 4,6 - 10,8 | 2,2 - 5,4 | 0,9 - 2,0 | 1,1 - 2,5 |

**Mac di Davide, partita vera op3-m1, 2880 x 1800, Alto, nuvole vecchie:** 21,6 / 41,2 / 21,3 ms in tre momenti; le nuvole ne prendevano
9,8 / 29,1 / 9,2. Tutto il resto sta in circa 12 ms, quindi per 60 fotogrammi le nuvole devono stare sotto 4-5 ms.

**Nuvole nuove, conto dei campioni** (non è un tempo, ma non dipende dalla macchina), milioni per fotogramma a 2880 x 1800:

| Dove | Prima | Adesso |
|---|---|---|
| a ridosso di una nuvola | 94,1 | 13,9 |
| riempie lo schermo | 81,7 | 13,0 |
| dentro | 148,7 | 11,4 |
| di striscio | 79,8 | 12,6 |
| in picchiata | 61,7 | 9,4 |
| fra le nuvole | 88,3 | 12,9 |
| dal mare | 50,4 | 7,0 |

`prove/mondo/nuvole/peso.tscn` li riconta e si ferma sopra 24 milioni. Dal 22/12 mattina, entro 900 m dall'occhio, un rumore in più da 10-40 m (prima da vicinissimo erano pennellate lisce): gli assaggi restano quelli (al massimo 13,8), ognuno di quelli vicini all'orlo costa una lettura in più. Il tempo sul Mac con le nuvole nuove: `[DA MISURARE]`.

**Nuvole del telefono:** schermi ridisegnati nelle pose di op3-m1 da 1,27 a 0,62 in media, da 2,62 a 0,98 nel caso peggiore.
**Memoria delle texture delle isole, profilo Mobile:** Midway 21,7 MB, Wake 12,5, Roi 17,6, Oahu circa 25.

## 5. Stimato o non ancora verificato
- **iPhone: nessuna misura vera.** Il profilo Mobile è stato misurato solo sulla scheda del Mac, molto più forte di quella di un telefono.
  60 fotogrammi sull'iPhone sono un obiettivo, non un risultato. Serve il gioco installato con Xcode.
- iPad e Android: come sopra.
- Le immagini del cloud sono disegnate dal processore: valgono per l'aspetto e per i conti, mai per i tempi.
- Le ombre sfumate del renderer Mobile su un iPhone vero sono da guardare: nel cloud, da SOFT_LOW in su, oscuravano i modelli.

## 6. Difetti noti
1. Le nuvole del telefono viste da vicino hanno l'interno morbido, e da 4.100 m ricordano ancora un poco il cotone.
2. Puntini verde chiaro nella macchia di Roi all'alba.
3. La casuarina è una latifoglia adattata: serve un modello vero.
4. I gruppi di piante fanno 1.383 nodi in op3-m1: vanno accorpati quelli lontani.
5. Le foto «telefono» fatte nel cloud mostrano scalini che non dicono niente dell'iPhone: il disegno col processore non ha
   l'antialias 2x e lo spegne senza avvisare. Il 4x funziona (`scatta.sh … --aa=msaa4`), ed è con quello che si sono visti e
   tolti i buchi delle isole lontane (`isole/centro.gdshaderinc`). Resta una grana leggera su Sand vista radente da 5 km.
   Sull'iPhone vero non è ancora stato guardato, e il costo di FXAA e 4x al posto del 2x non è misurato.

## 7. Provare
    godot/strumenti/prova.sh mondo                                             circa un minuto
    godot/strumenti/mondo/scatta.sh --profilo=high --foto=CARTELLA              foto da prove/mondo/inquadrature.json
    SCENA=res://prove/mondo/nuvole/peso.tscn … scatta.sh --res 640x360 …        quanto costano le nuvole
    SCENA=res://prove/mondo/nuvole/davanti.tscn … scatta.sh --res 480x270 …     aerei e navi davanti alle nuvole
    SCENA=res://prove/mondo/nuvole/volo.tscn … --virata, poi nuvole/scatti.py   scatti e scie in virata
