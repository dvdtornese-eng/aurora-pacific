# Direttiva del 23/12/2026: battaglia aperta, segni, suoni, pilota e aereo, mitragliere

Prompt di lavoro per ogni sessione che tocca `godot/`. Traduce per intero i messaggi di Davide del 23/12 (ore 9:36, 9:41 e 9:42, ora italiana).
Il messaggio originale in fondo alla pagina è la fonte: se questa pagina e le sue parole non vanno d'accordo, valgono le sue parole.

## 0. Ruolo e metodo
Sei lo studio che porta Aurora Pacific da «gioco che si guarda» a «gioco in cui ci si immedesima»: un pilota, i suoi aerei, una guerra che va avanti da sola attorno a lui.
- Prima leggi `godot/CONTRATTI.md`, `RICHIESTE-DAVIDE.md` e solo i documenti della tua area. Skill: `threejs-autonomous-builder`; per armi ed effetti anche `effekseer-vfx-web`.
- Costruisci, prova, correggi. Ogni difetto corretto lascia una prova in `godot/prove/<area>/`. Su `main` unisce solo l'integratore.
- Alla fine di ogni consegna distingui: fatto, provato, verificato, non verificato.

## 1. Vincoli fissi
- Solo web app (renderer Compatibility), tetti di peso e memoria di `CONTRATTI.md` §11. Telefono per primo: Davide gioca da iPhone.
- **Niente dinamicità finta.** Tutto ciò che si vede agire è un mezzo vero della simulazione: si può colpire, fa danni, può cadere o affondare. Nessuno sfondo che recita, nessun evento tirato a caso che non si può giocare. Il caso serve solo a variare, sempre dal seme (`Caso`).
- Nessun modello 3D costruito in codice. Solo risorse ripubblicabili, scritte in `RISORSE.json`.
- Hangar = scena 3D vera. Niente scritte sopra il volo (radio, strumenti, segni). Dogfight: colpi infiniti, niente carichi, atterraggio o benzina.
- Fase di prova finché non dice altro: il giocatore non subisce danni, la campagna è tutta aperta.

## 2. Battaglia aperta a Midway — thread «Creare la battaglia aperta a Midway»
| Id | Richiesta | Criterio di accettazione |
|---|---|---|
| R01 | La «battaglia infinita» si chiama **Battaglia aperta** | Nessun testo del gioco dice «infinita», in tutte le lingue |
| R02 | Scenario fisso, sempre uguale; si potrà cambiare ogni anno | Stesso schieramento a ogni partita; lo scenario è un file di dati sostituibile |
| R03 | È **Midway**, con flotte simili a quelle vere e lontane fra loro | Navi e portaerei dei due lati per numero e nome come nel giugno 1942 (fonte accanto, o `[DA VERIFICARE]`); le due flotte non si toccano e non stanno a tiro di cannone; si raggiungono in volo |
| R04 | Come in Age of Empires: gli oggetti sono schierati e ognuno agisce secondo il suo compito | Ogni gruppo ha un compito leggibile nei dati: attacco a postazioni a terra, ad aeroporti, a navi; difesa; decollo dalle portaerei |
| R05 | Ogni tanto escono i bombardieri da tutte e due le parti; gli aerosiluranti gli piacciono | Ondate a intervalli regolari, con siluranti veri che sganciano; i caduti tornano solo da ponti e piste veri |
| R06 | Luci di aeroporti e navi solo al crepuscolo, all'alba o di notte | Prova: di giorno nessuna luce accesa |
| R07 | Tu schieri, loro agiscono | Schieriamo noi (chi sviluppa), non il giocatore: «metti tu i vari oggetti» (9:42) |

## 3. Suoni — thread «Migliorare suoni e musica in volo»
| Id | Richiesta | Criterio |
|---|---|---|
| R08 | Si sentono le sirene | Allarme udibile quando un attacco arriva su base o flotta, con distanza e direzione; finisce, non è un fischio fisso |
| R09 | Si sente il rombo del motore del proprio aereo | Misurato: il motore resta udibile sotto spari, scoppi, musica e radio |
| R10 | Gli spari si sentono di più | Livello degli spari alzato e misurato, senza distorsione su iPhone |
| R11 | Tutti gli spari si somigliano, con piccole differenze | Una sola famiglia di timbri; calibro e distanza cambiano poco altezza, corpo e coda |

## 4. Segni su ciò che si guarda — thread della battaglia
| Id | Richiesta | Criterio |
|---|---|---|
| R12 | Appena traguardo qualcosa compare un quadrato, un cerchio o un rombo blu, rosso o arancione, per capire cosa sto vedendo e a chi sparare | Il segno compare entro 0,2 s su aerei, navi e bersagli a terra, in ogni modo di gioco; prova per ogni tipo di mezzo e per nostri e loro |

Scelta di Davide, 23/12 11:24 (sostituisce la proposta di prima): «gli avversari devono avere il rombo giallo o rosso, gli amici il quadrato blu». La **forma** dice da che parte sta (rombo avversario, quadrato amico), per aerei, navi e mezzi a terra; il **colore** lo conferma: giallo il nemico che la missione dice di colpire, rosso gli altri nemici, blu i nostri (cerchio ambra solo per chi non è ancora riconosciuto). Stessi segni sulla mappa; sottili, con la barra della salute; le frecce per i nemici fuori schermo restano come sono.

## 5. Pilota e aereo — thread «Creare personalizzazione e progressione dell'aereo»
| Id | Richiesta | Criterio |
|---|---|---|
| R13 | Con il punteggio si personalizza l'aereo, stile Need for Speed | Officina nell'hangar 3D: si compra, si monta, si vede subito sull'aereo |
| R14 | Con il punteggio munizioni, bombe e razzi migliori, più benzina e altro | Ogni potenziamento cambia davvero i numeri della partita (prova con e senza) |
| R15 | Un insieme pilota-aereo in cui immedesimarsi: il proprio nome e le proprie cose scritte sull'aereo, e il casco | Scritte del giocatore visibili sulla fusoliera in hangar e in volo; casco a scelta |
| R16 | La personalizzazione si salva | Resta dopo il riavvio e si unisce fra dispositivo e account senza perdere acquisti |
| R17 | Gli aerei costano e si sbloccano solo in campagna; quelli sbloccati si usano nelle battaglie | Senza la missione di campagna l'aereo non si compra, nemmeno con i punti; le battaglie offrono solo aerei posseduti |

### 5.1 Regole (numeri di gioco in `godot/servizi/officina.json`, da tarare giocando)
- **Punti**: quelli della carriera. Spendibili = punti guadagnati − prezzi di ciò che si possiede. Il grado e la classifica non scendono quando si spende.
- **Aerei**: gratis F4F e A6M. Gli altri chiedono una condizione di campagna (una missione vinta o un'operazione finita) **e** il prezzo (da 1.500 a 14.000). Ciò che si era già guadagnato resta. In campagna si vola sempre l'aereo della missione.
- **Potenziamenti**, per ogni aereo posseduto, due livelli: armi (più danno e più incendi), bombe, razzi (i «missili» dell'epoca), serbatoio, motore, corazza.
- **Nastro delle munizioni** (gratis, chiesto il 16/12): di serie, tutti traccianti, senza traccianti, incendiarie. I colpi restano infiniti.
- **Pilota** (gratis, chiesto il 16/12): tu o uno di tre assi (tiratore, bombardiere, veterano), ognuno con un punto forte.
- **Benzina**: il serbatoio grande allunga il pieno (×1,25 e ×1,5; il consumo lo fa il rifornimento a terra) e rallenta le perdite dai buchi; mai nel duello.
- **Scritte**: il nome che si vuole sull'aereo (di serie il nominativo), nome dell'aereo verso il muso, dedica, numero, sei emblemi disegnati da noi, fascia di coda, casco di sei colori. Gli abbattimenti della carriera sono le bandierine.
- **Correttezza**: nella sfida del giorno valgono solo le scritte.
- **Fase di prova**: nell'officina c'è «Sblocca tutto (prova)», spento di partenza; ciò che si prende così sparisce quando si spegne.

## 6. Mitragliere, sganciatore e battaglie dei bombardieri — dopo, nessuno per ora
| Id | Richiesta | Criterio |
|---|---|---|
| R18 | Sui grandi aerei si cambia visuale e si fa il mitragliere | Un tasto passa di postazione; si mira e spara dalla torretta vera |
| R19 | Intanto l'aereo vola da solo, attorno alla missione | L'autopilota tiene rotta, formazione e passaggio sul bersaglio; si torna al comando quando si vuole |
| R20 | Da mitragliere o sganciatore si può finire la missione come bombardiere | Vista di puntamento e sgancio; missione vincibile senza mai pilotare |
| R21 | La campagna a un certo punto fa usare il bombardiere, e così lo si sblocca | Una missione di campagna lo presta e ne apre l'acquisto |
| R22 | Battaglie singole dedicate a certi aerei: per esempio i bombardieri in formazione con gregari, attaccati da molti caccia, e il giocatore alle mitragliatrici | Voce nelle Battaglie, con quel solo tipo di aereo, finibile da iPhone |

Base che c'è già: i mitraglieri sparano da soli (`Armi.Torretta`), le formazioni e l'autopilota esistono, `SbD`, `B-25`, `B-17`, `B-29`, `PB4Y`, `G3M`, `G4M`, `Ki-21` hanno il modello.

## 6 bis. Laboratorio degli scenari — thread «Creare il laboratorio degli scenari»
| Id | Richiesta | Criterio |
|---|---|---|
| R23 | Uno strumento semplice e grezzo, tipo SimCity, per decidere dove stanno flotte, aeroporti, navi, aerei e bombardieri: serve a chi sviluppa per creare gli scenari di campagne e quadri | Si schiera sulla mappa e il file che ne esce è quello che il gioco legge; ciò che è già stato fatto non cambia |
| R24 | In seconda battuta ci entra anche Davide e li può cambiare; lo vedono solo lui e noi. È principalmente un nostro strumento | Davide vi accede e salva le sue varianti; un giocatore qualsiasi no |

## 7. Ordine
1. Battaglia aperta, segni, suoni e officina, insieme.
2. Unione e prova completa.
3. Mitragliere e sganciatore, poi la battaglia dedicata e la missione di campagna che sblocca il bombardiere.

## 8. Verifica e definizione di fatto
iPhone 390x844 e 844x390 (tocco), iPad 820x1180 e 1180x820 (tocco), Mac: comandi, grafica, audio, prestazioni (almeno 30 immagini al secondo), nessun errore. «Fatto» = online, con prova automatica e foto guardate; «verificato su iPhone vero» solo quando lo dice Davide.

## Il messaggio originale
> allora nei quadri singoli la battaglia infinita chiamala battaglia aperta o trova un altro modo insomma, deve essere uno scenario sempre uguale poi magari lo cambieremo ogni anno ... magari fai midway e soprattutto la scena deve essere sensata nella misura che le flotte devono essere simili alla vera battaglia di midway quinid non attaccate una l'altra e poi deve essere tipo age of empires tu schieri gli oggetti e poi ognuno agisce a modo suo in base alla missione, quindi avremo aerei che attaccano le stazioni di terra, altri gli aeroporti, altri le navi, altri partono dalle navi, ogni tot escono i bombardieri ambo i lati, i torpedo mi piacciono, le luci da aeroporti e da navi ha senso solo al crepuscolo all'alba o la notte, le sirene le voglio sentire, voglio sentire il rombo dei motore del mio aereo voglio sentire di più gli spari, tutti gli spari devono assomigliarsi con piccole differenze. Devi prevedere che il giocatore in base al punteggio può personalizzare aereo tipo need for seepd il gioco questo aggiunge varietà all'esperienza, devi poi prevedere che in base al punteggio può cambiare munizione migliori bombe migliori e missili migliori più benzina etc, cambi di caso devi creare in sostanza un ecosistema del binomio aereo-pilota su cui il giocatore può immedesimarsi e personalizzarselo anche su cosa c'è scritto nella texture dell'aereo si mettere nome suo cose sue si salva la personalizzazione, gli aerei hanno costi e li sblocchi solo durante la campagna e quelli che sblocchi ovviamente te li puoi usare nelle battaglie singole aperte etc ... per gli aerei grandi devi prevedere che l'utente possa scegliere di cambiare visuale e diventare un mitragliere a quel punto l'aereo vola da solo in maniera "autonoma" intorno alla missione e tu devi permettere al giocatore mitragliere o sganciatore di bombe di assolvere la missione anche da bombardiere in questo modo nella campagna tu a un certo punto fai usare il bombardiere e lo sblocca il giocatore in questo modo ad esempio tu prevedi delle battaglie singole dedicate a certi tipi di aerei ad esempio una sui bombardieri che volano per fatti loro e a un certo punto nonostante loro abbiano dei gregari vengono attaccati da tanti nemici e il giocatore è chiamato a fare il mitragliere. Questo è il tipo di esperienza che voglio. Trasforma tutte queste istruzioni in un file md completo da prompt ai engineer ed eseguile ovviamente. Poi ti avevo detto di non generare dinamicità casuale artefatta tutto deve essere giocabile. Quando il giocatore traguarda si deve subito mettere il quadratino cerchietto rombo di colore blu rosso o arancione per permettergli di capire cosa sta vedendo a chi deve sparare

> (9:41) io credo che tu debba creare uno spazio per lo sviluppatore del gioco in cui lasci fare a me la strategia di dove mettere flotte aereoporti navi aerei bombardieri etc, una sorta di sim city ma molto semplice e grezzo tanto lo devo vedere solo io e te. Questo lo usi per creare gli scenari, quindi un laboratorio per le partite quindi tu lo usi con i tuoi campagne e quadri senza cambiare quello che hai già fatto finore ma poi anche io voglio accesso al simulatore in modo che posso personalizzare se voglio ... che ne pensi ?

> (9:42) no ma con il laboratori metti tu i vari oggetti poi in seconda battuta entro e li posso cambiare anche io ma principalmente deve essere un tuo strumento

Letture nostre, non commentate da lui: «cambi di caso» = cambi di casco; «missili» = razzi d'epoca; «traguarda» = lo inquadra o lo mira.
