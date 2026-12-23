# Voli liberi, foto e giocata migliore

Ciò che il gioco web aveva fuori dalla campagna e che nel gioco nuovo mancava. Codice in `godot/modi/` e `godot/foto/`, prove in `godot/prove/modi/` e `godot/prove/foto/`.

## I voli
| Volo | Che cos'è | Dove |
|---|---|---|
| Dogfight | tre ondate di caccia, un asso nell'ultima; niente carichi né atterraggio | `modi/dogfight.gd` |
| Battaglia libera | due flotte, siluranti e bombardieri dalle due parti; vince chi salva la sua portaerei | `modi/libera.gd` |
| Sopravvivenza | venti ondate attorno alla portaerei, sempre più grosse ed esperte; chi gioca così così arriva alla settima, in dieci minuti | `modi/sopravvivenza.gd` |
| Sfida del giorno | la sopravvivenza di oggi, uguale per tutti: stesso posto, stessi nemici, una difficoltà in più (notte, tempesta o assi) | `ModoSopravvivenza.scelte_del_giorno` |

- Un volo libero è una **missione scritta al momento** (`Modi.missione(id, scelte)`) nello stesso formato di quelle della campagna: HUD, radio, obiettivi e scarico a pezzi la leggono senza sapere che non è scritta a mano. «Riprova» ne scrive un'altra con le stesse scelte; nella sfida del giorno il mondo resta lo stesso (la data, in tempo universale, decide tutto).
- Si comincia sempre in un pezzo di cielo senza nuvole fra noi e il nemico (`ScritturaModi.in_chiaro`): `prova_non_si_comincia_in_una_nuvola` guarda 24 semi per volo.
- I primati stanno nella carriera (`Archivio.fine_sopravvivenza`): il migliore di sempre e quello di oggi.
- Taratura: `prove/nucleo/racconta.tscn -- --missione=libera --bravura=0.5 --seme=N --aereo=a6m --riassunto`. A metà bravura si vince quasi sempre, a mani ferme mai.

## Modo foto (`foto/modo_foto.gd`)
Dalla pausa. Un dito gira attorno all'aereo, due avvicinano; sei pellicole (`filtro.gdshader`). La partita è ferma, il mare e il cielo seguono la camera. Nel browser la foto passa da `PaginaWeb.salva_foto`: sul telefono si apre il foglio «Condividi» (da lì si salva in Foto), sul computer si scarica.

## La giocata migliore (`foto/ripresa_finale.gd`)
Finita bene una missione si rivede il colpo più bello di chi ha giocato, al rallentatore, prima del risultato; un tocco la salta, `gioco/riprese` la spegne. Vale in campagna e nei voli liberi (nella sopravvivenza anche se si cade: finisce sempre così).
- **Non è un filmato**: è la partita rifatta. Mentre chi gioca spara, e finché una sua bomba o un suo siluro è in viaggio, si prende un ritratto della partita ogni 10 s (5 ms l'uno); a partita finita si riparte dal ritratto giusto coi comandi registrati (`Sessione.rigioca`). Il pezzo fino al momento si rifà durante i secondi in cui si vola ancora, così al buio non si aspetta. Mentre si rivede, `Sessione.in_ripresa()` è vero: niente radio, premi o strumenti.
- **Quale**: `RipresaFinale.valore`. Una portaerei più di un caccia, due in otto secondi più di uno, da vicino e a pelo d'acqua più che da lontano; l'ultimo nemico rimasto vale tre punti in più (nel dogfight vince quasi sempre lui). Un salto della missione in un altro posto butta i ritratti di prima.
- **Le inquadrature**: per un aereo, chi cade viene verso la camera. Per una nave o un bersaglio a terra, prima chi l'ha colpito visto dal davanti, poi il colpo ripreso dalla parte verso cui vola. Ognuna ha la versione in piedi.
- **Il video**: nel browser la pagina registra ciò che si vede e si sente (`auroraPagina.gira`, 1280 punti sul lato lungo, MP4 dove si può) e nel rapporto finale c'è il tasto VIDEO, che apre il foglio di condivisione dell'iPhone. Dove il browser non sa registrare il tasto non compare. `[DA VERIFICARE su Safari e su un iPhone vero]`

**Ogni comando nuovo di `ComandiVolo` deve entrare in `Registrazione`**, altrimenti la ripresa mostra un'altra battaglia: `prova_registrazione_conserva_i_comandi` e `prova_si_rivede_lo_stesso_abbattimento` se ne accorgono. Per guardarla: `prove/foto/vedi.tscn -- --missione=op2-m3 --ripresa`.

## Scuola di volo (`modi/scuola.gd`, `modi/segni_scuola.gd`)
Dieci passi in tre minuti su Guadalcanal, dalla prima virata all'atterraggio a Henderson. È una missione generata come gli altri voli liberi (id `scuola`, formato 14).
- **Un passo è fatto quando chi gioca fa quella cosa**: condizione `comando` (turbo, schivata, su, giu). Su e giù si misurano dal muso, non dalla quota: con lo stick tenuto si fa un giro della morte e la quota torna uguale.
- **Le frecce** stanno 60 m oltre l'aereo, rosse e poi verdi mentre lo si fa; grandi, in fila che cresce nel verso del gesto. La targa dice come si fa con ciò che si ha in mano (dito, tasti o controller), ha la fila dei dieci passi e una barra che sale mentre lo si fa.
- **Il gesto si fa vedere** (`modi/aiuto_scuola.gd`): il pollice fantasma che trascina, due tocchetti per la schivata, l'anello sul TURBO, il tasto della tastiera o la leva. Quando riesce: «BRAVO!», coriandoli e suono.
- **Si apre con un tocco**: tasto SCUOLA nella prima schermata.
- **Il bersaglio facile** ha `docile` nel compito `rotta`: ferito non scappa.
- **Quota 1750 m**: fra 700 e 1500 ci sono le nuvole e non si vede niente.

## Cinegiornale (`foto/cinegiornale.gd`)
Finita l'ultima missione principale di un'operazione, prima di andare avanti parte un film d'epoca: titolo, fino a cinque foto con la didascalia, fine. Un tocco lo salta; da solo parte una volta sola.
- **Le foto** le scatta la giocata migliore, 20 passi dopo il colpo. Di ogni missione resta la più bella, in `user://cinegiornale/`: stanno sul dispositivo, non nel conto online.
- **Riguardarlo**: `Cinegiornale.pronto(op)` dice se c'è, poi `Cinegiornale.new(op)` e si aspetta `finito`.
- Nel browser il tasto VIDEO, dopo, condivide il cinegiornale.
- `prove/foto/vedi_cinegiornale.tscn` lo fotografa con foto qualsiasi (opzioni in testa al file).

**All'apertura non si legge la battaglia**: `avvio/principale.gd` chiama `RipresaFinale` e `SegniScuola` per percorso, mai per nome (`prova_all_apertura_non_si_legge_la_battaglia`).

## Razzi (`nucleo/missione/ordigno.gd`, regole 24)
Nella Battaglia libera F4U e P-47 col carico portano otto razzi invece delle bombe (`razzi_x8`), l'F6F sei come quello vero (`razzi_x6`): un tocco dello sgancio, due razzi, uno per ala.
- **Vanno dove guarda il muso**: nessun mirino di caduta. Se una nave o un bersaglio a terra sta entro pochi gradi dal mirino (`AIUTO_RAZZO`) vanno su quello.
- **Tre a segno su una nave valgono una bomba** (`RAZZI_PER_BOMBA`); a terra ognuno vale un colpo.
- Spingono dritti per 1,2 secondi, poi cadono: così il conto di dove arrivano è esatto. La velocità aggiunta è quella vera: 1375 piedi al secondo, 419 m/s (U.S. Rocket Ordnance, 1946).
- **Il modello** (`mezzi/ordigni/razzo_127`) è il «Tiny Tim» di jokesforboats portato alle misure dell'HVAR (Smithsonian). Ogni aereo che li porta ha i suoi attacchi, `punti.razzi`: sinistra e destra alternati, dalla punta verso la fusoliera, nell'ordine in cui partono. Un aereo nuovo coi razzi senza attacchi ferma `prova_i_razzi_stanno_sotto_le_ali`. A che distanza stanno lungo l'ala è [DA VERIFICARE].
- Fumo: stile `razzo` dei nastri. Suono: evento `SGANCIO`, nome `razzo`. Per guardarli: `vedi.tscn --missione=libera --aereo=f4u --razzi=1500`.

## I carichi che si vedono (`mezzi/viste/vista_ordigno.gd`, `vista_aereo.gd`)
- Ogni pezzo di `Aereo.portati` sta al suo attacco (`punti.carichi` della scheda): il primo sotto la pancia, gli altri sotto le ali; due pezzi con tre attacchi vanno sulle ali. Se i pezzi sono più degli attacchi si vede chi è di turno (B-25).
- Quando se ne stacca uno, la bomba parte dal suo attacco e raggiunge piano la traiettoria della simulazione, che sgancia sempre dal centro.
- Quelle sotto le ali oltre la distanza del modello da lontano non si disegnano: su iPhone non costano.
- `modi/libera.gd` CARICHI dice che cosa porta ogni aereo nella Battaglia libera. Le bombe da 60 kg non hanno ancora un modello.
- Prove in `prove/modelli/prova_ordigni.gd`: posti, sgancio, distanza dell'attacco dall'aereo. Foto: `strumenti/modelli/fotografa.sh aereo/sbd CARTELLA --appeso=bombe_500_100_100`.

## Foto delle schermate
`prove/foto/vedi.tscn` con `strumenti/mondo/scatta.sh` (opzioni in testa a `vedi.gd`): in volo, pausa, modo foto, sfida di un giorno qualsiasi (`--giorno=2026-12-25`) e la ripresa finale (`--ripresa --passo 10`).
