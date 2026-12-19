# Reintroduzione delle novità tolte col ripristino fe3c077 (18/12)

Il 18/12 alle 06:36 il gioco è tornato alla versione del 16/12 14:20 (copia ferma di tornil e6d272b). Questo file elenca **tutte** le novità tolte (279 commit tra la fine del 16/12 14:20 e 725abe7, l'ultimo prima del ritorno) e dice per ognuna a che punto è. Si aggiorna a ogni voce pubblicata. Come si è ricavato: `git log 87863e7..725abe7`, poi per ogni commit si è misurato quante righe aggiunte sono ancora su main.

**Correzione del 18/12 (trovata preparando FR):** la base di confronto 87863e7 è del 14:26, ma il gioco ripristinato è del 14:20 (identico a b0b8779 salvo i ritocchi dei thread di oggi). Gli 11 commit tra le 14:20 e le 14:26 sono stati tolti anche loro e non erano nell'elenco: vedi la sezione «Commit 14:20–14:26» qui sotto. Si ritrovano con `git log b0b8779..87863e7`.

## Regole per riportare una voce (Davide, 18/12: «con razionale e con qualità»)

1. **Una voce alla volta**, nell'ordine sotto (dal più sicuro). Prima si rilegge il codice originale e si capisce perché c'era (il razionale va in un commento breve, in italiano), poi si adatta alla base attuale: niente copia cieca di commit, niente pezze.
2. **Mai modelli 3D costruiti in codice** (aerei, navi, uomini, mezzi): solo `.glb` di Meshy di Davide. Se una voce ne ha bisogno, si riporta la logica e si segna qui quale modello serve.
3. Rientrano i controlli «in attesa» di `strumenti/prova-regressioni-attesa.json` che la voce fa tornare veri (si tolgono dall'elenco). Una voce con simulazione cambiata prende un nuovo `VERSIONE_REGOLE` (oggi 116) e una riga in `REGOLE-STORIA.md`; il numero che aveva allora si scrive nella riga.
4. Prove: `npm run build`, la prova della voce, `npm run prova-dispositivi` (iPhone 390x844 e 844x390, iPad 820x1180 e 1180x820, Mac), `npm run prova-lingua` se tocca testi o menu; foto prima/dopo per le voci visive. WebKit nel cloud non c'è: ciò che non è visto su Safari vero è `[DA VERIFICARE su Safari]`.
5. Pubblicazione col semaforo (`semaforo.mjs prendi`, commit con `Semaforo: …` e `Provato: iPhone, iPad, Mac`), poi si guarda che il deploy sia verde. **Se una voce peggiora qualcosa, non si pubblica e si scrive qui perché.**
6. Non si tocca il lavoro degli altri thread: modelli Meshy, trailer e effetti (Vulcano), audio (Eco), HUD iPhone, mondo 3D, collaudo (Guardia).

## Ordine di riporto (sicurezza decrescente)

| N | Sigla | Voce | Stato | Rischio | Modello in codice? |
|---|-------|------|-------|---------|--------------------|
| 1 | C1 | Fine missione da blockbuster (stelle, numeri che salgono, medaglie) e pagine che scivolano | pronta (build e prove verdi) | basso | no |
| 2 | C2 | Primi minuti del giocatore nuovo e consigli del primo volo | pronta (build e prove verdi) | basso | no |
| 3 | LA | Lato giapponese: missioni con nome e testo propri, obiettivi propri (Henderson, scorta ai Betty), radio della Marina imperiale | pronta (build e prove verdi) | medio-basso | no |
| 4 | CA | Carriera: assi con nome e livrea, medaglie, due carriere per lato, taratura campagna | CA-1/2/3 pronte (regole 117): due carriere per lato, gradi/livree/medaglie/compagni imperiali, assi di metà campagna. CA-4 taratura campagna spostata dopo le voci di simulazione (va misurata sulla sim finale, col bot) | medio-basso | no |
| 5 | FR | Fronte del Pacifico: carta nautica animata, carta tattica toccabile, fronte giapponese | FR-1 su main (carta nautica animata, fronte giapponese Hawaii/Australia, cinegiornale, rinforzi e perdite di squadriglia, debriefing). FR-2 pronta: carta tattica (N o tocco breve) e foglio degli obiettivi in pausa; i consigli per fazione erano già rientrati con C2/LA; il vento sulla carta arriva con PO | medio | no |
| 6 | CG | Cinegiornale di fine operazione, comandante che parla nel debriefing | CG-1/2/3 su main (bc71b82, grafica); comparse (marinai, meccanici) in attesa dei .glb Meshy; filtri foto fatti | medio | no |
| 7 | SV | SURVIVAL: ondate a tema, boss, potenziamenti, classifica, sfida del giorno, modificatori | pronta (regole 122): ondate a tema, boss (bombardiere capo, poi corazzata con contraerea pesante), potenziamenti a scelta 1/2/3, ricognitore bonus, modificatori NIGHT e GUNS ONLY, sfida del giorno, classifica con nome e aereo, fine con statistiche e condivisione. Il modificatore STORM è rientrato con ME-1 (18/12, regole 136). In attesa: musica a strati asso/boss (`suoni.stratoMusica`: con l'audio), prova al vento (abcde98: con PO), tipo vero sulla freccia dal lato giapponese (fatto: «frecce con il tipo vero», nemici3d.js `tipoNemico`, blocco 46) | medio | no |
| 8 | IN | Indicatori: freccia di bordo con tipo e distanza | su main (18/12; dal lato giapponese il tipo è quello vero del nemico, MUSTANG/CORSAIR/B-17, blocco 49 di prova-regressioni): tipo (ZERO, BOMBER, GROUND, TRUCK, FLAK, BASE, BATTLESHIP, SCOUT) davanti alla distanza su una riga, tradotto in sei lingue; più grande sul telefono; il triangolo non esce più dallo schermo (difetto già presente a 14 px dal bordo, iPhone in piedi); prova-freccia-browser.mjs + blocco 40. Il tipo «BATTLESHIP/SCOUT» serve alla SOPRAVVIVENZA | basso | no |
| 9 | C3 | Interfaccia anni '40 (libretto, scuola, stile-40), suoni dell'interfaccia | pronta (18/12): libretto del pilota (tessera di carta, numeri a stencil, gradi coi timbri) e scheda della scuola vestiti come la carta di stile-40; radio che non si ferma se manca una frase; blocco 42. Non portati: i biglietti delle lezioni (la scheda ha una lezione sola) e i suoni dell'interfaccia (audio: Eco) | medio | no |
| 10 | IA | Nemici più furbi: veterani, novellini, forbici e split-S, contraerea, navi sotto attacco, scorte, tenaglia, bombardieri | pronta (18/12) in tre parti: A bombardieri che si difendono (regole 123), B piloti più furbi (124), C SBD in picchiata, tenaglia dei siluranti, navi più furbe (125); resta fuori il fumo visibile della cortina (con SB) e il ritocco 81 delle scorte (non serve: prova-scorta-sola) | medio-alto | no |
| 11 | PO | Portaerei: vento e controvento, mare mosso, traffico, catapulta con conto alla rovescia, wave off, ripresa del lancio, ponte giapponese | in corso, a pezzi. PO-1 pronta (regole 128): vento vero per partita, deriva, velocità rispetto all'aria, nave controvento da 10 km, fumo col vento, freccia del vento sulla carta tattica; `prova-portaerei.mjs` entra nella build. NON ripresa: la manica a vento (palo e coni costruiti in codice, aspetta il modello Meshy). PO-2 pronta (regole 129): portaerei giapponese come base di chi vola col Giappone (`vestiPortaerei`, ponte ±16 m, isola a sinistra, corsa libera senza catapulta, Zero fermi, scorta Trento+Fubuki, luci dai dati del ponte); NON ripresi: personale di coperta e ascensore giapponesi (Meshy) e i filmati dalla parte giapponese (5e1309d). PO-3 pronta (regole 130): mare mosso (beccheggio ±1,7°, alzata ±1,2 m dal vento, vento dal seme del cielo; la scorta non beccheggia); NON ripresi con ME: celle di temporale e prova del browser col cielo (7496356). PO-4 pronta (regole 131): guasti (gancio o carrello che non scendono) e barricata che ferma l'aereo, rollio e velocità verticale del ponte, frasi radio del guasto in sei lingue (nell'originale non arrivavano alla radio); NON ripresi: la rete e i montanti disegnati (Meshy) e il mare alzato dal cielo cattivo (`s.cielo`, con ME). PO-5 pronta (regole 132): la nave si tiene lontana dalla costa in tutti i teatri (`avanzaNave` con `terra`), prova 10 di `prova-portaerei.mjs`. PO-6 pronta (regole 133): conto alla rovescia della catapulta (tre richiami e via a 2,1 s, fischi, vibrazione, braccio dell'ufficiale, palette luminose di notte). PO-7 pronta (nessuna regola, solo grafica): riprese dal ponte al lancio (ultimo richiamo del conto) e al cavo, opzione «Deck shot cams» (spenta anche col «movimento ridotto»), un tocco o Invio le salta; `prova-cine-lancio.mjs` nella build. PO-8 pronta (nessuna regola nuova: grafica più un richiamo alla radio): il traffico attorno alla portaerei, tre caccia VERI (F4U, Zero sul ponte giapponese) in un giro unico catapulta → salita → circuito a sinistra → finale a 3,5° → cavo 3 → rullata fino all'ascensore dipinto e discesa → risalita, rullata indietro, giro sul posto e catapulta; con chi gioca in finale chi deve scendere aspetta in volo e chi è già in finale a meno di 1,5 km dietro di lui fa il wave off; carrello dato come lo dà la sim (`cv.car`, `cv.agl`: ruote giù sul ponte, in catapulta, in finale e nel wave off), ponte che segue il mare mosso di PO-3, niente sparizioni e due aerei mai a meno di 40 m; wave off del segnalatore (LSO) anche col muso storto, fuori asse da vicino (non cambia l'impronta, quindi senza bump di VERSIONE_REGOLE); sezioni 11 e 12 di `prova-portaerei.mjs`, foto in `prova-portaerei-browser.mjs` (SOLO=traffico), blocco 56. Differenze dall'originale: il traffico originale spariva sotto il ponte al cavo (sul ponte di Meshy non c'è un ascensore lì), ora rulla all'ascensore dipinto (il secondo quadrato); l'originale non dava il carrello (con la copia leggera senza ruote). Restano di PO: scia di poppa e onde sulla fiancata della portaerei e scorta in formazione col suo timone (322ea8a, mondo 3D), il mare unico tra sim e meteo (`impostaMare`, 456137a) e il cielo cattivo che alza il mare (`s.cielo`) con le celle (7496356), tutti con ME | medio-alto | no |
| 11b | FG | Filmati dalla parte giapponese: carta ruotata che parte dall'Akagi, decollo e atterraggio sul ponte giapponese, finale (restavano fuori da LA perché poggiano sul ponte giapponese di PO e sul copione per aereo) | pronta (18/12, sola presentazione: la sim non cambia, nessuna regola nuova): `copioneOperazione(k, aereo)`, carta ruotata dall'AKAGI, corsa dal ponte giapponese senza catapulta, atterraggio sul ponte giapponese, gregari dello stesso aereo, finale `FINALE_GIAP`; i caccia Zero nemici delle riprese restano com'erano [DA RIVEDERE]; bandierine/banzai (3c41541) NON tornate (comparse in codice) | medio | no |
| 12 | PN | Portaerei nemica colpita: incendi, esplosioni, aerei che scivolano, affondamento | pronta (18/12, solo grafica: la sim segna solo dove arrivano i colpi, fuori dall'impronta, nessuna regola nuova): incendi sul ponte dove arrivano i colpi, benzina nell'hangar, scoppi a soglie, aerei VERI che scivolano in mare, affonda di prua o di poppa; le lamiere del ponte piegato (scatole nel codice) NON tornate, aspettano Meshy | medio | sì (aerei che scivolano: solo i modelli veri; lamiere del ponte: Meshy) |
| 13 | DN | Danni: cannoni e mezzi colpiti, crepe sul vetro e olio, strumenti che impazziscono | pronta (18/12, solo grafica, nessuna regola nuova): cannoni e mezzi feriti fumano a nastro e anneriscono a gradini, crepe sul parabrezza a ogni colpo, strumenti che tremano e impazziscono; NON in DN: pilota colpito col paracadute aperto (regole 85 di allora, serve `emergenza.js`: voce EM) e batterie di costa ferite (le batterie non ci sono: MB/SB) | medio | no |
| 14 | AR | Armi: siluro Mk 13, camera dell'arma, HUD del siluro, sgancio | pronta (18/12, regole 135): carico MK 13 del TBF (sim: lancio basso e lento, corsa, colpo, navi che pettinano la scia), pulsante TORP verde/rosso, segno d'impatto, camera dell'arma, Mk 13 appeso sotto il ventre del TBF; il Mk 13 si disegna con la forma del siluro dei B5N (forma costruita in codice NON portata: aspetta il modello Meshy). AR-2 (18/12, solo grafica, nessuna regola nuova): sgancio dal pilone (`453effd`: bomba, grappolo, razzo e siluro partono dal loro pezzo appeso, muso che beccheggia, vampata del razzo) con `prova-sgancio.mjs` e `prova-sgancio-browser.mjs` (`71cdea6`, `7257ad3`); i piloni fissi a scatola di `453effd` NON sono tornati | medio | no (il Mk 13 vero: Meshy) |
| 15 | MB | Basi e isole: scogli, difese distruggibili, dettagli del terreno, vita nelle basi, meccanici, comparse | MB-1 pronta (18/12, solo grafica, nessuna regola nuova): pista della base nemica di terra battuta con i segni delle ruote (senza strisce della soglia) e palme di riva lungo la costa (specie vere), coste cercate una volta sola (`trattiCosta`/`puntiCosta`); il resto di MB (scogli a icosaedro, difese distruggibili, meccanici, bandiere, riflettori, sacchi) è costruito nel codice e NON torna: aspetta i modelli di Meshy | medio | sì (scogli, difese, meccanici, bandiere, sacchi: modelli Meshy) |
| 16 | PI | Piloti: volti vivi, bocca alla radio | PI-1 pronta (18/12, solo grafica, nessuna regola nuova): luce negli occhi, riflessi sulle lenti, palpebre che battono, bocca che si apre alla radio (`parla`), pelle calda nei vertici; `16ad0cf` (corpo senza mimetica a puntini) resta alla voce V perché corregge `pilota-dettaglio.js`, che arriva con il trailer (`62967ae`) | medio | no (pezzi piccoli sulla testa di Meshy, non un modello) |
| 17 | ME | Meteo: temporali, luce-aria (nebbia bassa, arcobaleno, raggi), aria che trema, ombra dei cumuli, mare in tempesta | ME-1 pronta (18/12, regole 136): temporali (celle di turbolenza nella sim per le 21 missioni col cielo da tempesta, tende di pioggia, fulmine doppio, camera che sobbalza, mare in tempesta con strisce di schiuma, un solo livello di mare per sim e grafica) e il modificatore STORM della sopravvivenza; **ME-2 pronta (18/12, solo grafica, nessuna regola nuova)**: luce nell'aria (nebbia bassa del mattino, arcobaleno con l'arco secondario, raggi di sole anche di lato), rivoli sul tettuccio, fulmine che accende le nuvole da dentro, ombra dei cumuli sul suolo e sui monti, nebbia «latte» dentro le nuvole; restano gli strumenti di misura `avviso-disegni` (con SM) e la saetta con rami (altro thread) | alto | no |
| 18 | MA | Mare: onde vere nello shader, navi che seguono le onde | pronta (18/12, solo grafica, nessuna regola nuova): maglia ad anelli, onde nei vertici, navi che salgono e scendono lungo tutto lo scafo (`ondaScafo`); resta la scorta della portaerei che segue l'onda (voce PO «scorta col timone») | alto | no |
| 19 | SM | Sommergibili nemici | da fare | medio | SÌ: serve un .glb Meshy (sommergibile) |
| 20 | SB | Sbarco anfibio BEACHHEAD: mezzi, batterie, bombardamento, camera dei mezzi, taratura | da fare | medio | SÌ: serve .glb Meshy (mezzo da sbarco, carro, soldato) |
| 21 | EM | Emergenza: fuoco al motore, paracadute, soccorso in mare e a terra (Catalina), motore guasto | da fare | medio | SÌ: serve .glb Meshy (Catalina, marinaio, jeep, paracadute) |
| 22 | VE | Vista e prestazioni: caricamento veloce (meshopt, service worker), piante dopo gli aerei, mesh lontane non disegnate | da fare | alto | no |
| 23 | V | Vetrina: README con copertina, meta tag di condivisione | da fare | basso | no |

### Voci che non riporto io (sono in mano ad altri o già rientrate)

| Sigla | Voce | Stato |
|-------|------|-------|
| L | Lingue (it es fr de ja pt), dizionari, font giapponese, controlli | RIENTRATA (e5216f5) |
| S | Struttura: agenti fissi, proprietà, controlli di build, portabilità, indice strumenti | RIENTRATA (thread Semaforo) |
| MD | Mondo 3D d'epoca: portaerei 1942, erba in scala, navi d'epoca, dettagli, Fletcher, scena meno sbiadita | RIENTRATA (a7d54dd); la portaerei USA ora è il modello Meshy di Davide (regole 120, 18/12); il resto è nel thread «Riportare il mondo 3D d'epoca» |
| FX | Effetti a strati: scoppi, colpi, flak, getti d'acqua, tracce, fumo, lampi di bocca, cadute | IN MANO AL THREAD «Riportare effetti e trailer AAA» (Vulcano) |
| TR | Trailer d'apertura e di gameplay (camere, Corsair/F6F, pilota fermo, trailer verticale) | IN MANO AL THREAD «Riportare effetti e trailer AAA» (Vulcano) |
| F6F | F6F Hellcat (rifatto con un modello Meshy, non in codice) | RIFATTA con Meshy il 18/12 (aereo del giocatore, gregari e nemici, carrello); resta il trailer col Hellcat (TR) e la cabina 2D vera |
| AU | Audio: motori, cannoni, impatti, tempesta sonora, ambienti, rullaggio, mix, musica a strati, suoni dell'interfaccia | DA CONCORDARE col lavoro audio (Eco): non toccare senza accordo |
| HUD | HUD telefono (in piedi, di lato), HUD anni '40, strumenti a tacche | IN MANO AL THREAD «Sistemare HUD e menu su iPhone» |
| GR | Gregari sempre presenti e davanti, ordini con segni 3D, scuola in 11 passi, rifornimento per livello | RIENTRATA in parte (079ffd6); segni e scuola: da riportare |
| PA | Proporzioni degli aerei alle misure vere, camera da dietro | TOLTA PER PRUDENZA (n.4) |
| RG | Regressioni online (nuvole, cunei bianchi, mare, trailer, kill cam, cartello di rientro) | RIENTRATA in parte (nuvole 08:42, kill cam 4fe3c0f) |

### Commit 14:20–14:26 (16/12) rimasti fuori dall'elenco iniziale

| Commit | Cosa porta | Dove va |
|--------|------------|---------|
| `d9a2dbe` | timbro di ogni motore (Merlin, P-38 battente, R-2800, P-47 col turbo, Sakae), borbottio al minimo | AU (audio, da concordare con Eco) |
| `835a497` | il vento vero (regole 57): deriva, portaerei controvento, manica a vento, fumo col vento | PO (vento e controvento: va prima di tutto il resto di PO) |
| `da9e9c3` | merge, nessun contenuto | — |
| `88fe46b` | foto, filtri Kodachrome, cinegiornale, profondità di campo | CG (e foto: da guardare cosa è già presente) |
| `10ea860` | fori con bordo di metallo chiaro, brace nei colpi freschi, scarto dei colpi su cannoni e sovrastrutture | FX (thread effetti) |
| `2da9f54` | **fronte del Pacifico**: `fronte.js` (10 isole, pressione del nemico, presa e perdita, rinforzi e perdite di squadriglia), mappa di scelta missioni | **FR, per primo**: tutto il resto di FR e le parti `fronte`/`rotta` di CA poggiano su questo |
| `0690b23` | controllo di build contro i buchi negli elenchi e nelle frasi radio | S/PR |
| `7d6bd5a` | motori di TBF, SBD, J-Fight, G3M, B5N; armi per calibro (.50, 7,7 mm, cannone da 20 mm) | AU + AR |
| `453effd` | sgancio dal pilone (bomba con beccheggio, razzo con vampata), piloni fissi che restano vuoti | AR-2 (riportato 18/12, senza i piloni fissi a scatola) |
| `06b90fc` | lingua italiana completa | L: rientrata (e5216f5) |
| `87863e7` | sole condiviso (`sim/sole.js`), SAVE CLIP | ME (sole) |

`PR` (prove e strumenti: pilota automatico, prove nel browser, foto) e `RN` (numeri delle regole) non sono voci a sé: rientrano insieme alla funzione che provano.

## Dettaglio per voce (commit originali, dal più vecchio)

Percentuale = quante righe aggiunte da quei commit sono ancora in `main` oggi (le altre sono assenti o riscritte).

### C1 — Fine missione da blockbuster (stelle, numeri che salgono, medaglie) e pagine che scivolano
Stato: **DA RIPORTARE** · 1 commit · 0% presente
- `b7a4c90` 16/12 15:44 — Pacifico: fine missione da blockbuster (stelle una a una, numeri che salgono, medaglie, pulsanti

### C2 — Primi minuti del giocatore nuovo e consigli del primo volo
Stato: **DA RIPORTARE** · 1 commit · 0% presente
File nuovi che mancano: `src/consigli.js`, `strumenti/prova-primi-minuti-browser.mjs`
- `09c8b6a` 16/12 14:49 — Pacific: primi minuti del giocatore nuovo, consigli contestuali nel primo volo e offerta più cor

### LA — Lato giapponese: missioni, obiettivi, radio, filmato finale
Stato: **RIPORTATA (resto in FG, CA, IA, SB)** · 7 commit · 16% presente
File nuovi che mancano: `src/missioni-lato.js`, `src/radio-giap.js`, `strumenti/foto-cortina-browser.mjs`, `strumenti/prova-obiettivi-lato.mjs`
- `6f29c48` 16/12 14:42 — Pacifico: radio della Marina imperiale e filmato finale giapponese
- `b9bd595` 16/12 14:57 — Pacifico: missioni dalla parte del Giappone (nomi, testi, luoghi per tipo), mappa del filmato ru
- `9a314ca` 16/12 14:58 — Pacifico: regole 70
- `04986a4` 16/12 16:20 — Regole 97: obiettivi propri delle missioni giapponesi (aerei a terra, scorta Betty, sbarco)
- `94cdf5f` 16/12 16:22 — Regole 98
- `468c523` 16/12 16:23 — Regole 98: comandante di flotta nemico, foto della cortina
- `6ecdef9` 16/12 16:27 — Filmato d'operazione giapponese: la carta parte dall'Akagi e la rotta finisce in una punta di fr

### CA — Carriera: assi con nome e livrea, medaglie, due carriere per lato, taratura campagna
Stato: **DA RIPORTARE** · 6 commit · 2% presente
File nuovi che mancano: `strumenti/foto-asso-browser.mjs`, `strumenti/foto-freccia-giap.mjs`, `strumenti/prova-lati-carriera.mjs`, `strumenti/tara-campagna.mjs`
- `16f9bcb` 16/12 15:30 — Taratura campagna: scorta piu' morbida, pilota automatico sui bersagli a terra, tara-campagna.mj
- `691564b` 16/12 15:29 — Pacifico: regole 78, due carriere per lato, via del fronte nel salvataggio, frecce con il tipo v
- `67f9d49` 16/12 15:44 — Assi di meta campagna con nome e livrea, foto dei colori di abilita
- `e568072` 16/12 15:44 — Pacifico: regole 80, campagna giapponese: gradi e livree imperiali, compagni con nomi giapponesi
- `eb07ff6` 16/12 16:09 — Campagna: siluranti e incursioni piu' lontani, ondate piu' distanziate, finali e alte difficolta
- `0d2cffc` 16/12 16:40 — Bot: attacca navi e bersagli a terra anche da bravo, razzi piu' larghi, riarmo mitragliatrici; c

### FR — Fronte del Pacifico: carta nautica animata, carta tattica toccabile, fronte giapponese
Stato: **DA RIPORTARE** · 4 commit · 0% presente
File nuovi che mancano: `strumenti/foto-fronte-giap.mjs`, `strumenti/foto-fronte2.mjs`
- `ed7890a` 16/12 14:28 — Pacific: carta nautica animata del fronte (frecce, flotte, bandiere che cambiano, cinegiornale)
- `f908f86` 16/12 15:08 — Pacifico: carta tattica toccabile (N) con vento e legenda, chat e consiglio le fanno posto
- `2538721` 16/12 15:23 — Pacifico: fronte giapponese (Hawaii o Australia), suggerimenti per fazione, foto B-17 con la cin
- `b46ede4` 16/12 15:34 — Pacifico: pausa con il foglio degli obiettivi della missione

### CG — Cinegiornale di fine operazione, comandante che parla nel debriefing
Stato: **CG-1 (cinegiornale) e CG-2 (comandante) PRONTE**; le comparse (`57e4d36`, `dcf67b5` in parte) NON si portano: persone e barca di soccorso costruite in codice, aspettano i .glb Meshy di Davide
File nuovi che mancano: `src/cinegiornale.js`, `src/comandante.js`, `src/grafica/comparse.js`, `strumenti/prova-cinegiornale-browser.mjs`
- `5a984ea` 16/12 14:32 — Pacific: cinegiornale di fine operazione (bianco e nero, titoli, voce a schermo, momenti miglior
- `57e4d36` 16/12 15:37 — Comparse nei filmati: saluti e corse sul ponte, meccanici che scappano alla base
- `a134bc1` 16/12 15:40 — Comparse sul ponte giapponese e comandante che parla nel debriefing
- `dcf67b5` 16/12 15:57 — Marinai in acqua come uomini, barca di soccorso, frasi del comandante più ricche

### SV — SURVIVAL: ondate a tema, boss, potenziamenti, classifica, sfida del giorno, modificatori
Stato: **DA RIPORTARE** · 11 commit · 8% presente
- `f9b9e25` 16/12 14:32 — Pacific SURVIVAL: classifica con nome e aereo, sfida del giorno (seme dalla data UTC), fine con 
- `abcde98` 16/12 14:33 — Pacific: prova di Survival aggiornata al vento delle regole 56 (appontaggio vero senza vento)
- `5092b66` 16/12 14:56 — Pacific SURVIVAL: ondate a tema (bombardieri, siluranti, assi, notte, tempesta), boss ogni 5, po
- `d3cb1ff` 16/12 15:39 — Pacific SURVIVAL: taratura con 40 partite per livello (navi dall'ondata 2 una ogni due), pilota 
- `08d91df` 16/12 16:01 — SURVIVAL: scelta del potenziamento (1/2/3) tra le ondate, crescita graduale della contraerea nav
- `52e9f5a` 16/12 16:02 — Regole 89: SURVIVAL scelta potenziamento
- `68fdc8d` 16/12 16:06 — SURVIVAL: pulsanti REPAIR/AMMO/WINGMAN durante la scelta, riga tradotta, prova browser
- `2035b1e` 16/12 16:14 — Regole 90: SURVIVAL boss pari = corazzata con contraerea pesante, musica boss, riga PICK corta, 
- `292f6fb` 16/12 16:22 — SURVIVAL: selettore del teatro, corazzata con nome per lato, foto
- `18a87f1` 16/12 17:04 — SURVIVAL: etichetta e freccia sulla corazzata, ricognitore bonus a metà ondata
- `45759fb` 16/12 17:16 — SURVIVAL: modificatori notte/tempesta/solo cannoni, sfida del giorno col suo modificatore

### IN — Indicatori: freccia di bordo con tipo e distanza
Stato: **RIPORTATA (18/12)** · 1 commit · la parte dei contatori in verticale di quel commit è già nel margine di 204 px (SV) e nel thread «Sistemare HUD e menu su iPhone»
- `d7057b3` 16/12 14:57 — Pacifico: freccia di bordo con tipo e distanza (più grande sul telefono, scritte dentro lo scher

### C3 — Interfaccia anni '40 (libretto, scuola, stile-40), suoni dell'interfaccia
Stato: **RIPORTATA (18/12)**, salvo i suoni dell'interfaccia (audio) · 1 commit
- `2a2b55d` 16/12 14:36 — Pacifico: libretto e scuola di volo in stile anni '40; radio: protezione se manca una frase

### IA — Nemici più furbi: veterani, novellini, forbici e split-S, contraerea, navi sotto attacco, scorte, tenaglia, bombardieri
Stato: **RIPORTATA in tre parti (18/12)**: A = regole 123 (`d7d7c37`, `76540e2`, `eb6257e`), B = regole 124 (`261f6e5`, `a9f234f`, `d45ca64`, `e591c18`, `891ce9a`), C = regole 125 (`4f1ac5b`, `4006900`, `5d05bd1`). Non riportati: `5fad4a5` (scorta 3-2-3: con la difesa dei bombardieri i B-17 soli falliscono 55 su 55, la prova `prova-scorta-sola.mjs` lo tiene fermo; la taratura delle scorte resta a CA-4), la riga di `nemici3d.js` del fumo della cortina (lo stile `cortina` di `grafica/effetti.js` nasce con lo sbarco, voce SB: oggi la cortina c'è nella simulazione, non si vede) e `foto-asso-browser.mjs` (assi). Prove nella build: `prova-difesa-bombardieri.mjs`, `prova-abilita-nemici.mjs`, `prova-navi-furbe.mjs`, `prova-scorta-sola.mjs`, `prova-picchiata.mjs`, `prova-flotta.mjs`, blocco 43 di prova-regressioni. Foto: `foto-bombardieri-browser.mjs`, `foto-abilita-browser.mjs` (i colori di novellino e veterano non si distinguono bene nelle foto: [DA VERIFICARE] a occhio). Tutto provato solo con bot, mai giocato a mano [DA VERIFICARE].
- `d7d7c37` 16/12 14:29 — Bombardieri nemici: formazione che si stringe, fuoco incrociato, uscita dei colpiti
- `76540e2` 16/12 14:49 — Bombardieri: angoli di tiro dei mitraglieri (coda forte, dall'alto debole) e foto nel browser
- `261f6e5` 16/12 15:11 — Nemici: abilita dei piloti (novellini, veterani), gregari come bersagli, rientro alla base dei d
- `4f1ac5b` 16/12 15:12 — Pacifico: operazioni giapponesi e SBD in picchiata con i siluranti sulla flotta
- `a9f234f` 16/12 15:35 — Veterani piu pericolosi: raffiche corte e fitte, mira con anticipo, attacchi coordinati
- `5fad4a5` 16/12 15:39 — Scorta: B-17 soli non vincono piu' (prova senza giocatore), FORTRESS ESCORT 3-2-3 (regole 81)
- `d45ca64` 16/12 15:53 — Nemici: forbici, split-S e rottura verso il sole in difesa; novellino giallo; foto col sereno
- `e591c18` 16/12 15:58 — Contraerea piu furba (volo dritto, quota prevista) e meno schianti degli Zero in manovra
- `eb6257e` 16/12 16:04 — Scorte dei bombardieri che rompono per intercettare il giocatore
- `5d05bd1` 16/12 16:10 — Regole 92: navi nemiche più furbe sotto attacco aereo (virata stretta, cortina di fumo, flak sul
- `4006900` 16/12 16:39 — Aerosiluranti nemici a tenaglia sulla portaerei
- `891ce9a` 16/12 19:51 — Zero: virata ridotta ad alta velocita (punto debole storico)

### PO — Portaerei: vento e controvento, mare mosso, traffico, catapulta con conto alla rovescia, wave off, ripresa del lancio, ponte giapponese
Stato: **DA RIPORTARE** · 21 commit · 2% presente
File nuovi che mancano: `src/cine-lancio.js`, `src/grafica/posa-nave.js`, `src/grafica/traffico-ponte.js`
- `93b5995` 16/12 14:20 — Pacifico: chi gioca per il Giappone decolla e appontaggio dalla portaerei giapponese (regole 52)
- `58bdbb2` 16/12 14:22 — Pacifico: scorta giapponese e import unito (regole 52)
- `9b175d1` 16/12 14:27 — Pacifico: prova portaerei, soglia del cavo per l'A6M
- `2fb121f` 16/12 14:35 — Pacific: la portaerei si mette controvento da 10 km e tiene la rotta in finale (regole 61), foto
- `5e1309d` 16/12 14:37 — Pacifico: ponte giapponese con personale, corsa libera senza catapulta, filmati dalla parte giap
- `593e266` 16/12 14:41 — Pacific: mare mosso sulla portaerei (regole 63): vento dal seme del cielo, beccheggio e alzata d
- `9abbef1` 16/12 14:46 — Pacific: guasti e barricata, rollio e velocità verticale del ponte, mare dal cielo (regole 65)
- `23fbbb9` 16/12 14:56 — Pacific: barricata con rete e montanti, test del ponte con il nuovo caricamento
- `456137a` 16/12 15:44 — Pacific: traffico attorno alla portaerei (circuito, avvicinamento, partenza), mare unico tra sim
- `3c41541` 16/12 15:46 — Bandierine e banzai sul ponte giapponese
- `788ec26` 16/12 15:57 — Pacific: traffico in un giro unico attorno alla portaerei (anche giapponese), spruzzi e fili d'a
- `322ea8a` 16/12 16:06 — Portaerei: traffico in attesa invece di sparire, scia di poppa e onde sulla fiancata, scorta in 
- `22bde41` 16/12 16:08 — Portaerei: wave off dell'aereo in finale quando arriva chi gioca, wave off LSO anche col muso st
- `cfddf76` 16/12 16:17 — Portaerei: conto alla rovescia della catapulta (regole 92), palette e bacchetta luminose di nott
- `7b69b63` 16/12 16:22 — Portaerei: ripresa breve del lancio dalla catapulta (opzione), LSO illuminato di notte
- `d52af99` 16/12 16:32 — Portaerei: ripresa all'appontaggio, tocco per saltare, traduzioni; la nave si tiene lontana dall
- `d1f050f` 16/12 16:33 — Merge origin/main (regole 101: nave lontana dalla costa)
- `76c0b2a` 16/12 16:39 — Portaerei: prova della costa con commento sulle secche, soglia terra emersa
- `044aaba` 16/12 16:56 — Ripresa del lancio con l'ufficiale in primo piano; il sottobosco non nasce più sul ponte della p
- `7496356` 16/12 17:23 — Prova browser portaerei: cielo sereno e vento 4 m/s nel ciclo di appontaggio (era instabile col 
- `315d725` 17/12 21:48 — Appontaggio: margine fuori dal ponte 8 m, prova-sopravvivenza di nuovo verde (pilota automatico 

### PN — Portaerei nemica colpita: incendi, esplosioni, aerei che scivolano, affondamento
Stato: **RIPORTATA (18/12, tranne le lamiere del ponte piegato: Meshy)** · 5 commit · `trovaPonte` preso da 10ea860 (resta di FX il resto: fori col bordo chiaro)
File nuovi che mancano: `strumenti/prova-portaerei-affonda-browser.mjs`
- `ce07e91` 16/12 14:27 — Pacifico: portaerei nemica colpita (incendi sull'hangar, esplosioni a soglie, ponte piegato, aer
- `e1c59e3` 16/12 14:29 — Pacifico: portaerei colpita, lamiere e aerei più grandi e chiari con fiamme; tolto un segno di c
- `36fde26` 16/12 16:58 — Portaerei nemica: incendi sul ponte, benzina che scoppia nell'hangar, aerei che scivolano dal fi
- `559995e` 16/12 16:59 — Portaerei colpita: fiamme alte sul ponte e nell'hangar
- `0eac629` 16/12 17:19 — Portaerei che affonda: gli aerei che scivolano in mare sono i modelli veri (zero/b5n, sbd/f4u/tb

### DN — Danni: cannoni e mezzi colpiti, crepe sul vetro e olio, strumenti che impazziscono
Stato: **RIPORTATA (18/12), restano in EM il pilota colpito col paracadute (33e463f: sim `pilotaEsposto`, radio `pilotaColpito`, `emergenza.js`) e in MB/SB il fumo e i pezzi delle batterie di costa (33e463f, 1e68c91)**
File nuovi che mancano: `strumenti/prova-danni-terra-browser.mjs`, `strumenti/prova-strumenti-browser.mjs`
- `33e463f` 16/12 16:03 — Pacific: danni visibili su cannoni, mezzi e batterie colpiti (fumo a nastro, pezzi, annerimento)
- `1e68c91` 16/12 16:26 — Pacific: fumo dei bersagli a terra feriti (colonna anche sul cannone fermo), prova nel browser i
- `1e759a2` 16/12 16:32 — Pacific: crepe sul vetro e olio a ogni colpo in cabina, strumenti che tremano e impazziscono con

### AR — Armi: siluro Mk 13, camera dell'arma, HUD del siluro, sgancio
Stato: **RIPORTATA (18/12, regole 135; AR-2 = sgancio dal pilone `453effd`, riportato il giorno stesso)** · 6 commit + `453effd`
Portati: `ec6747e` (sim + navi, regole 100 di allora → 135), `de043d1` (HUD TORP, segno verde/rosso, `foto-siluro-browser.mjs`), `bf7c105` (camera dell'arma, `prova-arma-browser.mjs`), `5229020` solo nella parte «appeso sotto il ventre» (`scheda.siluro` del TBF, `foto-carichi.mjs --siluro`) e CON LA FORMA DEL SILURO DEI B5N: la forma a scatola di coda costruita in codice (`gMk13`) non è tornata, serve un modello Meshy del Mk 13. `71cdea6` e `7257ad3` (la prova `prova-sgancio-browser.mjs`) rientrano con AR-2 insieme a `453effd` (sgancio dal pilone: `pz` nella sim fuori dall'impronta, `partenza`/`dolce`/beccheggio/vampata in `ordigni.js`, `prova-sgancio.mjs` nella build, blocco 61); i piloni fissi a scatola (`gPilone`, `carico.pilastri`) NON sono tornati: sarebbero una forma in codice.
- `ec6747e` 16/12 16:29 — Regole 100: siluro Mk 13 del TBF, le navi pettinano la scia
- `5229020` 16/12 16:31 — Pacific: il Mk 13 del TBF sotto la fusoliera, alle misure vere (4,1 x 0,57 m, scatola di coda); 
- `71cdea6` 16/12 16:33 — Pacific: prova dello sgancio anche col Mk 13 del TBF
- `de043d1` 16/12 16:34 — HUD del siluro: pulsante TORP, indicatore di lancio, foto
- `bf7c105` 16/12 16:42 — Camera dell'arma: lanciato un siluro o una bomba con una nave davanti, la camera segue l'ordigno
- `7257ad3` 16/12 16:43 — Pacific: la prova dello sgancio misura la partenza laterale dell'ordigno

### MB — Basi e isole: scogli, difese distruggibili, dettagli del terreno, vita nelle basi, meccanici, comparse
Stato: **MB-1 RIPORTATA (18/12, solo grafica, nessuna regola nuova); il resto aspetta i modelli di Meshy** · 11 commit
Portato da `d5c42c4`: `risacca.js` (`trattiCosta`, `puntiCosta`: le coste si cercano una volta per mondo), `terra.js` (`texturePistaTerra`: pista della base nemica, indice 3 di `mondo.piste`, di terra battuta con carreggiate e segni di frenata, senza strisce della soglia; palme di riva con le specie vere lungo `puntiCosta`, a 4-24 m dall'acqua, fino al 55% del tetto delle palme, che sale da `quante/5` a `quante/4`), `foto-basi-browser.mjs` (scatti pista-terra, pista-terra-alta, riva-palme, riva-nem-bassa, riva-palme-a-terra; controllo `palmeRiva > 0`). Prova: blocco 62 di `prova-regressioni.mjs`, foto in `aurora-pacifico/reintroduzione-1812/basi-mb1/` (con le basse: 11 palme di riva sull'isola di prova). Non portati e perché: `scogli.js` (rocce a icosaedro deformato costruite nel codice; HEAD ha già le rocce vere di Davide in `creaPiante`), `meccanici-basi.js` e `1997c7d`/`a6b4d46` (persone costruite nel codice), difese distruggibili `b643e73` (reti, bunker, trincee in codice), `vita-basi.js` (bandiere e riflettori in codice), sacchi e pezzi di `d930aba`/`09f8e4a` (sacchi in codice; sentieri e crateri coperti si potrebbero fare come decalcomanie: da valutare), fusione dei disegni `ad078e4`/`19d3cf1` (c'è una sola pista di terra: non serve; da rivedere se le chiamate di disegno tornano a superare il tetto di `misure-base.json`).
File nuovi che mancano: `src/grafica/meccanici-basi.js`, `src/grafica/scogli.js`, `src/grafica/vita-basi.js`, `strumenti/prova-meccanici.mjs` (restano alla voce per i modelli Meshy)
- `d5c42c4` 16/12 14:31 — Pacific: scogli e massi sulla riva, palme di riva in file, piste di terra battuta con segni dell
- `e804627` 16/12 14:38 — Pacifico: meccanici attorno agli aerei parcheggiati (bombe, benzina, fuga all'allarme)
- `b643e73` 16/12 15:02 — Pacific: difese delle basi distruggibili (reti mimetiche, bunker in cemento e tronchi di cocco, 
- `bd72b82` 16/12 15:09 — Prova a nodo dei meccanici di terra (lavoro, fuga, ritorno)
- `ad078e4` 16/12 15:38 — Pacific: Eastern Island sotto i 150 disegni (piste unite, luci del ponte in un Points, zone degl
- `19d3cf1` 16/12 15:50 — Pacific: pezzi minuti delle basi fusi per cella (Eastern Island 152 → 145 disegni in media)
- `b8efacf` 16/12 16:24 — Vita nelle basi (bandiere, fumo, riflettori in 1 chiamata) e carcassa di nave rifinita
- `d930aba` 16/12 17:05 — Dettagli del terreno nelle basi (sentieri, crateri coperti, sacchi lungo le piste) e fumo piu de
- `09f8e4a` 16/12 17:12 — Dettagli del terreno piu leggeri (triangoli netti +0,4k), foto con ?test=1
- `1997c7d` 16/12 20:04 — Pacific: equipaggio di coperta e aerei sul ponte lontani non disegnati (telefono: -50k triangoli
- `a6b4d46` 16/12 20:27 — Pacific: meccanici senza volto, meno scogli e meccanici in media (alto 250 m traverso 250k trian

### PI — Piloti: volti vivi, bocca alla radio
Stato: **PI-1 RIPORTATA (18/12, solo grafica, nessuna regola nuova); `16ad0cf` resta alla voce V** · 3 commit
Portati: `8a026ec` (`volto-pilota.js`: LOD a 14 m, riflessi fissi condivisi per tipo, palpebre e bocca mobili in una maglia sola; `coloriPelle` e `vertexColors` in `pilota-vivo.js`; `parla` fino al pilota da `regia.js` e `aerei-vivi.js` — in HEAD il copione e la regia lo avevano già, ma `aerei-vivi.js` non lo passava) e `1826c4f` (bordo morbido della bocca). Il pilota resta il modello Meshy: i pezzi sono dettagli piccoli attaccati all'osso `Testa` (sfere e rettangoli, niente scatole). Prova: `prova-volto.mjs` (Node, nella build: palpebre che battono, bocca aperta solo alla radio e chiusa in 0,6 s, battito per seme, pezzi fissi condivisi), blocco 63, foto prima/dopo del trailer (shot 4, 8,8 s e 9,4 s) in `aurora-pacifico/reintroduzione-1812/volto-pi/`. NON tornato: `16ad0cf` (`pilota-pulito.js`: colore del corpo sfumato al posto dei puntini della mimetica) corregge `pilota-dettaglio.js`, che nasce con `62967ae` (voce del trailer, V): senza il dettaglio non c'è nulla da correggere; il controllo «blocco 15: pilota senza mimetica a puntini» resta in attesa. Le misure `FACCIA` sono prese col raggio sul glb del pilota (`pilota-usa.glb`, `pilota-giap.glb`: non cambiato dal 65cf808): rifarle se il glb cambia.
File nuovi che mancano: `src/grafica/pilota-pulito.js` (alla voce V)
- `8a026ec` 16/12 15:29 — Volti dei piloti: luce negli occhi, battito, bocca alla radio, pelle calda, riflessi sugli occhi
- `1826c4f` 16/12 15:29 — Bocca del pilota con bordo morbido
- `16ad0cf` 17/12 21:41 — Pilota: corpo senza mimetica a puntini (colore sfumato nello spazio, rilievo spento), prova-regr

### ME — Meteo: temporali, luce-aria (nebbia bassa, arcobaleno, raggi), aria che trema, ombra dei cumuli, mare in tempesta
Stato: **ME-1 RIPORTATA (18/12, regole 136: temporali, `aac0eb8`, `974e1ad`, `d1026a4`, `93f3a33`, `cdcc59a`, `9a56fc6`, più `impostaMare` di `456137a`, su main = `005e7e0`) e ME-2 RIPORTATA (18/12, solo grafica: `f28ddb1`, `e961237`, `c3b2e57`, `6dbed6c`, `78dd3cd` seconda metà, `f9df1fa` solo la scena `temporale` di `misura-scene.mjs`); restano di `f9df1fa` `avviso-disegni.mjs` e le pose alte (con SM)** · 13 commit · 1% presente (18/12 sera: l'aria che trema, `78dd3cd` prima metà e `e1ea06f`, è rientrata con FX-2; restano la nebbia «latte» dentro le nuvole, i rivoli sul tettuccio e il resto)
File nuovi che mancavano (ora tutti tornati): `src/grafica/luce-aria.js`, `src/grafica/ombra-nuvole.js`, `strumenti/prova-cielo-browser.mjs`, `strumenti/prova-luce-aria-browser.mjs`, `strumenti/prova-tempesta-browser.mjs`
- `aac0eb8` 16/12 14:35 — Pacific: temporali (tende di pioggia, mare mosso con creste, fulmine doppio, celle di turbolenza
- `974e1ad` 16/12 14:36 — Pacific: temporali, numero delle regole nei commenti (62)
- `78dd3cd` 16/12 14:20 — Pacifico: aria che trema sopra fuochi e scoppi, dentro le nuvole la nebbia si fa latte
- `e1ea06f` 16/12 15:40 — Pacifico: l'aria che trema rilegge la scena invece di spostare le coordinate (il gioco non parti
- `f28ddb1` 16/12 15:17 — Pacific: nebbia bassa del mattino, arcobaleno dopo la pioggia, raggi di sole tra le nuvole (luce
- `6dbed6c` 16/12 15:26 — Pacific: ombra dei cumuli sul suolo delle isole, scie di condensa in quota, cumuli grandi più gr
- `e961237` 16/12 16:08 — Pacific: arcobaleno più largo con arco secondario, raggi visibili di lato, scie in quota da 1450
- `c3b2e57` 16/12 16:08 — Pacific: rivoli sul tettuccio più radi e chiari, lampo nelle nuvole più forte e più largo
- `d1026a4` 16/12 16:13 — Pacific: il lampo non sbianca più tutto lo schermo, così le nuvole vicine si accendono dentro
- `93f3a33` 16/12 16:16 — Pacific: mare in tempesta con strisce di schiuma nel verso del mare, livello del mare della simu
- `cdcc59a` 16/12 16:35 — Pacific: strisce di schiuma del mare in tempesta più larghe e meno rare
- `9a56fc6` 16/12 16:37 — Pacific: strisce di schiuma del temporale continue (filtro sulle creste allentato)
- `f9df1fa` 16/12 16:53 — Pacific: misura e avviso anche per le pose alte e il temporale al largo

ME-1 (18/12): sim (`sim/mondo.js` `celleTempesta`/`raffica`, `sim/volo.js` `s.tempesta`/`s.turb` e la spinta in `passo`, `sim/missioni-dati.js` `CIELO_TEMPESTA`: temporale del mattino al posto 3 delle operazioni pari dalla terza), grafica (`meteo.js` `creaTende` fino a 8 teli di shader sopra le celle, fulmine che si ripete e cade nelle celle, `impostaCelle`, `impostaMare`; `mare.js` `tempesta` e strisce di schiuma nel verso del mare; `scena.js` camera che sobbalza con `s.turb`), SV (`MODIFICATORI.tempesta`, `cieloSurv`, `MODI_SFIDA` a tre). Prove: `prova-tempesta.mjs` (sim, nella build: 17 controlli), `prova-tempesta-browser.mjs` (foto telefono e PC, POS=x,z per le foto «prima»), blocco 64, `prova-sopravvivenza.mjs` aggiornata; foto in `aurora-pacifico/reintroduzione-1812/temporali-me1/`. Da verificare a occhio: il muro di pioggia (righe scure nette in qualità bassa), le 21 missioni con raffiche fino a 10 m/s (le missioni a bassa quota: bombe e siluri), mare in cielo sereno invariato (foto `conf-riva-est`). `9a56fc6`, `cdcc59a` e `93f3a33` toccano lo shader del mare: provato solo in SwiftShader. Il mare della sim pesa 0,85 in tinta (`Math.max(furia, mareSim * 0.85)`).

ME-2 (18/12, solo grafica, nessuna regola nuova, VERSIONE_REGOLE resta 136): presa la versione FINALE di `725abe7`, non le prime del 16/12 (le correzioni del 17/12 dentro: nebbia al massimo 0,6 e sparita da 900 m, arcobaleno con arco secondario, raggi anche di lato, nebbia «latte» più rada `LATTE_DENS` 0,0022 e `LATTE_MESCOLA` 0,55). `grafica/luce-aria.js` (tre disegni spenti quando non servono: nebbia a due teli a 35 e 85 m con la profondità, arcobaleno 38°–45,5° più il secondario, sette raggi), il meteo la regge (`luce.aggiorna`, `luce.reimposta`, risparmio), `?nebbia`, `?arcobaleno`, `?raggi` (main.js, `sim/sole.js` `fx`); `schermo.js` rivoli sul tettuccio (solo in cabina sotto la pioggia, chiari e trasparenti); `nuvole.js` `lampi` (il fulmine accende le nuvole da dentro, `lampoX`/`lampoZ` nel meteo); `grafica/ombra-nuvole.js` (`OMBRA`, `applicaOmbra` in `terra.js` e `rilievi.js`, mappa riempita da `scena.js` con `ombreSulMare`, forza dal meteo col sole); `scena.js` nebbia «latte» dentro la nuvola; `misura-scene.mjs` scena `temporale`. NON tornati perché già presenti o corretti dopo: scie di condensa in quota (già in HEAD, da 1900 m, il 17/12 «cunei bianchi»), i cumuli grandi più grossi di `6dbed6c` (riportati alla misura giusta il 17/12, `a84999f`), `avviso-disegni.mjs` e le pose alte (`alto250`, `alto500`, `--profilo`: strumenti di misura di SM). Prove: `prova-luce-aria.mjs` (Node, nella build: 16 controlli, anche che l'ombra dei cumuli si aggancia al Lambert di three), blocco 65, `prova-cielo-browser.mjs` (arcobaleno fuori asse, raggi di lato, cabina sotto la pioggia, fulmine nelle nuvole, ombre dei cumuli, scia alta; controlla anche che la mappa d'ombra arrivi al suolo) e `prova-luce-aria-browser.mjs` (nebbia alta e bassa, arcobaleno, raggi); tolto da `prova-regressioni-attesa.json` «blocco 5: nebbia bassa». Foto prima/dopo in `aurora-pacifico/reintroduzione-1812/luce-aria-me2/`. Da verificare a occhio: l'ombra dei cumuli sul suolo (nelle foto in qualità bassa le nuvole sono poche e l'ombra è appena visibile), il fulmine dentro le nuvole in un temporale vero, i rivoli sul tettuccio (sottili in SwiftShader); Safari vero non provato.

### MA — Mare: onde vere nello shader, navi che seguono le onde
Stato: **RIPORTATA (18/12, solo grafica, nessuna regola nuova, VERSIONE_REGOLE resta 136)** · 2 commit · `1055c82` (senza la riga delle strisce di schiuma, già nella forma finale con ME-1) e `c5bcfd4` (senza la scorta `deScorta`, che arriva con PO «scorta col timone»)
File nuovi che mancavano (ora tornati): `src/grafica/onda.js`
- `1055c82` 16/12 16:40 — Pacific: onde vere sul mare (vertici mossi nello shader, maglia ad anelli fitta vicino alla came
- `c5bcfd4` 16/12 16:42 — Pacific: le navi salgono e scendono con le onde vere (onda.js, stessa formula dello shader) e il

MA (18/12, solo grafica): `grafica/mare.js` `anelliMare` (anelli ogni 28 m fino a 700 m e poi più larghi fino a 30 km, 96 spicchi, circa 10.000 triangoli al posto della lastra di due), vertex shader del mare con due onde lunghe (0,35 m a mare calmo, fino a 2,75 m col temporale, piatte oltre 1 km e nei bassi fondali: `smoothstep(2.0, 22.0, prof)`), `onda.js` (`ONDA`, `altezzaOnda`: la stessa formula, riempita da `mare.onBeforeRender`); `scena.js` il mare segue la camera a scatti di 40 m (prima 1 km); `nemici3d.js` le navi salgono e scendono con l'onda (affondando si spegne in 10 s) e il taglio al pelo dell'acqua `PELO_ACQUA.constant = 0.5 + 1.9 * ONDA.tempesta`. **Scostamento dalla versione finale (725abe7), con motivo**: nella finale la nave sta alla quota dell'onda nel solo punto centrale; una portaerei di 250 m copre quasi due onde grandi (132 m) e in tempesta restava sospesa, con la carena rossa fuori dall'acqua (visto nelle foto prima/dopo, da 520 m). `onda.js` ha perciò `ondaScafo`: quota e beccheggio della retta dei minimi quadrati su 5 punti lungo lo scafo (±0,45 della lunghezza); in più la nave sta 0,6 m sotto l'acqua media col temporale (`AFFONDO_TEMPESTA`: dove l'acqua sale il fianco sparisce, dove scende si vedrebbe la carena rossa). Col temporale sulla portaerei lo scarto quadratico fra scafo e acqua passa da 1,61 a 1,01 m e la carena scoperta oltre mezzo metro dal 34% al 15% della lunghezza (su una nave di 80 m dal 24% all'1%; a mare calmo 0): `prova-onda.mjs`, blocco 4. Foto `onde-ma/carena-tre-versioni.jpg`: mare piatto di prima, solo centro (striscia rossa sottile), scafo lungo con affondo (carena nell'acqua come prima). Il mare «piace» (CLAUDE.md): prima di pubblicare confrontate foto prima/dopo (calmo basso e alto, tempesta bassa, riva: identiche a occhio, nessuna fessura alla riva) e le navi da vicino. Prove: `prova-onda.mjs` (Node, nella build: 15 controlli, la maglia vera con `creaMare` e la formula identica a quella dello shader), blocco 66, `misura-scene.mjs` con le scene `posa`, `nave` e `temporale`; foto in `aurora-pacifico/reintroduzione-1812/onde-ma/`. Misure con pose fisse (`misura-scene --scene=posa`, PC): +circa 10.000 triangoli in tutte le pose (calmo basso 180k→190k, tempesta bassa 166k→176k, riva 314k→324k) e le chiamate di disegno uguali entro due (94→95, 75→77, 90→90, 184→182); la memoria della scheda in SwiftShader oscilla di qualche MB da un giro all'altro, non si legge. Da verificare: Safari vero, mare in movimento a occhio (le foto sono ferme), la scorta della portaerei (con PO).

### SM — Sommergibili nemici
Stato: **DA RIPORTARE** · 2 commit · 0% presente
File nuovi che mancano: `src/sim/sommergibili.js`, `strumenti/prova-sommergibili-browser.mjs`
- `10bfe4c` 16/12 14:49 — Pacific: sommergibili nemici nelle pattuglie (si immergono quando ti vedono, periscopio con scia
- `1cb467c` 16/12 14:51 — Pacific: sommergibili, numero delle regole nei commenti (66)

### SB — Sbarco anfibio BEACHHEAD: mezzi, batterie, bombardamento, camera dei mezzi, taratura
Stato: **DA RIPORTARE** · 10 commit · 0% presente
File nuovi che mancano: `src/grafica/relitti.js`, `src/sim/sbarco.js`, `strumenti/prova-mezzi-browser.mjs`, `strumenti/prova-sbarco-browser.mjs`, `strumenti/prova-sbarco.mjs`, `strumenti/tara-sbarco.mjs`
- `b986c38` 16/12 15:04 — Pacific: sbarco anfibio (BEACHHEAD): mezzi con scia, batterie costiere, navi che bombardano, cor
- `a23dd43` 16/12 15:06 — Pacific: sbarco anfibio, regole 72 (BEACHHEAD: mezzi, batterie, bombardamento, cortina di fumo)
- `bb14d1d` 16/12 15:07 — Pacific: relitti sulla spiaggia e in acqua bassa (mezzi da sbarco, aerei abbattuti, carcasse di 
- `d4c23dc` 16/12 15:12 — Pacific: sbarco, batterie sulla costa, taratura col pilota automatico, soldati e carri sulla spi
- `cfbabe3` 16/12 15:12 — Pacific: regole 74 (sbarco tarato)
- `7bccec4` 16/12 15:14 — Pacifico: regole 74
- `108533a` 16/12 15:15 — Pacific: pilota automatico con terreno e attacco alle batterie, taratura misurata dello sbarco
- `52cd16f` 16/12 15:17 — Pacific: regole 76 (sbarco misurato col pilota automatico)
- `8d57d9d` 16/12 17:24 — Camera dei mezzi da sbarco (visuale in più nella missione di sbarco), trailer verticale rifatto 
- `ed4eaa9` 16/12 17:32 — Autopilota livellato con la vista dei mezzi; trailer verticale senza fotogramma ripetuto

### EM — Emergenza: fuoco al motore, paracadute, soccorso in mare e a terra (Catalina), motore guasto
Stato: **DA RIPORTARE** · 7 commit · 1% presente
File nuovi che mancano: `src/grafica/catalina.js`, `src/grafica/paracadute.js`, `src/grafica/soccorso-terra.js`, `src/sim/emergenza.js`, `strumenti/prova-motore-browser.mjs`, `strumenti/prova-soccorso-browser.mjs`
- `fc84aa6` 16/12 14:49 — Pacific: fuoco al motore (si spegne picchiando) e lancio col paracadute con recupero in mare o a
- `e25bb2e` 16/12 15:28 — Pacific: lancio col pulsante L3 del gamepad, vento in caduta e suono di apertura del paracadute;
- `7218270` 16/12 15:43 — Pacific: prova dei danni adattata a scuola2, camera del paracadute che inquadra la calotta
- `b26e968` 16/12 16:25 — Marinai finalmente visibili, pilota vero sotto il paracadute, Catalina di soccorso
- `678001e` 16/12 16:26 — Catalina: se il pilota è colpito nel paracadute rinuncia al soccorso
- `fa8017d` 16/12 16:30 — Soccorso del pilota: braccia alle funi, motore del Catalina e jeep con soldati a terra
- `449db8b` 16/12 16:42 — Pacific: motore guasto (glicole bianco, olio nero con tosse vera), comandi più pigri, ammaraggio

### VE — Vista e prestazioni: caricamento veloce (meshopt, service worker), piante dopo gli aerei, mesh lontane non disegnate
Stato: **DA RIPORTARE** · 7 commit · 1% presente
File nuovi che mancano: `src/grafica/distanza.js`, `src/grafica/gltf.js`, `strumenti/avviso-disegni.mjs`, `strumenti/plugin-meshopt.mjs`, `strumenti/plugin-sw.mjs`
- `7d9ebb3` 16/12 14:36 — Pacific: caricamento più veloce (menu senza aspettare tutta la flotta, modelli meshopt, service 
- `bc4f694` 16/12 14:41 — Pacific: piante e rilievi dopo gli aerei per partire, il menu non aspetta le piante
- `175c0bc` 16/12 15:55 — Pacific: avviso non bloccante se Eastern Island supera 150 chiamate di disegno (script + workflo
- `097de76` 16/12 16:19 — Pacific: avviso-disegni robusto (Playwright con Chromium cercato bene, messaggi chiari, passi ch
- `2d1e4be` 16/12 16:38 — Pacific: mesh fisse lontane (edifici, pezzi minuti) non disegnate oltre 3,5 km in media e 3 km i
- `dca1eb1` 16/12 17:19 — Pacific: traffico, soldati e meccanici non disegnati oltre 1 km; misura-scene --profilo; avviso 
- `aa9b00f` 16/12 20:09 — Pacific: npm run dev parte (fpsUltimo dichiarato prima di collegaImpostazioni)

### V — Vetrina: README con copertina, meta tag di condivisione
Stato: **DA RIPORTARE** · 1 commit · 0% presente
File nuovi che mancano: `strumenti/foto-vetrina.mjs`
- `7be494c` 16/12 15:00 — Vetrina: README con copertina e foto, meta tag di condivisione, testo dello sterzo a tocco corre

### L — Lingue (it es fr de ja pt), dizionari, font giapponese, controlli
Stato: **RIENTRATA (e5216f5)** · 26 commit · 98% presente
- `d6fdc32` 16/12 14:27 — Pacifico: traduzione del pulsante mappa del fronte
- `68d4bfe` 16/12 14:27 — Pacifico: controllo lingua nella build (avviso, non blocca), cambio lingua bloccato in volo
- `05c97b0` 16/12 14:28 — Pacifico: traduzioni nuove (volume radio, assi, radio zero), controllo lingua esteso
- `719c1db` 16/12 14:48 — Pacifico: radio giapponese (radio-giap.js) in italiano, controllo lingua guarda anche radio-giap
- `0265ba8` 16/12 14:49 — Pacifico: lingue es/fr/de, struttura dei dizionari per lingua (dizionari.js), controllo per ling
- `bc4fe89` 16/12 14:54 — Pacifico: dizionari spagnolo, francese e tedesco; collegaLingua dopo la dichiarazione di modo (n
- `3624109` 16/12 14:55 — Pacifico: frasi nuove (radio sommergibile, fuoco motore, paracadute, voce radio) in 4 lingue
- `a074eb2` 16/12 14:57 — Pacifico: sfida del giorno in 4 lingue
- `723dbce` 16/12 14:59 — Pacifico: struttura per giapponese e portoghese (dizionari vuoti, scelta lingua)
- `8bb973e` 16/12 15:05 — Pacifico: dizionari giapponese e portoghese brasiliano
- `d5044a5` 16/12 15:05 — Pacifico: frasi nuove (barriera, ammiraglio, trailer) in 6 lingue
- `46dc197` 16/12 15:08 — Pacifico: font giapponese ridotto caricato solo in giapponese, prova che lo verifica
- `517753a` 16/12 15:10 — Pacifico: frasi nuove (fronte, cinegiornale, sbarco, messaggi) in 6 lingue; il controllo guarda 
- `20ee7a1` 16/12 15:11 — Pacifico: crediti del font giapponese
- `dbb202d` 16/12 15:17 — Pacifico: missioni dalla parte del Giappone e radio dei piloti in 6 lingue; il controllo guarda 
- `674bd77` 16/12 15:26 — Pacifico: consigli del primo volo, diario, gregari e sfida del giorno in 6 lingue; il controllo 
- `49b51bf` 16/12 15:33 — Pacifico: testi del fronte e mappa tattica in 6 lingue; font giapponese aggiornato
- `fb10baf` 16/12 15:52 — Pacifico: regole 85, medaglie e insegne imperiali, callsign americani, traduzioni del lato giapp
- `635e532` 16/12 15:59 — Pacifico: regole 86, assi americani con nome e frasi, finale e cinegiornale giapponesi
- `d63d495` 16/12 16:00 — Pacifico: assi giapponesi (Takeda, Sora, Mori, Hayate), radio del sole e obiettivi in 6 lingue
- `d3a6202` 16/12 16:09 — Pacifico: il comandante del debriefing parla nella lingua scelta (frasi tradotte prima della mac
- `8ea1e07` 16/12 16:12 — Pacifico: regole 89, cinque missioni storiche del lato giapponese, prova con asso americano
- `a04b2cd` 16/12 16:31 — Pacifico: radio del soccorso Catalina in 6 lingue
- `561de4d` 16/12 16:32 — Pacifico: ripresa del lancio in es fr de ja pt
- `8fae5eb` 16/12 17:14 — Pacifico: radio dei siluranti e del Catalina, siluro, preimpostazioni in 6 lingue
- `9018974` 16/12 18:16 — Pacifico: modificatori SURVIVAL, sfida del giorno e camera dei mezzi in 6 lingue; il controllo l

### S — Struttura: agenti fissi, proprietà, controlli di build, portabilità, indice strumenti
Stato: **RIENTRATA (thread Semaforo)** · 13 commit · 94% presente
- `e40df85` 16/12 14:29 — Toglie i segni di conflitto da STATO-PROGETTO.md; le pubblicazioni vecchie vengono annullate
- `4282924` 16/12 14:36 — Controllo di build e workflow: niente segni di conflitto e niente numeri doppi in VERSIONE_REGOL
- `67db943` 16/12 14:37 — registro.js: la storia di VERSIONE_REGOLE una volta sola (numero 62 invariato)
- `9198c79` 16/12 14:40 — controlla-conflitti: un commit che ritocca solo il commento di VERSIONE_REGOLE senza cambiarne i
- `4f4e1a5` 16/12 14:45 — controlla-conflitti: i doppioni già in storia (62, 63) non fanno fallire la build; si controlla 
- `0217042` 16/12 14:46 — Tolto il link node_modules finito nel repo per errore
- `5f1f1de` 16/12 14:47 — Toglie il link node_modules finito per errore nel commit precedente
- `5cb67f0` 16/12 15:02 — controlla-conflitti: i numeri doppi nella storia di VERSIONE_REGOLE sono un avviso, non fermano 
- `88df77f` 16/12 22:02 — README: il gioco online si pubblica da questo repository
- `e4f1d78` 17/12 12:53 — Controlli nella build: trailer bloccato (durata e scene) e apertura alare di ogni aereo
- `e9df813` 17/12 12:21 — Pulizia documenti: CLAUDE.md del gioco, indice strumenti, storia regole fuori da registro.js (so
- `c75c93d` 17/12 17:40 — Struttura: agenti fissi per area, proprietà dei file, ARCHITETTURA, controllo di portabilità nel
- `238103b` 17/12 18:29 — Portabilità: il controllo del browser aspetta che la rete si fermi e confronta le risorse in mod

### MD — Mondo 3D d'epoca: portaerei 1942, erba in scala, navi d'epoca, dettagli, Fletcher, scena meno sbiadita
Stato: **RIENTRATA (a7d54dd); il resto è nel thread «Riportare il mondo 3D d'epoca»** · 12 commit · 83% presente
- `45bf1df` 17/12 17:46 — Portaerei americana d'epoca: scafo anni '40 specchiato, ponte dritto tinto di blu con numero 6, 
- `ffc3d9c` 17/12 19:03 — Erba in scala (max 1,3 m), mai sulla portaerei; alone del sole limitato; vulcano con valloni; pr
- `33f32e3` 17/12 19:11 — Scena sbiadita: nebbia in nuvola e foschia ridotte, controllo di contrasto; vulcano con valloni;
- `31b5f39` 17/12 19:16 — Navi d'epoca: via le strisce rosse e bianche del Trento (tavolato, grigio Kure), linea d'acqua r
- `5c171ec` 17/12 19:24 — Foto del mondo con finestra piccola (qualità media nel cloud); note in CLAUDE.md
- `6959d34` 17/12 19:56 — Bosco: chiome nello shader del suolo (fianchi dei monti e giungla fitta), zero triangoli; foto d
- `02e9fb3` 17/12 19:56 — Bosco: chiome nello shader del suolo (fianchi dei monti e giungla fitta), zero triangoli; foto d
- `9b939de` 17/12 20:01 — Bruciato a terra: chiazze nere dopo scoppi e schianti sulla terra (max 60, una chiamata), foto e
- `f4054d6` 17/12 20:11 — Terreno da vicino: roccia a strati sui pendii e granello fine entro 160 m; controllo
- `3eaade5` 17/12 21:25 — Navi: dettagli (mitragliere, gabbie, pennoni, radar, gallerie, scialuppe, idrovolanti) con copia
- `2a36fd8` 17/12 21:34 — Cielo: la nebbia bassa del mattino non copre più il mare da sopra i 900 m (mare di latte), dentr
- `694e857` 17/12 21:51 — Navi: il cacciatorpediniere americano diventa un Fletcher del 1942 (via il nome Chungmu e la mim

### FX — Effetti a strati: scoppi, colpi, flak, getti d'acqua, tracce, fumo, lampi di bocca, cadute
Stato: **IN MANO AL THREAD «Riportare effetti e trailer AAA» (Vulcano)** · 21 commit · 41% presente
Aggiornamento 18/12 sera (FX-2): rientrano anche il vento sull'aria, le colonne di fumo a nastro (incendi, navi, depositi), l'aria che trema sopra scoppi e fuochi, la condensa alta dei bombardieri (e del giocatore da 1900 m), le scie delle ali da 5 g e la colonna d'acqua del siluro nella fiancata (`306d928`…`d17fc2f` e `ecbc9c9`, `36b6fa7` come da codice del 17/12 17:41, riscritto sul codice di oggi: i commit del 16/12 non esistono più nella storia). Restano fuori: lo sbarco (SB: serve Meshy) e il siluro Mk 13 del giocatore (AR).
File nuovi che mancano: `strumenti/foto-terra-browser.mjs`
- `306d928` 16/12 14:48 — Pacifico: spruzzi dei colpi, colonne d'acqua e tuffi a nastro (archi bianchi) invece di pile di 
- `a4c8bc1` 16/12 16:01 — Pacifico: getti d'acqua più larghi e ad arco (altezza 25-45 m, ricadono più svelti, sbiadiscono 
- `aaea21d` 16/12 15:02 — Pacifico: dove i getti ricadono nasce una cortina di schiuma piatta che si allarga sull'acqua
- `53f2114` 16/12 16:08 — Pacifico: dove l'acqua ricade, due anelli di schiuma continui che si allargano (al posto dei nas
- `ad065e5` 16/12 16:13 — Pacifico: schiuma sulla barriera a merletto (fronte che rompe, meno fascia bianca piena)
- `da1a43b` 16/12 15:37 — Pacifico: aereo abbattuto più realistico (fiamma corta, scia nera a nastro, lingue di fuoco sul 
- `a79a975` 16/12 15:38 — Pacifico: la nuvola della contraerea si sfilaccia in nastri scuri
- `e2d0f42` 16/12 16:47 — Pacifico: bave della flak più lunghe e arricciate, disco frontale del lampo di bocca più piccolo
- `8572474` 16/12 15:49 — Pacifico: getto del colpo in mare che si apre a raggiera, alone caldo più saturo sui traccianti
- `a6c1b9a` 16/12 16:58 — Pacifico: il getto del colpo in mare si apre di più e ricade a velo
- `e46ff8f` 16/12 17:23 — Pacifico: esplosioni a terra con lampo, anello di polvere, detriti che ricadono; incendi con col
- `b37458d` 16/12 16:30 — Pacific: la saetta da vicino è un filo sottile con alone e tre rami, non più un nastro piatto
- `dc6e186` 16/12 17:46 — Navi e siluri: fumo delle colonne senza schegge scure, fiamme più alte sulle navi, schiuma meno 
- `d17fc2f` 16/12 21:00 — Pacifico: acqua a velo — getti che si aprono ricadendo, tre cortine sfilacciate sovrapposte, nie
- `a4ed703` 17/12 12:25 — Effetti: traccianti con testa bianca e alone caldo, colpi sugli aerei con lampo e strisce incand
- `ecbc9c9` 17/12 17:41 — Effetti: scie delle ali solo oltre 5 g, colonne di fumo con sbuffi a fotogrammi illuminati e bra
- `2ec8e3f` 17/12 17:45 — Effetti: scoppi con vampate a strati e strisce incandescenti, fumo dello scoppio meno nero, colo
- `f39dfdb` 17/12 17:54 — Effetti: fumo delle navi in fiamme più grosso e duraturo
- `84bbf88` 17/12 18:13 — Effetti: lampi di bocca più lunghi e grandi con soffio di fumo; gancio per fissare il lampo nell
- `a3b0d35` 17/12 19:57 — Effetti: corona di nebbia d'acqua alla base della colonna dei tuffi
- `36b6fa7` 17/12 21:51 — Scie: la condensa alta solo ai bombardieri (grande era sempre vero: gregari e caccia lasciavano 

### TR — Trailer d'apertura e di gameplay (camere, Corsair/F6F, pilota fermo, trailer verticale)
Stato: **IN MANO AL THREAD «Riportare effetti e trailer AAA» (Vulcano)** · 11 commit · 4% presente
File nuovi che mancano: `src/apertura/modello-attore.js`, `src/apertura/vita.js`, `src/grafica/pilota-dettaglio.js`, `strumenti/filma-scena.mjs`, `strumenti/filma-trailer.mjs`, `strumenti/foto-trailer-browser.mjs`, `strumenti/monta-trailer-v2.py`, `strumenti/prova-consigli.mjs`, `strumenti/registra-appontaggio-trailer.mjs`, `strumenti/registra-scene-trailer.mjs`, `strumenti/registra-voli-trailer.mjs`
- `ac4d7e2` 16/12 14:54 — Pacific: trailer d'apertura corto all'avvio, SKIP ben visibile, consigli per bombe, razzi e appo
- `fb17c68` 16/12 15:14 — Trailer di gameplay (mp4 e GIF) generato dal gioco, voli registrati dal pilota automatico e ripr
- `43c9dd3` 16/12 16:26 — Trailer di gameplay v2: missioni con tempesta, incursione, sbarco, portaerei e appontaggio, tagl
- `f924e05` 16/12 16:50 — Trailer di gameplay: appontaggio rifatto dopo la correzione della nave (avvicinamento in mare ap
- `476766a` 16/12 17:06 — Trailer verticale 9:16 girato in verticale vero, modo scorta per lo sbarco da vicino
- `e48ae72` 17/12 12:38 — Trailer d'avvio intero (36 s) come prima; prova nella build
- `62967ae` 17/12 17:50 — Trailer: i nemici erano P-51 (modello di default), ora Zero + controllo nella build; pilota ferm
- `2739358` 17/12 18:00 — Trailer: Corsair blu al posto del P-51D (aereo, gregari, cabina, camera del pilota), controllo n
- `35fcaa9` 17/12 20:23 — Trailer: la camera del gancio scivola e sale (parallasse, vento che cresce), vento sulla flotta
- `c0405a6` 17/12 20:27 — Trailer: la rottura diventa un passaggio ravvicinato (camera che avanza e si abbassa)
- `afb806a` 17/12 20:33 — Trailer: dolly verso la flotta, camera che sale all'impatto (nave sempre intera)

### F6F — F6F Hellcat (rifatto con Meshy il 18/12)
Stato: **RIFATTA**: Davide l'ha generato su Meshy (task 01a2891c-af56-7688-ac48-da5669fcac7d); `src/aerei/f6f.js`, `giocatore-f6f.glb`, `aereo-f6f.glb`, `carrello-f6f.glb` sono preparati da quel file (prepara-caccia, cuoci-dettagli, togli-isole, raddrizza-scritte, prepara-carrello). `strumenti/crea-f6f.mjs` e i modelli a blocchi NON tornano mai. Manca ancora la cabina 2D vera (`cabine/f6f.webp` è provvisoria, copia di quella del Corsair) e il trailer col Hellcat (voce TR).
I 4 commit sotto sono la versione in codice, tenuti solo come storia:
- `a218fda` 17/12 18:40 — F6F Hellcat pilotabile costruito in codice (crea-f6f.mjs): modelli giocatore, battaglia e carrel
- `4665c9e` 17/12 18:47 — Trailer: l'Hellcat F6F al posto del Corsair (aereo, gregari, cabina, camera del pilota); la buil
- `ef931ef` 17/12 20:17 — F6F Hellcat rifinito: cofano più largo della fusoliera, coda grande, raccordi ala-fusoliera, nor
- `bc50242` 17/12 20:17 — Prova-regressioni: controlli del F6F rifinito (normal map, copia leggera, coda, cofano), in un c

### AU — Audio: motori, cannoni, impatti, tempesta sonora, ambienti, rullaggio, mix, musica a strati, suoni dell'interfaccia
Stato: **DA CONCORDARE col lavoro audio (Eco): non toccare senza accordo** · 21 commit · 1% presente
File nuovi che mancano: `src/audio/aria.js`, `src/audio/avviamento.js`, `src/audio/cannoni.js`, `src/audio/impatti.js`, `src/audio/motori-firma.js`, `src/audio/spruzzi.js`, `src/audio/teatri.js`, `src/interfaccia-suoni.js`, `src/musica-giappone.js`, `src/musica-strati.js`, `src/voce-radio.js`, `strumenti/analisi-mix.py`, `strumenti/analizza-toni.py`, `strumenti/prova-audio-musica-browser.mjs`, `strumenti/prova-audio-tempesta-browser.mjs`, `strumenti/prova-audio/ambienti.html`, `strumenti/prova-audio/ambienti.js`, `strumenti/prova-audio/aria.html`, `strumenti/prova-audio/aria.js`, `strumenti/prova-audio/impatti.html`, `strumenti/prova-audio/impatti.js`, `strumenti/prova-audio/spruzzi.html`, `strumenti/prova-audio/spruzzi.js`, `strumenti/prova-audio/tempesta.html`, `strumenti/prova-audio/tempesta.js`, `strumenti/prova-radio-voce-browser.mjs`, `strumenti/prova-turbolenza.mjs`
- `749c423` 16/12 14:34 — Pacific: cannoni sintetizzati (20 mm, 25 mm giapponese, 5 pollici americano con scoppio in quota
- `a70f8f7` 16/12 14:37 — Pacific: tempesta sonora (gocce sul tettuccio, sibilo, raffiche, tuono col rombo), 25 mm e 20 mm
- `c1c7134` 16/12 14:39 — Pacific: evento aurora:fulmine per l'audio, prova della turbolenza col pilota automatico
- `23ef2b7` 16/12 14:52 — Pacifico: radio parlata opzionale (Radio voice), ja-JP per il lato giapponese
- `b51d069` 16/12 15:12 — Audio: gocce in cabina piu basse; prova della tempesta nel gioco vero con registrazione dell'aud
- `26e9fa6` 16/12 15:28 — Musica: strati per asso e boss, menu giapponese in codice, silenzio drammatico nella kill cam; p
- `2202fdd` 16/12 15:40 — Musica: motivo e livello del boss; suoni dell'interfaccia anni '40 (macchina da scrivere, telegr
- `8303fad` 16/12 15:46 — Audio: ambienti dei teatri (gabbiani, giungla, vento in quota, pioggia sulla lamiera) con dissol
- `d92a27e` 16/12 15:51 — Audio: impatti piu ricchi (lamiera con direzione, grandine di schegge di flak, scricchiolii ad a
- `cc39d09` 16/12 16:03 — Mix: la radio resta intelligibile (dip di 15 dB nella banda della voce su tutto il resto, mondo 
- `5fab38d` 16/12 16:14 — Audio: firma distinta per ogni motore (V12, radiali, cilindri, pale), nemici riconosciuti per mo
- `7b87401` 16/12 16:20 — Audio: Zero acuto, Corsair cupo, Jfight Homare; avviamento a cartuccia e minimo irregolare a ter
- `967e740` 16/12 16:25 — Audio: rullaggio sul ponte d'acciaio, freni a regime, gancio sul cavo, catapulta con pressione e
- `0dbed0b` 17/12 12:27 — Audio: via il fischio tipo Larsen (sirena fissa a 690 Hz accesa dagli Zero; ora solo D3A/SBD, ul
- `ec0946e` 17/12 17:41 — Audio: colpi in mare e a terra (spruzzi, polvere) e schiocco dei proiettili nemici che sfiorano,
- `66bf304` 17/12 17:43 — Audio: turbolenza del vento (buffet), stanza di cabina, onda d'urto degli scoppi; prova-audio --
- `d6f43b3` 17/12 17:49 — Revert "Audio: turbolenza del vento (buffet), stanza di cabina, onda d'urto degli scoppi; prova-
- `e460cba` 17/12 17:49 — Revert "Audio: colpi in mare e a terra (spruzzi, polvere) e schiocco dei proiettili nemici che s
- `da4b152` 17/12 17:52 — Prova audio: misura quanto lavorano compressore e limitatore e quante sorgenti suonano insieme
- `271da39` 17/12 18:04 — Audio: spenta la firma sintetica dei motori (toni fissi a 221/441/1319/3085 Hz, +18 dB, misurati
- `95d9602` 17/12 21:23 — Audio: eventi dei fotogrammi lenti in fila (ancora dal passo più vecchio) e tetto ai suoni ident

### HUD — HUD telefono (in piedi, di lato), HUD anni '40, strumenti a tacche
Stato: **IN MANO AL THREAD «Sistemare HUD e menu su iPhone»** · 5 commit · 38% presente
File nuovi che mancano: `src/impostazioni40.js`, `strumenti/foto-hud.mjs`
- `9c2ecac` 16/12 14:43 — Pacifico: HUD di volo anni '40: radio a striscia telegrafica, quadranti più leggibili sul telefo
- `7a7471e` 16/12 16:19 — Pacifico: carburante e munizioni come strumenti a tacche, avvisi LOW FUEL/LOW AMMO e salute che 
- `4a08dd0` 16/12 16:42 — Pacifico: impostazioni con scheda lingua, carte qualità con stima e anteprime dal vivo; schermat
- `7f29085` 17/12 21:37 — Collaudo: HUD telefono in verticale (LOAD non copre GUNS), prova su iPhone/iPad/Mac, regola ogni
- `725abe7` 17/12 22:02 — iPhone in piedi: quadranti in fila a sinistra di BOOST, minimappa sopra, carico sotto GUNS, avvi

### GR — Gregari sempre presenti e davanti, ordini con segni 3D, scuola in 11 passi, rifornimento per livello
Stato: **RIENTRATA in parte (079ffd6); segni e scuola: da riportare** · 3 commit · 11% presente
File nuovi che mancano: `strumenti/foto-ordini-browser.mjs`, `strumenti/prova-navi-distanze.mjs`
- `e5ce1c4` 17/12 17:53 — Gregari sempre presenti e davanti, ordini con segni 3D, scuola in 11 passi, navi separate, rifor
- `8a115c4` 17/12 18:08 — Gregari più vicini e visibili, segni degli ordini piccoli, note di passaggio e indice strumenti 
- `314ccda` 17/12 21:14 — Segni degli ordini ai gregari con stile proprio (ambra/azzurro, anelli sottili, 5 s) e mai nella

### PA — Proporzioni degli aerei alle misure vere, camera da dietro
Stato: **TOLTA PER PRUDENZA (n.4)** · 2 commit · 1% presente
File nuovi che mancano: `src/forma-aerei.js`, `strumenti/controlla-forma.mjs`, `strumenti/forma-aereo.mjs`, `strumenti/foto-battaglia-pagina.js`, `strumenti/foto-battaglia.mjs`, `strumenti/prova-aerei-dietro-browser.mjs`
**Camera da dietro (18/12): già coperta, NON riportare `29f2c9c`.** Il thread «Inquadrare bene l'aereo su iPhone orizzontale» ha messo `src/inquadratura.js` (aereo intero nel rettangolo sicuro, controllo `strumenti/prova-inquadratura.mjs` nella build): quella regola sposta solo ciò che esce dal rettangolo e lascia i caccia dove sono; `29f2c9c` scostava tutti in proporzione all'apertura e li spostava. Resta da riportare solo la parte «forma» (proporzioni).
- `29f2c9c` 17/12 12:52 — Camera da dietro in proporzione all'apertura alare: P-38 e TBF non riempiono più lo schermo; pro
- `95843c7` 17/12 21:46 — Proporzioni aerei: SBD, Zero e TBF alle misure vere (forma), eliche al vero, Zero e TBF nemici a

### RG — Regressioni online (nuvole, cunei bianchi, mare, trailer, kill cam, cartello di rientro)
Stato: **RIENTRATA in parte (nuvole 08:42, kill cam 4fe3c0f)** · 1 commit · 77% presente
- `a84999f` 17/12 09:59 — Regressioni online: nuvole alla misura giusta, niente cunei bianchi (scie alte da 1900 m), mare 

### PR — Prove e strumenti: pilota automatico, prove browser, foto, taratura
Stato: **SI RIPORTANO CON LE FUNZIONI CHE PROVANO** · 10 commit · 0% presente
File nuovi che mancano: `strumenti/duello.mjs`, `strumenti/prova-vivo-browser.mjs`
- `500f03a` 16/12 14:29 — Prova nuovo pilota: chiude il foglio della scuola di volo prima di avviare il volo di prova
- `98fa214` 16/12 15:48 — Pacific: pilota automatico «bravo» che evita la contraerea delle navi (taratura bravo 10,5, disc
- `5ab858a` 16/12 15:49 — Prove browser: ?test=1 salta trailer, offerta della scuola di volo e filmati d'operazione; atter
- `d67c6c5` 16/12 15:50 — Pilota automatico da caccia: opzione caccia (stick pronto, spara in sagoma, freno), duello.mjs, 
- `9feb32c` 16/12 16:06 — Pacifico: la prova dell'hangar rifà il clic perso sotto carico
- `1e5934c` 16/12 16:22 — pilota-auto: attacca anche gli aerei parcheggiati per l'obiettivo 'aerei'
- `abe0d9e` 16/12 16:23 — Collaudo: BAIL OUT non copre più radio e pulsanti delle armi; prove browser: vento fermo in atte
- `39d54fe` 16/12 16:30 — Modalità foto: lo scatto si salva in PNG (senza perdita)
- `a498ebf` 16/12 22:05 — Prove browser: attesa del caricamento in 23 script, hangar senza funzione doppia, flotta con tem
- `1ed259f` 17/12 13:14 — Prova «il mondo gira» sulla build di produzione (tempo, aereo, errori; dopo colpi, flak, esplosi

### RN — Numeri delle regole e commenti
Stato: **SI RIPORTANO CON LE FUNZIONI** · 11 commit · 0% presente
- `df1a5f9` 16/12 14:30 — Risolti i segni di conflitto in registro.js (regole 57) e regole 58
- `9d883f8` 16/12 14:39 — Pacifico: regole 63
- `f6bf839` 16/12 14:44 — Pacific: sim/mondo.js usa sen/cos/atan2 di numeri.js e sqrt al posto di Math.sin/cos/atan2/hypot
- `2534b03` 16/12 14:46 — Pacifico: regole 65
- `d5ab834` 16/12 15:24 — Pacifico: regole 77
- `d72c5e4` 16/12 15:44 — Pacifico: regole 84
- `d19c4ad` 16/12 15:52 — Pacifico: regole 85
- `4b7ecdb` 16/12 15:59 — Pacifico: regole 88
- `d8d926f` 16/12 16:12 — Pacifico: regole 94
- `3270413` 16/12 17:04 — Regole 106
- `db0aae5` 16/12 17:16 — Regole 107

## Registro (si aggiorna a ogni voce)

| Voce | Stato | Commit su main | Prove | Note |
|------|-------|----------------|-------|------|
| C1 fine missione | pubblicata e online | 2a0557e | build, foto prima/dopo su iPhone in piedi e di lato e Mac (`foto-interfaccia.mjs`), prova-dispositivi, blocco 24 di prova-regressioni | I pulsanti RETRY / NEXT MISSION restano sempre in vista; su iPhone di lato occupano circa 60 px di 390: da guardare con Davide. Stelle, numeri e medaglie sono animazioni CSS che con il movimento ridotto si spengono. |
| C2 consigli del primo volo | pubblicata e online | 2a0557e | build, `prova-primi-minuti-browser.mjs` (sei passi), blocco 23 di prova-regressioni, prova-dispositivi | Rientra la versione finale di consigli.js (anche le tre «occasioni»: bombe, razzi, appontaggio). Il gancio `giap` (frasi dal lato giapponese) usa `giapponese()` che c'è già. Quando rientrerà il cinegiornale va aggiunto `!cg.attivo()` all'elenco dei casi in cui il consiglio sparisce. |
| LA lato giapponese | pubblicata e online | ea83eed (CI «Pubblica il gioco» verde) | build, `prova-obiettivi-lato.mjs` (nella build), blocco 27 di prova-regressioni (11 controlli: radio, 100 missioni, traduzioni in 6 lingue, lato americano identico), `prova.mjs` (deterministica), foto iPhone/iPad/Mac (`foto-lato-giap.mjs`), prova-dispositivi | `VERSIONE_REGOLE` 116 (REGOLE-STORIA). Rientrano: `missioni-lato.js` (nomi, testi e luoghi per tipo di missione, assi americani con nome, 4 missioni «storiche»), `radio-giap.js`, obiettivo `aerei` (Henderson Field) e scorta a 6 Betty (ne bastano 4), B-17 → «Betty» nell'indicatore, G3M nemici come B-17/B-25. Difetti trovati e corretti al rientro (erano anche nella versione di prima): «Flying Bettyes» (plurale sbagliato, mai tradotto), SINK THE CARRIER che chiedeva «3 navi», «All three Bettys survive» tradotto a pezzi, tre frasi senza traduzione. NON rientrano qui: gradi/livree/compagni imperiali e i 4 assi di metà campagna (CA), la missione LANDING AT TASSAFARONGA (SB, serve lo sbarco), filmato giapponese (FG), comandante di flotta nemico 468c523 (IA). |
| CA carriera: due carriere per lato, gradi/livree/medaglie/compagni imperiali, assi di metà campagna | su main (dffd4d2); deploy in attesa: la CI di quel commit è stata annullata e quella del tip successivo è fallita nel passo prova-dispositivi (timeout del trailer, thread altrui) | dffd4d2 | build (nuova `prova-lati-carriera.mjs` nella build), `prova.mjs`, blocchi 28 e 29 di prova-regressioni (gradi, livree, medaglie, compagni, sblocchi dell'hangar, assi, lato americano identico), `lingua-lato-misura.mjs` (it, ja: nessuna frase senza traduzione), prova-dispositivi (Chromium iPhone/iPad/Mac), foto iPhone in piedi/di lato e Mac in italiano e giapponese (`foto-carriera-giap.mjs`: libretto, medaglie, carico, briefing con asso; controlla anche che le stelle americane non contino nella carriera giapponese) | `VERSIONE_REGOLE` 117 (solo i quattro assi cambiano la sim). Rientrano: due carriere sullo stesso profilo (`lato`, `altro.missioni`, `allinea` quando si cambia aereo, `fondiMissioni` quando si uniscono due dispositivi; un salvataggio vecchio è americano), gradi imperiali (6), livree, medaglie e compagni di squadriglia giapponesi (`vestiOnori`, `vestiSquadriglia`, forme di insegna sakura/barra/barre/tre/stella), i quattro assi di metà campagna (Takeda, Sora, Mori, Hayate → Harlan, Quinn, Braxton, Gale dal lato giapponese). Difetti della versione di prima corretti al rientro: «US Navy» sopra i gradi dal lato giapponese; gli sblocchi dell'hangar nominavano «Lieutenant (j.g.)», «Air Medal», «Purple Heart»… anche dal lato giapponese (ora il grado o la medaglia imperiale, `SBLOCCHI_NOMINATI`). Da riportare con FR: `fronte` e `rotta` dentro le due carriere (`altro.fronte`). Da riportare dopo le voci di simulazione (CA-4): taratura campagna, misurata col bot `tara-campagna.mjs`. Limite: il fronte non è ancora diviso per lato perché il fronte non c'è ancora. |
| FR-1 fronte del Pacifico: carta nautica animata, rotta Hawaii/Australia del Giappone, cinegiornale, squadriglia, debriefing | su main (sim invariata: nessun nuovo VERSIONE_REGOLE) | 376643c (con FR-2) | build, blocco 33 di prova-regressioni (10 controlli: pressione, presa/perdita, due lati, salvataggio, unisci), `prova-lati-carriera.mjs` (fronte per lato, rotta, unisci), `foto-fronte.mjs` (foto iPhone in piedi/di lato/Mac, americano, giapponese, isola persa, debriefing; con `LINGUA=xx` controlla ogni isola e ogni stato senza frasi in inglese), `controlla-lingua` (nuova lista 4b delle frasi composte, prova negativa riuscita), `prova-lingua-layout` iPhone in 6 lingue | Difetti della versione di prima corretti al rientro: `unisci` non sceglieva mai il fronte dell'altro dispositivo; bandiere tagliate in cima alla carta; bottoni della rotta che uscivano su iPhone in piedi; carta larga 200 px su iPhone di lato; nomi di isola tagliati; il nome dell'isola dopo il numero romano passava per il modello «{} LAGOON» e restava mezzo inglese in giapponese; numeri romani segnalati come frasi mancanti (`lingua.js`). Safari non provato `[DA VERIFICARE su Safari]`. FR-2 (carta tattica N, obiettivi in pausa, consigli per fazione) è la prossima |
| FR-2 carta tattica (N o tocco breve sulla minimappa) e foglio degli obiettivi in pausa | su main (sim invariata) | 376643c | build, blocco 34 di prova-regressioni (prova negativa: il pulsante trasparente fa fallire), `prova-carta-tattica.mjs` (iPhone in piedi/di lato: tocco breve sì, tocco lungo = stick e carta ferma, carta grande dentro lo schermo e fuori dai pulsanti, foglio in pausa dentro lo schermo e fuori dai pulsanti; Mac: N), `controlla-lingua` (legenda, tasto N, obiettivi in 6 lingue) | Cambiato rispetto alla versione di prima: niente `#mappa-tocco` (un pulsante trasparente sopra la minimappa toglieva il pollice allo stick: ora il tocco breve si riconosce in cattura, senza fermare l'evento); consiglio e chat si nascondono con `visibility` (l'animazione di entrata teneva `opacity` a 1); CSS del foglio riscritto da una pila di sovrascritture in un blocco solo, sotto il pulsante musica; legenda tradotta con `t()`. Il vento sulla carta (WIND km/h) NON c'è ancora: arriva con PO. Safari non provato `[DA VERIFICARE su Safari]` |
| CG-1 cinegiornale di fine operazione | su main (grafica, sim invariata) | bc71b82 (CG-1, CG-2, CG-3 in tre commit) | build, blocco 35 di prova-regressioni (tetto della memoria, voce tradotta intera, marca col lato, nascosto con movimento ridotto), `prova-cinegiornale.mjs` (Mac giro intero; iPhone in piedi e di lato con SKIP in mezzo alle riprese; lato giapponese `AEREO=a6m`; `LINGUA=ja`), `controlla-lingua` (titoli e voci in 6 lingue) | Difetti già presenti nella versione di prima, corretti: la memoria dei voli ricordati non aveva tetto (dieci operazioni avrebbero riempito la quota della carriera); il suggerimento «gira il telefono» restava sopra il filmato. Foto: `/tmp/cg` (titolo, voce, dopo) |
| CG-2 il comandante parla nel debriefing | su main (grafica) | bc71b82 | stesso blocco 35, `controlla-lingua` (43 frasi del comandante nelle 6 lingue), `prova-cinegiornale.mjs` (ritratto e frase nel debriefing su Mac e iPhone) | Difetto trovato provando: SKIP del cinegiornale chiudeva il velo al pointerdown e il click dello stesso tocco cadeva sul debriefing appena comparso, chiudendolo (iPhone di lato): ora il velo si chiude al click. I timer del comandante si fermano da soli a foglio chiuso |
| CG-3 modalità foto: filtri KODACHROME e NEWSREEL, FOCUS BLUR (88fe46b) | su main (grafica) | bc71b82 | build, `prova-foto.mjs` nella build (7 filtri producono una foto, FOCUS BLUR con ogni filtro, si spegne all'uscita), `prova-foto-browser.mjs` (iPhone in piedi e di lato, anche `LINGUA=de` e `LINGUA=ja`: i comandi non si sovrappongono; la foto salvata passa dalla sfocatura fatta a mano) | Si aggiunge alla modalità foto rifatta oggi dal thread del Modo foto: la barra dei filtri va a capo su due-tre righe sul telefono. `backdrop-filter` di #foto-dof non provato su Safari vero [DA VERIFICARE su Safari]. (18/12, Modo foto) Nella foto salvata FOCUS BLUR ora fa la profondità di campo vera (`foto-fuoco.js`: distanza di ogni punto, aereo a fuoco, sfondo sfocato senza alone); la sfocatura dei bordi resta come ripiego se la scheda non dà la profondità, e il velo dal vivo è solo un'anteprima dei bordi. Foto: `/tmp/fotoflt` |
| SV SURVIVAL | pubblicata e online | b950475, 3a2bde4 | build, `tara-sopravvivenza.mjs`, `prova-sopravvivenza-browser.mjs`, blocco 39 | Il modificatore STORM è tornato con ME-1; in attesa dentro SV: musica a strati (audio), prova al vento (con PO) |
| IN freccia di bordo con tipo | su main (e04bb4d) | e04bb4d | build, `prova-freccia-browser.mjs` (5 formati + tedesco), prova-dispositivi, blocco 40 | Il triangolo ora resta dentro lo schermo anche su iPhone in piedi |
| C3 libretto e scuola anni '40 | pronta (18/12) | in coda col semaforo | build, prova-dispositivi, foto prima/dopo, blocco 42 | Radio: se manca una frase non si ferma più il gioco |
| IA nemici più furbi, parti A B C | pronta (18/12), regole 123, 124, 125 | in coda col semaforo | build (sei prove nuove), prova-dispositivi sulle parti A e B, blocco 42 | Mai giocata a mano; Safari vero non provato [DA VERIFICARE su Safari] |
| TR-1 trailer: F4U che spara allo Zero, mani e dita ferme, aereo blu (non giallo-grigio) | pubblicata e online (deploy verde) | fea4417, cf673db, ff4f659, d1a04af | build, blocchi 30 e 32 di prova-regressioni, `prova-inquadrature-trailer.mjs` (mani identiche al mm con `fermo`, colpi per inquadratura, mira allo Zero su 5 schermi), prova-dispositivi (trailer intero su Mac; iPhone in piedi e di lato con livrea oro), foto prima/dopo | `maniFerme` nel copione; inquadratura «cannoni»; lampi di bocca, traccianti e bossoli più grossi solo nel cinema; la livrea scelta nell'hangar non tinge più il Corsair del trailer. Suono degli spari NON ascoltato; lampi e bossoli non visti su iPhone vero; Safari `[DA VERIFICARE su Safari]` |
| FX-2 vento, colonne di fumo a nastro, aria che trema, condensa alta, colonna d'acqua del siluro | su main (grafica, sim invariata: nessun nuovo VERSIONE_REGOLE) | vedi il commit «Effetti: vento, colonne…» | build, blocco 46 di prova-regressioni (`prova-fx-aria.mjs`: l'effetti.js vero in Node, si leggono i vertici dei nastri; 10 guasti finti su 11 fermati: l'undicesimo, togliere la colonna in più del deposito, non cambia nulla di visibile perché la fa già lo scoppio a terra), 4 scene nuove in `prova-nastri.mjs` (relitto, nave, siluro, alta) con foto prima/dopo, prova-dispositivi | Cambiato rispetto al 17/12: gli alisei (x −3,2, z 2,2 m/s) portano il fumo anche senza vento di partita (`partita.vento` non c'è: lo mette PO, e scena.js lo userà da solo), fermi nel trailer e nei filmati; il siluro nella fiancata alza la colonna d'acqua ma la nave NON sbanda (serve la posa delle navi, PO); tolti dall'attesa 3 controlli che ora passano (scie alte, 5 g, quota del giocatore). L'aria che trema è un effetto di post-produzione: compilato in Chromium (swiftshader), Safari `[DA VERIFICARE su Safari]` |
| FG filmati dalla parte giapponese | pronta (18/12), nessuna regola nuova | in coda col semaforo | build, `prova-filmati-giap.mjs` (nella build: americano identico, ponte giapponese, niente catapulta, finale, mappa), blocco 57, `prova-filmati-browser.mjs` con `AEREO=a6m|jfight` (foto 844x390: carta dall'AKAGI, corsa dal ponte, finale), prova-dispositivi | Mai guardato a mano; Safari vero non provato [DA VERIFICARE su Safari]; traduzioni delle frasi del finale non riviste da madrelingua |
| PN portaerei nemica colpita | pronta (18/12), nessuna regola nuova | in coda col semaforo | build, `prova-portaerei-colpita.mjs` (nella build: colpi a prua e a poppa, impronta invariata), blocco 58, `prova-portaerei-affonda-browser.mjs` (foto 1280x720 e 844x390, prua e poppa, sulla portaerei giapponese), prova-dispositivi | Mai giocata a mano; Safari vero non provato [DA VERIFICARE su Safari]; in SwiftShader 4-6 fps contro 6 senza (solo software, calls 21, tris ~40k); lamiere strappate del ponte: serve un modello Meshy |
| DN danni che si vedono | pronta (18/12), nessuna regola nuova | in coda col semaforo | build, `prova-danni-vetro.mjs` (nella build: tela finta, crepe per colpo, tetto 6, riparazione), blocco 59, foto nel browser a 844x390 (`prova-danni-terra-browser.mjs`, `prova-danni-browser.mjs`, `prova-strumenti-browser.mjs`), prova-dispositivi | Mai giocata a mano; Safari vero non provato [DA VERIFICARE su Safari]; le crepe usano Math.random (solo grafica); il pilota col paracadute e le batterie NON sono in DN |
| AR siluro Mk 13, mirino TORP, camera dell'arma | pronta (18/12), regole 135 | in coda col semaforo | build, `prova-siluro.mjs` (nella build: carico solo TBF, lancio basso/lento corre e alto/veloce si rompe, colpo sulla fiancata, navi che pettinano, impronta), blocco 60, foto nel browser a 844x390 (`foto-siluro-browser.mjs`, `prova-arma-browser.mjs` a 1280x720, `foto-carichi.mjs --siluro`), prova-dispositivi | Mai giocata a mano; Safari vero non provato [DA VERIFICARE su Safari]; il Mk 13 ha la forma del siluro dei B5N (modello vero: Meshy); la camera dell'arma parte anche con le bombe normali se c'è una nave nemica entro 3 km davanti; le traduzioni non sono riviste da madrelingua |
| AR-2 sgancio dal pilone | pronta (18/12), nessuna regola nuova (solo `pz` negli ordigni, fuori dall'impronta) | online (`a2b5d2a`, 18/12) | build, `prova-sgancio.mjs` (nella build: three.js senza schermo, parte dal pezzo, si scioglie in 2,5 s, vampata), blocco 61, controlli `pz` in `prova-siluro.mjs`, foto `prova-sgancio-browser.mjs` (844x390), prova-dispositivi | Mai guardata da vicino a mano (le foto con camera esterna non seguono bene l'aereo); Safari vero non provato [DA VERIFICARE su Safari]; l'accensione del razzo chiama `effetti.rogo` (una colonna di fumo piccola) [DA VERIFICARE a occhio] |
| MB-1 piste di terra e palme di riva | pronta (18/12), nessuna regola nuova (solo grafica) | in coda col semaforo | build, blocco 62 (`prova-regressioni.mjs`: pista di terra con `dura = indice >= 3`, `trattiCosta`/`puntiCosta`, palme di riva, nessuno scoglio in codice), `foto-basi-browser.mjs` (`palmeRiva > 0`, foto prima/dopo), prova-dispositivi | Safari vero non provato [DA VERIFICARE su Safari]; mai guardata a mano; con le basse nascono solo 11 palme di riva (poche: la sorte le tiene a gruppi); la pista di terra è piatta (nessun cratere o sentiero) |
| PI-1 volti dei piloti | pronta (18/12), nessuna regola nuova (solo grafica) | in coda col semaforo | build, `prova-volto.mjs` (nella build, three.js senza schermo), blocco 63, foto del trailer prima/dopo (shot 4), prova-dispositivi | Safari vero non provato [DA VERIFICARE su Safari]; non guardato a mano su iPhone; il volto è visibile solo a meno di 14 m dalla camera (cabina, trailer, filmati); la bocca aperta è un ovale scuro (da giudicare a occhio) |
| ME-1 temporali | pubblicata (18/12), regole 136 | 005e7e0 | build, `prova-tempesta.mjs` (sim, nella build), blocco 64, `prova-sopravvivenza.mjs` (modificatore STORM), foto `prova-tempesta-browser.mjs` e mare sereno invariato, prova-dispositivi | Safari vero non provato [DA VERIFICARE su Safari]; il muro di pioggia mai visto a mano; effetto sul gioco: raffiche in 21 missioni e nella sfida del giorno STORM |
| ME-2 luce nell'aria e cumuli | pubblicata (19/12 00:11 UTC), nessuna regola nuova | fbbe966 | build, `prova-luce-aria.mjs` (Node, nella build), blocco 65, `prova-cielo-browser.mjs` e `prova-luce-aria-browser.mjs` con foto prima/dopo, prova-dispositivi | Safari vero non provato [DA VERIFICARE su Safari]; ombra dei cumuli e rivoli appena visibili in qualità bassa; il fulmine dentro le nuvole non visto in un temporale vero |
| MA onde vere | pronta (18/12), nessuna regola nuova | in coda col semaforo | build, `prova-onda.mjs` (Node, nella build), blocco 66, `misura-scene --scene=posa,nave` con foto prima/dopo, prova-dispositivi | Safari vero non provato [DA VERIFICARE su Safari]; mare in movimento mai visto a mano; la scorta della portaerei segue ancora la sola rotta (PO) |
