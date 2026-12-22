# Il trailer da 15 secondi

Girato nel motore vero coi modelli e gli effetti del gioco. Oggi: **Hellcat contro Zero sopra Midway, all'alba**. Regole: GDD capitolo 9.

## Come si fa
```bash
godot/strumenti/effetti/trailer.sh --res 1920x1080 --fogli CARTELLA      # orizzontale
godot/strumenti/effetti/trailer.sh --res 1080x1920 --fogli CARTELLA2     # telefono in piedi: camere scritte apposta, non un ritaglio
python3 godot/strumenti/effetti/trailer_foglio.py CARTELLA CARTELLA2 foglio.jpg
```
Restano i fotogrammi (`fotogrammi/fNNNN.jpg`, 60 al secondo), `trailer-RES.mp4` e i fogli per guardarli tutti. Se il giro si ferma si rilancia
uguale e riprende. Si disegna un sedicesimo in più e si ritaglia il centro (`--ritaglio`): ai bordi le nuvole appena entrate hanno la grana. Per rifare una ripresa si cancellano i suoi fotogrammi. Senza scheda grafica un fotogramma 1280×720 costa 4-5 secondi.
Con una scheda grafica va anche Movie Maker: `SCENA=res://effetti/trailer/trailer.tscn strumenti/mondo/scatta.sh --res 1920x1080 --passo 60 --uscita film.avi`.

Per provare in fretta, `effetti/trailer/trailer.tscn` con: `--racconta` (niente immagini: dove sta ogni aereo nel quadro, rollio, g, quota),
`--istanti=0.5,4.2 --foto=CARTELLA` (foto a quei secondi), `--riprese=1,4`, `--in-piedi` (con `--racconta`), `--dati=ALTRO.json`.

## Cambiare aereo
In cima a `godot/effetti/trailer/trailer.json`: `"protagonista": "f4u"`. Si cambia lì e basta: bocche, pilota, scie e misure vengono dalla sua
scheda. Poi `--racconta` e le foto della ripresa 2. Se il modello ha il tettuccio opaco (niente punto `occhi` nella scheda) una ripresa prende i campi
scritti in `se_opaco`: il primo piano del pilota diventa il muso visto da fuori, e torna da solo quando arriva il vetro.

## Come si scrive una ripresa
- **Aerei**: `prua`, `vel`, `piega` (bancata) e `carico` (g) nel tempo, come farebbe un pilota; da lì vengono virata, muso e rollio
  (`volo_film.gd`). `segue` + `posto` + `ritardo` = gregario che respira, o cacciatore in coda. `passa` + `passa_a` = il punto e il secondo dell'incontro.
- **Spari**: ogni bocca del modello spara lungo la sua canna, le armi si incrociano a 250 m. Chi mira ha `punta` e `mira`: il muso va lì, anticipo
  compreso. Un colpo va a segno solo se la sua strada passa davvero dentro la sagoma dell'altro: niente è deciso a tavolino.
- **Eventi**: gli stessi della partita (`INCENDIO`, `SCHIANTO_MARE`, `ESPLOSIONE`…). `dove: [id, s]` = dove sarà quell'aereo a quel secondo.
- **Camera**: attaccata a un aereo (`chi`, `telaio`) o ferma nel mondo; `morbida` è il suo peso, `mano` il tremito, `scosse` gli urti.
  `camera_in_piedi` cambia solo ciò che serve in verticale.
- **Suoni**: motori, raffiche e scoppi li mette da solo `trailer_audio.py`, con distanza, lato e passaggio veri. A mano solo `suoni`.
- «Nel tempo» = un numero, oppure `[[secondo, valore], …]` uniti con curve morbide.

## Musica
«At Launch» di Kevin MacLeod (incompetech.com), CC BY 4.0: **il nome dell'autore va scritto dove si pubblica il video**. «Epic 3», indicata nel GDD,
è di Pixabay e non si può mettere in questo repository, che è pubblico: per questo è stata cambiata. I tagli cadono sui colpi (uno ogni 0,588 s).

## Controlli
`prove/effetti/prova_trailer.gd`: durata, tagli sulla musica, licenza, rollio sotto 95°/s, carichi, distanze fra gli aerei, colpi dalle bocche
vere, versione in piedi di ogni ripresa, qualcuno sempre nel quadro. Volume finale −14 LUFS e picchi sotto −1 dB: lo misura `trailer_audio.py`.

## Mancano
- L'F4U (regola di Davide «F4U contro Zero»): è una riga nel file di dati, quando arriva il modello.
- Mai visto su una scheda grafica vera né sentito in cuffia da una persona [DA VERIFICARE].
