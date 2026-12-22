# Volti e voci: come si rifanno

Tutto quello che sta qui gira solo in lavorazione. Nel gioco restano `personaggi/` e basta.

## Aggiungere una battuta

1. Scrivere le frasi in `personaggi/voci/battute.json` (una frase = un sottotitolo) e gli stessi testi in `lingue/` con le chiavi `<chiave>_1`, `<chiave>_2`…
2. Voce e tempi della bocca (mezzo minuto per battuta):
   `python -I godot/strumenti/personaggi/voci.py --kokoro <cartella> --rhubarb <eseguibile> <chiave>`
3. Importare e cuocere: `godot --headless --path godot --import`, poi `godot --headless --path godot -s res://strumenti/personaggi/cuoci_battute.gd`
4. `godot/strumenti/prova.sh personaggi`, poi **ascoltarla**: nessuna prova sente se una parola è pronunciata male.

Se la voce è registrata da una persona: si mette il file `.ogg` al suo posto e del passo 2 serve solo Rhubarb. La bocca segue qualunque voce.

## Rifare un volto

`PYTHON=<python con bpy 5.3, numpy, scipy, pillow> rifai-volto.sh usa <originale di Meshy>` fa, nell'ordine: `estrai.py` (busto, in metri), `volto.py`
(alleggerisce, taglia la linea delle labbra, aggiunge le 12 forme), `esporta.py` (texture e osso della testa). `foto.py` fotografa le forme.
Un volto nuovo chiede una riga in `MODELLI` (`volto.py`) e una in `OCCHI` (`esporta.py`): linea delle labbra, centro e larghezza degli occhi, ciglia.
Gli originali sono sul Mac di Davide in `AURORA PACIFIC/MODELLI TRAILER W5/`; non stanno nel repository.

Alla prima importazione Godot lascia le texture **senza compressione**: nei file `.webp.import` serve `compress/mode=2` e, per `_normali`, `compress/normal_map=1`.

## Che cosa serve scaricare

| Strumento | Dove | Licenza |
|---|---|---|
| Kokoro-82M v1.0 (`kokoro-v1.0.onnx`, `voices-v1.0.bin`) | Release `model-files-v1.0` di github.com/thewh1teagle/kokoro-onnx | modello Apache 2.0, programma MIT |
| Rhubarb Lip Sync 1.14.0 | Release di github.com/DanielSWolf/rhubarb-lip-sync | MIT |
| Blender 5.3 come modulo Python (`pip install bpy`) | pypi.org/project/bpy | GPL (vale per il programma, non per ciò che produce) |
