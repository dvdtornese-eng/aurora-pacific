# Il video di presentazione (27 secondi)

Girato nel motore vero coi modelli e gli effetti del gioco: **Corsair contro Zero**, la flotta, i siluri nella baia di Rabaul, il temporale.
Lo mostra la pagina del gioco mentre scarica (`godot/strumenti/web/presentazione/`). Regole: GDD capitolo 9; il copione del capitolo 10 (15 secondi)
è superato da questo dal 22/12: quattordici riprese in `godot/effetti/trailer/trailer.json`.

## Come si fa
```bash
godot/strumenti/effetti/trailer.sh --res 1920x1080 --fps 240 --profilo=ultra --fogli LARGO     # orizzontale
godot/strumenti/effetti/trailer.sh --res 1080x1920 --fps 240 --profilo=ultra --fogli PIEDI     # in piedi: camere scritte apposta, non un ritaglio
godot/strumenti/effetti/presentazione.sh LARGO/trailer-1920x1080.mp4 PIEDI/trailer-1080x1920.mp4   # i file della pagina, sotto 6 MB
```
**Si gira sul Mac** (M3 Pro: 2-4 centesimi di secondo a fotogramma); senza scheda grafica un fotogramma costa 5-40 secondi e bastano le foto.
Restano i fotogrammi (`fotogrammi/fNNNNN.jpg`), `trailer-RES.mp4` e i fogli per guardarli tutti. Se il giro si ferma si rilancia uguale e riprende.
Per rifare una ripresa si cancellano i suoi fotogrammi.
- `--fps`: quanti se ne disegnano al secondo. Il video è sempre a 30: i fotogrammi in più si fondono a gruppi ed è il mosso vero di una cinepresa.
- Si disegna un sedicesimo in più e si ritaglia il centro (`--ritaglio`): ai bordi le nuvole appena entrate hanno la grana.
- `"fitta": true`: dove un aereo passa a pochi metri 240 non bastano (l'ala si vede a gradini). Quelle riprese si disegnano a 960 e si fondono subito a quattro a quattro; per rifarle si cancellano i loro fotogrammi in `fotogrammi/`. `prova_il_mosso_non_va_a_gradini` misura il passo e dice quando serve, o quando l'aereo passa troppo vicino.
- Le riprese possono stare su mappe diverse (`"mappa": "rabaul"`): `trailer.sh` apre un Godot per mappa.
- Rimpicciolire da 1920 a 1280 pulisce i bordi. A parità di peso un quadro mosso e pulito si comprime meglio.

Per provare in fretta, `effetti/trailer/trailer.tscn` con: `--racconta` (niente immagini: dove sta ogni aereo nel quadro, rollio, g, quota),
`--istanti=0.5,4.2 --foto=CARTELLA` (foto a quei secondi), `--riprese=1,4`, `--in-piedi` (con `--racconta`), `--dati=ALTRO.json`.

## Cambiare aereo
In cima a `godot/effetti/trailer/trailer.json`: `"protagonista": "f4u"`. Si cambia lì e basta: bocche, pilota, scie e misure vengono dalla sua
scheda. Poi `--racconta` e le foto della ripresa 2. Se il modello ha il tettuccio opaco (niente punto `occhi` nella scheda) una ripresa prende i campi
scritti in `se_opaco`: il primo piano del pilota diventa il muso visto da fuori, e torna da solo quando arriva il vetro.

`"livree": { "1": "vf17-1" }`: l'aereo numero 1 (il capo formazione) porta quella livrea, gli altri quella di serie. Se si cambia protagonista si cambia anche questa.

## Come si scrive una ripresa
- **Aerei**: `prua`, `vel`, `piega` (bancata) e `carico` (g) nel tempo, come farebbe un pilota; da lì vengono virata, muso e rollio
  (`volo_film.gd`). `segue` + `posto` + `ritardo` = gregario che respira, o cacciatore in coda. `passa` + `passa_a` = il punto e il secondo dell'incontro.
- **Spari**: ogni bocca del modello spara lungo la sua canna, le armi si incrociano a 250 m. Chi mira ha `punta` e `mira`: il muso va lì, anticipo
  compreso. Un colpo va a segno solo se la sua strada passa davvero dentro la sagoma dell'altro: niente è deciso a tavolino.
- **Eventi**: gli stessi della partita (`INCENDIO`, `SCHIANTO_MARE`, `ESPLOSIONE`…). `dove: [id, s]` = dove sarà quell'aereo a quel secondo.
- **Navi**: `pos`, `prua`, `nodi`, `virata`; gli eventi con `nave: [id, [x, y, z]]` succedono in quel punto dello scafo. `contraerea` = i cannoni di bordo.
- **Siluri e bombe**: `ordigni`, `{ "chi": 41, "tipo": "siluro_mk13", "t": 0.12 }`: si staccano da quell'aereo, cadono davvero e fanno la loro colonna d'acqua.
- **Tempo**: `ambiente` = `ora`, `livello` (0 sereno, 3 temporale), `foschia`, `tempo`. I fulmini li decide `tempo`: 900,75 ne ha uno vicino, a ovest, dopo 0,26 s.
- **Camera**: attaccata a un aereo (`chi`, `telaio`) o ferma nel mondo; `morbida` è il suo peso, `mano` il tremito, `scosse` gli urti.
  `camera_in_piedi` cambia solo ciò che serve in verticale.
- **Suoni**: motori, raffiche e scoppi li mette da solo `trailer_audio.py`, con distanza, lato e passaggio veri. A mano solo `suoni`.
- «Nel tempo» = un numero, oppure `[[secondo, valore], …]` uniti con curve morbide.

## Musica
«At Launch» di Kevin MacLeod (incompetech.com), CC BY 4.0: **il nome dell'autore va scritto dove si pubblica il video**. «Epic 3», indicata nel GDD,
è di Pixabay e non si può mettere in questo repository, che è pubblico: per questo è stata cambiata. I tagli cadono sui colpi (uno ogni 0,588 s).

## Controlli
`prove/effetti/prova_trailer.gd`: durata, tagli sulla musica, licenza, rollio sotto 95°/s, carichi, distanze fra gli aerei, colpi dalle bocche
vere, versione in piedi di ogni ripresa, qualcuno sempre nel quadro, si colpiscono solo navi giapponesi. `prove/effetti/prova_presentazione.gd`: i file
della pagina (peso, misure, H.264 e AAC che ogni iPhone legge, indice in testa, prima immagine non nera).
`trailer_controlla.py`: nessun fotogramma manca, è vuoto o ha la grana. Volume finale −14 LUFS e picchi sotto −1 dB: lo misura `trailer_audio.py`.

## Mancano
- Mai sentito in cuffia da una persona [DA VERIFICARE].
- Tutti i Corsair hanno il numero «29»: è dentro la texture.
