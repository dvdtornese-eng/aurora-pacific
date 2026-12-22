# Volti e voci: come si rifanno

Tutto quello che sta qui gira solo in lavorazione. Nel gioco restano `personaggi/` e basta.

## Aggiungere una battuta

Ognuno parla la sua lingua, come nel 1942, e chi gioca legge i sottotitoli nella sua (scelta di Davide, 22/12): in `voci` c'è una lingua sola,
`en` per gli americani e `ja` per i giapponesi. Il gioco la trova da solo (`Battuta.lingua_di`).

1. Scrivere le frasi in `personaggi/voci/battute.json`, nelle sette lingue (una frase = un sottotitolo). Se la battuta è di una missione,
   il testo inglese e italiano si scrive in `dati/campagna/testi/<missione>.json` e qui si mette solo la chiave in `testo`: `voci.py` lo ricopia
   ogni volta, e la prova si ferma se i due posti non dicono la stessa cosa o se la voce dice un testo vecchio.
2. `"tipo": "radio"` per ciò che si sente e basta: niente movimenti della bocca, e la voce accelera se supera 2,7 parole al secondo (il passo
   con cui la campagna conta i tempi). La voce resta asciutta: il filtro della radio lo mette il gioco. `"tipo": "voce"` è lo stesso senza
   fretta, per un debriefing detto da chi non ha un volto: `PalcoBriefing` lascia il fondale e fa sentire la voce.
   Per recitare: ` ... ` con gli spazi ai lati vale 1,3 secondi di silenzio vero, `"velocita"` il passo, `"volume"` i decibel in più o in meno,
   `"sforzo"` da 1 (grida) a -1 (a mezza voce): Kokoro ha un tono solo, quindi la voce si tende o si chiude dopo, con ffmpeg (serve `rubberband`).
   I nomi che legge male (Haleiwa, Ewa) hanno la pronuncia in `DETTO`, dentro `voci.py`; il sottotitolo resta giusto. In giapponese c'è una sola
   voce maschile: `"tono"` sotto 1 la fa più grande (il capo 0,92). Controllare come legge i segni nuovi, soprattutto i numeri: 一機 è «ikki», non
   «ichiki». Il passo di una battuta radio giapponese si conta sulle parole inglesi. `ascolta.py` capisce solo l'inglese.
3. Voce e tempi della bocca (mezzo minuto per una battuta in faccia, due secondi per una radio):
   `python -I godot/strumenti/personaggi/voci.py --kokoro <cartella> --rhubarb <eseguibile> <chiave>`
4. `python -I godot/strumenti/personaggi/ascolta.py <chiave>`: un programma che non conosce il testo prova a riconoscerlo. Se non ci riesce,
   cambiare la frase o aggiungere `"velocita": 0.8` («Pull up! Pull up!» diventava «let collapse»).
5. Importare e cuocere: `godot --headless --path godot --import`, poi `godot --headless --path godot -s res://strumenti/personaggi/cuoci_battute.gd`
6. Sottotitoli: `python -I godot/strumenti/personaggi/voci.py --csv godot/lingue/voci.csv` li scrive nel formato delle traduzioni.
   Se una prova dice «caratteri senza disegno», i testi giapponesi hanno segni nuovi: rifare i font con `strumenti/interfaccia/font_giapponese.py`.
7. `godot/strumenti/prova.sh personaggi`, poi **ascoltarla**: nessun programma sente se una battuta è recitata male.
   Una missione che Davide non ha ancora ascoltato si scrive in `"provvisorie"`, in cima a `battute.json`; si toglie quando dice che va bene.

Se la voce è registrata da una persona: si mette il file `.ogg` al suo posto e del passo 3 serve solo Rhubarb. La bocca segue qualunque voce.

## Rifare i piloti in cabina

`<python con bpy 5.3> -I cabina.py <pilota-usa.glb del gioco web> godot/personaggi/pilota-cabina/usa.glb usa` (e lo stesso con `giap`). Parte dai
piloti seduti in `app-sorgenti/aurora-squadron/pacifico/src/modelli/`, già fatti da Meshy: ossa dritte, mani chiuse, gambe tagliate pulite.

Poi quelli da lontano, che partono dal file appena scritto (serve anche scipy, un minuto ciascuno):
`<python con bpy 5.3> -I cabina_lontano.py godot/personaggi/pilota-cabina/usa.glb godot/personaggi/pilota-cabina/usa_lontano.glb` (e lo stesso con `giap`).

## Rifare chi si lancia col paracadute

`<python con bpy 5.3 e scipy> -I paracadutista.py <pilota-usa-rig.glb> godot/personaggi/paracadute/usa.glb usa` (e lo stesso con `giap`): scrive anche
`usa_lontano.glb`. L'originale è il pilota intero con le ossa di Meshy, sul Mac di Davide in `AURORA PACIFIC/MODELLI TRAILER W5/`. La posa (mani, gomiti, gambe)
sta nello script, in gradi e metri. `ridotto.py` tiene i pezzi in comune fra questi script e non si esegue da solo.

**La calotta** viene dalla community di Meshy (CC0, di lucasmedeirosanjo; l'originale da 95 MB è sul Mac di Davide in `MODELLI TRAILER W5/paracadute/`):
`python godot/strumenti/personaggi/calotta.py <originale.glb>` la ricampiona a 5.600 triangoli, cuoce le pieghe, toglie il verde e rifà intere le 20 funi. Un minuto
e mezzo. Seta, funi e ombre spente stanno in `personaggi/paracadute/calotta.tscn`: con le ombre accese la stoffa di fuori rende nero l'interno.

## Rifare un volto

`PYTHON=<python con bpy 5.3, numpy, scipy, pillow> rifai-volto.sh usa <originale di Meshy>` fa, nell'ordine: `estrai.py` (busto, in metri), `volto.py`
(alleggerisce, taglia la linea delle labbra, aggiunge le 12 forme), `esporta.py` (texture, mappa degli occhi e osso della testa). `foto.py` fotografa le forme.
`occhi.py usa` disegna le due texture degli occhi (contorno delle palpebre e iride): non serve l'originale, i punti del contorno sono scritti dentro.
Un volto nuovo chiede una riga in `MODELLI` (`volto.py`) una riga in `ZOCC` (`esporta.py`), i contorni in `OCCHI` (`occhi.py`) e, nella
scena `<id>.tscn`, `centri`, `raggio_iride` e `fra_gli_occhi`: linea delle labbra, centro e larghezza degli occhi, ciglia.
Gli originali sono sul Mac di Davide in `AURORA PACIFIC/MODELLI TRAILER W5/`; non stanno nel repository.

Alla prima importazione Godot lascia le texture **senza compressione**: nei file `.webp.import` serve `compress/mode=2` e, per `_normali`, `compress/normal_map=1`.

## Che cosa serve scaricare

| Strumento | Dove | Licenza |
|---|---|---|
| Kokoro-82M v1.0 (`kokoro-v1.0.onnx`, `voices-v1.0.bin`) | Release `model-files-v1.0` di github.com/thewh1teagle/kokoro-onnx | modello Apache 2.0, programma MIT |
| Rhubarb Lip Sync 1.14.0 | Release di github.com/DanielSWolf/rhubarb-lip-sync | MIT |
| misaki con fugashi, jaconv, mojimoji, unidic-lite (lettura del giapponese) | pypi.org/project/misaki | Apache 2.0, MIT, BSD |
| pocketsphinx (solo per `ascolta.py`) | pypi.org/project/pocketsphinx | BSD |
| Blender 5.3 come modulo Python (`pip install bpy`) | pypi.org/project/bpy | GPL (vale per il programma, non per ciò che produce) |
