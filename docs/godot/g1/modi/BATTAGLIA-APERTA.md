# Battaglia aperta (`atollo`)

Midway, 4 giugno 1942, sempre lo stesso schieramento: due flotte lontane che non si vedono, l'atollo in mezzo, ognuno col suo compito. Chi gioca
va dove vuole e smette dalla pausa («Finisci la battaglia»), coi punti salvi. Richieste di Davide del 22 e 23/12 (R01-R07 di `docs/godot/DIRETTIVA-2312.md`).
Nel codice restano i nomi di prima: modo `atollo`, chiave `infinita` della missione.

| Che cosa | Dove |
|---|---|
| Lo scenario: chi c'è, dove sta, che compito ha | `godot/dati/modi/midway.json` (lo legge e lo scrive anche `laboratorio/`) |
| Quale scenario oggi (occasioni con dal/al) | `godot/dati/modi/scenari.json` |
| Da scenario a missione | `godot/modi/atollo.gd` (`ModoAtollo`) |
| Chi parte da ponti e piste: ondate e ronde | `godot/nucleo/missione/ondate.gd` (`Ondate`) |
| La regia: obiettivi, cacciatori, punti, grado | `godot/nucleo/missione/infinita.gd` (`Infinita`) |
| Flotte e sbarchi che agiscono da soli | `godot/nucleo/agenti/` (`Flotta`, `Sbarchi`, `RotteMare`), `docs/godot/agenti/AGENTI.md` |
| Chi esce e chi torna senza farsi vedere | `godot/nucleo/missione/riserve.gd` (`Riserve`) |

## La scena finale di Midway (24/12, richiesta di Davide)
La battaglia è già cominciata quando si apre il volo: Akagi, Kaga e Soryu bruciano con una colonna di fumo che si vede da lontano, la Hiryu è intera
e fa ancora partire i suoi, la Yorktown brucia dalla parte americana, e per aria ci sono già ondate delle due parti. Il menu propone il Dauntless
con le bombe, prestato a chi non ce l'ha: si parte alti, a 2440 m, a sette chilometri dalla flotta. La posizione delle navi viene dalla storia, non
dal film; del film non c'è nessuna immagine, frase o musica. Che le portaerei colpite tornino intere dopo un po' è [scelta di gioco].
Gli obiettivi sono facoltativi e stanno aperti insieme, uno per pista, con una lettera (A-D): si va dove si vuole. Uno finito se ne apre un altro
dopo qualche secondo, uno lontano e ignorato lascia il posto a uno più vicino, in silenzio. Non si perde niente a lasciarli stare.

| Chiave | Contenuto |
|---|---|
| `aereo` | l'aereo che il menu propone la prima volta, e che in questa battaglia può volare chiunque (`SceltaVolo.proposta`, `si_puo_volare`) |
| `fronti` | le piste degli obiettivi, con i secondi a cui si aprono la prima volta; l'ordine dà la lettera (`portaerei` = A). `episodi[].pista` ne nomina una |
| `bombe_giocatore` | per quanto si moltiplica una bomba di chi gioca contro una nave (4: una basta per una portaerei già in fiamme, due per una intera) |
| `flotte[].navi[].presa` | bombe già prese all'inizio: la nave brucia; da metà di `resiste` in su (navi da 6 bombe o più) fa la colonna (`Nave.fumo_alto`, `EffettiTerra`) |
| `flotte[].navi[].nomi` | i nomi che prende quella nave, uno per volta: il primo si legge a schermo (`Nave.insegna`), e quando affonda chi arriva al suo posto ha il prossimo. `affonda` contro una nave sola fa un obiettivo per nome |
| `episodi[].subito` | è il primo della sua pista, e la radio non lo annuncia |
| `episodi[].frasi` | le frasi di un altro obiettivo, per non riscriverle |

**Un'altra occasione**: un file accanto a `midway.json` con `"da": "midway"` e le sole chiavi che cambiano, più una riga in `occasioni`. Nessun codice.
Le tabelle si fondono, il resto si sostituisce; un elenco con `+` davanti al nome (`"+giro"`) si aggiunge in fondo a quello di partenza.

## Le basi sulle isolette (25/12, richiesta di Davide)
Tre isolette dell'anello attorno a Midway (`ambiente.contorno: "midway_isole"`, punti in `dati/mappe/midway_isole.json`) hanno una base vera. Edifici e cannoni sono
quelli del gioco: si colpiscono, si distruggono e tornano dopo un po' quando nessuno guarda.

| Punto | Di chi | Che cosa c'è e chi ci passa |
|---|---|---|
| `base_ovest` | Giappone | pista «ovest», caccia parcheggiati, hangar, serbatoi, deposito, comando, radio, baracche, sei cannoni. Da lì partono davvero i `bombardieri_terra` e la ronda `caccia_ovest`; l'ondata americana `attacco_ovest` va a mitragliarla |
| `base_sud` | Giappone | comando, serbatoi, deposito, radio, baracche, guarnigione. Dal trasporto `harris` (flotta `turner`, col cacciatorpediniere `benham`) i mezzi portano a terra tre carri americani |
| `base_est` | Stati Uniti | comando, serbatoi, deposito, baracca, cannoni: la difende chi vola americano, la attacca chi vola giapponese |

Obiettivi facoltativi, sulle piste che ci sono già: `base_ovest`, `base_sud`, `copri_sbarco_sud` (americani), `base_est`, `affonda_harris`, `sbarco_sud` (giapponesi).
Gli edifici stanno in spiazzi senza alberi, larghi abbastanza da riconoscerli dall'alto. Gli aerei in volo restano quelli di prima (`tetto_aerei`): una ronda aspetta
se c'è un'ondata in ritardo (`Ondate._in_ritardo`). Che su quegli isolotti ci fossero basi, e lo sbarco a sud, è [scelta di gioco].

## Natale (`natale.json`, spento dal 24/12)
Non si accende più da solo, perché la battaglia aperta è quella del film. Per riaccenderlo si rimette la sua riga in `occasioni` di `scenari.json`
(dall'8 dicembre al 6 gennaio); si prova sempre con `--scenario=natale`.
Le stesse flotte e gli stessi compiti, la sera del 24 dicembre 1942: tramonto, crepuscolo o notte di luna (`cieli`, a sorte). Navi con un filo di luci
colorate da prua all'albero a poppa, ponti e piste a colori (`addobbi`), un Avenger che porta la posta dalla portaerei all'isola e ci atterra davvero:
gli americani lo scortano, i giapponesi lo cercano. Il menu cambia la riga sotto il nome. Niente da scaricare in più. Che a Natale del 1942 ci fossero quelle
flotte, e le luci accese in guerra, è [scelta di gioco]; la luna quasi piena è vera.

## Il file dello scenario
Posizioni in metri `[x, z]` (x est, z sud), quote in `[x, quota, z]`, rotte in gradi.

| Chiave | Contenuto |
|---|---|
| `ambiente` | come in una missione; `luci: true` = navi e piste pronte ad accendersi, col buio soltanto |
| `ambiente.addobbi` | luci di festa: `colori[]` (a turno sulle lampade di ponti e piste), `filo` = lampade fra prua e albero, e altrettante fino a poppa. Solo col buio, ferme |
| `cieli[]` | facoltativo: a ogni volo se ne prende uno a sorte e si mette sopra `ambiente` |
| `testi` | facoltativo: le parole di questo scenario in sette lingue, con le chiavi di `atollo` in `testi.json` (`radio.via_usa`, `obiettivo.…`, `luogo`); `menu` = la riga sotto il nome |
| `area`, `partenza{usa,giappone}`, `punti` | zona di volo, da dove si parte da ogni parte, posti con un nome |
| `flotte[]` | `id, nome, parte, compito` (`pattuglia` con `punto` e `raggio_m`; `sbarca` con `largo`), `inizio, rotta, nodi, base, rinascono[], rinasce_s`, `navi[]` = `id, tipo, classe, posto` (metri avanti e a destra di chi guida), `resiste` (bombe), `nomi` |
| `edifici[]`, `cannoni[]` | come `bersagli` e `contraerea` di una missione; `gruppo` = `stazioni` o `aeroporto` |
| `cannoni[].respiro` | quanto dura la pausa fra due raffiche di una mitragliera (1 = come in campagna; a Midway 2, perché i pezzi sono tanti) |
| `a_terra[]` | voci `agenti`: carri, jeep, mezzi da sbarco |
| `ondate{parte}` | `prima_s`, `ogni_s`, `in_volo_insieme`, `giro[]`: a turno `id, compito` (`bombarda`, `picchiata`, `silura`, `mitraglia`, `atterra`, `ricognizione`), `contro` (`navi`, `stazioni`, `aeroporto`, `zona`), `bersagli[]` in ordine, `da[]` (ponti o piste), `tipo, carico, velocita, quota_m, scorta`, `quanti` = [di partenza, in più a ogni grado, al massimo], `gia_per_strada` = a che punto del viaggio è quando si comincia |
| `giro[]` con `atterra` | un trasporto, uno per volta: parte da un ponte, passa per `punti[]`, si posa su `pista` e rulla a `posto` (metri oltre il centro, metri a destra). `insidia` = chi viene a cercarlo quando tocca a chi gioca scortarlo, `peso` = quanto spesso si chiede. Una pista che nessun'altra ondata usa. Mentre scende, la sua scorta smette di seguirlo e gli gira sopra |
| `giro[]` con `dal_largo` | al posto di `da[]`: il nome di un punto in mare aperto da cui il gruppo entra già in volo, solo se chi gioca non lo vede e in quanti ci stanno. Per chi viene da una base lontana (bombardieri pesanti, trasporti, idrovolanti); a lavoro finito torna lì |
| `giro[]` con `ricognizione` | un aereo solo: passa per `punti[]`, gira `dura_s` attorno all'ultimo e torna. `fila` = quanti posti più indietro si mette sul ponte chi ha bisogno di più corsa |
| `rose` | nome → tipi di aereo. Dove c'è un `tipo` si può scrivere `"@nome"`: ogni battaglia prende i successivi della rosa (il conto delle battaglie è `gioco/mano_battaglia`), così in quattro battaglie si vedono tutti e 28 i tipi senza averne mai più di 20 da scaricare in una |
| `ronde[]` | i caccia sopra una flotta o un'isola: `da[], dove, raggio_m, quanti, pausa_s` |
| `cacciatori`, `assi` | chi viene a cercare chi gioca; `altri` = {gruppo: tipo} per dare a un gruppo di cacciatori un aereo suo |
| `episodi{parte}` | gli obiettivi: `che` (`affonda`, `distruggi_edifici`, `distruggi_squadra`, `difendi_squadra`), `su[]`, `pista` (una di `fronti`), `peso, punti, entro_s`, `carico: true` = solo con le bombe. Fermare le ondate loro e scortare le nostre nascono da sole da `ondate` |
| `piste`, `tetto_aerei`, `quota_caccia_m` | di chi è ogni pista, quanti aerei insieme, fin dove salgono i caccia |

## Regole
- Chi gioca non deve accorgersi che si ricomincia (24/12): niente compare o sparisce dentro lo schermo (`prove/giocate/testimone.gd`), una nave affondata torna con un altro
  nome, la radio non parla di riparazioni, un edificio torna in piedi solo a più di 5 km da chi gioca.
- Un obiettivo si chiude quando la cosa è successa: un'ondata finisce quando l'ultimo siluro ha passato la nave. Di quelli falliti lontano da chi gioca la radio tace, e uno
  sbarco si propone solo se si fa in tempo ad arrivarci.
- Le ondate partono solo da ponti e piste veri e chi cade si rimpiazza con un decollo. Una portaerei affondata non manda nessuno finché non ne arriva
  un'altra. Fanno eccezione chi viene `dal_largo`, chi è già per strada all'inizio, la ronda che era lì prima che chi gioca arrivasse e i cacciatori, che compaiono fuori vista dalla
  parte del loro ponte più vicino, e solo se è a galla.
- Niente battaglia dipinta sullo sfondo, qui e in tutto il gioco (`prova_niente_finto.gd`): ciò che si vede si può colpire.
- Le flotte restano a circa 6 km o più una dall'altra, oltre la portata dei pezzi grossi (5,5 km): fino al 25/12 erano 9, Davide le ha volute «un po' più vicine». Dalla partenza la prima portaerei nemica è a 2,6 km (americani) e a 9,4 km (giapponesi). Le distanze sono molto più corte di quelle vere, che erano di centinaia di chilometri [scelta di gioco].
- Nessun momento vuoto: mai più di 6 secondi senza un nemico entro 2,5 km. E se per 8 secondi non c'è nessuno con cui battersi (un aereo entro 1 km o che ci
  arriva in 10 s, una nave nemica a tiro) qualcuno gli viene incontro, di fronte: chi insegue da dietro non raggiunge chi vola dritto.
- Chi non è vicino a nessuno si calcola più di rado (gruppi oltre 5 km, navi oltre 4,5): 3-4 ms a passo con 28 navi e 26 aerei su questo computer; su un
  iPhone vero [DA VERIFICARE].
- Lo sbarco giapponese a Midway era previsto e non avvenne: qui c'è perché si possa fermare [scelta di gioco]. Fonti della composizione: `fonti` nel file.
- Stelle: 3, 8 e 15 obiettivi riusciti. Nella fase di prova (`FaseProva.SENZA_DANNI`) chi gioca non cade: la finisce lui.

## Provare
- `prove/modi/prova_atollo.gd` (schieramento, compiti, ondate, distanze, nomi, guida, memoria), `prova_atollo_vuoti.gd`, `prove/nucleo/prova_rotte_mare.gd`,
  `prova_notte_pioggia.gd` (luci mai di giorno, addobbi solo a Natale), `node laboratorio/lab.mjs controlla`. Le prove girano sempre al 4 giugno
  (`ModoAtollo.giorno`, lo mette `esegui.gd`): chi vuole un'occasione la chiede con `scenario`.
- Dal vivo: `gioca.tscn … --missione=atollo --oggi=2026-12-24`, `lunga.tscn … --scenario=natale`, `vedi.tscn … --scenario=natale`.
- `prove/modi/lunga.tscn -- --minuti=5 --seme=7 [--aereo --carico --episodi --ondate --fermo --danni]`: partita lunga, una riga al minuto.
- Foto da un punto scelto: `prove/foto/vedi.tscn … --missione=atollo --solo_volo=1 --secondi=22 --accanto=akagi:900:170:35`.

## Contraerea (23/12)
14 pezzi a terra nelle postazioni di sacchi dell'isola: 6 da 76 sui bordi, 8 mitragliere attorno a porto, depositi e piste. Navi: portaerei,
corazzate e incrociatori hanno 127 e mitragliere; cacciatorpediniere americani 127, giapponesi mitragliere (`ModoAtollo._flotte`). I Marines
avevano 76 e mitragliere ([Marines at Midway](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-3.html)); posizioni esatte e armamento per
classe semplificati [DA VERIFICARE]. Distrutta l'arma o affondata la nave, il suo fuoco finisce (`prova_contraerea_vera`).
Le scorte restano dov'erano: allargarne l'anello toglieva un terzo dei colpi a segno.
