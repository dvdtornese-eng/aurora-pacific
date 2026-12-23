# Personaggi che parlano (bozza per G1, 22/12/2026)

Risposta breve: sì, in Godot i personaggi muovono la bocca a tempo con la voce, senza MetaHuman e senza comprare nulla. È provato con i due piloti
di Meshy di Davide e con il briefing di «Sopra l'atollo» (op3-m1), recitato in inglese. Non è ancora stato visto su un iPhone vero.

## 1. Da dove si partiva

- I piloti del gioco attuale (`pilota-usa.glb`, `pilota-giap.glb`, circa 4.200 triangoli) hanno 13 ossa e nessuna forma della bocca. Oggi parlano con una
  macchia scura che si apre e si chiude da sola, sopra il volto.
- Il comandante del debriefing è un disegno piatto: non esiste un suo modello 3D.
- Le voci registrate sono quattro, tutte nel trailer. La radio è solo testo.
- Gli originali di Meshy dei due piloti, sul Mac, hanno 1,4 e 1,2 milioni di triangoli: i volti sono molto buoni e bastano per un primo piano.

## 2. Come funziona

1. **Volto** (Blender): dall'originale si tiene il busto, si alleggerisce, si taglia la linea delle labbra e si aggiungono 12 forme: mandibola, labbra
   chiuse, a imbuto, a bacio, tirate, sorriso, labbro sopra e sotto, sopracciglia su e giù, palpebre. I nomi sono quelli standard di Apple (ARKit).
2. **Voce**: dal 22/12 la legge Qwen3-TTS (scelta di Davide: meno metallica di Kokoro; catena in `voci_qwen.py`), una voce disegnata per personaggio. Le sezioni su Kokoro qui sotto sono storia. Il file è asciutto; il filtro radio lo mette il gioco.
3. **Bocca**: Rhubarb ascolta la voce e scrive quando le labbra si chiudono, si arrotondano, si aprono. `cuoci_battute.gd` ne fa un'animazione.
4. **In gioco**: `parla(&"op3-m1_briefing")`, e alla fine il segnale `finito`. La bocca insegue l'orologio della voce, quindi resta a tempo anche se il telefono
   perde un colpo.
5. **Occhi**: quelli di Meshy sono dipinti sul volto. `volto.gdshader` ci mette sopra un occhio vero: bianco, iride e pupilla che si girano, riflesso della luce,
   ombra della palpebra. Il contorno delle palpebre è preso dal volto originale (`strumenti/personaggi/occhi.py`). Gli occhi restano su chi gioca anche se la testa si muove,
   ogni tanto vanno altrove, e chi guarda in basso abbassa la palpebra. `personaggio.guarda = nodo` li punta su qualcos'altro.
6. **Bocca**: denti con le misure vere e lingua, dipinti dallo script; `bocca.gdshader` ci fa arrivare solo la luce che viene da davanti.
7. **Pelle e luce** (dal 22/12, «un po' più realistico»): la luce del palco è calcolata una volta in Blender sull'originale di Meshy, con ombre morbide e luce che passa sotto la pelle, e sta già
   nei colori del modello. Il gioco ci aggiunge riflessi, contorno e occhi (`volto.gdshader`, `palco/luce.gdshaderinc`), così il volto è uguale nel browser, sul telefono e sul Mac. Prima il browser
   sommava le luci due volte e la pelle sembrava plastica bruciata.
8. **Come si muove**: a ogni frase una posa nuova della testa, che ci arriva con una molla; annuisce sugli accenti, prende fiato prima di parlare, le spalle respirano, le sopracciglia seguono la
   voce, batte le palpebre quando gira la testa. Dopo una vittoria l'accenno di un sorriso, dopo una sconfitta lo sguardo pesante. La camera è tenuta a mano e si avvicina piano.
9. **Sfondo**: il posto da cui si parte, all'alba e sfocato come in un ritratto, fatto con i modelli del gioco (`strumenti/personaggi/ponte.py`): il ponte della portaerei di chi parla
   (Yorktown o Akagi) oppure, per chi decolla da una pista, un campo di volo con la torre, le baracche, le palme e gli aerei parcheggiati. Lo dice ogni battuta (`sfondo` in `battute.json`).

| Pezzo | Dove |
|---|---|
| `Personaggio`: `parla`, `zitto`, segnali `frase(chiave)` e `finito` | `godot/personaggi/personaggio.gd`, `pilota-usa/`, `pilota-giap/` |
| `Battuta`: voce, movimenti, inizio delle frasi | `godot/personaggi/battuta.gd`, `voci/<lingua>/<chiave>.res` |
| Occhi e bocca: `volto.gdshader`, `bocca.gdshader`, texture `_occhi` e `_iride` | `godot/personaggi/`, `pilota-usa/`, `pilota-giap/` |
| `PalcoBriefing`: fondale, inquadratura, `presenta`, `salta` | `godot/personaggi/palco/` |
| Catena di lavorazione | `godot/strumenti/personaggi/LEGGIMI.md` |
| Prove | `godot/prove/personaggi/` |

La stessa `Battuta`, senza volto, serve alla radio in volo: si usa solo `voce`.

## 3. Quanto pesa

Un modello solo per tutti i dispositivi (prima erano due, pieno e leggero).

| | Americano | Giapponese |
|---|---|---|
| Triangoli (quelli che si muovono con la bocca) | 35.231 (6.387) | 35.585 (6.798) |
| Texture in memoria video, telefono e Mac / browser (`LATI_WEB` in `esporta.mjs`) | 14,2 MB / 5,8 MB | 14,2 MB / 5,8 MB |
| File `.glb` | 4,2 MB | 3,9 MB |
| Una battuta di 20 secondi | 150 KB in tutto | la stessa |

Sul palco c'è solo il volto, senza luci né ombre da calcolare. **Il tempo di disegno su un iPhone vero non è misurato** `[DA VERIFICARE]`.

## 4. Dove usarli

| Momento | Che cosa si vede | Quando |
|---|---|---|
| Briefing e debriefing | Primo piano pieno, voce e sottotitoli | G2: solo op3-m1 |
| Filmati d'operazione | Lo stesso volto, in cabina o sul ponte | dopo G2, con la campagna |
| Volo, cabina vicina | Mandibola e palpebre sul pilota seduto, solo da vicino | dopo G2; con la maschera d'ossigeno basta la testa |
| Volo, radio | Solo voce, con filtro | G2, thread interfaccia e audio |

## 5. Voci e lingue

| Lingua | Voci maschili di Kokoro | Voto dell'autore |
|---|---|---|
| Inglese americano | michael, fenrir, puck | C+ |
| Italiano | nicola | C |
| Giapponese | kumo | C- |
| Spagnolo, portoghese | alex, santa | senza voto |
| Francese | nessuna maschile | |
| Tedesco | nessuna | |

**Scelta di Davide (22/12):** voce inglese per gli americani, giapponese per i giapponesi, sottotitoli nelle sette lingue. Le 18 voci italiane di prova sono state tolte.
La voce giapponese è la sola maschile di Kokoro e nasce da pochi minuti di registrazione: è la più debole e va ascoltata da chi conosce la lingua. Una voce umana registrata si può mettere al posto di quella sintetica in ogni momento senza rifare il volto.

## 6. Licenze

| Che cosa | Licenza | Va bene in un repository pubblico |
|---|---|---|
| Piloti di Meshy | di Davide (piano a pagamento) | sì |
| Qwen3-TTS 1.7B (voci del gioco, disegnate da descrizione: nessuna persona imitata) | Apache 2.0 | sì |
| Kokoro-82M, modello e voci | Apache 2.0; jm_kumo chiede di citare Koniwa e TNC (CC BY 3.0) | sì |
| kokoro-onnx, Rhubarb | MIT; non entrano nel gioco | sì |
| espeak-ng (pronuncia) | GPL-3; usato solo in lavorazione, non distribuito | sì |

**MetaHuman: scartato.** Il contratto dell'Unreal Engine è cambiato il 10 dicembre 2026: ora consente senza royalty i soli prodotti «lineari», che non contengono tecnologia
di Epic. La pagina di MetaHuman dice ancora che i volti si possono usare in ogni motore, ma si appoggia ai termini vecchi. Per un gioco in Godot la posizione non è chiara
`[DA VERIFICARE con Epic]`, e i volti di Meshy la rendono inutile. Fonti: unrealengine.com/eula/unrealengine, unrealengine.com/eula-change-log/unreal, metahuman.com/license.

**Baked Lipsync: non serve.** È gratuito (MIT) e il suo autore lo dichiara adatto fino a Godot 4.8, ma usa nove bocche a scatti e si appoggia allo stesso Rhubarb.
La nostra cottura dà passaggi morbidi senza componenti aggiunti. Non è stato avviato in Godot 4.8. Fonte: store.godotengine.org/asset/fbcosentino/baked-lipsync.

## 7. Prima missione: radio, pilota in cabina, debriefing (aggiunto per G2)

**Radio di «Sopra l'atollo».** Le 32 battute scritte dalla campagna (`dati/campagna/testi/op3-m1.json`), più 7 che servono in ogni missione
(`radio_in_coda`, `radio_quota`, `radio_fumo`…). In inglese, e in giapponese quando si vola con i giapponesi, con i sottotitoli nelle sette lingue. Si caricano dalla chiave dell'evento:
`Battuta.da_evento(evento.nome).voce`. La voce è asciutta: fruscio, banda stretta e tasto li mette chi suona la radio.

| Chi parla | Voce di Kokoro | Perché |
|---|---|---|
| capo della sezione (anche briefing e debriefing) | am_michael | calma, altezza media (116 Hz) |
| controllo di Midway | am_onyx | la più grave (85 Hz) e asciutta |
| Rosso Tre | am_fenrir | più alta e mossa (142 Hz) |
| Rosso Quattro | am_eric | la più alta e svelta (158 Hz) |
| gregario delle altre missioni | am_puck | non si confonde con le altre quattro |

**Radio di «Sei Avenger da Midway».** Briefing e 44 battute (`op3-m2_…`): capo dei siluranti am_michael (è il volto del briefing), il Sei am_fenrir (i suggerimenti
che si ripetono sono un poco più lenti), mitragliere am_puck, controllo am_onyx. Il mitragliere (`Battuta.chi == &"mitragliere"`) parla all'interfono: voce vicina,
vento, niente filtro radio. Il debriefing (`op3-m2_debriefing_vittoria`, `_sconfitta`) lo dicono il mitragliere e il controllo: non hanno un volto, quindi
sul palco resta il fondale e si sente la voce, con gli stessi segnali `frase` e `finito`.

**Radio di «Dieci e ventidue».** Briefing, 48 battute e i due debriefing del capo (`op3-m3_…`): capo am_michael, Otto am_eric, mitragliere am_adam, la più
piatta e asciutta. In picchiata conta le quote sempre più forte (da 3 decibel sotto a 2 sopra) fino a «Drop it! Now!»; nell'appello finale tutti parlano
piano, e «Three? ... Three, answer me.» tiene la pausa vuota. Il respiro dopo la richiamata Kokoro non lo sa fare: serve un suono registrato.

**«Decollo sotto le bombe» e «Wake non si arrende».** Briefing, radio e debriefing (`op1-m1_…`, 35 battute radio; `op1-m2_…`, 49). Il volto del briefing è sempre il
capo, quindi am_michael. Pearl Harbor: torre di Wheeler am_echo, il Due am_liam. Wake: comando a terra am_onyx, il Due am_adam, il Tre am_fenrir. La torre grida fino
a «In quanti siete, lassù?», detta piano; a Wake il Due, che non vede più, perde a ogni frase volume e passo. Grida e mezza voce sono fatte dopo la sintesi
(`sforzo`, vedi `LEGGIMI.md`): è un effetto, non recitazione.

**«Il primo colpo di ritorno» (Roi).** Briefing, 49 battute radio e i due debriefing (`op1-m3_…`): capo am_michael, il Due am_onyx (il più grave), il Tre am_eric,
il mitragliere am_adam, la stessa voce di «Dieci e ventidue». Il Due e il mitragliere si parlano addosso: fra le due voci ci sono circa 40 hertz di altezza.
Il mitragliere non grida mai; il Due, quando prende il comando, si abbassa; il Tre grida per il capo colpito e alla fine parla piano. I debriefing li dice il Due,
che non ha un volto: si sente la voce sul fondale. Il riconoscimento capisce 8 parole su 10; «Roi» non è nel suo vocabolario e conta sempre come errore.

**Lexington, Honolulu e Luzon (provvisorie).** `op1-m4_…` (54 battute): capo am_michael, il Tre am_fenrir, la riserva am_echo, il controllo del
Lexington am_onyx. `op1-s1_…` (61): capo am_michael, mitragliere am_adam, il pilota sperduto am_fenrir, la coppia dell'esercito am_eric. `op1-g1_…` (49), la scorta
giapponese sopra Luzon, è tutta in giapponese con jm_kumo: il capo (`pilota-giap`) più grave, il pilota che parla fra sé a mezza voce. Il riconoscimento capisce
circa 8 parole inglesi su 10; del giapponese sono controllate la lettura dei segni e il passo (6 sillabe al secondo). Sono in `"provvisorie"` finché Davide non le ascolta.

**Enterprise, Shoho, Lady Lex, Yorktown e Marianne (provvisorie).** Briefing e radio di `op1-s2`, più i debriefing di `op2-m3`, `op2-m4`, `op3-m4` e `op8-m2`: 228
battute registrate con `missioni.py`, tutte in inglese. Il capo è sempre am_michael. Le navi giovani e svelte sono am_echo (Enterprise a febbraio, Lexington, Pensacola), quelle
asciutte am_onyx (McCall, Yorktown, Enterprise nel 1944). Il mitragliere del Dauntless è am_adam, lo stesso di «Dieci e ventidue»; il capo dei siluranti am_onyx. Nelle
Marianne il Due è am_fenrir e il Tre, che dice i debriefing senza volto, am_eric. `op1-s2` non ha i debriefing nei testi della campagna.

**Il tetto della Kaga, Enterprise ad agosto, Saipan (provvisorie).** `op3-g2` (34 battute, senza debriefing) è tutta in giapponese: una voce sola, jm_kumo, con quattro toni
(il capo 0,92, chi vola 1, il Tre 1,1, lo sconosciuto 1,04); chi vola pensa a mezza voce e rallenta fino alla fine. `op4-m1` (37): controllo am_onyx, il Tre am_fenrir, gli altri
piloti che occupano la frequenza am_puck. `op8-m1` (33): le stesse persone della battaglia delle Marianne, il Tre am_eric e il Quattro, che poi sarà l'ala, am_fenrir.

Ogni battuta sta dentro il tempo che la prova a secco della campagna le dà (2,7 parole al secondo). Un programma di riconoscimento che non conosceva
i testi ha capito l'82% delle parole inglesi delle due missioni (`ascolta.py`); la sola battuta incomprensibile, «Pull up!», è stata rifatta.

**Debriefing.** `op3-m1_debriefing_vittoria` e `op3-m1_debriefing_sconfitta`: un'apertura e una chiusura diverse, in mezzo gli stessi fatti di
`op3-m1.storia`, detti la sera del 4 giugno. `palco.presenta(&"op3-m1_debriefing_vittoria")`.

**Pilota in cabina.** `PilotaInCabina` (`personaggi/pilota_in_cabina.gd`), americano per Wildcat e Buffalo, giapponese per lo Zero: i piloti seduti del gioco
web, fatti da Meshy, con le mani chiuse sui comandi. La destra segue lo stick, la sinistra la manetta. La testa punta davvero dove guarda, anche in alto e in
basso di lato: segue il nemico che la sua IA insegue, ogni tanto si volta verso chi lo insegue, e se è solo guarda dentro la virata e intorno. In cabrata la spinta
lo schiaccia di 4 cm contro lo schienale, spingendo va in avanti a tirare le cinghie, oltre i 5 g gli scende il mento; chi perde i sensi si accascia.
`mani_ferme` blocca le mani (Davide le vuole così nel trailer), `bersaglio` comanda lo sguardo (regia, filmati, aereo del giocatore),
`in_soggettiva` nasconde la testa quando la camera è in cabina.

| Versione | Triangoli | Quando | Come si muove |
|---|---|---|---|
| Vicina | 4.200, 1 MB di texture | fino a 40 m sul telefono, 70 m con la grafica alta | ossa: 20 piloti = 0,2 ms a fotogramma di solo calcolo sul computer di prova |
| Lontana (`*_lontano.glb`) | 290, un materiale, immagine da 256 | da lì a dove l'aereo passa al suo modello lontano, che non ha il vetro | testa e busto li gira `pilota_lontano.gdshader` con quattro numeri per aereo |

`siedi(occhi, fino_a)`: `fino_a` è `Vestito.stacco_di(scheda, profilo)`; senza, 160 m. Oltre non si disegna e non si calcola.

**Paracadute.** `Paracadutista` (`personaggi/paracadutista.gd`): dall'evento `PARACADUTE` cade un secondo e mezzo annaspando, la calotta si apre in 1,7 s (strappo di
6 g), poi scende a 6,5 m/s portato dal vento e oscilla come un pendolo, fino a 13 gradi. Americano e giapponese, dai piloti interi di Meshy: 4.500 triangoli e 11 ossa da
vicino, 292 e niente ossa da lontano. `PersonaggiInScena` (`personaggi/personaggi.tscn`) è il pezzo di `ScenaVolo` che li fa nascere, sei al massimo, col tempo della
partita, entro 4 km da chi guarda; quando sono troppi sparisce il più lontano. La calotta è un modello
gratuito della community di Meshy (CC0): da 2,26 milioni di triangoli a 5.600, seta bianca, 20 funi. Le funi non sono mai più strette di un punto dello schermo:
da lontano diventano trasparenti invece che tratteggiate, e oltre 250 m non si disegnano.

## 8. Che cosa è provato e che cosa no

Provato in Godot 4.8 (`strumenti/prova.sh personaggi`): le 12 forme ci sono in tutti e due i modelli; aprire la bocca non muove fronte e casco; su M, B e P le labbra
si chiudono; nessuna forma supera i limiti; bocca e voce distano meno di 5 millesimi di secondo nel 95% dei fotogrammi, anche dopo un blocco di un terzo di secondo; volto intero e testo
libero su iPhone e iPad nei due versi e su Mac, anche mentre si muove; colori né neri né bruciati; niente filo bianco sulle labbra. Le foto sono fatte col renderer del browser e una scheda grafica simulata.

Non provato o provvisorio:

- **iPhone, iPad e Mac veri**: né prestazioni né audio.
- **Voci**: nessuna persona le ha ancora ascoltate. Tono e recitazione li giudica solo un orecchio. Le voci non inglesi non sono passate da nessun riconoscimento.
- **Traduzioni** in spagnolo, francese, tedesco, giapponese e portoghese: non riviste da chi parla la lingua.
- **Pilota nella cabina vera**: visto solo nell'F6F Hellcat, in foto col processore grafico simulato. «occhi» spostato in avanti di 22 cm (z 0,70): prima la testa entrava di 9 cm nel
  poggiatesta. `prova_testa_sotto_il_vetro` lo controlla su ogni aereo di `mezzi/aerei/`, in sette posizioni della testa. Lo Zero A6M2 ha il tettuccio opaco e nessun abitacolo; il Wildcat non c'è ancora.
- **Paracadute**: mai visto su un iPhone vero. Chi tocca l'acqua sparisce con uno spruzzo: il naufrago non c'è.
- **Mani**: chiuse a pugno, senza una cloche in mezzo; le dita non si muovono.
- **Denti e lingua** non vengono da Meshy: sono due archi lisci e le pareti della bocca aggiunti in Blender dallo script, con i denti dipinti. La lingua non si muove da sola: scende con la
  mandibola. Reggono il primo piano del briefing; per un'inquadratura più stretta serve un modello (punto 2 sotto).
- **Occhi**: le forme delle palpebre sono solo due, aperta e chiusa; le ciglia sono dipinte.

**Difetti trovati il 22/12 guardando da vicino.** Nel pilota americano la catena dipingeva le pupille sulla palpebra, un centimetro sopra l'iride: si vede nei filmati di briefing fatti prima di
allora. E la luce alle spalle attraversava la testa e accendeva l'interno della bocca. Il primo lo controlla `prova_occhi`; il secondo non può più succedere, perché sul palco non ci sono luci (`prova_luce_nei_colori`).

## 9. Prossimi passi

1. **G2**: vedere il briefing sull'iPhone. Accettato se resta a 60 fotogrammi al secondo, se la bocca appare a tempo anche con le cuffie Bluetooth e se Davide approva volto e voce.
2. **Bocca vera**: sostituire denti e lingua con un modello. Candidati gratuiti: un modello della community di Meshy; Google GNM Head (Apache 2.0, con denti e lingua), da scaricare sul Mac.
3. **Comandante**: manca il modello. Prima la community di Meshy, poi i crediti rimasti: volto a labbra chiuse, senza occhiali né pipa, almeno 1 milione di triangoli.
4. **Recitazione**: l'iPhone registra i movimenti del viso con gli stessi nomi delle nostre forme. Per i filmati più importanti Davide potrebbe recitare la parte.
