# Indice di strumenti/ (generato dalle prime righe di ogni script)

Famiglie: `prova-*` (Node = veloci, `-browser` = servono `npm run build` e Playwright), `foto-*` (foto per Davide), `controlla-*` (nella build), `prepara-*`/`tara-*`/altri (catena modelli, tarature: da usare a mano). Se uno script non ti serve, non aprirlo.


## prova (84)

- `prova-affondamento-browser.mjs` — Prova nel browser dell'affondamento (16/12): si affonda una nave a forza e si fotografano i secondi dopo.
- `prova-aggancio.mjs` — Prova dell'aggancio del tempo al battito dello schermo (src/aggancio.js), senza browser:
- `prova-arma-browser.mjs` — Prova nel browser della camera dell'arma (18/12, regole 135): si sgancia una bomba su una nave e la camera segue l'ordigno fino all'impatto («BOMBS AWAY»), poi torna all'aereo.
- `prova-armi.mjs` — Prova da riga di comando delle armi d'attacco (fase D1, W7, regole 31): bombe, grappolo, razzi, scoppi su navi
- `prova-attacco-browser.mjs` — Prova nel browser di un attacco vero (D1, regole 31): si sgancia una bomba su un trasporto del convoglio, foto
- `prova-atterraggio-browser.mjs` — Prova nel browser del carrello, dell'atterraggio, del riarmo e del decollo (B1 del piano master, regole 27).
- `prova-atterraggio.mjs` — Prova del carrello e dell'atterraggio (B1 del piano master, regole 27), senza browser:
- `prova-audio`
- `prova-audio-musica-browser.mjs` — Prova nel browser della MUSICA (16/12): strati dell'asso e del boss, silenzio della kill cam, menu dalla parte
- `prova-audio-tempesta-browser.mjs` — Prova nel browser della tempesta sonora (16/12): il gioco vero con ?meteo=temporale, e l'audio reale della pag
- `prova-audio.mjs` — Prova d'ascolto dell'audio del volo, prima e dopo (15/12). Suona «fuori linea» in Chromium 74 secondi di volo 
- `prova-campagna-browser.mjs` — Prova nel browser della campagna a 100 missioni (D3): la mappa a tappe e il briefing di una missione d'attacco
- `prova-carico-browser.mjs` — Prova nel browser del carico appeso (16/12): bombe, grappoli e razzi sotto le ali dei 4 aerei del giocatore, e
- `prova-carriera.mjs` — Prova della carriera del pilota (16/12): gradi Navy, medaglie, statistiche, sfide, sblocchi e salvataggio comp
- `prova-cervello.mjs` — Il cervello degli aerei del computer (18/12, regole 121, nella build): decisioni di carrello/flap/manetta, piste con finale e salita libere dal terreno, decollo da ogni pista di ogni scenario, atterraggio di aerei danneggiati, nessun carrello giù in volo in battaglia, determinismo, modelli in volo con le scatole del carrello.
- `prova-cielo-browser.mjs` — Prova nel browser dei cieli (18/12, ME-2): arcobaleno fuori asse, raggi di lato, cabina sotto la pioggia (rivoli), fulmine che accende le nuvole, ombre dei cumuli (controlla che la mappa d'ombra arrivi al suolo), scia alta; telefono e PC. Foto in $FOTO (di base /tmp/cielo).
- `prova-cine-lancio.mjs` — Riprese dal ponte della portaerei (cine-lancio.js), senza browser, con una cinepresa finta: parte all'ultimo richiamo della catapulta e al cavo, sta vicino all'aereo e lo guarda, dura 3 s / 2,6 s e spegne la cinepresa; non parte con l'opzione spenta, il «movimento ridotto», un'altra cinepresa o sul ponte giapponese (lancio). Nella build.
- `prova-cinegiornale-browser.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
- `prova-cinema-browser.mjs` — Prova nel browser del cinema del replay (16/12): le inquadrature cambiano da sole. Foto in $FOTO (di base /tmp
- `prova-clip-browser.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
- `prova-colpo.mjs` — Prova del colpo delle mitragliatrici (6/12): una raffica di 12 colpi al secondo col colpo di prima (due soffi 
- `prova-comandi-armi.mjs` — Prova nel browser dei comandi delle armi d'attacco (D1, regole 31): tasti 1/2/3, pulsanti a schermo, radio, ca
- `prova-comandi-browser.mjs` — Prova dei comandi a schermo (16/12): mancini, grandezza, inclinazione, mappa del gamepad, niente pulsanti sovr
- `prova-consigli.mjs` — Prova (senza browser) dei consigli a schermo (src/consigli.js): il primo volo e le occasioni di bombe, razzi e
- `prova-danni-browser.mjs` — Prova nel browser dei danni dell'aereo del giocatore (16/12): fori, fumo, olio sul vetro, tosse del motore.
- `prova-danni-terra-browser.mjs` — Prova nel browser dei danni sui bersagli a terra (16/12): in una missione d'attacco vera (op6final), cinepresa
- `prova-danni.mjs` — Prova dei danni all'ala del giocatore (16/12): `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-dan
- `prova-fazioni-browser.mjs` — Prova nel browser delle fazioni (16/12): con l'aereo scelto i gregari hanno lo stesso tipo e i nemici sono del
- `prova-filmati-browser.mjs` — prova dei filmati d'operazione: foto a istanti fissi (tempo fermato con __filmati.fino)
- `prova-finale-browser.mjs` — Prova nel browser di un finale (D3): il giocatore automatico gioca SINK THE CARRIER dall'inizio alla fine.
- `prova-finale-campagna-browser.mjs` — prova dei filmati d'operazione: foto a istanti fissi (tempo fermato con __filmati.fino)
- `prova-flotta-browser.mjs` — Prova nel browser della difesa della flotta (regole 41): aerosiluranti e bombardieri sulla portaerei amica, fo
- `prova-flotta-intercetta.mjs` — Prova della difesa della flotta con un pilota automatico che abbatte un attaccante ogni N passi (di base 240):
- `prova-flotta.mjs` — Prova da riga di comando della difesa della flotta (regole 42): aerosiluranti B5N, G3M in formazione sulla por
- `prova-foto-browser.mjs` — Prova nel browser della MODALITÀ FOTO (18/12): mouse e tocco veri su iPhone, iPad e Mac (trascina, rotella/pizzico, TAKE PHOTO, anteprima, SAVE scarica o condivide, FOCUS BLUR: lo sfondo si ammorbidisce e l'aereo no, misurato sulla foto vera). `LINGUA=de` per un'altra lingua. Foto in $FOTO.
- `prova-foto.mjs` — Controllo della modalità foto in Node con un DOM finto (18/12): la pressione del mouse non arriva al gioco, scatto → anteprima → SAVE (scarica/condivide, un foglio solo, ripiego), foto che non si crea, tetto di pixel, tasti, lingue. Nella build via prova-regressioni (blocco 32).
- `prova-foto-fuoco.mjs` — Controllo della profondità di campo (FOCUS BLUR) in Node (18/12): lettura della profondità (stessa formula di three), quanto sfocare, sfondo morbido / aereo intatto / niente alone, catturaProfondita con una scheda finta che lascia tutto com'era. Nella build via prova-regressioni (blocco 32).
- `prova-fx.mjs` — Aurora Pacific — prova di Effekseer nel gioco (grafica/fx/, 12/12, piano grande W4a).
- `prova-gancio-browser.mjs` — Prova nel browser (18/12, collaudo): il gancio d'arresto col carrello fuori deve stare attaccato alla coda (≤ 0,3 m dalla carlinga) in tutti gli aerei; oggi TBF e SBD lo hanno staccato (0,9 m). Lenta, a mano.
- `prova-gregari-browser.mjs` — Prova nel browser dei gregari (B2 del piano master, regole 28): il pulsante degli ordini, la radio e le foto.
- `prova-gregari.mjs` — Prova dei gregari (B2, regole 28), senza browser: `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-
- `prova-hangar-browser.mjs` — Prova nel browser dell'hangar (regole 35): il foglio LOADOUT (armi, nastro, pilota) dall'hangar e dal briefing
- `prova-hangar3d-browser.mjs` — Prova nel browser dell'HANGAR 3D (18/12): scena 3D accesa con l'edificio Meshy e l'aereo, quadro non nero, FLY in vista, nel Dogfight nessun tasto del carico, vernice, cambio d'aereo, volo dopo.
- `prova-hangar.mjs` — Prova dell'hangar (regole 35), senza browser:
- `prova-inquadrature.mjs` — Aurora Pacific — il controllo delle inquadrature del trailer d'apertura (10/12, giro 5). Davide (analisi del t
- `prova-inquadrature-trailer.mjs` — Vulcano — trailer: mani e dita dei piloti ferme (creaPilota con scheletro finto, controprova senza `fermo`) e spari (colpi per inquadratura, mira allo Zero, colpi a segno sul suo corpo, «cannoni» fuori dalla cabina, Zero nel quadro su 5 schermi, bossoli e traccianti nel disegno) (18/12, blocco 30 di prova-regressioni). `node strumenti/prova-inquadrature-trailer.mjs --verbose`. Foto del trailer: `foto-trailer-browser.mjs` (`LAMPO=1` forza il lampo di bocca, che dura 70 ms e al passo di 1/12 s non si vedrebbe)
- `prova-inquadratura.mjs` — (18/12, nella build) l'inquadratura da DIETRO tiene INTERO l'aereo del giocatore nel rettangolo sicuro dello schermo (src/inquadratura.js): 15 aerei coi vertici veri dei loro .glb × 8 schermi di lato × velocità, arena e volo libero; i caccia non si muovono (k = 1 a velocità di crociera sugli schermi principali), la camera non va oltre 50 m, niente salti; mutazione: senza la regola B-25, G4M e C-47 escono. Senza browser. Il controllo sul browser è in prova-dispositivi-browser.mjs (`PROVA_AEREO=c47`).
- `prova-fx-aria.mjs` — Vulcano — fumo, aria e acqua alzata: l'effetti.js vero in Node (vento sulle colonne, incendi al più 10, depositi, punti caldi dell'aria che trema, condensa alta, colonna d'acqua del siluro) e i legami in scena.js, schermo.js, nemici3d.js; blocco 46 di prova-regressioni
- `prova-insegui.mjs` — Aurora Pacific — prova della camera che insegue (10/12, src/insegui.js). Senza browser: un punto che va dritto
- `prova-killcam-browser.mjs` — Prova nel browser della kill cam (16/12): abbattimento finto di uno Zero, foto della ripresa, tempo rallentato
- `prova-lati-carriera.mjs` — Prova delle due carriere (americana e giapponese) sullo stesso profilo (regole 78): salvataggi vecchi, cambio 
- `prova-lato-browser.mjs` — Prova nel browser dalla parte del giocatore (regole 51): chi pilota A6M o Japanese Fighter ha gregari giappone
- `prova-lingua-layout.mjs` — Prova dei testi a schermo in TUTTE le lingue (18/12), su iPhone, iPad e Mac: menu, HUD in volo, pausa, epilogo, debriefing; righe fuori schermo, tagliate o sovrapposte; l'inglese è il riferimento. Servono la build in dist/ e Playwright (`LINGUE=it,de FORMATI=iphone VOLO=0 FOTO=/tmp/ll`).
- `lingua-misura.mjs` — Misura delle righe di testo nel browser (18/12), usata da prova-lingua-layout: FUORI / TAGLIATO / SOVRAPPOSTO, elenco delle pagine del menu, HUD accesa a forza.
- `prova-lingua-browser.mjs` — Prova della lingua italiana (16/12): apre le schermate del gioco con ?lingua=it nei tre formati, elenca le fra
- `prova-luce-aria-browser.mjs` — Prova nel browser dei luce nell'aria (16/12): nebbia bassa, arcobaleno, raggi di sole. Foto in $FOTO (di base 
- `prova-meccanici.mjs` — Prova da riga di comando dei meccanici di terra (16/12): stanno attorno agli aerei, corrono al riparo quando i
- `prova-menu-fazione-browser.mjs` — Prova nel browser delle fazioni (16/12): con l'aereo scelto i gregari hanno lo stesso tipo e i nemici sono del
- `prova-meteo-browser.mjs` — Prova nel browser del meteo e delle notti (16/12): alba, tramonto, notte con luna, stelle e fari, foschia, pio
- `prova-mezzi-browser.mjs` — Prova nel browser di un finale (D3): il giocatore automatico gioca SINK THE CARRIER dall'inizio alla fine.
- `prova-momenti-browser.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
- `prova-motore-browser.mjs` — Prova nel browser dei guasti del motore (16/12): fumo bianco (glicole) e nero (olio) da dietro. Foto in $FOTO.
- `prova-nastri`
- `prova-nastri.mjs` — Aurora Pacific — prova delle scie continue (grafica/nastri.js, 16/12): foto e brevi sequenze delle stesse scen
- `prova-navi-browser.mjs` — Prova nel browser delle manovre delle navi (regole 43): scia a nastro, zig-zag con una bomba in arrivo, colonn
- `prova-navi-manovre.mjs` — Prova da riga di comando delle manovre delle navi (regole 43): zig-zag evasivo con una bomba in arrivo, ritorn
- `prova-nuovo-pilota-browser.mjs` — Prova nel browser del «NEW PILOT» (N1, 15/12): `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-nuo
- `prova-nuovo-pilota.mjs` — Prova del «NEW PILOT» (N1, 15/12), senza browser: `node app-sorgenti/aurora-squadron/pacifico/strumenti/prova-
- `prova-obiettivi-lato.mjs` — Prova degli obiettivi propri del lato giapponese (regole 95): Henderson Field (4 aerei parcheggiati + 4 cannon
- `prova-occlusione.mjs` — prova di grafica/occlusione.js: node strumenti/prova-occlusione.mjs
- `prova-picchiata.mjs` — Prova della difesa della flotta giapponese (regole 71): con l'A6M ai siluranti americani si aggiungono gli SBD
- `prova-portaerei-affonda-browser.mjs` — Prova nel browser della PORTAEREI NEMICA colpita e affondata (16/12): incendi sul ponte, aerei che scivolano, 
- `prova-portaerei-browser.mjs` — Prova nel browser della portaerei (regole 36): avvicinamento al ponte, palla e segnalatore, tocco e cavo, riar
- `prova-portaerei.mjs` — Prova della portaerei americana (regole 36), senza browser:
- `prova-primi-minuti-browser.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
- `prova-radio-voce-browser.mjs` — prova dei filmati d'operazione: foto a istanti fissi (tempo fermato con __filmati.fino)
- `prova-regressioni.mjs` — Prove di regressione del 17/12 (Node, senza browser, pochi secondi): ognuna blocca un difetto già successo onl
- `prova-replay-browser.mjs` — Prova nel browser della kill cam sulle navi, replay e WATCH REPLAY (16/12): abbattimento finto di uno Zero, fo
- `prova-rottami.mjs` — Aurora Pacific — prova dei rottami con la fisica di Jolt (grafica/rottami.js, 10/12).
- `prova-sbarco-browser.mjs` — Prova nel browser dei sommergibili (16/12, regole 66): in superficie, immersione, periscopio, bombe, affondame
- `prova-sbarco.mjs` — Prova da riga di comando dello sbarco anfibio (regole 67+): mezzi, batterie, navi che bombardano, esito con e 
- `prova-scala.mjs` — Prova della scala della risoluzione (src/scala.js), senza browser: `node app-sorgenti/aurora-squadron/pacifico
- `controlla-segni-scuola.mjs` — (nella build, 18/12) frecce e anelli della scuola stanno DAVANTI all'aereo: più lontani dalla camera dell'aereo (≥ 40 m), dentro lo schermo, sopra l'aereo da dietro, stencil dell'aereo rispettato; mutazioni provate. Senza browser.
- `prova-scuola-segni-browser.mjs` — (18/12) gli stessi segni nel browser vero, su iPhone/iPad/Mac e in ogni visuale: misura (`info().segniScuola`) e foto in $FOTO. `PROVA_SOLO_FOTO=1` per confrontare una build vecchia.
- `prova-scuola-browser.mjs` — Prova nel browser della scuola di volo (C, W11): `node strumenti/prova-scuola-browser.mjs [nome W H tocco]`
- `prova-scuola.mjs` — Prova della scuola di volo (fase C, W11, regole 29), senza browser:
- `prova-sgancio-browser.mjs` — Prova nel browser dello sgancio (18/12, AR-2): bomba, siluro e razzi partono dal pilone; ESTERNA=1 mette la camera fuori. Foto in $FOTO.
- `prova-sgancio.mjs` — Prova da riga di comando dello sgancio dal pilone (18/12, AR-2): bomba, siluro e razzo partono dal loro pezzo appeso e si ricongiungono alla sim in 2,5 s; vampata del razzo. Nella build.
- `prova-volto.mjs` — Prova da riga di comando del volto vivo del pilota (18/12, PI): palpebre che battono, bocca aperta solo quando parla alla radio, battito per seme, pezzi fissi condivisi; con three.js senza schermo, nella build.
- `prova-tempesta.mjs` — Prova da riga di comando dei temporali nella simulazione (18/12, ME-1, regole 136): tre celle per missione da tempesta, raffica deterministica, aereo portato dentro la cella, nessuna cella nelle altre missioni; nella build.
- `prova-luce-aria.mjs` — Prova da riga di comando della luce nell'aria (18/12, ME-2, nella build): tre disegni spenti nei cieli normali, nebbia bassa all'alba e mai sotto la pioggia, arcobaleno dopo la pioggia con i due archi, raggi con le nuvole rotte, misure del 17/12 (densità 0,6, sparisce da 900 m), ombra dei cumuli agganciata al Lambert di three e alla stessa quota del mare.
- `prova-onda.mjs` — Prova da riga di comando delle onde vere del mare (18/12, MA, nella build): la maglia ad anelli vera (`creaMare`: circa 10.000 triangoli, anelli ogni 28 m fino a 700 m, fino a 30 km), la formula di `onda.js` uguale a quella del vertex shader, onde da 0,35 m (calmo) a 2,75 m (temporale), piatte oltre 1 km, stessa altezza a parità di tempo, e lo scafo lungo che segue l'acqua (`ondaScafo`: retta su 5 punti, affondo di 0,6 m col temporale; la carena scoperta oltre mezzo metro dal 34% al 15% sulla portaerei).
- `prova-tempesta-browser.mjs` — Foto dei temporali nel browser (18/12, ME-1): tende di pioggia, mare mosso, turbolenza dentro la cella, telefono e PC; POS=x,z per le foto «prima» (gioco senza celle).
- `prova-siluro.mjs` — Prova da riga di comando del siluro Mk 13 del TBF (18/12, regole 135): carico solo TBF, lancio basso e lento corre, alto o veloce si rompe, colpo sulla fiancata, navi che pettinano la scia, impronta. Nella build.
- `prova-soccorso-browser.mjs` — Prova nel browser del lancio e del soccorso (16/12): il pilota si lancia sul mare, si fotografano il pilota ve
- `prova-sommergibili-browser.mjs` — Prova nel browser dei sommergibili (16/12, regole 66): in superficie, immersione, periscopio, bombe, affondame
- `prova-sopravvivenza-browser.mjs` — Prova nel browser della SOPRAVVIVENZA (regole 43): menu, HUD, fine, debriefing e libretto, foto nei formati.
- `prova-sopravvivenza.mjs` — Prova da riga di comando della SOPRAVVIVENZA (regole 43): ondate senza fine, riarmo tra le ondate, vite, punte
- `prova-spari.mjs` — Aurora Pacific — foto dei colpi del giocatore (traccianti e lampi alle canne), 15/12.
- `prova-strumenti-browser.mjs` — Prova nel browser degli strumenti che impazziscono con i danni (16/12): ritagli dei quadranti a salute 100, 40
- `prova-tempesta-browser.mjs` — Prova nel browser dei temporali (16/12, regole 62): tende di pioggia, mare mosso, celle con turbolenza. Foto i
- `prova-traiettorie.mjs` — Aurora Pacific — foto delle linee di traiettoria dell'HUD (nemico puntato, colpi, frecce di virata), 15/12.
- `prova-turbolenza.mjs` — Prova della turbolenza (16/12, regole 62): un pilota automatico vola ironwall (temporale) con e senza le celle
- `prova-sw-vecchio-browser.mjs` — Prova nel browser: chi ha il vecchio service worker del 16/12 con modelli compressi in memoria deve rivedere i modelli di Meshy (18/12).

## foto (25)

- `foto-abilita-browser.mjs` — Foto nel browser dei colori dei piloti nemici (16/12): novellino (verde pallido), normale e veterano (rosso sc
- `foto-aerei-pagina.js` — La parte di strumenti/foto-aerei.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco).
- `foto-aerei.mjs` — Aurora Pacific — le foto e i dati degli aerei pilotabili (12/12, piano del grande aggiornamento, W1).
- `foto-alberi.mjs` — Aurora Squadron: Pacific 1942 — le foto degli alberi (15/12, nato per la prova di pacifico/ALBERI.md §5).
- `foto-asso-browser.mjs` — Foto nel browser di un asso di metà campagna (16/12): livrea propria e annuncio alla radio (missione op5m9, AC
- `foto-bacheca.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-basi-browser.mjs` — Foto delle isole e delle basi (16/12): prima/dopo. Dopo la build di Vite: FOTO=/tmp/basi node strumenti/foto-b
- `foto-bombardieri-browser.mjs` — Foto nel browser della difesa dei bombardieri (16/12): la formazione di G3M che si stringe e il bombardiere co
- `foto-carichi-pagina.js` — La parte di strumenti/foto-carichi.mjs che gira nella pagina: misura le ali di ogni aereo del giocatore a fett
- `foto-carichi.mjs` — Foto ravvicinate del carico appeso sotto le ali di ogni aereo del giocatore e misura delle ali a fette (16/12)
- `foto-carriera.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-cervello-browser.mjs` — Foto nel gioco vero di un nemico che DECOLLA (cervello degli aerei, regole 121): corsa col carrello giù, stacco, salita, carrello su; controlla che il carrello si alzi prima dei 150 m. `MODELLO=0..12`, serve la build.
- `foto-cortina-browser.mjs` — Foto nel browser della cortina di fumo dei cacciatorpediniere nemici (16/12, regole 92), 844x390, cielo sereno
- `foto-freccia-giap.mjs` — (regole 79) foto della freccia del bersaglio dal lato giapponese: il nome vero del tipo nemico (CORSAIR, MUSTA
- `foto-fronte-giap.mjs` — (regole 76) la carta del fronte dalla parte giapponese: AEREO=a6m FOTO=/tmp/fronte-giap SOLO=orizzontale; ROTT
- `foto-fronte.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-fronte2.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-giubbotto.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-hud.mjs` — Foto dell'HUD in volo di Pacific (16/12): missione, radio, bersagli nei tre formati (stesso sito finto di foto
- `foto-interfaccia.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-schermate.mjs` — Foto di caricamento, pausa e Survival di Pacific (16/12) nei tre formati (stesso sito finto di foto-interfacci
- `foto-siluro-browser.mjs` — Foto nel browser della corsa del siluro Mk 13 del TBF (18/12, regole 135), 844x390, cielo sereno: pulsante TORP verde, corsa, colpo sulla fiancata.
- `foto-squadriglia.mjs` — Foto dell'interfaccia di Pacific (16/12): menu, hangar, loadout, mappa della campagna, briefing, debriefing, f
- `foto-teatri-browser.mjs` — Foto dei teatri (16/12): giungla vulcanica (teatro 1) e atollo di corallo (teatro 2). Dopo la build di Vite: F
- `foto-terra-browser.mjs` — Foto delle esplosioni a terra (bomba, edificio, deposito) a tempi fissi (orologio finto) da 150 e 500 m, GPU d
- `foto-vetrina.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
- `foto-volo-carrello-pagina.js` — La parte di strumenti/foto-volo-carrello.mjs che gira nella pagina (servita da Vite coi moduli veri del gioco).
- `foto-volo-carrello.mjs` — Foto degli aerei IN VOLO come nemici e gregari (18/12): ogni modello senza carrello (`perVolo`), di fianco, di fronte e da sotto; `PRIMA=1` il modello intero, `GIU=1` la copia col carrello giù (decollo e atterraggio dei nemici).

## prepara (10)

- `prepara-alberi-pagina.js` — Aurora Squadron: Pacific 1942 — la parte di strumenti/prepara-alberi.mjs che gira nel browser (Chromium senza 
- `prepara-alberi.mjs` — Aurora Squadron: Pacific 1942 — le piante a ciuffi (pacifico/ALBERI.md). Nato il 15/12 per la prova (§5): due 
- `prepara-caccia.mjs` — Aurora Squadron: Pacific 1942 — prepara un caccia PILOTABILE (Corsair, P-38, P-47) dal file originale di Meshy
- `prepara-carrello.mjs` — Aurora Squadron: Pacific 1942 — il carrello che esce e rientra (N2). Dal carrello tolto al modello di Meshy
- `prepara-eroe.mjs` — Aurora Squadron: Pacific 1942 — l'ultimo passo della portaerei del trailer (grafica/portaerei-eroe.js): dal fi
- `prepara-nuvole.mjs` — Aurora Squadron: Pacific 1942 — prepara le nuvole di Davide (modelli Meshy) per il gioco (6/12, rifatte il 7/1
- `prepara-p51.mjs` — Aurora Squadron: Pacific 1942 — prepara l'aereo del GIOCATORE dal P-51D «Lil Abner» fatto da Davide con Meshy
- `prepara-piante.mjs` — Aurora Squadron: Pacific 1942 — prepara le piante e le rocce di Davide (modelli Meshy) per il gioco (6/12).
- `prepara-pilota-rig.py` — Aurora Squadron: Pacific 1942 — prepara i PILOTI VIVI (13/12, piano W5a) dai file di Meshy con lo scheletro.
- `prepara-portaerei.py` — Aurora Squadron: Pacific 1942 — la PORTAEREI giapponese (13/12, piano W5b, decisione D2: Meshy + rifinitura in

## altri (6)

- `cabine`
- `cadenza.mjs` — Aurora Pacific — prova della cadenza (7/12). Davide: «la visuale che insegue l'aereo scattava in ogni condizio
- `duello.mjs` — Misura del pilota automatico nel combattimento aereo: `node duello.mjs MISSIONE [abilita=bravo] [voli=4] [seco
- `effekseer`
- `isole.mjs` — Aurora Squadron: Pacific 1942 — le «isole» di una maglia: i gruppi di triangoli attaccati fra loro. Un modello
- `scatti.mjs` — Aurora Pacific — misura degli scatti (7/12). Davide: «la visuale che insegue l'aereo scattava in ogni condizio

## controlla (6)

- `controlla-aerei.mjs` — Aurora Squadron: Pacific 1942 — controlla il registro degli aerei del giocatore (src/aerei/, 12/12 W1) prima d
- `controlla-buchi.mjs` — Controllo di build: niente buchi negli elenchi.
- `controlla-claude-md.mjs` — Controllo di build: i CLAUDE.md, gli agenti e REGOLE-AGENTI.md pesano al massimo 4096 byte (18/12); sopra il tetto la build si ferma.
- `controlla-conflitti.mjs` — Controllo di build e di push: niente segni di conflitto lasciati nei file e niente numeri doppi nel registro d
- `controlla-licenze.mjs` — Controllo di build: niente file che non si possono ripubblicare (Pixabay, M71) e fonti libere per suoni e musica di volo.
- `controlla-lingua.mjs` — Controllo delle lingue (16/12, nella build dal 18/12): FERMA la build se una lingua ha frasi senza traduzione o chiavi che mancano, se la lingua non è collegata al gioco, se il font giapponese non ha un carattere dei dizionari ja o se le etichette della mappa non vanno a capo.
- `controlla-glb-dist.mjs` — Aurora Squadron: Pacific 1942 — controlla i modelli CHE ARRIVANO ONLINE (dist/), dopo vite build: identici al sorgente, senza decoder mancanti, solo lo «spegnitore» come sw.js (18/12).
- `controlla-origine-modelli.mjs` — Aurora Squadron: Pacific 1942 — fissa DA DOVE viene ogni .glb (Meshy di Davide, terzi, misto, nostro) con impronta sha256 in `origine-modelli.json`: un modello cambiato o costruito a codice al posto di uno di Meshy ferma la build (18/12).
- `controlla-modelli.mjs` — Aurora Squadron: Pacific 1942 — controlla i modelli veri (src/modelli, elencati in FLOTTA di grafica/flotta.js
- `controlla-visuali.mjs` — Aurora Squadron: Pacific 1942 — controlla le visuali degli aerei del giocatore (18/12, nella build): cabina propria per aereo (non una copia) e vano dei piedi in vista, camere dorso/ala/muso/coda fuori dal corpo (raggi sul .glb)

## crea (4)

- `crea-font-giapponese.mjs` — Il font giapponese (16/12): Noto Sans JP (licenza OFL), ridotto ai soli caratteri che servono al gioco in giap
- `crea-icone.mjs` — Le icone dei pulsanti del menu (4/12): disegnate qui come SVG a un solo colore e scritte in src/menu/icone.css
- `crea-lamiera.mjs` — Le due trame del menu (4/12): lamiera.webp (grana di metallo con graffi, in grigio: sta sopra un colore con
- `crea-sagome.mjs` — Le sagome dall'alto degli aerei pilotabili (12/12, piano del grande aggiornamento, W2): servono alla fila

## carrello (5)

- `carrello-controllo.mjs` — Aurora Pacific — controllo dei carrelli (18/12, regole 118): tre gambe vere (due principali sotto le ali + ruotino in coda, muso sul P-38), simmetria, assetto a tre punti e perno di rullaggio = modelli. Gira nella build (prova-regressioni, blocco 30); `--misura` stampa i numeri da scrivere.
- `carrello-foto.mjs` — Aurora Pacific — foto e misure del carrello di ogni aereo con le gambe giù, nell'assetto di riposo a terra (18/12): fianco, davanti, sotto, dietro, ruota e ruotino da vicino; dice di quanto ogni ruota sta sopra il piano.
- `carrello-jfight-a-codice.mjs` — Aurora Pacific — il carrello del JAPANESE FIGHTER costruito a codice (16/12). Il modello di Meshy vola già col
- `carrello-sbd-a-codice.mjs` — Aurora Pacific — il carrello del SBD DAUNTLESS costruito a codice (16/12). Il modello di Meshy vola già col ca
- `carrello-tolto.mjs` — Aurora Squadron: Pacific 1942 — tiene da parte i triangoli che prepara-caccia.mjs e prepara-p51.mjs tolgono co

## cuoci (3)

- `cuoci-dettagli.mjs` — Aurora Squadron: Pacific 1942 — cuoce sul modello leggero del gioco i dettagli del modello pesante da cui vien
- `cuoci-fiamme.mjs` — Le texture a fotogrammi del fuoco e del fumo (5/12, giro «Effekseer»): src/grafica/fiamme.webp, usata da
- `cuoci-rilievi.mjs` — Aurora Squadron: Pacific 1942 — «cuoce» i rilievi veri (isole e vulcano) in mappe regolari, come fanno gli stu

## registra (3)

- `registra-appontaggio-trailer.mjs` — Registra un appontaggio sulla portaerei americana giocato da un pilota automatico, a partire dal volo libero (
- `registra-scene-trailer.mjs` — Registra una scena del trailer di gameplay (v2): un volo di MISSIONE giocato da un pilota automatico, con i «m
- `registra-voli-trailer.mjs` — Registra voli di dogfight giocati dal pilota automatico (pilota-auto.mjs), con i «momenti» annotati come fa il

## tara (3)

- `tara-campagna.mjs` — Taratura di tutta la campagna col pilota automatico (pilota-auto.mjs con { terreno, terra }), lato americano.
- `tara-sbarco.mjs` — Taratura dello sbarco (BEACHHEAD) col pilota automatico (non fa parte del gioco): pilota-auto.mjs con le opzio
- `tara-sopravvivenza.mjs` — Taratura della SOPRAVVIVENZA con un pilota automatico (pilota-auto.mjs): quante ondate arriva a vincere ogni a

## togli (3)

- `togli-isole.mjs` — Aurora Squadron: Pacific 1942 — elenca i pezzi staccati di un modello (le «isole»: strumenti/isole.mjs) e, se 
- `togli-moncone.mjs` — Aurora Squadron: Pacific 1942 — toglie da un'ala quello che resta di una gamba del carrello e rifà la pelle de
- `togli-pilota-dipinto.mjs` — Aurora Squadron: Pacific 1942 — toglie da un modello del giocatore il pilota che Meshy ha lasciato nel guscio 

## ab (2)

- `ab-build.mjs` — Aurora Pacific — confronto A/B fra due compilazioni (A = com'era, B = la novità), quando la novità è dentro un
- `ab-grafica.mjs` — Aurora Pacific — confronto A/B nella stessa pagina: stessa scena, stesso fotogramma, una cosa sola cambiata.

## alleggerisci (2)

- `alleggerisci-isola.mjs` — Aurora Squadron: Pacific 1942 — alleggerisce il modello 3D di un'isola (rilievo vero scaricato da Sketchfab) p
- `alleggerisci-modello.mjs` — Aurora Squadron: Pacific 1942 — alleggerisce un modello scaricato da Sketchfab per il telefono e scrive un GLB

## filma (2)

- `filma-scena.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).
- `filma-trailer.mjs` — Prova nel browser del montaggio «momenti migliori» (16/12). Foto in $FOTO (di base /tmp/momenti).

## plugin (2)

- `plugin-meshopt.mjs` — Plugin di Vite: comprime con meshopt la geometria dei modelli .glb che finiscono in dist/ (16/12, caricamento 
- `plugin-sw.mjs` — Plugin di Vite: scrive sw.js accanto a index.html (16/12, caricamento più veloce). Il «service worker» tiene i

## suoni (2)

- `suoni-gioco.py` — Prepara la banca dei suoni registrati del GIOCO (15/12, «spari ed effetti fanno pena»: prompt approvato da Dav
- `musiche-libere.py` — Rifà la musica di volo e quella del trailer dai brani CC BY di Kevin MacLeod del gioco Godot.
- `suoni-trailer.py` — Prepara i suoni registrati del trailer d'apertura (giro 3, 10/12).

## aereo (1)

- `aereo-nuovo`

## aggiungi (1)

- `aggiungi-lod.mjs` — Aurora Squadron: Pacific 1942 — aggiunge a un modello del gioco (già passato da alleggerisci-modello.mjs) una 

## analisi (1)

- `analisi-mix.py` — Analisi della registrazione di prova-audio-musica-browser.mjs mix (16/12): mix del combattimento e dip della r

## audit (1)

- `audit-grafica.mjs` — Aurora Pacific — audit del rendering: misura, non stima.

## avviso (1)

- `avviso-disegni.mjs` — Avviso (NON blocca mai) se Eastern Island, le pose alte (250 e 500 m) o il temporale al largo, in qualità medi

## misura (1)

- `misura-scene.mjs` — Aurora Pacific — le misure delle scene di riferimento (12/12, piano del grande aggiornamento W13, regola 12 di

## misure (1)

- `misure-base.json`

## monta (1)

- `monta-trailer-v2.py`

## navi (1)

- `navi-1942-viste`

## nuvole (1)

- `nuvole-originali`

## pilota (1)

- `pilota-auto.mjs` — Un pilota automatico da caccia per le prove (non fa parte del gioco): sceglie un bersaglio, lo insegue con ant

## raddrizza (1)

- `raddrizza-scritte.mjs` — Aurora Squadron: Pacific 1942 — raddrizza le scritte del fianco DESTRO del P-51D del giocatore (src/modelli/p5

## rifai (1)

- `rifai-modello.mjs` — Aurora Squadron: Pacific 1942 — rifà una nave (o un mezzo) del gioco da un modello «sorgente» pesante: forma l

## rilievi (1)

- `rilievi-originali`

## specchia (1)

- `specchia-modello.mjs` — Aurora Squadron: Pacific 1942 — specchia un modello da destra a sinistra (z → −z nel file), con la sua copia `

## trema (1)

- `trema-riva.mjs` — (6/12) «C'era una delle isole che tremava su e giù con il mare» (Davide, iPhone): misura se il mare copre la r

## voci (1)

- `voci-trailer.py` — Le voci radio del trailer d'apertura (giro 5, 10/12): quattro battute in inglese dei piloti dei P-51.

- `prova-navi-distanze.mjs` — Nessuna coppia di navi si compenetra (regole 109); `RAPIDA=1` nella build. `foto-ordini-browser.mjs` — foto degli ordini ai gregari (segni 3D), serve la build.
- `prova-mondo3d.mjs` — Mondo 3D d'epoca (17-18/12, nella build): erba in scala e mai su ponte o in acqua (12 mondi), alone del sole sotto il bianco, nebbia in nuvola, pittura delle navi, foschia, e la vita sul ponte (uomini, ascensore, aerei parcheggiati, vapore e navetta dei filmati dentro il ponte vero, fumo dall'isola). `foto-mondo-browser.mjs` — foto di navi, base, terreno, sole (`SOLO=navi,base,terreno,contrasto`; con `LARGO=640 ALTO=360` nel cloud).
- `controlla-dettagli-navi.mjs` — Dettagli delle navi (17/12, grafica/dettagli-navi.js): tetto triangoli, pezzi del 1942 per marina, posto, determinismo; nella build. `foto-navi-dettagli.mjs` — viste in Node senza browser (arancio = pezzi aggiunti).
