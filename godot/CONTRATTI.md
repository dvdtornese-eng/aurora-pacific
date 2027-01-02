# Contratti fra le parti (progetto Godot 4.8)

Chi lavora qui legge questo file prima di scrivere codice. Lo cambia solo l'integratore: se un contratto non ti basta, scrivi nel suo thread che cosa ti serve e perché.
Le ragioni delle scelte stanno in `docs/godot/G1-ARCHITETTURA.md`.

## 1. Come si lavora

0. **Prima di tutto nel browser** (sezione 11): è la destinazione principale del gioco.

1. **Un progetto solo**, `godot/`. Ogni cartella ha un proprietario (`PROPRIETA.json`, `node strumenti/controlla-struttura.mjs --di <file>`). Nessuno scrive in quella di un altro.
2. **Prova isolata finché serve, poi si consegna qui.** Le prove isolate stanno fuori, in `godot-prove/<nome>/` alla radice del repository. Consegnare = i file nella propria cartella di `godot/`, sul proprio ramo partito da `main` aggiornato, con `strumenti/prova.sh` verde. Poi un messaggio all'integratore con ramo, commit e che cosa resta aperto. Su `main` unisce l'integratore.
3. **Documenti** della propria area in `docs/godot/g1/<area>/`.
4. **Ogni difetto corretto lascia una prova** in `prove/<area>/prova_<cosa>.gd` (estende `Prova`).
5. **GDScript tipizzato**: una variabile senza tipo non si compila. Commenti e testi in italiano semplice. Le classi hanno nomi unici in tutto il progetto e diversi dagli autoload (`Impostazioni`, `Mondo`, `Sessione`).
6. **Il repository è pubblico** (scelta di Davide, 22/12): ogni risorsa entra solo con una licenza che permette di ripubblicarla ed è scritta nel `RISORSE.json` della cartella. Niente brani Pixabay, niente file oltre 25 MB, niente chiavi.
7. **Nessun modello 3D costruito in codice**: aerei, navi, mezzi, edifici e persone da Meshy, rifiniti in Blender. In codice solo acqua, terreno, cielo, nuvole ed effetti.
8. Si salvano in git anche i file `.uid` e `.import`; mai la cartella `.godot/`.

## 2. Misure comuni

- Metri, secondi, radianti, chilogrammi, newton. Nei dati storici le unità stanno nel nome del campo (`vel_max_kmh`).
- **x destra ed est, y alto, −z avanti e nord.** Mare a quota 0. Destra e sinistra sono quelle del pilota.
- La chiave di un mezzo (`f4u`, `a6m`, `fletcher`) è la stessa in `mezzi/`, `dati/`, `audio/`, missioni e traduzioni.
- Una missione sta in un quadrato di 60 km di lato col centro in (0, 0).

## 3. Il giro di un passo e di un fotogramma

```
60 volte al secondo   SorgenteComandi.leggi → Partita.passo(comandi) → Sessione.passo_fatto → Sessione.evento(e) per ogni evento
a ogni fotogramma     Mondo.segui → VistaMezzo.disegna (morbido fra due passi) → Regia.aggiorna → fotogramma(delta) dei pezzi
```

- **La simulazione comanda, la scena guarda.** `nucleo/` non conosce nodi, camera, suoni. La scena legge `Sessione.partita` e riceve `Evento`; non scrive mai nello stato.
- **Stesso seme e stessi comandi = stessa partita**, su ogni dispositivo. Per questo nel nucleo si usano solo `Numeri` e `Caso`. Chi cambia l'esito di una partita alza `Partita.VERSIONE_REGOLE`.
- **L'orologio del mondo è quello della partita.** In volo `ScenaVolo` mette `Mondo.tempo` a ogni fotogramma: onde, nuvole e fumi si fermano, rallentano e riprendono con la simulazione. Fuori dal volo il mondo va da solo.
- **Qui il tempo è diverso.** Chi mette un rovescio attorno alla camera chiama `Mondo.tempo_qui(quanto, livello, foschia)` a ogni fotogramma (0 = fuori): cielo, luce, aria e pioggia seguono da soli. `Mondo.livello` e `Mondo.foschia` restano quelli veri e non si toccano; chi disegna ciò che si vede da qui legge `livello_qui()`, `tempesta_qui()`, `copertura_qui()`, `nebbia_qui()`.
- **In cabina** si mette `in_cabina` del cielo a true: le righe di pioggia si spengono e l'acqua resta sul vetro.
- **Riprendere da metà.** `Partita.istantanea()` copia tutto lo stato (`nucleo/copia.gd`): un campo tipizzato è stato e si copia, un `Dictionary` o `Array` senza tipo sono dati di file e si condividono. Ogni classe del nucleo si deve poter creare senza argomenti.
- Trappola: una `const` di tipo `Dictionary[StringName, PackedFloat32Array]` non viene convertita e la funzione che la legge si ferma senza dire niente. Per le costanti si usa `Dictionary[StringName, Array]`.
- Rallentatore: `Engine.time_scale`. Pausa: `get_tree().paused`; l'interfaccia ha `process_mode = ALWAYS`.

## 4. L'origine mobile

I numeri della scena hanno precisione singola: lontano dallo zero la cabina trema (misurato: a 2 km dieci volte più che a zero, a 16 km ottanta). Perciò lo zero della scena segue il giocatore a scatti di 1024 m (`Mondo.SCATTO_ORIGINE`), circa ogni 10 secondi di volo.

- La simulazione usa sempre le coordinate vere. `Mondo.in_scena(p)` e `Mondo.in_simulazione(p)` convertono.
- Ciò che è figlio di `ScenaVolo.palcoscenico` ragiona in coordinate vere e si sposta da solo.
- Negli shader la posizione vera è `posizione_di_scena + origine` (variabile globale in `comune/aria.gdshaderinc`). Onde e rumori che si ripetono hanno un lato potenza di due fino a 1024 m, oppure si calcolano sulla posizione vera: allo scatto non si deve vedere niente.
- Chi tiene posizioni di scena per conto suo (particelle in coordinate globali, nastri, rottami con la fisica) ascolta `Mondo.origine_spostata(salto)` e toglie `salto`. Nelle particelle si fa nello shader: ognuna ricorda l'origine con cui è nata.

## 5. Che cosa consegna ogni area

| Area | Cartelle | Classe o scena d'ingresso | Offre |
|---|---|---|---|
| volo-ia | `nucleo/`, `dati/{aerei,armi,volo,ia}/` | `Battaglia extends Partita` | stato di `Aereo` e `Nave`, `Evento` |
| mondo | `cielo/ oceano/ nuvole/ isole/`, `dati/mappe/` | `<cartella>/<cartella>.tscn` | `oceano.altezza(x, z)`, `oceano.aggiungi_scafo(…)`, `isole.quota(x, z)` in coordinate vere |
| modelli | `mezzi/{aerei,navi,terra,edifici}/<id>/` | `<id>.tscn` e `scheda.json` | nomi delle parti e punti, sotto |
| effetti | `effetti/` | `effetti/effetti.tscn` | `evento(e)`, `lancia(tipo, pos, verso, scala)`; per la scossa chiama `regia.scuoti(forza, pos)` |
| personaggi | `personaggi/<id>/` | `<id>.tscn`, `personaggi/palco/palco.tscn` | `parla(battuta)`, `zitto()`, segnali `frase(chiave)` e `finito`; il palco del briefing: `presenta(battuta)`, `salta()` |
| campagna | `dati/campagna/` | `campagna.json`, `filmati.json` | missioni con chiave `opN-mN` |
| interfaccia | `interfaccia/ comandi/ audio/ servizi/ lingue/` | `interfaccia/interfaccia.tscn` (in volo), `interfaccia/menu.tscn`, `audio/audio.tscn` | `ComandiGiocatore extends SorgenteComandi`, account e salvataggi |
| build | `export_presets.cfg`, `strumenti/`, `prove/{immagini,prestazioni}/` | `strumenti/*.sh` | build, confronto foto, misure |

`ScenaVolo` monta da sola i pezzi che trova (`cielo isole oceano nuvole effetti audio interfaccia`) e chiama, solo se esistono:
`imposta_profilo(p: ProfiloGrafico)` · `imposta_camera(c: Camera3D)` · `imposta_scena(s: ScenaVolo)` · `evento(e: Evento)` · `fotogramma(delta: float)`.

Il percorso del giocatore (menu, briefing, volo, debriefing) lo tiene `avvio/principale.gd`. Una schermata dell'interfaccia (`interfaccia/menu.tscn`, `briefing.tscn`, `debriefing.tscn`, `hangar.tscn`) chiede con il segnale `chiede(azione, dati)`: `gioca {missione, difficolta}`, `vola`, `riprova`, `menu`, `vai {scena}`, `esci`; riceve, se ce l'ha, `imposta_missione(dati)` e `imposta_esito(partita)`. Il passaggio al nero e il caricamento li fa il principale. Una missione sono due file: `dati/campagna/missioni/<id>.json` e, se c'è, il filmato d'apertura `dati/campagna/filmati/<id>.json`.

Ciò che gli strumenti a schermo leggono da `Aereo`: `salute` (1 intero, 0 perso), `munizioni` (parte rimasta da 0 a 1, `-1` = infinite: la barra non si mostra), `carico_rimasto` (bombe, razzi o siluri ancora appesi). Li scrive solo il nucleo. `ComandiVolo.freni_picchiata` è un comando come gli altri e finisce nella registrazione. Il menu mostra solo `AmbienteMissione.giocabili()`: missioni con un `formato` che il motore sa leggere (`Partita.FORMATI`) e con la loro mappa.

**Un pezzo che manca non rompe niente**: così ognuno consegna quando è pronto.

**Un solo motore**: come si comporta il gioco sta in `dati/volo/regole.json`, uguale per ogni partita, e si legge da `Battaglia.regole` (`nucleo/regole.gd`). Una partita è dati: posto, nemici, obiettivi, più le poche regole che può cambiare (parte `partita` del file). Nessuno chiede «che partita è»: lo guarda `prove/nucleo/prova_regole.gd`. Il blocco `in_attesa` tiene i numeri di prima per le partite non ancora passate: tolto lui, sono passate tutte.

## 6. Mondo e nucleo vedono la stessa terra

Le quote del terreno sono dati, non il risultato di uno shader. Per ogni teatro: `dati/mappe/<id>.json` (rettangolo, passo, quota minima e massima, nome del file) e `dati/mappe/<id>.bin` (interi a 16 bit senza segno, righe da nord a sud, byte basso prima). Li legge `MondoSim.quota_suolo` per la simulazione e `isole/` per il disegno. Le piste sono rettangoli nel JSON.

Le onde si vedono ma **non decidono**: per la simulazione il mare è a quota 0. Il moto della nave sull'onda lunga lo calcola il nucleo (sul ponte si atterra), il mare le si disegna attorno.

`Battaglia.prepara` chiama `mondo.apri(ambiente.mappa)`; piste e punti sono in `mondo.mappa`. Ora, tempo, vento e mappa li stabilisce la missione e li mette `avvio/ambiente.gd`: con `data`, `fuso`, `lat` e `lon` in `ambiente` il sole sta all'altezza vera di quel giorno in quel posto. Una mappa che non esiste («mare») vuol dire mare aperto, senza `isole/`.

## 7. Modelli

- `mezzi/<categoria>/<id>/`: `<id>.glb` (con parti mobili), `<id>_lontano.glb` (una sola mesh, un solo materiale, per la distanza), `<id>.tscn` (li unisce con `visibility_range`), `scheda.json`, `RISORSE.json`.
- Nel file: muso verso −z, y in alto, 1 unità = 1 m, zero nel baricentro per gli aerei e al centro della linea di galleggiamento per le navi.
- **Nomi delle parti** (perno già sulla cerniera, asse x del perno verso destra): `Elica`, `Elica_2`… · `Alettone_sx`, `Alettone_dx` · `Equilibratore` · `Timone` · `Flap_sx`, `Flap_dx` · `Tettuccio` · `Vetro` · `Cabina` · `Torretta_1`… Navi: `Torre_1`…, `Radar`, `Ascensore_1`…
- **Torrette che girano** (aerei): le stacca `strumenti/modelli/torrette.py` dalle voci di `torrette.json`, coi triangoli veri. `Torretta_i` gira di lato, `Canne_i` alza (il suo −Z dice dove puntano a riposo), `Torretta_i_ferro|_vetro` la cupola. In scheda: `torrette_mobili` (nomi del volo) e `torrette_occhi` (da dove guarda chi ci sta). Ogni postazione nuova in `dati/aerei` vuole la sua voce: lo controlla `prove/modelli/prova_torrette.gd`.
- **Vano bombe** (B-25, B-26, B-29, PB4Y, TBF, G4M, Ki-21): `strumenti/modelli/vano.py` taglia la pancia vera secondo `vano.json` (dopo torrette.py). `Vano_sx|dx` (e `Vano2_*`) i portelli, perno sulla cerniera e z lungo di lei; `Vano_fondo` l'interno. In scheda `vano` e `punti.vano`, dove stanno appese le bombe. Si aprono finché `Aereo.vano_s` > 0 (solo per chi disegna). Controllo: `prove/modelli/prova_vano.gd`.
- **Meccanismi** come animazioni nel file: `carrello` (inizio = su, fine = giù), `gancio`, `ali_piegate`, `tettuccio`.
- **Pezzi che si staccano**: `Pezzo_ala_sx`, `Pezzo_ala_dx`, `Pezzo_coda`; gli stessi nomi che usa `Evento.PEZZO_PERSO`, senza `Pezzo_`.
- **I `.glb` non contengono immagini**: solo geometria, nomi, animazioni e materiali col loro nome. Le texture stanno accanto e le mette `mezzi/viste/vestito.gd`, piene o a metà misura secondo il dispositivo. Il nome del materiale dice il file: «vernice» → `<id>_colore|_orm|_normali.webp`; qualunque altro nome → `<id>_<materiale>_<mappa>.webp`; «vetro» non ha immagini; «lontano» ha solo `<id>_lontano_colore.webp`. Con `_telefono` in fondo la versione a metà misura; con `<id>_<livrea>_colore.webp` un'altra livrea. `orm` = occlusione, ruvidità, metallo.
- `<id>.tscn`: un `Node3D` con due figli, `Vicino` e `Lontano`. La distanza del cambio è `lontano_da` nella scheda. Un **edificio** ha in più `Rovina`, lo stesso edificio dopo le bombe (forma e texture bruciate): `VistaTerra` lo mostra al posto degli altri due quando il mezzo non è più `vivo`. Lo zero di edifici e mezzi di terra è a livello del suolo, al centro della pianta; il muso o l'ingresso guarda verso −z.
- `scheda.json`, obbligatori: `id, categoria, nome, versione, misure [larghezza, altezza, lunghezza], scena, dal, al, licenza, triangoli {vicino, lontano}, texture_px, uso`; `scatola` [angolo minimo, angolo massimo] rispetto allo zero del modello; `punti` in metri: `occhi` (ci siede il pilota), `bocche, eliche, scarichi, luci, carichi, serbatoi`; `elica_verso` 1 = oraria vista dalla cabina. I numeri di volo stanno in `dati/aerei/<id>.json`, non qui.

- **Texture compresse per la scheda grafica**: nel file `.import` `compress/mode=2`, per le normali anche `compress/normal_map=1`. Quelle estratte da un `.glb` nascono senza, e pesano cinque volte tanto: il controllo le ferma. Chi ha una ragione la scrive nel suo `RISORSE.json`, campo `senza_compressione`.

Un aereo dall'originale di Meshy: `strumenti/modelli/prepara_aereo.py` con una ricetta in `strumenti/modelli/ricette/` (tagli, cerniere, vani, texture, versione da lontano, scheda). Il file vicino è uno solo e rispetta il tetto del telefono: ai passaggi intermedi pensa Godot da sé.

| Tetto di triangoli | Vicino, computer | Vicino, telefono | Lontano |
|---|---|---|---|
| Aereo del giocatore | 120.000 | 60.000 | 3.000 |
| Altro aereo | 40.000 | 15.000 | 1.500 |
| Nave grande | 150.000 | 50.000 | 6.000 |
| Edificio (la rovina uguale) | 25.000 | 12.000 | 800 |
| Cannone, veicolo | 20.000 | 10.000 | 600 |

Valori di partenza: li conferma o li corregge la misura su iPhone in G2.

## 8. Eventi

L'elenco è `Evento.Tipo` in `nucleo/evento.gd`, con il significato di `nome` e `forza` accanto a ognuno. Un tipo nuovo si aggiunge **in fondo**. Ogni evento ha `pos` in coordinate vere e `vel` del mezzo: fumo e rottami la ereditano. Effetti, audio, radio, HUD e regia ascoltano gli stessi eventi, quindi lampo e suono partono sempre insieme. `STRUMENTO` spegne (forza 0) o riaccende (1) bussola, mappa, velocita, quota o radio del giocatore: HUD e cabina lo ascoltano, il volo non cambia. `SALTO` porta il giocatore in un altro posto della stessa mappa, con un'altra ora e un altro tempo (azione «salto» delle missioni): con forza 0 lo annuncia e `ScenaVolo` fa nero, con forza 1 è fatto. Chi tiene in scena qualcosa dell'altro posto offre l'aggancio `stacco(p: Partita)`; ora e tempo di adesso stanno in `Partita.ambiente`, non nei dati della missione.

Bombe, siluri e navi:

| Evento | Quando | Che cosa sapere |
|---|---|---|
| `SGANCIO` | si stacca il carico | `nome` = `bomba` o `siluro`, `forza` = scala dello scoppio (1 = 227 kg) |
| `SILURO_IN_ACQUA` | corre a 3 m di profondità | `chi` = id del siluro, che sta in `Partita.altri` |
| `SCOPPIO_BOMBA` | tocca mare, terra o nave (`nome`) | `forza` 0 = siluro rotto entrando in acqua: uno spruzzo, nessuno scoppio |
| `RIMBALZO` | una bomba ritardata tocca e non scoppia ancora | `nome` = `mare` (salta via), `nave` (è arrivata alla fiancata rimbalzando, `chi` = la nave) o `diretta` (l'ha presa senza toccare l'acqua: vale la metà); lo scoppio arriva dopo, con `SCOPPIO_BOMBA` |
| `ALLARME` | una formazione con bombe o siluri arriva a 6 km da ciò che deve colpire (in ogni missione, per tutte e due le parti, una volta per ondata) | `nome` = `base` o `nave`, `chi` = il bersaglio, `da` = il capo della formazione, `pos` = il bersaglio, `forza` = quanti aerei |
| `SILURO_A_SEGNO` | arriva sulla fiancata | `forza` 0 = ha battuto senza scoppiare |
| `GRANATA` | un cannone di bordo tira: una per ogni colonna d'acqua | `pos` e `vel` della granata, `forza` = s che le mancano; chi disegna la fa vedere in volo |
| `NAVE_COLPITA` | una bomba o un siluro a segno | `forza` = integrità rimasta |
| `NAVE_AFFONDA` | comincia ad andare giù | `nome` = `di_lato`, `di_prua`, `esplosa` o `sotto` (sommergibile, senza fuoco); quanto manca lo dice `Nave.allagamento`, 0..1 |
| `PERDITA` | un serbatoio bucato perde carburante, e ogni volta che perde di più | `chi` = l'aereo, `pos` = da dove esce, `forza` = quanto, 0..1; 0 = finito o svuotato. Gli effetti ne fanno la riga bianca dietro l'ala |

## 9. Dati

- Tutto JSON in `dati/`, letto all'avvio da classi tipizzate. Accanto a ogni numero storico c'è la fonte, oppure `[DA VERIFICARE]`.
- `dati/aerei/<id>.json`: volo, pesi, motore, armi montate, periodo. `dati/armi/<id>.json`: calibro, cadenza, velocità, danno.
- `dati/campagna/campagna.json`: le missioni; la fonte unica è quella dell'area campagna.
- L'esportazione deve includere `*.json` e `*.bin`, che Godot da solo lascia fuori.

## 10. Profili grafici e impostazioni

- `profili/{ultra,high,medium,low,mobile}.tres`, classe `ProfiloGrafico`: solo numeri. Ultra, High e Medium usano Forward+; Low e Mobile il renderer Mobile. Un campo nuovo lo aggiunge l'integratore su richiesta.
- `Impostazioni.leggi("gruppo/chiave")` e `scrivi`; l'elenco delle chiavi è in `comune/impostazioni.gd`.
- Audio, bus con questi nomi: `Master`, `Musica`, `Motori`, `Armi`, `Effetti`, `Ambiente`, `Voci`, `Interfaccia`.

## 11. Prima di tutto nel browser

Davide, 22/12: per ora si fa **solo la webapp**, su tornil.it, giocata soprattutto da iPhone. Le app per Mac e telefoni restano ferme finché non lo dice. Tutto ciò che entra su `main` deve reggere nel browser:

- **Un renderer solo, Compatibility (WebGL 2).** Niente shader di calcolo, nuvole a volume, SSAO, texture dello schermo dentro le nebbie. La classe `RenderingDevice` nel browser **non esiste**: scritta come tipo o come costante impedisce allo script di compilarsi, e il gioco non parte. Si chiama per nome (`ClassDB`, `call`), come in `comune/risoluzione.gd`.
- **Colori.** Ogni shader che fa dei conti usa `da_foto()` e `al_motore()` di `comune/colore.gdshaderinc`; `blend_premul_alpha` nel browser va fatto `blend_mix`. Senza, tutto esce scuro o con i bordi chiari.
- **Profilo `web`**: lo sceglie il gioco da solo. Chi ha due misure chiede `p.leggero()` (telefono, tablet, browser), mai `p.renderer == "mobile"`; chi ha una tabella per nome la legge con `p.come()`.
- **Nessun thread**: `load_threaded_request` funziona ma lavora nello stesso filo; `Thread` e `WorkerThreadPool` non danno niente in più. Un lavoro lungo si divide in passi, uno per fotogramma.
- **Si scarica a pacchetti** (`comune/pacchetti.gd`): partenza (menu e hangar), il volo, in sei pezzi (`volo`, `volo-mare`, `volo-cielo`, `volo-effetti`, `volo-suoni`, `volo-piloti`: li usa ogni missione; un aggiornamento fa riscaricare solo il pezzo toccato), i sottotitoli di una lingua sola (`lingua-it`), le voci comuni della parte di chi vola (`comuni-en`, `comuni-ja`), `campagna` (frasi dei briefing e radio di Honolulu: solo le missioni di campagna), una mappa, ogni mezzo, ogni livrea storica (`livrea-f4f_wake-1941`: la prende solo chi la indossa, finché non c'è si vede quella di serie), le voci di ogni missione. Il volo scende mentre si guarda il menu (`Pacchetti.anticipa`): **ciò che il menu apre non può nominare con `preload` un file pesante del volo**, e chi tiene in memoria una tabella letta nel menu non si segna che un file mancava. `Taglio.di(via)` (`comune/taglio.gd`) dice dove va un file; `prova_pacchetti` si ferma se una missione usa un file di un pacchetto che non chiede. Chi carica a gioco acceso qualcosa che la missione non nomina (un aereo dell'hangar) chiama prima `await Pacchetti.prendi([nome])`.
- **Sul sito ogni file è tagliato a tratti** (`strumenti/web/impacchetta.mjs`): il taglio cade dove lo dice il contenuto e ogni tratto si chiama con la sua impronta, così dopo una pubblicazione si ricaricano e si riscaricano solo i tratti cambiati. Nelle battaglie libere su telefono, navi, edifici e cannoni oltre 3800 m dal via arrivano in volo come sagome (`Pacchetti.LONTANI`): chi mette qualcosa lì non conti di vederlo nel primo istante.
- **Rilievo e materiali dei mezzi hanno un tetto** nel file `.import`: 1024 aerei e navi, 512 edifici e cannoni. Lo scrive `node strumenti/pacchetti/rilievi.mjs --scrivi`, da lanciare dopo aver aggiunto un modello; `prova.sh` si ferma se manca.
- **Un comando solo** esporta e taglia: `node godot/strumenti/pacchetti/confeziona.mjs --in <cartella>`; poi `strumenti/web/impacchetta.mjs` prepara la pagina. Un push su `main` fa tutto da solo e carica il gioco su tornil.it (`godot-web-pubblica.yml`).
- **Il motore è il nostro** (`strumenti/web/motore/`): Godot 4.8 compilato senza le parti che il gioco non usa (fisica, navigazione, XR, tile, shader visuali, video, rete…), un terzo in meno da scaricare e da tenere in memoria. Chi usa una classe di Godot che lì manca trova `prova.sh` e la pubblicazione rosse, con il nome della classe: la si toglie da `aurora.gdbuild` (o si accende il suo modulo in `ricetta.py`) e si rilancia `costruisci.sh`, dieci minuti in un computer Linux. `classi-assenti.txt` è l'elenco di ciò che manca. Per capire se un difetto viene dal motore: `confeziona.mjs --motore ufficiale`.
- **Un pacchetto montato resta in memoria**, non compresso: è il peso che conta su iPhone, più di quello che si scarica.

I tetti stanno in `strumenti/web/impacchetta.mjs` (`TETTI`) e fermano la pubblicazione: si alleggerisce la risorsa, non si alza il tetto. Quelli per i modelli nuovi sono più stretti.

| | Da scaricare: tetto (oggi, 22/12) | Aperto in memoria: tetto (oggi) | Modello nuovo |
|---|---|---|---|
| Partenza, motore compreso | 21 MB (18; 15 su Safari e Firefox) | 46 MB (41) | |
| Volo | 40 MB (38) | 58 MB (56) | |
| Il volto di chi parla (uno a missione) | 6 MB | 8,5 MB | |
| Una mappa | 14,5 MB (2-14) | 21,5 MB (6-21) | |
| Un aereo con la sua livrea di serie | 7,5 MB (4-7) | 11,5 MB (8-11) | 6 MB, aperto 9 |
| Una livrea storica | 1,8 MB (1,2-1,4) | 3,2 MB (3) | |
| Una nave grande | 7,6 MB (4-7,5) | 9 MB (5-9) | 7 MB, aperto 8 |
| Un edificio | 2,8 MB (2-2,7; corazzata in porto 7,5) | 3,1 MB | 2,5 MB, aperto 3 |
| Video di presentazione | 6 MB l'uno, la sua foto 120 kB | | |

Tetti di partenza, scelti sul peso dei file: valgono finché non arrivano i limiti misurati su un iPhone vero [DA VERIFICARE].

## 12. Camera e filmati

- Durante un filmato gli strumenti a schermo non ci sono. Se il filmato tiene fermi i comandi, un tocco lo salta (non prima di 0,6 s, così il tocco del menu non vale); nella ripresa di un abbattimento il tocco la salta e vale anche come comando.
- Su Forward+ le nuvole usano `Camera3D.compositor`: chi vuole un altro effetto di compositing lo **aggiunge** all'elenco che c'è già, non lo sostituisce.
- La camera è una, `Regia`. Dai comandi: `cambia_vista()`, `guarda_dietro(sì)`, `sguardo`, `salta()`. Dagli effetti: `scuoti(forza, pos)`, con forza 0..1 a bruciapelo e `pos` in coordinate vere; la distanza la pesa la regia. Nessun altro sposta la camera.
- **In virata l'orizzonte resta dritto.** Il modello di volo che inclina l'aereo solo per l'occhio (arcade) scrive `Aereo.assetto_volo`, cioè l'assetto senza quella inclinazione; gli altri lo lasciano a zero e la regia se lo ricava.
- Un **filmato** è un elenco di inquadrature sopra la partita vera: `dati/campagna/filmati/<id>.json`, formato in testa a `regia/filmato.gd`. Gli aerei li muovono simulazione e autopilota, il filmato muove solo la camera e chiama le battute. Ogni inquadratura ha la sua versione per il telefono in piedi (`in_piedi`). `"arrivo": "gioco"` nell'ultima la fa scivolare nella camera di gioco senza stacco, su ogni schermo; `"comandi_fermi": true` fa volare l'aereo del giocatore dritto da solo finché il filmato dura.
- I mezzi si chiamano per nome con `Partita.cerca`: `giocatore`, `gregario_1`, `nemico_1`, `nave_1`, `id:12`.

## 12. Prove

`strumenti/prova.sh` esegue tutto (struttura, importazione, compilazione di script e shader, prove); `strumenti/prova.sh nucleo` solo una parte. Il verdetto è l'ultima riga, `PROVE: PASS`. Un errore di Godot durante una prova la fa fallire. Fino a quattro processi insieme; `--parte=1/4` ne esegue un quarto.

- **Una missione senza grafica**: `res://prove/nucleo/racconta.tscn -- --missione=op3-m1 --bravura=0.6 --seme=1 --ogni=20` la gioca con il pilota finto e la racconta. `--nave=hiryu --poi=sand` gli fa portare il carico su una nave, `--cambia=b26:b25` mette un aereo al posto di uno che manca.
- **Foto della partita vera**: `res://prove/modelli/foto.tscn -- --gioco --missione=op3-m1 --secondi=20,60 --tocco=1.5` (la `tocco` è quanti punti immagine fanno un punto dello schermo). Ogni foto stampa chiamate di disegno, triangoli e costo di un passo.
