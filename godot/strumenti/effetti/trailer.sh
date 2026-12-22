#!/usr/bin/env bash
# Gira e monta il trailer: ogni fotogramma del motore vero, poi musica e suoni messi dove succedono le cose.
#   strumenti/effetti/trailer.sh [--res 1920x1080] [--profilo=high] [--riprese=1,4] [--solo-montaggio] [--fogli] CARTELLA
#   in piedi per il telefono: --res 1080x1920 (le inquadrature sono altre, scritte in trailer.json, non un ritaglio)
# In CARTELLA restano `fotogrammi/fNNNN.jpg` (60 al secondo): se il giro si ferma si rilancia uguale e riprende da dove era. Per rifare
# una ripresa si cancellano i suoi fotogrammi. `--fogli` stampa un fotogramma ogni sei di ogni ripresa, per guardarli tutti.
# Con una scheda grafica si può filmare anche con Movie Maker: SCENA=res://effetti/trailer/trailer.tscn strumenti/mondo/scatta.sh --res … --passo 60 --uscita film.avi
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
RES=1920x1080; PROF=high; RIPRESE=""; SOLO=0; FOGLI=0; CARTELLA=""
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES="$2"; shift 2;;
    --profilo=*) PROF="${1#*=}"; shift;;
    --riprese=*) RIPRESE="$1"; shift;;
    --solo-montaggio) SOLO=1; shift;;
    --fogli) FOGLI=1; shift;;
    *) CARTELLA="$1"; shift;;
  esac
done
[ -n "$CARTELLA" ] || { echo "manca la cartella di uscita" >&2; exit 2; }
mkdir -p "$CARTELLA/fotogrammi"; CARTELLA="$(cd "$CARTELLA" && pwd)"
GODOT="${GODOT_BIN:-$(command -v godot || true)}"
SCENA=res://effetti/trailer/trailer.tscn
if [ "$SOLO" = 0 ]; then
  # un sedicesimo in più per lato lungo, poi si ritaglia: la grana delle nuvole ai bordi resta fuori
  GRANDE="$((${RES%x*} * 17 / 16 / 2 * 2))x$((${RES#*x} * 17 / 16 / 2 * 2))"
  SCENA="$SCENA" SCADE="${SCADE:-7000}" bash "$QUI/strumenti/mondo/scatta.sh" --res "$GRANDE" --passo 60 --profilo="$PROF" $RIPRESE --ritaglio="$RES" --fotogrammi="$CARTELLA/fotogrammi"
fi
PIEDI=""; [ "${RES%x*}" -lt "${RES#*x}" ] && PIEDI="--in-piedi"
"$GODOT" --headless --path "$QUI" "$SCENA" -- $PIEDI --suoni="$CARTELLA/suoni.json" >/dev/null 2>&1
python3 "$QUI/strumenti/effetti/trailer_audio.py" "$CARTELLA/suoni.json" "$CARTELLA/colonna.wav"
python3 - "$CARTELLA" "$FOGLI" <<'PY'
import json, sys
from pathlib import Path
d, fogli = Path(sys.argv[1]), sys.argv[2] == "1"
s = json.loads((d / "suoni.json").read_text())
if fogli:
    from PIL import Image, ImageDraw
    for r in s["riprese"]:
        quali = [i for i in range(round(r["da"] * 60), round((r["da"] + r["durata"]) * 60), 6) if (d / f"fotogrammi/f{i:04d}.jpg").exists()]
        if not quali:
            continue
        im = [Image.open(d / f"fotogrammi/f{i:04d}.jpg") for i in quali]
        larga = 480 if im[0].width > im[0].height else 240
        alta = round(im[0].height * larga / im[0].width)
        col = 1920 // larga
        f = Image.new("RGB", (larga * col, alta * -(-len(im) // col)))
        for k, x in enumerate(im):
            x = x.resize((larga, alta), Image.LANCZOS)
            ImageDraw.Draw(x).text((5, 4), f"{r['numero']}  {quali[k] / 60:.2f}", fill=(255, 235, 90))
            f.paste(x, (k % col * larga, k // col * alta))
        f.save(d / f"foglio-{r['numero']}.jpg", quality=88)
PY
python3 "$QUI/strumenti/effetti/trailer_controlla.py" "$CARTELLA"      # un fotogramma che manca, vuoto o con la grana: non si monta
NOME="$CARTELLA/trailer-$RES.mp4"
ffmpeg -v error -y -framerate 60 -i "$CARTELLA/fotogrammi/f%04d.jpg" -i "$CARTELLA/colonna.wav" -frames:v "$(python3 -c "import json;print(round(json.load(open('$CARTELLA/suoni.json'))['durata']*60))")" \
  -c:v libx264 -preset slow -crf 17 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -vf "scale=in_range=full:out_range=tv:out_color_matrix=bt709" -c:a aac -b:a 256k -movflags +faststart -shortest "$NOME"
ffprobe -v error -show_entries format=duration,size:stream=codec_name,width,height,r_frame_rate -of compact "$NOME"
