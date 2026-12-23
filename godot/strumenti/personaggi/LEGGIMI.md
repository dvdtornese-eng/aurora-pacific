# Volti e voci: come si rifanno

Tutto quello che sta qui gira solo in lavorazione. Nel gioco restano `personaggi/` e basta.

## Dare la voce a una missione

Ognuno parla la sua lingua, come nel 1942, e chi gioca legge i sottotitoli nella sua (scelta di Davide, 22/12): inglese gli americani, giapponese i
giapponesi. Il gioco trova la voce da solo (`Battuta.lingua_di`). Una missione senza voci non ferma nessuno: si gioca coi soli sottotitoli, e
`prova_testi_e_voci_uguali` la elenca. Fa tutto `strumenti/personaggi/missioni.py`, sempre con `python -I`:

1. **`missioni.py`** dice, missione per missione, quante battute sono senza voce, hanno il testo cambiato o sono state tolte dalla campagna. Non tocca niente.
2. **`missioni.py --copione <id> > <id>.txt`** scrive il copione da completare: in testa chi ha quale voce (il capo è sempre `am_michael`, il volto del
   briefing; due persone della stessa missione non possono avere la stessa voce) e che cosa c'è alle spalle (`sfondo=ponte` di una portaerei o `campo` di volo: controllare da dove si parte), poi per ogni battuta chi parla, il testo inglese e italiano, e la riga da riempire:
   `chiave | come si recita | es | fr | de | ja | pt`, con ` // ` fra una frase e l'altra. Se il testo è solo cambiato, la riga è già piena con le traduzioni vecchie.
3. **`missioni.py --scrivi <id>.txt`** controlla il copione e lo mette in `personaggi/voci/battute.json`. Inglese e italiano li prende dalla campagna: qui non si scrivono mai.
   Segna la missione come `provvisorie`: si toglie quando Davide l'ha ascoltata e dice che va bene.
4. **Le voci** (dal 22/12, scelta di Davide: Qwen3-TTS al posto di Kokoro): commit e push del ramo, poi si cambia `giro_voci.json`
   (`{"totale": N, "indici": [0…N-1], "giro": G}`) e si fa un altro push: `.github/workflows/voci-qwen.yml` registra su GitHub solo ciò che manca o è cambiato
   (`voci_qwen.py`, voci dei personaggi in `docs/godot/g1/personaggi/voci-riferimento/`), riascolta ogni frase con Whisper e committa sul ramo.
   Il push che cambia `giro_voci.json` deve essere piccolo (GitHub guarda solo i primi 300 file). Poi `git pull` e
   **`GODOT_BIN=… missioni.py --fai --caratteri <cartella>`** (senza `--kokoro`): sottotitoli, font, importazione, bocche. Non usare `--fai --kokoro`: rimetterebbe le voci di prima.
5. `godot/strumenti/prova.sh personaggi`, `prova.sh lingue` e `prova.sh sottotitoli` (una frase giapponese lunga senza punti non entra nelle due righe del telefono:
   spezzarla), poi **ascoltare**: nessun programma sente se una battuta è recitata male.

**Come si recita** (seconda colonna; vuota va bene): `sf` da 1, grida, a -1, a mezza voce (Kokoro ha un tono solo: la voce si tende o si chiude dopo, con ffmpeg,
che deve avere `rubberband`); `v` il passo; `db` i decibel in più o in meno; `t` sotto 1 fa la voce più grande. Per esempio `sf0.5 v0.95 db1`. Senza `v` una battuta radio
accelera da sola se supera 2,7 parole al secondo, il passo con cui la campagna conta i tempi (in giapponese si contano le parole inglesi); con `v` no.
Nel testo, ` ... ` con gli spazi ai lati vale 1,3 secondi di silenzio vero.

- I nomi che Kokoro legge male (Haleiwa, Ewa, Misima) hanno la pronuncia in `DETTO`, dentro `voci.py`; il sottotitolo resta giusto. Vale anche per il giapponese: 行った diventava «okonatta».
- In giapponese c'è una sola voce maschile (e `jf_alpha` per le donne): in testa al copione si dà a ognuno il suo tono (`capo=jm_kumo:0.92`, un ragazzo `jm_kumo:1.08`). Controllare come legge i segni nuovi, soprattutto i numeri: 一機 è «ikki», non «ichiki».
- Se il programma che riascolta non capisce una battuta, rallentarla (`v0.85`) o chiedere alla campagna una frase più lunga: «Pull up! Pull up!» diventava «let collapse».
- Un debriefing detto da chi non ha un volto è `"tipo": "voce"`: `PalcoBriefing` lascia il fondale e fa sentire la voce. Lo decide da solo chi parla (`capo` ha il volto).
- Le sette battute `radio_…` che servono in ogni missione non sono della campagna: si scrivono a mano in `battute.json`, poi `--fai`. Queste e quelle di `comune` hanno due voci, inglese e giapponese: il gioco suona quella della parte di chi vola (`Battuta.lingua_della_parte`); `in_giapponese` dice tono e passo della seconda.
- Le voci della radio sono a 16 kHz (il filtro della radio taglia comunque sopra i 3 kHz): un terzo più leggere, si capiscono come prima. Quelle in faccia restano piene. Nel browser le voci di una missione sono un pacchetto a parte (`comune/taglio.gd`).

Se la voce è registrata da una persona: si mette il file `.ogg` al suo posto e di `voci.py` serve solo Rhubarb. La bocca segue qualunque voce.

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

`PYTHON=<python con bpy 5.3, numpy, scipy, pillow> rifai-volto.sh usa <originale di Meshy>` fa tutto, circa mezz'ora (per provare: `rifai-volto.sh usa <originale> 512 8`, due minuti con la grana):

| Passo | Che cosa fa |
|---|---|
| `estrai.py` | busto, in metri |
| `volto.py` | alleggerisce, taglia la linea delle labbra, aggiunge le 12 forme |
| `dividi.py` con `pelle.py` | toglie le macchie di luce dipinte da Meshy, dà alla pelle i toni di una faccia, pori e barba; poi due pezzi: `Volto` (si muove) e `Panni` (casco e giubbotto, senza forme) |
| `cuoci_luce.py` | calcola la luce del palco sull'originale: ombre morbide, luce che passa sotto la pelle |
| `esporta.py` | texture, mappa degli occhi, ossa della testa e del busto, `.glb` e immagini accanto |

**La luce sta nei colori.** Sul palco non ci sono luci: `volto.gdshader` prende il colore già illuminato e ci aggiunge ciò che cambia muovendosi (riflessi, contorno, occhi, un ritocco quando la testa
gira). Così la pelle è la stessa nel browser, sul telefono e sul Mac, e al telefono costa poco. Le direzioni delle luci sono scritte in due posti che devono restare uguali: `pelle.luci()` e
`personaggi/palco/luce.gdshaderinc`. Chi cambia una luce ricuoce i volti e rifà gli sfondi sfocati, fatti con ciò che c'è nel gioco:
`ponte.py usa godot/personaggi/palco/ponte-usa.webp` (e `giap`) e `ponte.py campo-usa godot/personaggi/palco/campo-usa.webp` (e `campo-giap`).

Trappole: Blender 5.3 crea le forme già accese, e la luce si cuoceva su una smorfia; Meshy ha i punti doppi lungo i tagli della mappa, e la pelle veniva a toppe; senza riflessi Blender scrive
ruvidezza 1 dappertutto; Godot non riprende le immagini da un `.glb` rifatto se accanto ci sono quelle di prima (le scrive `esporta.py`).

`foto.py` fotografa le forme in Blender; `prove/personaggi/foto_volto.tscn` fotografa chi parla nel gioco a istanti precisi.
`occhi.py usa` disegna le due texture degli occhi (contorno delle palpebre e iride): non serve l'originale, i punti del contorno sono scritti dentro.
Un volto nuovo chiede una riga in `MODELLI` (`volto.py`), una in `VOLTI` (`pelle.py`), i contorni in `OCCHI` (`occhi.py`) e, nella
scena `<id>.tscn`, `centri`, `raggio_iride`, `palpebra` e `fra_gli_occhi`: linea delle labbra, centro e larghezza degli occhi, ciglia.
Gli originali sono sul Mac di Davide in `AURORA PACIFIC/MODELLI TRAILER W5/`; non stanno nel repository.

Alla prima importazione Godot lascia le texture **senza compressione**: nei file `.webp.import` serve `compress/mode=2` e, per `_normali`, `compress/normal_map=1`.

## Che cosa serve scaricare

| Strumento | Dove | Licenza |
|---|---|---|
| Qwen3-TTS 12Hz 1.7B (VoiceDesign, Base): le voci del gioco dal 22/12 | huggingface.co/Qwen, pacchetto `qwen-tts` | Apache 2.0 |
| faster-whisper `small` (solo per riascoltare, non entra nel gioco) | github.com/SYSTRAN/faster-whisper | MIT |
| Kokoro-82M v1.0 (`kokoro-v1.0.onnx`, `voices-v1.0.bin`) | Release `model-files-v1.0` di github.com/thewh1teagle/kokoro-onnx | modello Apache 2.0, programma MIT |
| Rhubarb Lip Sync 1.14.0 | Release di github.com/DanielSWolf/rhubarb-lip-sync | MIT |
| misaki con fugashi, jaconv, mojimoji, unidic-lite (lettura del giapponese) | pypi.org/project/misaki | Apache 2.0, MIT, BSD |
| pocketsphinx (solo per `ascolta.py`) | pypi.org/project/pocketsphinx | BSD |
| Blender 5.3 come modulo Python (`pip install bpy`) | pypi.org/project/bpy | GPL (vale per il programma, non per ciò che produce) |
