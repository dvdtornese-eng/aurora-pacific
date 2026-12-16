# Aurora Pacific: gli alberi nuovi

Scritto il 15/12/2026 dalla ricerca «Scenario leggero e bello» (documento:
https://claude.ai/artifact/HFE2nhvdmtBGY53w9LnrV1). Davide, 15/12: gli alberi di oggi non vanno, vuole quelli dei giochi
grandi; stile scelto **realistico morbido** (verso Flight Simulator, non i colori dipinti di Age of Empires IV).
Questa è la ricetta per rifarli. La regola corta è la 15 di `REGOLE-GRAFICA.md`; la skill globale
`torny-scenario-leggero` ha la stessa ricetta per qualunque gioco. Qui ci sono i dettagli di Pacific.

**Prima di rifare gli alberi si fa la prova fotografica (§5) e Davide sceglie.** Nessun thread cambia
`src/modelli/piante.glb` senza quella scelta.

**Scelta di Davide, 15/12:** il **misto**. Albero e cespuglio di V1 (Poly Haven «Island Tree 01» a ciuffi; i rami del
cespuglio da EZ-Tree), la palma di V2 (fatta da `strumenti/prepara-alberi.mjs`) col tronco più grosso (0,34 m di raggio
al piede, era 0,24) e più chiaro, la roccia di Meshy. Sono in `src/modelli/piante.glb` (`prepara-alberi.mjs misto`);
i file di prova `piante-v1.glb` / `piante-v2.glb` e il parametro `?piante=` sono stati tolti dopo la scelta.

## 1. Perché quelli di oggi non vanno, e cosa resta

Sono i modelli Meshy di Davide (6/12), preparati da `strumenti/prepara-piante.mjs` in `src/modelli/piante.glb`
(415 KB): palma, albero, cespuglio (la chioma dell'albero schiacciata) e roccia, due forme per specie.

Cosa non va (visto nel codice e nelle foto del 7/12):

- **La chioma è un blocco pieno.** Meshy fa una «pagnotta» chiusa con le foglie dipinte sopra: niente buchi, niente
  bordo frastagliato, il cielo non passa. Da vicino si vedono le facce della riduzione (864 triangoli la vicina
  dell'albero, 262 la media).
- **La variazione c'è, ma non basta.** Ogni pianta ha già luce, giallo, grandezza e rotazione sue (`tintaVera` in
  `creaPiante`, `grafica/terra.js`), e palme e boschi stanno a macchie. Su una chioma scura e piena però la differenza
  quasi non si vede, e ogni foglia della stessa pianta ha lo stesso colore.
- **Non si muovono.** Niente vento: l'isola sembra una foto.
- **La luce non passa.** Controsole la chioma è una macchia scura; quelle vere si accendono ai bordi.
- **Boschetti senza sottobosco.** Sotto gli alberi c'è la sabbia nuda: niente cespugli bassi né ciuffi d'erba che
  leghino la pianta al terreno.

Cosa resta com'è, perché funziona e costa poco (non si rifà):

- la catena a cinque livelli: forma vicina → media → cartoncini → sagoma ottaedrica → cartello, con le distanze in
  `FASCE` (`terra.js`: 0,45 / 0,7 / 2,2 / 6 × `lodVicino`) e i passaggi sfumati a puntini (`SFUMA`);
- le celle da 200 m e i due giri di liste (vicino ogni 12 m di camera, lontano ogni 80 m);
- le foto lontane cotte all'avvio da `cuociLontane` (`grafica/sagome.js`, chiamata in `scena.js`): un modello nuovo fa
  da solo cartoncini, sagome e cartelli nuovi;
- la tinta per copia che passa a tutti i livelli (`instanceColor`, l'array `C` di ogni specie);
- la gemella della forma media sullo strato delle ombre (`STRATO_OMBRE`, solo in alta);
- le piante in codice come riserva quando il GLB non arriva.

## 2. Le specie di Midway, giugno 1942

[DA VERIFICARE sulle foto storiche prima di scegliere i modelli: US Navy, National Archives, Midway Atoll NWR.]

| Dove | Pianta | Come appare | Oggi nel gioco |
|---|---|---|---|
| Sand Island, boschetti e frangivento | *Casuarina* (ironwood), piantata dalla compagnia del cavo nei primi del Novecento | albero alto e leggero, «aghi» lunghi e cadenti, chioma rada e grigio-verde, sembra un pino morbido | `albero`, a boschetti con il rumore `macro` |
| Rive basse, vicino agli edifici | palma da cocco | tronco curvo ad anelli, 12-20 fronde lunghe piegate, qualche fronda secca che pende | `palma`, a gruppi dove la quota è sotto 4,5 m |
| Ovunque sulla sabbia | *Scaevola* (naupaka) e macchia bassa | cespugli tondi, foglie verde chiaro lucide | `cesp` |
| Eastern Island | erba bassa e macchia, pochi alberi intorno alla base | quasi tutta pista e sabbia | `cesp` e qualche `albero` |
| Base nemica (vulcano, isola del gioco) | [DA VERIFICARE: isola inventata, specie tropicali a scelta] | | `roccia` sopra i 70 m, piante sotto |

Spit Island resta senza alberi (com'è oggi nel codice).

## 3. I sette ingredienti, con i valori di partenza

I valori sono un punto di partenza da guardare in foto, non numeri sacri. Ogni ingrediente si prova da solo (regola
d'oro: misura, una cosa, rimisura, foto).

1. **Chioma di cartoncini di foglie.** La chioma vicina è fatta di 30-150 rettangoli con una foto di ciuffi di foglie
   e il bordo ritagliato dall'alfa (`alphaTest` circa 0,5). Per specie:
   - Casuarina: 60-120 strisce strette e pendenti, ciuffi di aghi;
   - palma: 12-20 fronde, ognuna una striscia di 6-10 segmenti piegata lungo una curva (le foglioline stanno nella
     texture, non nei triangoli);
   - naupaka: 30-50 cartoncini corti intorno a una palla.
   Le foto dei ciuffi stanno in un atlante (4-8 tipi): 1024 px in alta, 512 in media. Il colore va «allargato» oltre il
   bordo dell'alfa (dilatazione), se no ai livelli piccoli della texture compare un alone chiaro o nero.
   Triangoli: la vicina della Casuarina con 100 cartoncini e un tronco da 150 sta sui 350 triangoli, meno di oggi (864);
   il costo vero sono i pixel ridisegnati, per questo si misura (§5).
2. **Normali «a palla».** Le normali dei cartoncini si piegano verso quelle di una palla che avvolge la chioma: circa
   70% palla e 30% foglio. Così la chioma si illumina come un volume morbido e non come tanti fogli piatti. Si fa nello
   strumento che prepara il modello, non nel gioco.
3. **Luce che passa.** Quando il sole sta dietro la chioma, i bordi si schiariscono: una parte della luce (0,3-0,5) passa
   attraverso, più forte dove la chioma è sottile. Una riga nello shader (`onBeforeCompile` sul materiale Lambert di
   oggi), nessun passaggio in più.
4. **Ombra interna nei colori dei vertici.** Dentro e sotto la chioma più scuro (0,4), fuori e sopra pieno (1,0). Si cuoce
   nello strumento (distanza dal bordo della palla, altezza nella chioma) e si scrive nei colori dei vertici.
5. **Ogni copia un po' diversa** (in parte c'è già: va resa più ampia e portata sulle foglie). Oggi `tintaVera` varia
   luce e giallo per pianta. In più: tinta ±4%, scala 0,8-1,25, inclinazione fino a 5°, e dentro la stessa pianta un
   piccolo scarto di colore per cartoncino (scritto nei colori dei vertici). La tinta per copia deve restare uguale a
   tutti i livelli, come oggi.
6. **Vento nello shader dei vertici.** Due movimenti: il tronco oscilla lento (0,1-0,3 Hz, in cima circa 1-2% dell'altezza),
   le foglie tremano veloci e poco (1-3 Hz). Il peso del vento sta nei vertici: 0 alla base del tronco, 1 in cima e
   sulle punte delle fronde (canale alfa di `COLOR_0` o un attributo `_VENTO` nel GLB). La fase cambia con la posizione
   della pianta, così le piante non si muovono tutte insieme. Direzione: quella del mare (`dirVento` in `grafica/mare.js`)
   [DA VERIFICARE se il pennacchio del vulcano usa la stessa]. Il vento va anche sulla gemella delle ombre, nel suo
   `customDepthMaterial`, se no l'ombra resta ferma sotto una chioma che si muove. Cartoncini, sagome e cartelli restano
   fermi: da lì il movimento non si vede.
7. **Gruppi e sottobosco.** Le piante stanno già a macchie; sotto i boschetti di Casuarina (3-12 alberi) si aggiungono 1-3
   cespugli e qualche ciuffo d'erba. L'erba è un cartoncino a croce in copie, solo vicino (entro circa 60 m) e dentro il
   budget del telefono; più in là la tinta del terreno fa da erba.

Cose di Pacific da non dimenticare:

- **Le foto lontane devono vedere i buchi.** `cuociLontane` oggi fotografa con un `MeshBasicMaterial` senza
  `alphaTest`: con le chiome a cartoncini cuocerebbe rettangoli pieni. Prima di tutto si aggiunge `alphaTest` (e la
  mappa con l'alfa) ai materiali della cottura, colore e normale. Si fotografa la pianta ferma, senza vento.
- **I bordi.** In alta c'è il multisample vero (`schermo.js`, `BORDI`): lì si usa `alphaToCoverage` e i bordi delle foglie
  restano morbidi. In media c'è SMAA, che non aiuta sull'alfa: `alphaTest` con il bordo a puntini, come le sfumature
  delle fasce. In bassa solo `alphaTest`.
- **Le ombre.** three.js copia da solo `map` e `alphaTest` nell'ombra, quindi l'ombra ha la forma delle foglie; il vento
  invece va copiato a mano (punto 6).
- **Le palme non hanno cartoncini** (`senzaCartoncini`): il tronco piegato si sdoppiava sui fogli incrociati. Con le
  fronde nuove si riprova; se si sdoppia ancora, resta com'è.
- **La catena dei livelli è la stessa per tutti**: un albero nuovo non porta un sistema suo di LOD.

## 4. Le quattro strade per avere i modelli

| Strada | Cosa | Licenza | Pro | Contro |
|---|---|---|---|---|
| A. Pacchetti CC0 realistici | Poly Haven `island_tree_01`, `_02`, `_03` | CC0 | foto vere, gratis, nessun obbligo | [DA VERIFICARE triangoli e specie]; vanno ridotti e le chiome rifatte a cartoncini con le loro texture |
| B. EZ-Tree | generatore di alberi in three.js (`@dgreenheck/ez-tree`), esporta GLB | MIT | foglie già a cartoncini, parametri (Casuarina e naupaka si possono fare), gira nel cloud | niente palme |
| C. SpeedTree | lo strumento dei giochi grandi; esporta FBX/OBJ/USD → Blender sul Mac → glTF | a pagamento: Indie circa 19 $/mese sotto 100.000 $ di ricavi, Pro circa 899 $/anno [DA VERIFICARE prezzi e termini prima di comprare] | il risultato migliore, palme comprese | lo compra Davide; serve il Mac; termini d'uso da leggere |
| D. Generatore nostro di palme | `strumenti/crea-palme.mjs` (da scrivere): tronco curvo ad anelli, fronde a striscia piegate | nostra; la texture della fronda da una foto CC0 o dipinta | palme fatte apposta per Midway, tutto in codice | da scrivere e regolare |

Strada consigliata da provare: **B per Casuarina e naupaka, D per le palme**, con A come confronto. C solo se la prova
dice che B e D non bastano e Davide decide di comprarlo. I modelli stilizzati (Quaternius e simili) sono fuori dallo
stile scelto. Meshy resta per rocce e oggetti: per le chiome no, fa blocchi pieni.

Ogni risorsa presa da fuori ha la sua riga in `CREDITS.md` e nei crediti del menu nella stessa modifica (regola 17).

## 5. La prova fotografica (prima del rifacimento)

Tre versioni, stesse inquadrature, stesse misure; Davide sceglie guardando le foto affiancate.

- **Versioni:** oggi (Meshy), V1 (strada A), V2 (strade B + D). Ognuna è un `piante.glb` con gli stessi nomi di specie.
  Durante la prova (15/12, commit 97deb48) un parametro solo di prova, `?piante=v1`, caricava
  `modelli/piante-v1.glb` (anche sul sito, anche senza `debug`, così si provava dal telefono); senza il parametro il gioco
  caricava `piante.glb` come sempre. Parametro e file di prova sono stati tolti dopo la scelta.
- **Dove:** Sand Island (boschetti di Casuarina e palme sulla riva) ed Eastern Island (la posa `eastern` di
  `misura-scene.mjs`).
- **Distanze**, scelte per cadere in ogni livello della catena (in media `lodVicino` = 180 m, in alta 260 m):
  30 m (forma vicina), 150 m (media), 350 m (cartoncini), 900 m (sagome), più la camera dietro l'aereo in volo basso.
- **Luce:** parametri fissi `debug&scenario=1&meteo=sereno&ora=11&dpr=1`, più una foto controsole con un'ora di sole
  basso dietro gli alberi [DA VERIFICARE l'ora giusta per la posa scelta].
- **Movimento:** un passaggio a 2 m dalla chioma (niente facce visibili, niente scatti tra i livelli) e qualche secondo
  di video per vedere il vento.
- **Formati:** telefono (390×844, media) e PC (1280×720, alta).
- **Misure:** `misura-scene.mjs --scene=dogfight,eastern --confronta=strumenti/misure-base.json` per ogni versione:
  triangoli, chiamate, memoria della scheda, più il peso del GLB da scaricare. Tutto dentro il budget del §1 di
  `REGOLE-GRAFICA.md`.
- **Consegna:** foto affiancate per inquadratura e `misure.txt` in `/mnt/project-files/aurora-pacifico/alberi-prova-<data>/`;
  la scelta a Davide con una scheda a scelta multipla.

Come si fa la foto: il gioco servito da Vite, Playwright con un solo Chromium senza schermo, la simulazione ferma e la
camera rimessa dietro l'aereo prima di ogni scatto (vedi «Come si misura» in `REGOLE-GRAFICA.md` e le insidie in fondo).
Per il confronto A/B nella stessa pagina c'è `strumenti/ab-grafica.mjs`: una prova `alberi` lì dentro è la via più
rapida.

**Fatta il 15/12** (foto e misure in `/mnt/project-files/aurora-pacifico/alberi-prova-1512/`). Come si rifà:
1. `strumenti/prepara-alberi.mjs v1|v2` scriveva `src/modelli/piante-v1.glb` / `piante-v2.glb` dal `piante.glb` di
   allora (sostituisce solo le specie nuove); `misto` scrive `piante.glb` stesso (vedi la scelta in cima). Le fonti (Poly Haven `island_tree_01`, EZ-Tree da npm) e i comandi sono in testa
   al file; la parte che disegna (atlanti dei ciuffi, anteprime) è `strumenti/prepara-alberi-pagina.js`.
2. Nel gioco: `grafica/piante.js` riconosce le specie a ciuffi dal materiale a maschera del GLB e le veste con
   `grafica/foglie.js` (vento, luce passante, normali «a palla», alfa che non si consuma da lontano, ombra con la
   maschera). `sagome.js` cuoce le foto lontane con lo stesso ritaglio (`alfa` in `cuociLontane`), `terra.js` passa il
   materiale dell'ombra alle copie (`customDepthMaterial`, anche alle gemelle dell'ombra).
3. `strumenti/foto-alberi.mjs <url> --foto=cartella --vento --controsole`: le stesse pose per oggi, V1 e V2 (durante la
   prova il gioco leggeva `?piante=v1|v2`, commit 97deb48; per due build si lancia due volte) (boschetto
   più fitto da 28/150/420/950 m, palme da 22 m, controsole alle 17:30, la vista di gioco su Eastern Island), con
   triangoli e chiamate del fotogramma con le piante e senza.

## 6. Come un albero entra nella catena

1. **Preparare il modello.** `strumenti/prepara-piante.mjs` oggi riduce un modello Meshy pieno e ne cuoce la texture con
   xatlas: per le chiome a cartoncini non va bene, perché butterebbe via le UV dei cartoncini. Si scrive
   `strumenti/prepara-alberi.mjs` (o un ramo nuovo dello stesso strumento) che tiene le UV dell'atlante delle foglie,
   piega le normali (ingrediente 2), scrive l'ombra interna e il peso del vento nei vertici (4 e 6) e fa la forma media
   (meno cartoncini, più grandi). Uso come oggi:
   `NODE_PATH=/tmp/gltf/node_modules node strumenti/prepara-alberi.mjs CARTELLA_MODELLI src/modelli/piante.glb`.
2. **Nomi nel GLB.** Le maglie si chiamano come oggi (`cesp`, `cesp-media`, `albero`, `albero-media`, `palma`,
   `palma-media`, `roccia`, `roccia-media`) e il colore medio sta nelle `extras` (`userData.colore`): `grafica/piante.js`
   le legge così. Una specie nuova (per esempio l'erba) va anche in `SPECIE_VERE` e in `creaPiante`.
3. **Materiale.** In `grafica/piante.js`: `alphaTest`, `alphaToCoverage` dove c'è il multisample, `side: DoubleSide`,
   e con `onBeforeCompile` la luce che passa e il vento; lo stesso vento nel `customDepthMaterial` della gemella delle
   ombre (`terra.js`, `STRATO_OMBRE`).
4. **Foto lontane.** In `grafica/sagome.js`, `cuociLontane`: `alphaTest` nei materiali della cottura (§3). Poi si guardano
   cartoncini, sagome e cartelli nuovi in foto.
5. **Posizioni e sottobosco.** In `terra.js`, `creaPiante`: le regole di dove sta ogni specie restano; si aggiungono il
   sottobosco sotto i boschetti e l'erba vicina. `senzaCartoncini` si riprova per le palme (§3).
6. **Compressione.** Dal 10/12 la CSP permette WebAssembly (`'wasm-unsafe-eval'`): la nota in testa a
   `prepara-piante.mjs` che lo esclude è vecchia. Comprimere il GLB con meshopt è possibile; si fa solo se la misura dice
   che il download pesa [DA VERIFICARE il guadagno]. KTX2 no (Davide, 5/12).
7. **Crediti.** `CREDITS.md` (la riga delle piante oggi dice Meshy, CC BY 4.0) e i crediti del menu.
8. **Misure e base.** `misura-scene.mjs` prima e dopo; se la base cambia di proposito, si riscrive `misure-base.json`
   nella stessa modifica e lo si dice nel commit.

## 7. Controlli prima della consegna

- [ ] Davide ha scelto la versione dopo la prova fotografica.
- [ ] Tutte le scene di `misura-scene.mjs` dentro il budget, telefono e PC; memoria della scheda entro +15%.
- [ ] Download in più entro +3 MB compressi.
- [ ] Da vicino (2 m) niente facce, niente aloni intorno alle foglie, niente scatti tra vicina e media.
- [ ] Le sagome lontane hanno i buchi della chioma (non quadrati pieni) e la stessa tinta della pianta vicina.
- [ ] Il vento muove pianta e ombra insieme; le piante non oscillano tutte nello stesso istante.
- [ ] Controsole i bordi si accendono; a mezzogiorno la chioma non è piatta.
- [ ] Qualità bassa: niente erba, niente vento se costa, nessun errore nella console.
- [ ] Senza il GLB (file mancante) si gioca con le piante in codice.
- [ ] `CREDITS.md`, crediti del menu, foto prima/dopo e misure nella cartella del progetto.

## Insidie già incontrate

- Nelle prove con le sole piante si tengono accese le luci della scena.
- Un solo Chromium senza schermo alla volta.
- In `creaPiante` `s.max` è il tetto di copie di una specie, `s.tante` quelle messe davvero: per contare e per le maglie
  si usa `s.tante`.
- Nelle misure delle piante non si contano le scie dei colpi.
- Mentre si misura non si salvano file del gioco: Vite ricarica la pagina e il giro si ferma.
- Per spostare l'aereo nelle foto si chiama `__volo.impostaVisuale('dietro')`, se no la camera attraversa il mondo e
  carica texture a caso.
