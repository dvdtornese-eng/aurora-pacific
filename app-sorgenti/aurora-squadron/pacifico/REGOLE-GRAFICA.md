# Aurora Pacific — regole permanenti di rendering

Scritte il 12/12/2026 (piano del grande aggiornamento, W13.1). Davide, 12/12: alberi e oggetti come nei giochi di
strategia (Age of Empires, Stronghold), **si disegna solo ciò che la camera vede**, e queste tecniche devono restare
scritte nelle istruzioni del gioco. Valgono per ogni thread che tocca la grafica di Pacific: gioco, trailer, menu dal
vivo. Si leggono prima di cominciare, insieme alle regole del §4 di `STATO-PROGETTO.md`. Le regole 15-17 e la scelta
delle tecniche (§2, in fondo) vengono dalla ricerca del 15/12 «Scenario leggero e bello»; la ricetta degli alberi è in
`ALBERI.md`.

Una modifica alla grafica è finita solo quando:

1. rispetta le 17 regole qui sotto;
2. sta dentro il budget (§1) in tutte le scene di `strumenti/misura-scene.mjs`;
3. ha le misure prima e dopo (stesso seme, stessa scena) scritte nel messaggio a Davide o nella sua memoria.

## 1. Budget per fotogramma (tetto, non obiettivo)

| Voce | Telefono (`?q=media`) | Tablet / PC (`?q=alta`) |
|---|---|---|
| Triangoli per fotogramma (picco, gioco e trailer) | ≤ 250.000 | ≤ 450.000 |
| Chiamate di disegno | ≤ 150 | ≤ 220 |
| Particelle vive | ≤ 1.500 | ≤ 4.000 |
| Ridisegno delle particelle (schermi equivalenti) | ≤ 1,0 | ≤ 2,0 |
| Piloti animati (skinning) a schermo | ≤ 6 | ≤ 12 |
| Luci di lampo attive (PointLight a pool) | ≤ 2 | ≤ 4 |
| Logica per fotogramma (simulazione + grafica in JS) | ≤ 4 ms su A13 [DA VERIFICARE sul telefono] | — |
| Download in più alla prima apertura, per fase del piano | ≤ +3 MB compressi | uguale |
| Risorse solo del trailer (portaerei eroe, gesti) | caricate solo se il trailer parte, ≤ +6 MB | uguale |
| Memoria della scheda grafica | mai oltre +15% rispetto a `strumenti/misure-base.json` | uguale |

I numeri contano tutto il fotogramma: scena, mappa delle ombre e post-produzione (`renderer.info` non si azzera da solo,
vedi `scena.js`: lo azzera `disegna` all'inizio di ogni fotogramma).

### Come si misura

```bash
# il gioco in un server qualunque (qui quello di Vite, dalla radice del repository)
npx vite --config app-sorgenti/aurora-squadron/pacifico/vite.config.js --port 5180 &
# le scene di riferimento, in tutti i formati: scrive le misure e le confronta col budget
NODE_PATH=$(npm root -g) node app-sorgenti/aurora-squadron/pacifico/strumenti/misura-scene.mjs http://127.0.0.1:5180/ \
  --confronta=app-sorgenti/aurora-squadron/pacifico/strumenti/misure-base.json
```

- Stesso seme (`?scenario=1`), stesso meteo (`?meteo=sereno&ora=11`), risoluzione fissa (`?dpr=1`: niente scala, niente
  risparmio). Le scene si mettono in pose fisse con la simulazione ferma e la camera rimessa subito dietro l'aereo
  (se ci arrivasse volando, ogni cosa vista per strada lascerebbe le sue texture nella scheda: prima della correzione
  due giri differivano fino a 22 MB). Due misure della stessa versione danno la stessa memoria e triangoli e chiamate
  entro pochi per mille (nuvole e piante che sfumano tra due fasce).
- La base di oggi (`misure-base.json`, 12/12, Fase 0): telefono al massimo 89 mila triangoli in volo e 163 mila nel
  trailer (130 chiamate, 1.100 particelle), telefono di traverso 120 mila e 185 mila, PC 179 mila e 261 mila; memoria
  della scheda 168-276 MB sul telefono, 304-407 MB sul PC. Tutto dentro il budget.
  **Base rifatta il 16/12**: con le texture dei modelli ridotte sul telefono (`src/grafica/riduci.js`: atlanti a 512 px, aereo del
  giocatore a 1024, normali a 256/512; PC e tablet invariati) la memoria della scheda è 149-214 MB sul telefono (prima del
  taglio 200-332, +20% sulla base del 12/12) e 341-476 MB sul PC. `?riduci=0` spegne la riduzione per i confronti.
- Nel cloud c'è SwiftShader (il disegno lo fa il processore): triangoli, chiamate, particelle e memoria valgono, **i
  tempi no**. I tempi veri si prendono sul Mac (`strumenti/audit-grafica.mjs --gpu`) o dall'iPhone di Davide (uno
  screenshot con `?debug`, solo quando serve davvero).
- Con la simulazione ferma, nelle scene del gioco le particelle sono poche (scie e fumi già nati): il loro picco oggi
  si legge nel trailer, che gira a tempo finto con tutti gli effetti. Le scene di W4 (effetti) e W7 (attacco a terra)
  aggiungeranno una battaglia vera a tempo finto.
- Una sola istanza di Chromium alla volta (due insieme si rubano il processore e il giro dura il doppio), e nessun file
  del gioco salvato mentre misura: il server di Vite ricarica la pagina e il giro si ferma a metà.
- Un giro completo (tre formati, quattro scene) dura circa 14 minuti in SwiftShader; `--formati=` e `--scene=` lo
  accorciano mentre si lavora.
- Ogni workstream confronta con `misure-base.json` e, quando cambia la base di proposito (una scena nuova, un modello in
  più voluto), la riscrive nella stessa modifica e lo dice nel messaggio del commit.

## 2. Le 17 regole

Per ognuna: la regola, poi dove la si trova già nel codice (da imitare, non da rifare).

1. **Si disegna solo ciò che la camera vede.** Frustum culling per cella e per copia; a bassa quota, occlusione dietro
   le isole (W13.2: `grafica/occlusione.js`, oltre 1200 m, con la mappa delle altezze).
   Oggi: `grafica/ritaglio.js` (le copie di aerei, navi, mezzi e contraerea fuori dall'inquadratura non si disegnano),
   le piante per celle (`grafica/terra.js`, `frustum.intersectsBox`), i rilievi con una maglia fitta solo dove la forma
   si vede (`grafica/rilievi.js`).
2. **Si carica solo ciò che serve.** Modelli e texture per zona e per vicinanza; prima piccoli, poi grandi; i lontani si
   scaricano. Il trailer non carica niente del gioco che il gioco non usi già (vedi regola 11).
   Oggi: la fisica Jolt arriva solo a trailer finito (`main.js`, `grafica/rottami.js`); piante e modelli Meshy arrivano
   mentre si sta nel menu e il via li aspetta (`grafica/piante.js`); il mondo dello scenario dopo si monta prima del
   FLY (`scena.prepara`). Lo streaming a zone vero è W13.3.
3. **Un oggetto ripetuto è una copia.** Una chiamata di disegno per tipo e per livello di dettaglio (`InstancedMesh`);
   gli oggetti fermi della stessa zona si fondono in una geometria sola.
   Oggi: `nemici3d.js`, `grafica/basi.js`, `grafica/terra.js`, `grafica/sagome.js` (tutte le specie di piante piatte
   in una chiamata per modo).
4. **Dettaglio secondo la grandezza sullo schermo**, non a distanza fissa. Sotto una soglia di pixel si passa alla copia
   leggera, poi agli impostori e ai cartelli; i passaggi sono sfumati a puntini, mai uno scatto che si vede.
   Oggi: `PX_LEGGERA` in `grafica/ritaglio.js` (28 px), le cinque fasce delle piante (`grafica/piante.js`,
   `grafica/sagome.js`, `GLSL_SFUMA`).
5. **Ombre solo vicino**, fatte da gemelli leggeri che vede solo la luce; niente ombre per ciò che è sotto pochi pixel.
   Oggi: il gemello delle ombre e `STRATO_OMBRE` in `grafica/ritaglio.js`.
6. **Texture**: atlanti e mipmap; sul telefono al massimo 1024 px, salvo gli eroi del trailer; WebP. KTX2 solo con il
   consenso di Davide (il 5/12 ha scelto di lasciare le texture come sono).
7. **Nessun oggetto nuovo per fotogramma** nei cicli caldi: vettori, array e matrici si creano una volta e si riusano
   (il raccoglitore della memoria che si ferma a pulire è uno scatto che si vede).
   Oggi: le particelle a colonne in `grafica/fiamme.js` e `grafica/effetti.js`, i nastri in `grafica/nastri.js`, `copia()` in `grafica/ritaglio.js`.
   (16/12) Scie e fili di fumo che seguono chi li lascia (condensa, fumo dei colpiti e di chi cade, razzi, detriti, gomme)
   sono **nastri continui** (`grafica/nastri.js`), non file di particelle: Davide non vuole «puntini». Le particelle restano
   per ciò che è fatto a pezzi (scoppi, fiamme, scintille, schegge, acqua, colonne di fumo ferme). Prova: `strumenti/prova-nastri.mjs`.
8. **Niente shader compilati a metà volo**: tutto si compila durante il caricamento.
   Oggi: `renderer.compileAsync` in `scena.js` (`prepara`); `strumenti/scatti.mjs` conta shader e texture nati in volo.
9. **A gioco fermo non si muove niente che non serva**; le cose lontane si aggiornano meno spesso (animazioni e logica
   grafica a passi più lunghi, W13.4).
10. **Particelle**: un bilancio per ricetta, un tetto di grandezza sullo schermo (nessuna più grande dello schermo),
    minimo 1,5 px (sotto, più trasparente invece che più piccola), scie sovrapposte almeno 1,2 volte il passo; quando
    il bilancio è pieno si tagliano prima gli strati che si vedono meno.
    Oggi: `grafica/fiamme.js` (punto minimo e tetto), il riempimento al 75% in `grafica/effetti.js` (`rogo`).
    Effekseer (`grafica/fx/`, 12/12): le sue chiamate di disegno **non** le vede `renderer.info` (né `?debug`, né
    `misura-scene.mjs`): le conta il tetto in `grafica/fx/catalogo.js` (chiamate di three del fotogramma prima + quelle
    degli effetti vivi ≤ 150 telefono, 220 PC) e le misura `strumenti/prova-fx.mjs --misure` contando le chiamate vere
    di WebGL. Un effetto nuovo nel catalogo dichiara le sue `chiamate` (uno per strato) e le sue `istanze` (misurate
    con `--diag`).
11. **Il trailer può spendere più del gioco**, ma solo con risorse caricate quando il trailer parte e lasciate andare
    quando finisce.
12. **Si misura sempre prima e dopo**, con lo stesso seme (`?debug`, `strumenti/misura-scene.mjs`). Un miglioramento
    non misurato non è un miglioramento.
13. **Il budget del §1 è un tetto**: non si alza per far passare una modifica. Se una cosa nuova non ci sta, si toglie
    altro o si chiede a Davide.
14. **Ogni modello nuovo** passa la catena del repository: `strumenti/alleggerisci-modello.mjs`,
    `strumenti/aggiungi-lod.mjs`, `strumenti/cuoci-dettagli.mjs`, `strumenti/controlla-modelli.mjs`. Nei GLB quantizzati
    la trasformazione dei nodi va cotta nei vertici (`matrixWorld`) prima di misurare o tagliare (vedi
    `caricaPilota` in `src/grafica/pilota-vivo.js`).
15. **Vegetazione: chiome di foglie, non blocchi.** Le chiome sono cartoncini di foglie con ritaglio alfa (bordo
    morbido a puntini o con *alpha-to-coverage*), normali piegate «a palla», luce che passa controsole, ombra interna
    nei colori dei vertici; ogni copia è un po' diversa (tinta, luminosità, scala, rotazione), il vento muove tronchi e
    foglie nello shader dei vertici, le piante stanno a gruppi con il sottobosco. Mai chiome piene (le «pagnotte» che
    escono da Meshy). Stile **realistico morbido** (Davide, 15/12). Le sagome lontane si ricuociono dai modelli nuovi;
    un albero nuovo entra solo dopo la prova fotografica a confronto. Ricetta, valori di partenza e passi: `ALBERI.md`.
    Oggi: la catena a cinque livelli c'è (`grafica/terra.js`, `creaPiante` e `FASCE`; `grafica/sagome.js`), e ogni pianta
    ha già luce, giallo, grandezza e rotazione sue (`tintaVera` in `creaPiante`), a macchie per palme e boschi. Mancano
    le chiome di foglie, il vento, la luce che passa e il sottobosco: da fare secondo `ALBERI.md`.
16. **Particelle morbide dove toccano una superficie.** Fumo, fiamme, schizzi e flak che incontrano mare, terra o navi
    si sfumano leggendo la profondità della scena (*soft particles*) invece di tagliarsi con una riga dritta. Si usa
    una profondità già disegnata: un passaggio in più solo per questo non sta nel budget del telefono. Dove non si può,
    l'effetto nasce un poco sopra la superficie.
    Oggi: `grafica/fiamme.js` non legge la profondità (da fare); lo scoppio Effekseer a terra nasce 2,5 m più in alto
    (`grafica/effetti.js`, 13/12).
17. **Solo risorse con licenza buona per l'App Store.** Sì: CC0, CC BY (con credito), MIT, Apache 2.0, Zlib, BSD, ISC,
    OFL (i testi di MIT, Apache e OFL vanno nella build), i modelli Meshy del piano a pagamento di Davide, i negozi
    royalty-free che permettono l'uso in un gioco distribuito. Solo negli strumenti, mai nel gioco: GPL (Blender MCP,
    modular_tree, openvat; quello che producono è nostro). No: NC, ND, licenze che escludono l'UE, origine non chiara,
    repository senza licenza. Ogni risorsa ha la sua riga in `CREDITS.md` e nei crediti del menu nella stessa modifica
    (piano del 12/12, §8).

### Come si sceglie una tecnica

Prima il sintomo misurato, poi la tecnica, una per volta. La tabella «sintomo → tecnica» (three.js e Godot), i budget
di partenza e l'elenco di cosa non fare sono nella skill globale `torny-scenario-leggero` (account di Davide, copia in
`dvdtornese-eng/torny-skills`); le stelle, l'attività e le licenze delle librerie sono nel documento del 15/12
«Scenario leggero e bello» (https://claude.ai/artifact/HFE2nhvdmtBGY53w9LnrV1). Le scelte già fatte per Pacific:

- l'occlusione dietro le isole si fa con la mappa delle altezze (W13.2), **non** chiedendo alla scheda grafica (in
  WebGL la risposta arriva in ritardo e gli oggetti sfarfallano);
- niente TAA (lascia scie dietro gli aerei veloci), niente SSAO, nuvole volumetriche o luce rimbalzata sul telefono;
- niente WebGPU finché `postprocessing` funziona solo in WebGL; niente KTX2 (Davide, 5/12);
- un solo sistema di effetti: Effekseer da vicino, `grafica/fiamme.js` per scie, lontano e riserva;
- librerie da aggiungere solo quando risolvono un sintomo misurato: `@three.ez/instanced-mesh` (ritaglio e LOD per
  copia), `three-mesh-bvh` (raggi veloci), `@dgreenheck/ez-tree` (alberi), `3d-tiles-renderer` (solo per i teatri con
  rilievi veri di W15).

## 3. Le scene di riferimento

`strumenti/misura-scene.mjs` le misura in tre formati: telefono dritto (390×844, `media`), telefono di traverso
(844×390, `media`) e PC (1280×720, `alta`), sempre con `?dpr=1`.

| Scena | Cosa | Quando esiste |
|---|---|---|
| `dogfight` | il primo fotogramma del Dogfight dopo FLY, sopra la laguna | da sempre |
| `eastern` | passaggio basso (120 m) sopra Eastern Island, la vista con più oggetti | da sempre |
| `flotta` | attacco in picchiata alle due portaerei giapponesi, da 1,5 km | da sempre |
| `trailer` | tutto il trailer (0-36 s, tempo finto), picco per inquadratura; la «picchiata» è la scena del piano | da sempre |
| `attacco-terra` | missione d'attacco a terra (W7) | da aggiungere quando c'è |
| `atterraggio` | atterraggio su pista o portaerei (W8) | da aggiungere quando c'è |

Chi aggiunge una scena la mette nello script, rifà `misure-base.json` e aggiorna questa tabella.
