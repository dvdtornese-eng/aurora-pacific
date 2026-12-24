# Direttiva del 23/12/2026: criteri e testo originale

Le richieste, con stato, chi le segue e come si provano, stanno in **[RICHIESTE-DAVIDE](RICHIESTE-DAVIDE.md)** (unico posto da aggiornare).
Qui resta solo ciò che il registro non ripete: i criteri di accettazione, le regole dell'officina e le sue parole.
Se i criteri e le sue parole non vanno d'accordo valgono le sue parole; una frase più recente vale più di una vecchia.

## Criteri di accettazione (R01-R24)
- **R01** Nessun testo del gioco dice «infinita», in tutte le lingue
- **R02** Stesso schieramento a ogni partita; lo scenario è un file di dati sostituibile
- **R03** Navi e portaerei dei due lati per numero e nome come nel giugno 1942 (fonte accanto, o `[DA VERIFICARE]`); le due flotte non si toccano e non stanno a tiro di cannone; si raggiungono in volo
- **R04** Ogni gruppo ha un compito leggibile nei dati: attacco a postazioni a terra, ad aeroporti, a navi; difesa; decollo dalle portaerei
- **R05** Ondate a intervalli regolari, con siluranti veri che sganciano; i caduti tornano solo da ponti e piste veri
- **R06** Prova: di giorno nessuna luce accesa
- **R07** Schieriamo noi (chi sviluppa), non il giocatore: «metti tu i vari oggetti» (9:42)
- **R08** Allarme udibile quando un attacco arriva su base o flotta, con distanza e direzione; finisce, non è un fischio fisso
- **R09** Misurato: il motore resta udibile sotto spari, scoppi, musica e radio
- **R10** Livello degli spari alzato e misurato, senza distorsione su iPhone
- **R11** Una sola famiglia di timbri; calibro e distanza cambiano poco altezza, corpo e coda
- **R12** Il segno compare entro 0,2 s su aerei, navi e bersagli a terra, in ogni modo di gioco; prova per ogni tipo di mezzo e per nostri e loro
- **R13** Officina nell'hangar 3D: si compra, si monta, si vede subito sull'aereo
- **R14** Ogni potenziamento cambia davvero i numeri della partita (prova con e senza)
- **R15** Scritte del giocatore visibili sulla fusoliera in hangar e in volo; casco a scelta
- **R16** Resta dopo il riavvio e si unisce fra dispositivo e account senza perdere acquisti
- **R17** Senza la missione di campagna l'aereo non si compra, nemmeno con i punti; le battaglie offrono solo aerei posseduti
- **R18** Un tasto passa di postazione; si mira e spara dalla torretta vera
- **R19** L'autopilota tiene rotta, formazione e passaggio sul bersaglio; si torna al comando quando si vuole
- **R20** Vista di puntamento e sgancio; missione vincibile senza mai pilotare
- **R21** Una missione di campagna lo presta e ne apre l'acquisto
- **R22** Voce nelle Battaglie, con quel solo tipo di aereo, finibile da iPhone
- **R23** Si schiera sulla mappa e il file che ne esce è quello che il gioco legge; ciò che è già stato fatto non cambia
- **R24** Davide vi accede e salva le sue varianti; un giocatore qualsiasi no

Segni (R12): il **rombo rosso** è l'avversario (il bersaglio della missione ha un secondo rombo attorno) e il **quadrato blu** l'amico; la barretta della salute ha lo stesso colore. Dal 24/12: mai giallo né verde.
Il caso serve solo a variare, sempre dal seme (`Caso`). «Verificato su iPhone vero» solo quando lo dice lui.

## Regole dell'officina (numeri di gioco in `godot/servizi/officina.json`, da tarare giocando)
- **Punti**: quelli della carriera. Spendibili = punti guadagnati − prezzi di ciò che si possiede. Il grado e la classifica non scendono quando si spende.
- **Aerei**: gratis F4F e A6M. Gli altri chiedono una condizione di campagna (una missione vinta o un'operazione finita) **e** il prezzo (da 1.500 a 14.000). Ciò che si era già guadagnato resta. In campagna si vola sempre l'aereo della missione.
- **Potenziamenti**, per ogni aereo posseduto, due livelli: armi (più danno e più incendi), bombe, razzi (i «missili» dell'epoca), serbatoio, motore, corazza.
- **Nastro delle munizioni** (gratis, chiesto il 16/12): di serie, tutti traccianti, senza traccianti, incendiarie. I colpi restano infiniti.
- **Pilota** (gratis, chiesto il 16/12): tu o uno di tre assi (tiratore, bombardiere, veterano), ognuno con un punto forte.
- **Benzina**: il serbatoio grande allunga il pieno (×1,25 e ×1,5; il consumo lo fa il rifornimento a terra) e rallenta le perdite dai buchi; mai nel duello.
- **Scritte**: il nome che si vuole sull'aereo (di serie il nominativo), nome dell'aereo verso il muso, dedica, numero, sei emblemi disegnati da noi, fascia di coda, casco di sei colori. Gli abbattimenti della carriera sono le bandierine.
- **Correttezza**: nella sfida del giorno valgono solo le scritte.
- **Fase di prova**: nell'officina c'è «Sblocca tutto (prova)», spento di partenza; ciò che si prende così sparisce quando si spegne.

## Il messaggio originale
> allora nei quadri singoli la battaglia infinita chiamala battaglia aperta o trova un altro modo insomma, deve essere uno scenario sempre uguale poi magari lo cambieremo ogni anno ... magari fai midway e soprattutto la scena deve essere sensata nella misura che le flotte devono essere simili alla vera battaglia di midway quinid non attaccate una l'altra e poi deve essere tipo age of empires tu schieri gli oggetti e poi ognuno agisce a modo suo in base alla missione, quindi avremo aerei che attaccano le stazioni di terra, altri gli aeroporti, altri le navi, altri partono dalle navi, ogni tot escono i bombardieri ambo i lati, i torpedo mi piacciono, le luci da aeroporti e da navi ha senso solo al crepuscolo all'alba o la notte, le sirene le voglio sentire, voglio sentire il rombo dei motore del mio aereo voglio sentire di più gli spari, tutti gli spari devono assomigliarsi con piccole differenze. Devi prevedere che il giocatore in base al punteggio può personalizzare aereo tipo need for seepd il gioco questo aggiunge varietà all'esperienza, devi poi prevedere che in base al punteggio può cambiare munizione migliori bombe migliori e missili migliori più benzina etc, cambi di caso devi creare in sostanza un ecosistema del binomio aereo-pilota su cui il giocatore può immedesimarsi e personalizzarselo anche su cosa c'è scritto nella texture dell'aereo si mettere nome suo cose sue si salva la personalizzazione, gli aerei hanno costi e li sblocchi solo durante la campagna e quelli che sblocchi ovviamente te li puoi usare nelle battaglie singole aperte etc ... per gli aerei grandi devi prevedere che l'utente possa scegliere di cambiare visuale e diventare un mitragliere a quel punto l'aereo vola da solo in maniera "autonoma" intorno alla missione e tu devi permettere al giocatore mitragliere o sganciatore di bombe di assolvere la missione anche da bombardiere in questo modo nella campagna tu a un certo punto fai usare il bombardiere e lo sblocca il giocatore in questo modo ad esempio tu prevedi delle battaglie singole dedicate a certi tipi di aerei ad esempio una sui bombardieri che volano per fatti loro e a un certo punto nonostante loro abbiano dei gregari vengono attaccati da tanti nemici e il giocatore è chiamato a fare il mitragliere. Questo è il tipo di esperienza che voglio. Trasforma tutte queste istruzioni in un file md completo da prompt ai engineer ed eseguile ovviamente. Poi ti avevo detto di non generare dinamicità casuale artefatta tutto deve essere giocabile. Quando il giocatore traguarda si deve subito mettere il quadratino cerchietto rombo di colore blu rosso o arancione per permettergli di capire cosa sta vedendo a chi deve sparare

> (9:41) io credo che tu debba creare uno spazio per lo sviluppatore del gioco in cui lasci fare a me la strategia di dove mettere flotte aereoporti navi aerei bombardieri etc, una sorta di sim city ma molto semplice e grezzo tanto lo devo vedere solo io e te. Questo lo usi per creare gli scenari, quindi un laboratorio per le partite quindi tu lo usi con i tuoi campagne e quadri senza cambiare quello che hai già fatto finore ma poi anche io voglio accesso al simulatore in modo che posso personalizzare se voglio ... che ne pensi ?

> (9:42) no ma con il laboratori metti tu i vari oggetti poi in seconda battuta entro e li posso cambiare anche io ma principalmente deve essere un tuo strumento

Letture nostre, non commentate da lui: «cambi di caso» = cambi di casco; «missili» = razzi d'epoca; «traguarda» = lo inquadra o lo mira.
