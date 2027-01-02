# Effetti di combattimento (22/12)

Codice in `godot/effetti/`, prove in `godot/prove/effetti/`, foto con `godot/strumenti/effetti/scatta.sh`.
Le ragioni dei limiti, con le fonti: `godot-prove/effetti-combattimento/documenti/LIMITI-IPHONE.md`.

## Come funziona
- La simulazione manda eventi (`Evento`), gli effetti li disegnano e basta: stessa missione, stesse immagini.
- Ogni sbuffo è una riga scritta una volta, alla nascita. Dove si trova, quanto è largo e di che colore lo calcola la scheda grafica dal
  tempo: niente lavoro per fotogramma sul processore, e rallentatore e pausa funzionano da soli.
- Uno scoppio intero (lampo, fuoco, fumo, schegge) è **una chiamata di disegno**. Una sola chiamata anche per tutti i traccianti e le
  vampe, una per tutti i colpi piccoli, una per tutte le scie.
- I rottami sono i pezzi dei **modelli veri**: `strumenti/effetti/frantuma.gd` taglia i `.glb` in 22 pezzi. L'aereo che perde un'ala usa
  gli stessi pezzi senza quell'ala, quindi lo strappo combacia. **Da rilanciare quando un modello cambia o arriva un aereo nuovo**
  (`godot --headless --path godot -s res://strumenti/effetti/frantuma.gd`, 4 secondi): se si dimentica, `prova_rottami.gd` si ferma.
- Fori, strappi e bruciature si calcolano sulla vernice dell'aereo, nel punto colpito: nessuna immagine in più, nessuna chiamata in più.
- La scia di un aereo colpito è un nastro continuo. Gli sbuffi compaiono solo quando sono così larghi da toccarsi: mai palline in fila.
- I disegni sono cotti da noi (`fogli/`, licenze in `effetti/RISORSE.json`; le misure le fa `strumenti/effetti/fogli_telefono.py`), con sei direzioni di luce: il fumo prende il sole giusto.

- Ciò che brucia a terra (`terra.gd`) guarda le installazioni, non gli eventi: anche un replay che parte a metà ritrova i suoi incendi.
  Lontano resta solo la colonna (`colonne/`), sotto i 3,2 km si accende il fuoco vero di quel bersaglio.
- Fuochi di scena che non sono bersagli: in `ambiente` della missione `"fumi": [{"pos": [x, z], "tipo": "corazzata_in_porto", "brucia":
  "nero"}]`. Nessuna missione li usa ancora: servono dove la radio dice «vedi il fumo?» e lì non c'è un bersaglio (op1-m1, Ewa).

## Che cosa c'è
| Effetto | Evento | Stato |
|---|---|---|
| Traccianti e vampe per arma | SPARO | foto, prova |
| Colpi su lamiera, mare, terra | COLPO_AEREO, COLPO_MARE, COLPO_TERRA, COLPO_NAVE | foto, prova |
| Fumo, fuoco, caduta | FUMO, INCENDIO, ABBATTUTO | foto anche in missione, prova |
| Esplosione in volo | ESPLOSIONE | foto anche in missione, prova |
| Caduta in acqua e a terra | SCHIANTO_MARE, SCHIANTO_TERRA | foto isolata, prova |
| Bombe su mare, terra, nave (forza 0 = solo lo spruzzo) | SCOPPIO_BOMBA | foto anche in missione, prova |
| Contraerea | SCOPPIO_FLAK | foto isolata, prova |
| Colonne di fumo alte 1-3 km, visibili da 20 | bersaglio caduto o `gia_in_fiamme`; anche «fumi» di scena | foto in missione (op1-s1, op1-m1), prova |
| Fuoco da vicino: hangar, fila di aerei che salta pezzo per pezzo, nafta sull'acqua | lo stesso | nafta e hangar: foto in missione; fila che salta: foto isolata; prova |
| Sbarramento sopra il porto | batteria con `spara_a_tutti` | foto in missione (op1-s1), prova |
| Schiuma e nafta che restano, terra bruciata | dopo scoppi, tuffi, incendi | foto, prova |
| Pezzi che si staccano, aereo monco, aereo in pezzi | PEZZO_PERSO, ESPLOSIONE | foto, prova, `--moto` |
| Fori, strappi, bruciature sull'aereo | COLPO_AEREO, INCENDIO | foto, prova |
| Navi che bruciano (il fuoco segue la nave) | INCENDIO di una nave | foto in missione (op3-m3), prova |
| Navi che affondano: di lato, di prua, esplosa; «sotto» = solo acqua che ribolle | NAVE_AFFONDA | foto in missione (op3-m3), prova |
| Siluro: tuffo, scia di bolle, colonna (forza 0 = un tonfo) | SILURO_IN_ACQUA, SILURO_A_SEGNO | scia vista in missione (op3-m2); colonna: foto isolata; prova |
| Taglio bianco del periscopio, 20 m | nave di classe «sommergibile» | foto in missione (op1-s2), prova |
| Notte: incendi e scoppi si specchiano nel mare, il fumo si accende da sotto, fiammelle degli scarichi, vampe che illuminano l'ala | `Mondo.buio()` | foto in missione (op3-m1, op3-m3 portate di notte), prova |
| Proiettori di navi e batterie: cercano, trovano, abbagliano. Solo da vedere: la simulazione non sa se è buio | nemico entro 6,5 km, di notte | foto in missione, prova |
| Rovescio sotto una nuvola grossa: si vede da lontano, si attraversa; dentro si vede a un chilometro | `ambiente.rovesci`, o il livello del tempo (da 0,9 a 1,7) | foto in missione (op3-m1), prova |
| Gocce sul parabrezza: pioggia, nuvole, schizzi di una bomba vicina | vista dalla cabina, modello col nodo `Vetro` (oggi solo il F6F) | foto in missione, prova |

**Per chi scrive le missioni:** in `ambiente`, `"rovesci": 3` = le tre nuvole più grosse portano pioggia; `"rovesci": [[x, z]]` = piove
sotto la nuvola grossa più vicina a quel punto (si muove col vento). `"fumi"`: colonne di fumo di scena. `Rovesci.quanto(pos)` dice quanto piove in un punto.

**Come fa il rovescio:** chi ci sta dentro vede un altro tempo. `rovesci.gd` alza `Mondo.livello` e `Mondo.foschia` solo mentre il cielo
disegna il fotogramma e li rimette subito: nuvole, missione e simulazione leggono sempre quelli veri (lo controlla la prova).

## Limiti sul telefono
| Voce | Limite nel codice | Misurato |
|---|---|---|
| Scoppi vivi insieme | 14 (28 su PC) | +1 chiamata ciascuno |
| Aerei che fumano insieme | 8 (16 su PC) | +1 chiamata ciascuno, più il nastro comune |
| Navi che bruciano insieme | 5, con 2 focolai (10 e 3 su PC) | +1 chiamata ciascuna |
| Colonne di fumo | 12 | **1 chiamata per tutte**, vicine o lontane |
| Sbarramenti | 4 | 1 chiamata per tutti |
| Fuochi a terra da vicino | entro 3,2 km, dentro i 14 scoppi | +1 chiamata ciascuno |
| Scie di siluri e periscopi | 14 (32 su PC) | 1 chiamata per tutte |
| Pezzi di un aereo | 20.000 triangoli per tipo | da 12.000 (F6F) a 19.400 (B5N), 1 chiamata per tipo |
| Luci della notte (aloni, riflessi, scarichi, fasci) | 64 (128 su PC), 5 proiettori (10) | **1 chiamata per tutte**, di giorno 0 |
| Rovesci | 12 | 1 chiamata per tutti; da dentro +1 della pioggia del cielo |
| Lampi che illuminano chi guarda | 3 al secondo (fotosensibilità) | controllato dalla prova |
| Texture degli effetti | 12 MB (38 su PC), la prova si ferma sopra | 11,5 MB (34,5 su PC: erano 66) |
| Forza massima del colore | 2,0 (oltre, il renderer Mobile taglia) | nella ricetta |
| Lettura di profondità o schermo | mai | nessuna |
| Il peggio tutto insieme, sul telefono (12 aerei che bruciano, ogni evento tre volte) | 45 chiamate, 3.500 particelle: `prova_il_peggio_sta_nel_tetto` | 31 chiamate, 2.700 |
| Processore degli effetti in una battaglia vera (`prove/effetti/peso.tscn`, 30 al secondo) | niente scatti: maglie e shader presi all'inizio | media 0,5 ms qui (computer), peggiore 12 ms |
| Chiamate in tutto, missione op3-m1 senza strumenti | | da 14 a 86, aerei compresi |
| Chiamate in tutto, op3-m3 con una portaerei che affonda, senza strumenti | | da 30 a 32, circa 250.000 triangoli |
| Chiamate in tutto, op1-s1 con gli strumenti | 400 | da 216 a 228 (Mac 291) |
| Chiamate in tutto, op1-m1 con gli strumenti | 400 | da 314 a 384 |
| Chiamate in tutto, op3-m3 con gli strumenti (misura del 22/12 notte) | 400 (`G1-ARCHITETTURA.md`) | **da 395 a 443**: circa 350 sono dell'interfaccia |
| Chiamate in tutto, op3-m1 (23 nemici) sotto un rovescio | 400 | senza strumenti da 68 a 225, di cui 3 del rovescio; con gli strumenti **da 530 a 695** |

Conteggi presi con il renderer Mobile a 844×390 su una scheda grafica simulata: valgono come numeri di chiamate, **non come velocità**.

## Nel browser (renderer Compatibility, il solo che c'è in Safari su iPhone)
Sei cose lì sono diverse, e ognuna ha già rotto qualcosa. Le prove stanno in `prove/effetti/prova_browser.gd`.
1. **La curva dello schermo sta in ogni materiale e le trasparenze si sommano dopo.** Un colore già moltiplicato per la copertura esce nero o con gli
   orli colorati. Quindi tutti gli shader trasparenti lì sono `blend_mix` e finiscono con `uscita_mista` (`effetti/uscita.gdshaderinc`), che dà il colore
   pieno e quanto copre. Si cambia solo rifacendo uguale la copia in `prova_browser.gd`: controlla 8 corpi su 4 fondi fino a 8 strati.
2. **La luce pura copre invece di sommare**: l'alone largo di uno scoppio si disegna per primo, dietro al cuore (`Scoppi._in_ordine`).
3. **Colore e dati liberi di un MultiMesh arrivano a 16 bit** (interi esatti fino a 2048): un'ora scritta com'è va a scatti di un secondo e una scia sparisce.
   Le ore si scrivono in due numeri (`effetti/sedici_bit.gd`), i numeri grandi vanno nella matrice, che resta a 32 bit.
4. **I colori delle texture e in uscita non sono convertiti**: `da_foto` in lettura, `al_motore` in scrittura (`comune/colore.gdshaderinc`).
5. **Una luce con le ombre si disegna in un secondo giro**, sommato dopo la curva: per questo lì il sole non fa ombre (`Cielo.sole_con_ombre`).
6. **Uno shader si compila la prima volta che si disegna, e intanto il gioco è fermo.** Ciò che compare solo in battaglia si mostra prima, nascosto:
   `Effetti.mostra` e `DA_MOSTRARE`, che l'attesa (`interfaccia/attesa/preparazione.gd`) percorre a passi. Un effetto nuovo va aggiunto lì o la prova
   si ferma. Una luce vera fa ricompilare tutto ciò che tocca: lì gli scoppi non ne accendono (`LuciLampo.vere`), le foto con e senza sono uguali.

I limiti sono quelli del telefono (`ProfiloGrafico.leggero()`). Foto col renderer del browser senza browser: `apt-get install libegl1 libgles2`, poi
`xvfb-run godot --rendering-method gl_compatibility --rendering-driver opengl3_es` su `prove/effetti/foto.tscn` con `--profilo=web`. In un browser
vero: `node godot/strumenti/effetti/prova-browser.mjs --motore chromium|webkit --formati iphone-lato,iphone,ipad` (2 minuti): esporta le inquadrature,
fa scoppiare e bruciare, conta fuoco vivo, arancio e fumo scuro (`vede` in `inquadrature.json`; «niente X» e «poco X» mettono un massimo). Con le esplosioni nere rimesse apposta segna 4 errori.
Con `--prepara si` conta invece gli shader nati combattendo, in 16 scene, dopo la preparazione vera del gioco: il 22/12 erano 57 (in 12 scene), ora 0.
Passa `--prepara=tutto`, se no l'attesa prepara solo ciò che serve a quella missione (notte e pioggia no) e la conta li segna. L'attesa **nasconde** ciò che ha
già disegnato: chi in `Effetti.mostra` usa un aereo deve prima renderlo visibile. Dal terzo giro online i fori sulla pelle (`feriti`) non li vedeva nessuno, e
il gioco si fermava al primo aereo colpito.
`--esporta CARTELLA` fa solo la pagina, `--pagina CARTELLA` prova solo quella: servono dove il browser gira su una macchina senza Godot.
Misurato il 22/12 in Chrome: al massimo 24 chiamate di disegno per tutta la scena; un aereo che esplode ne aggiunge 2 o 3. Velocità su un iPhone vero: [DA VERIFICARE].

## I rottami con Jolt (26/12; Davide: «dove sta tutta la jolt-physics?»)
- In aria i pezzi seguono la formula (`moto.gd`, uguale nello shader) e non costano niente. **7 metri prima dell'acqua o della terra, o sopra una nave,** i più grossi
  diventano corpi di Jolt con la stessa posizione, velocità e rotazione (`Rottami.aspetta`, `_diventa_corpo`): il passaggio sposta il pezzo di mezzo metro al massimo.
- `effetti/rottami/fisica.gd` parla col `PhysicsServer3D`, senza nodi: il motore del browser non ha `RigidBody3D`. Terreno a riquadri di 64 m solo sotto i pezzi, navi con le
  scatole di `Nave.taglia`, acqua come un piano che dopo i rimbalzi lascia passare e spinge in su. Finiti i pezzi si smonta tutto. Lo spruzzo o la polvere nasce dove toccano.
- Quanti: 8 corpi insieme sul telefono (5 a scoppio), 16 altrove; un corpo vive 26 s al massimo. Un'ala che vola intera è un corpo solo.
- Lo shader li riconosce da `fisici` (perno, chiave, quaternione): nessuna riga e nessuna chiamata di disegno in più.
- Gli ingombri stanno in `scatole.json`: dopo `frantuma.gd` rifarli con `godot --headless --path godot -s res://strumenti/effetti/scatole.gd`.
- La partita non ne sa niente: danni, punti e regole non cambiano. In `project.godot` i limiti di Jolt sono bassi apposta (2 MB di appoggio, 256 corpi).
- Peso: il motore del browser passa da 4,90 a 5,26 MB (brotli); un passo con 8 pezzi costa 0,11 ms in Chrome (iPhone vero [DA VERIFICARE]).
- L'apertura del gioco superava il tetto di memoria (47,3 MB su 46): i sottotitoli delle voci sono passati nel pacchetto `volo` (`Taglio.SOTTOTITOLI`, `Traduzioni.voci`).
- Foto: `--inquadrature=pezzi-mare,pezzi-ponte` e `pezzi-terra` con `--mappa=midway`. `pezzi-mare` è anche in `prova-browser.mjs`: un motore compilato senza Jolt la ferma.

## Lo sparo dal 24/12 (prevale sulle sezioni più vecchie)
- 24/12 12:52, Davide: via le linee gialle, si torna alla prima versione del 22/12 (commit 7a94d7cd9). Di un colpo si vede la **scia di fumo** (`VERTEX.z = 0` nella
  rete, classe 3 nel fragment): nasce sottile, si allarga, si sfilaccia e si scioglie in meno di un secondo (`scia`, `resta` in `Traccianti.TIPI`). Il proiettile è un puntino
  bianco caldo, la vampa un soffio, e poi lo sbuffo di fumo.
  Dal 25/12 (Davide) questo vale **solo per gli aerei**, con la scia un po' più leggera; navi e armi a terra non fanno fumo (`scia` 0, nessuno sbuffo): una linea breve e sottilissima. Il colpo va dritto: niente caduta disegnata.
- La battaglia di Midway comincia all'alba: proiettile e vampa seguono la luce attorno (`chiaro_attorno`), se no con l'esposizione aperta sono mattoncini bianchi; il
  fumo prende la luce del cielo dietro, se no contro l'alba pare fuliggine. Ogni ritocco si guarda alle 10, alle 5:24, alle 19 e alle 21:30 (`--ora=`).
- Controlli: `spari-finiti` e `spari-alba` («scia» = punti più chiari che a cielo pulito), nessuna «luce calda» in `colpo-lontano` e `nave-spara`.

## Il fuoco di navi e terra dal 29/12 (Davide: «del doppio… come intensità», «vedi i lampi, poi la linea un po' prima che arrivi»)
- Ogni colpo di navi e terra accende il suo **lampo** (`vampa_fissa`, 0,12 s, cala mentre dura), anche quando la linea non si disegna. I pezzi grossi hanno solo il lampo.
- La **linea** si vede solo nell'ultima metà del volo, al più `LINEA_S`: `Effetti._linea` la fa nascere a mezza strada (`dopo` in `Traccianti.spara`). Così il posto in
  cielo dura metà tempo e le linee al secondo raddoppiano, restando al massimo 5 per nave (`IN_CIELO_NAVE`). A terra una per postazione.
- Un colpo che arriva prima di farsi vedere non compare più (`_prima`, `ferma`).
- **Scoppi** fino a 7 al secondo. Sul telefono gli effetti interi sono 14: fra 260 e 700 m lo stesso scoppio sta nel disegno della cortina, senza bagliore (a quella
  distanza era una pallina bianca). Quelli vicinissimi, che fanno tremare, restano quanti erano (`APPRESSO` dimezzato).
- **Polvere** dietro a carri e jeep in marcia: `polvere` nei colpetti, la chiede `VeicoliVisti`. La tinta è grigia apposta: il sole basso la scalda da solo.
- Guardarlo: `SCENA=res://prove/modelli/foto.tscn strumenti/mondo/scatta.sh … --gioco --missione=atollo --guarda=akagi --da=1450 --su=360 --sotto-tiro --scatti=4`
  (chi gioca sta fermo sotto tiro davanti alla camera). Contato in `prove/effetti/prova_fuoco_navi.gd`: un minuto a 1500 m da una portaerei.

### Contraerea a cono e cannoni delle portaerei (30/12)
- Regola `tetto_scoppi_m` di `dati/volo/regole.json` (2438 m = 8.000 piedi; 0 = tutto come prima, vale per chi è in `in_attesa`). `FuocoDiBordo.cono` dice
  quanto è fitto il fuoco di una nave o di un cannone di terra in un punto: pieno dentro il cono (250 m per lato a 1.000 piedi, 750 a 3.000), metà a 1 km, zero a
  2,5 km. `fitti` somma i coni, al più 9 scoppi al secondo, più radi negli ultimi 1.500 piedi. Il caso sceglie chi spara, mai quanto.
- Gli scoppi dei pezzi della missione diretti a chi gioca stanno nello stesso conto (`carica`). Prova: `prove/nucleo/prova_contraerea_a_cono.gd`.
- **Portaerei**: un colpo ogni 1,6 s sulla nave nemica più vicina entro 16 km (`Flotta.TIRA_PORTAEREI`), senza danni. Ogni colpo, anche verso gli aerei, è il
  lampo dei pezzi grossi più `fumata` nei colpetti (`Effetti._cannonata`): non occupa i posti delle esplosioni.
- Guardarlo dall'alto: come sopra, con `--picchiata --da=450 --su=600`.

### La contraerea come nella scena del ponte di «Devotion» (riferimento del 29/12)
Solo spunto, guardando i fotogrammi pubblici: lampi piccoli da più lati, linee sottili che incrociano, schizzi bianchi attorno a chi passa basso, fumo grigio.
- **Da più lati**: `FuocoDiBordo._scegli` dà prima 4 bocche a ogni nave a tiro, poi le restanti alle più vicine. Le bocche restano 48.
- **Scoppi** (`flak`, `CORTINA`): lampo breve, fumo grigio che si allarga e si scioglie in 4-7 s. Tinta sotto 0,30 (`prova_effetti`): più chiaro, all'alba, è cartone.
  Il bagliore della cortina di giorno è un punto; col buio lo ingrandisce `Scoppi.cortina`.
- **Schizzi** (`Effetti._cadra`, `_cadono`): sotto i 120 m di quota i colpi già sparati cadono in fila davanti e di lato, mai addosso; sulla terra è sabbia.
- **Lampi**: lato minimo in punti sul lato CORTO dello schermo (0,9%). Un iPhone vero ha tre volte i punti delle foto a 390: coi 3,5 punti di prima erano la metà.
- **Alone** (29/12, a parità di costo): il bagliore a schermo intero nel browser resta spento. Ogni scoppio e
  ogni fuoco ha una particella `BAGLIORE` di tinta `ALONE` al posto di una scintilla o di una fiamma; il lampo di navi e terra ce l'ha dentro lo stesso quadro.
- **Quasi a terra** (29/12, regola `quota_scoppi_m` di `dati/volo/regole.json`): sotto quella quota (150 m sopra terra o mare) non scoppia niente, da nessuna fonte, e i pezzi grossi non tirano a chi ci vola.
- **Fuoco da terra**: postazioni, cannoni degli aeroporti e carri usano lo stesso lampo e la stessa linea delle navi (`Effetti._sparo`: tutto ciò che non è `VistaAereo`).
  La granata di un carro alza terra (`COLPO_TERRA`, nome `granata`). Prova: `prova_a_terra_come_sulle_navi`.

### Lampi dentro la nave (29/12, sera)
Vale più di quanto scritto sopra sull'alone e sulla misura dei lampi di navi e terra. Il lampo (`traccianti.gdshader`, classe 1,25) non ha più l'alone largo il doppio e non passa `LAMPO_MAX` (6,5 m), per quanto lontano.
È la luce di due volumi sfumati, fiammata lungo la canna e sbuffo in cima: cambia con l'angolo di chi guarda. Il quadro sta davanti alla bocca, verso la camera e grande uguale sullo schermo: così lo scafo non lo taglia, senza leggere
la profondità (su Safari costerebbe una copia dello schermo). Lo stesso per lampi e aloni degli scoppi (`particelle.gdshader`), ridotti a 34 m al massimo. `Effetti.alla_bocca` porta ogni vampa sull'arma più vicina del modello
(`punti.bocche` della scheda) o sulla canna della postazione. Prova: `prova_lampi_dentro_la_nave`. Foto delle postazioni nemiche: `--guarda=flak_76,mitragliere_25`.

### Polvere e acqua sotto l'aereo (29/12)
`Effetti._raso`: chi corre su una pista o vola sotto i 24 m dalle ruote alza polvere ai lati (`polverone`); sull'acqua una nebbiolina (`nebbia_mare`) e una striscia mossa
(`ScieMare.periscopio`, lunga e larga). Forza da quota e velocità (`smuove`); niente sul ponte di una nave. Vale per chi gioca e i tre aerei vicini. Nessun disegno in più: anello dei colpetti e scie già esistenti.
Lo sbuffo viaggia un po' con l'aereo (`eredita`): fermo nell'aria, dalla camera dietro non si vedrebbe. Foto: `foto.tscn … --gioco --missione=atollo --raso=x,z,quota,velocità,rotta`. Prova: `prova_raso.gd`.

## Traccianti e colpi a segno (22/12, dopo la prova di Davide: «aghi che volano all'infinito», «i colpi li trapassano senza effetto»)
- Un colpo di mitragliatrice vive 2,2 secondi nel nucleo, ma la sua **luce** 0,8-1,2 (`brucia` in `Traccianti.TIPI`), poi arrossa, sfarfalla, cala più in
  fretta (`CEDE`) e si spegne. La contraerea brucia 6-9 secondi. Dietro resta 0,75 secondi un filo di fumo (`FILO`) che si torce e si dirada.
- `FILO`, `CEDE` e `G` sono scritti sia in `traccianti.gd` sia nello shader: la prova si ferma se non sono uguali.
- 23/12, Davide: «spara molto velocemente, non riesco a capire; grossi, dei triangoloni». Si vede una botta per volta (`Effetti.COLPI_VISTI`: .50 8 al
  secondo, .30 e 7,7 10, 20 mm 6; a coppie se sparano le due ali), con una vampa per tracciante. Il suono deve tenere lo stesso ritmo. La contraerea no.
- I traccianti degli aerei si disegnano al 65% della velocità sulla stessa strada (`LENTO`): si fermano dove si ferma il colpo del nucleo, i danni non
  cambiano. Sono fili lunghi (mai meno di sette mezze larghezze, mai larghi più del 6 per mille dello schermo per lato).
- Un centro (`_centro`) è un lampo breve e quattro scintille (`lamiera`), e basta: una raffica buona sono venti centri al secondo, e con fumo e
  pezzetti a ogni colpo l'aereo inseguito spariva (Davide, 22/12: «mi piace lo sparo, però meno fumi, meno cose»). Il velo di fumo e i pezzetti
  (`strappo`) e lo scoppio di granata si vedono al massimo ogni 0,7 secondi per aereo (`STRAPPO`); schizza via un colpo su dieci (`RIMBALZI`).
  Scena `raffica`. Oltre 60 m il centro cresce con la distanza, fino a 4,5 volte per chi gioca e 2 per gli altri: a 300 m, su un iPhone di lato, il
  lampo è largo 9 punti su 390. Sull'aereo di chi gioca è ridotto, per non coprirgli la vista.
  **Quanto cresce lo decide lo shader a ogni fotogramma** (`cresce`, `SI_VEDE_FINO_A`), non la nascita: deciso alla nascita, quando la ripresa di un
  abbattimento saltava accanto all'aereo i pezzetti restavano larghi due metri (scena `stacco`). I pezzetti hanno la vernice di chi è colpito
  (`RicetteScoppi.PELLE`: un aereo nuovo che non c'è prende il colore della sua parte) e non si disegnano a meno di 6 metri dalla camera.
- Scene `insegue` e `spari-finiti`: due secondi dopo la raffica nel cielo non deve restare «luce calda». Con lo shader vecchio la prova fallisce.

## Fuoco e fumo da vicino (22/12, terzo giro giocato online)
- **La fiamma lungo la fusoliera** è nel nastro (`nastri.gdshader`, stili col `fuoco`), non negli sbuffi. Ha un rumore suo, letto sfocato e **mai piegato su
  di sé**: piegare il rumore con un altro rumore va bene per il fumo, ma con colori accesi da dieci metri sembra marmo. Dove c'è fiamma il fumo nero non
  si disegna. Scena `fuoco-vicino`: almeno 4 millesimi di «cuore di fiamma», al massimo 25 di «marrone» (prima: 0 e 42).
- **Il fumo che si attraversa** si dirada in proporzione a quanto riempie lo schermo (raggio diviso distanza), non a una distanza fissa: così chi cade lontano
  tiene la sua colonna nera e quello che la insegue ci vola dentro vedendo. Negli sbuffi è `dirada` (0..1) nelle ricette, nel nastro è scritto nello shader e
  risparmia il fumo appena uscito. Scena `attraversa`: al massimo 4 millesimi di fumo scuro (prima: 24).
- **Due derive** (B-25, P-38, G3M): il pezzo «timone» delle maglie è vuoto. `Rottami.Tipo.pieni` tiene fuori i pezzi vuoti, e chi perde il timone perde il mezzo
  piano di coda che lo porta. Prima il pezzo partiva da un punto non finito (zero diviso zero).
  Il secondo timone è un nodo a sé (`Timone_2`): sta in `DanniVisibili.PELLE`, se no resta sospeso in aria. Scena `due-derive`.

Visti nei fotogrammi del video (22/12, sera):
- **La palla di fuoco spenta** restava una zolla nera coi bordi netti per un secondo, soprattutto controsole sul mare. Ora sfuma già mentre si spegne
  (`sparisce` 0,36) e il posto lo prende il fumo morbido, acceso da sotto (`sotto`, `cala`). Foto: `scoppio-in-mare`, che si giudica col colore «poco nero».
- **La contraerea appena nata** era una stella: nel filmato `flak` i disegni dal secondo al nono hanno le punte. `primo` negativo vuol dire «prima il
  lampo, poi salta fin lì». Foto: `flak-nasce`, `porto-contraerea`.

## Acqua, fiamme e fumo all'alba (28/12, «riattiva tutto»: ciò che si vedeva ancora finto)

- **Acqua sollevata** (`"acqua": true` in `ricette.gd`, `emissione` negativa nello shader): con la luce del fumo una colonna usciva dallo schermo tutta bianca,
  senza pieghe, e all'alba color sabbia. Ora le pieghe contano il doppio, l'ombra prende il cielo e ciò che ha dietro (`ACQUA_*` in `particelle.gdshader`).
  Le colonne si sciolgono al 70% della vita: gli ultimi disegni sono una tenda coi lati dritti. Controllo: `poco bianco pieno` su `bomba-mare`.
- **Fiamme che toccano qualcosa** (asse, ciclano, `contatto` sopra zero): il filmato è un getto dal fondo piatto e da lontano era una fila di cubetti gialli. Lo shader
  le stringe salendo, le fa ondeggiare e sfuma la base a lingue. Quella attaccata a un aereo (contatto zero) resta com'era.
- **Bomba sulla nave**: uno strato di fumo in più, alto quanto la palla di fuoco, che c'è già quando lei si spegne: prima dopo tre secondi spariva di colpo.
- **Fumo color mattone all'alba**: `neutro` in una ricetta toglie al sole parte della tinta, a parità di luce. Solo bomba sulla nave e incendio: sull'aereo che scoppia
  controsole il fumo diventava nero (lo ferma `poco nero` di `scoppio-in-mare`), e la contraerea è approvata com'è.
- **Schiuma**: meno sole (a mezzogiorno era una lastra bianca) e tinta quasi neutra (all'alba era viola).
- **Affondamento**: vapore largo quanto il fuoco invece di quattro sbuffi nello stesso punto; le bolle crescono e si fanno più fitte con l'allagamento.
- **Fiamma dietro un aereo** (`nastri.gdshader`, `fili`): filamenti tra giallo e arancio, perché da vicino era una pennellata liscia. Mai fino al bruno.
- Nessun disegno nuovo e nessuna chiamata in più: sul telefono cambiano poche istruzioni dello shader.

## Scoppi grossi (23/12, Davide: «effetti da Call of Duty»)

- Bomba sulla nave: palla di fuoco grossa e colonna di fumo che nasce per 8 secondi dallo stesso punto (`bomba_nave` in `scoppi/ricette.gd`).
  Se il fumo nasce tutto insieme diventa una palla che vola via. Bomba a terra, in acqua e siluro: getti e zolle più alti e larghi.
- Un posto tiene `Scoppi.PARTICELLE` particelle: quelle in più spariscono senza avvisi (lo controlla `prova_effetti`).
- Nessun disegno nuovo: il peso su iPhone non cambia.
- «Fumo scuro» nella prova colori (`prove/effetti/foto.gd`): soglia portata da 95 a 110 perché col cielo di oggi il sole lo schiarisce;
  le sole scie degli aerei in fiamme sono un po' più scure.

## Colpire e abbattere (25/12, Davide: «l'esplosione, il click, il rumore che fa piacere»)

- Chi cade senza esplodere lancia `vampata`: palla di fuoco grande quanto l'aereo, pezzi di lamiera, poco fumo. `ABBATTUTO` arriva con `vivo` già
  falso anche per chi sta solo cadendo: si guarda `Danni.stato` (`_abbattuto` in `effetti.gd`).
- `cresce` in una ricetta: lo scoppio si ingrandisce con la distanza a ogni fotogramma, come i colpetti. MAI ingrandirlo alla nascita: la ripresa
  dell'abbattimento arriva a pochi metri e lo schermo diventa tutto arancio.
- Posti: uno scoppio più giovane di `DA_VEDERE` secondi non cede il posto alla contraerea.
- Accanto alla camera: i colpi di navi e terra sono fili da 1 pixel, mai più lunghi di `CORTA_BORDO` di schermo; vapore e benzina (`nastri`) si
  sciolgono quando diventano larghi (`CHIARO_VICINO`). Scene da guardare: `abbatte`, `nave-passa`.

## OpenGL (telefoni Android vecchi, simulatore di iPhone)
Provato con OpenGL ES 3.2 senza `GL_OES_texture_float_linear`: fori, bruciature e braci si aggiornano. Regola: un'immagine che si riscrive in partita è a
16 bit (`FORMAT_RGBAH`), mai a 32: Godot la converte e il secondo aggiornamento viene rifiutato. A 16 bit gli interi sono esatti fino a 2048.
Notte e rovescio visti anche nei formati iPad 1180×820 e 820×1180.

## Nessuno scoppio senza causa

- Un effetto nasce da un `Evento` o dal suo seguito. `effetti/registro.gd` tiene di ognuno evento, autore, arma, punto, ora e se è ancora acceso; ciò che nasce senza causa si conta in `senza_causa`. Nel diario: `-- --registro-effetti`, nel browser `?registro=1`.
- Un colpo di cannone in mare ha prima la sua `GRANATA` in volo (un anello di traccianti suo, `Traccianti.GRANATE`) e alza solo acqua (`granata_mare`): mai la ricetta di una bomba, e da lontano non tuona.
- Un siluro a fine corsa (`arma` = `fine_corsa`) non fa niente. Prova: `prove/effetti/prova_causa.gd`.

## Non verificato
- Fotogrammi al secondo, calore e memoria su iPhone vero; sovradisegno col fumo addosso alla camera.
- Quanto dopo il siluro affiorano le bolle (3 secondi nel codice) [DA VERIFICARE con fotografie dell'epoca].
- Pearl Harbor sopra l'isola: la mappa «oahu» non c'è ancora, nelle foto i fuochi stanno sul mare aperto; mancano anche i modelli di
  hangar, corazzata e aerei parcheggiati.
- Notte e rovesci: nessuna missione pronta li usa ancora; nelle foto il tempo e l'ora sono cambiati a mano.
- Dalla cabina le righe della pioggia vicina (del cielo, in 2D) passano sopra i montanti: segnalato all'area mondo.
- Mancano i modelli del siluro in corsa e del tubo del periscopio: si vede solo l'acqua.

## Trailer
La macchina che gira il trailer da 15 secondi, come usarla e come cambiare aereo: [TRAILER.md](TRAILER.md).

## Scoperto provando in missione
La sagoma che riceve i colpi sta 2,6-2,8 m davanti al modello visibile (a6m, f6f). `effetti/sul_modello.gd` riporta il disegno sul
modello e una prova lo controlla. I dati sono dell'area volo, che è avvisata: quando li corregge, lo spostamento diventa zero da solo.

## Altre foto e controlli
- Un'altra ora o un altro aereo: `scatta.sh --inquadrature=ala --tipo=f6f --ora=21`. Verificate di notte e a 390×844: sparo, contraerea,
  bomba su nave.
- `scatta.sh --solo=effetti --moto`: i pezzi stanno dove dicono i conti? Serve una scheda grafica anche finta, quindi non è in `prova.sh`.
- Dentro una missione: `prove/effetti/battaglia.tscn` (`--ora=21.5 --livello=0.7 --rovesci=x:z --dentro=CABINA` cambiano ora, tempo e vista; `--guarda=tipo` segue un mezzo, `--fragili=2` fa affondare le navi con due bombe).

## Foto (profilo telefono)
![Fogli del computer: a sinistra 66 MB, a destra 34,5](foto/memoria-prima-dopo.jpg)
![Il fumo di Pearl Harbor da venti chilometri, op1-s1](foto/pearl-da-venti-km.jpg)
![L'Arizona e lo sbarramento, telefono in piedi, op1-s1](foto/pearl-arizona-telefono-in-piedi.jpg)
![Wheeler in fiamme, op1-m1](foto/pearl-wheeler.jpg)
![Da Ewa verso il porto, Mac, op1-s1](foto/pearl-ewa-mac.jpg)
![Di notte: proiettori e una portaerei colpita, Mac, op3-m3](foto/notte-proiettori-mac.jpg)
![Duello di notte, telefono, op3-m1](foto/notte-duello-telefono.jpg)
![Si attraversa un rovescio, telefono, op3-m1](foto/rovescio-telefono.jpg)
![Gocce sul parabrezza, Mac](foto/gocce-cabina-mac.jpg)
![Portaerei che affonda, missione op3-m3](foto/missione-portaerei-affonda.jpg)
![Due siluri in corsa, missione op3-m2](foto/missione-siluri.jpg)
![Lo Zero ferito e bruciato](foto/zero-ferito.jpg)
![Lo Zero perde un'ala](foto/zero-perde-ala.jpg)
![Abbattimento visto dal giocatore](foto/missione-abbattimento.jpg)
![Formazione sotto attacco](foto/missione-formazione.jpg)
![Scia di un aereo in fiamme](foto/missione-scia-in-fiamme.jpg)

Spari più leggeri (Davide, 23/12: «mi piace ma fallo meno evidente, così si vede dove va il colpo»): filo dietro i traccianti 0,6 s invece di 0,75,
opacità 0,32 invece di 0,5, primi 0,14 secondi quasi trasparenti; sbuffo alla canna 0,20 invece di 0,30; fumo di `strappo` e `granata` più leggero.

