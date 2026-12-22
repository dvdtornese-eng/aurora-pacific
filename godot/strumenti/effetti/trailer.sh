#!/usr/bin/env bash
# Gira e monta il video di presentazione: ogni fotogramma del motore vero, poi musica e suoni messi dove succedono le cose.
#   strumenti/effetti/trailer.sh [--res 1280x720] [--fps 120] [--profilo=high] [--riprese=1,4] [--fitte=3,13] [--solo-montaggio] [--fogli] CARTELLA
#   in piedi per il telefono: --res 720x1280 (le inquadrature sono altre, scritte in trailer.json, non un ritaglio)
# Si disegnano --fps fotogrammi al secondo (30, 60, 120, 240) e si fondono a gruppi nei 30 del video finito: è il mosso vero di una cinepresa,
# e a parità di peso il video compresso esce più pulito. Senza scheda grafica bastano 30 o 60.
# `--fitte`: le riprese dove un aereo passa a pochi metri si disegnano quattro volte più fitte e si fondono subito a quattro a quattro, se no
# l'ala che attraversa lo schermo si vede a gradini.
# In CARTELLA restano `fotogrammi/fNNNNN.jpg`: se il giro si ferma si rilancia uguale e riprende da dove era. Per rifare una ripresa si
# cancellano i suoi fotogrammi. `--fogli` stampa dieci fotogrammi al secondo di ogni ripresa, per guardarli tutti.
# Il risultato è l'originale di alta qualità, `trailer-RES.mp4`: lo comprime per la pagina strumenti/effetti/presentazione.sh.
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
RES=1280x720; FPS=120; PROF=high; RIPRESE=""; FITTE=""; SOLO=0; FOGLI=0; CARTELLA=""
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES="$2"; shift 2;;
    --fps) FPS="$2"; shift 2;;
    --profilo=*) PROF="${1#*=}"; shift;;
    --riprese=*) RIPRESE="$1"; shift;;
    --fitte=*) FITTE="${1#*=}"; shift;;
    --solo-montaggio) SOLO=1; shift;;
    --fogli) FOGLI=1; shift;;
    *) CARTELLA="$1"; shift;;
  esac
done
[ -n "$CARTELLA" ] || { echo "manca la cartella di uscita" >&2; exit 2; }
[ $((FPS % 30)) = 0 ] || { echo "--fps deve essere un multiplo di 30" >&2; exit 2; }
mkdir -p "$CARTELLA/fotogrammi"; CARTELLA="$(cd "$CARTELLA" && pwd)"
GODOT="${GODOT_BIN:-$(command -v godot || true)}"
FFMPEG="${FFMPEG:-ffmpeg}"
SCENA=res://effetti/trailer/trailer.tscn
PIEDI=""; [ "${RES%x*}" -lt "${RES#*x}" ] && PIEDI="--in-piedi"
"$GODOT" --headless --path "$QUI" "$SCENA" -- $PIEDI --fps="$FPS" --suoni="$CARTELLA/suoni.json" >/dev/null 2>&1
# gira QUALI_RIPRESE FOTOGRAMMI_AL_SECONDO DOVE: un Godot per mappa, così le isole si montano una volta sola
gira() {
  local MAPPA
  mkdir -p "$3"
  for MAPPA in $("$GODOT" --headless --path "$QUI" "$SCENA" -- --mappe $1 2>/dev/null | sed -n 's/^MAPPA //p'); do
    SCENA="$SCENA" SCADE="${SCADE:-7000}" bash "$QUI/strumenti/mondo/scatta.sh" --res "$GRANDE" --passo 60 --profilo="$PROF" $1 --mappa="$MAPPA" --fps="$2" \
      --ritaglio="$RES" --fotogrammi="$3"
  done
}
if [ "$SOLO" = 0 ]; then
  # un sedicesimo in più per lato, poi si ritaglia: la grana delle nuvole ai bordi resta fuori
  GRANDE="$((${RES%x*} * 17 / 16 / 2 * 2))x$((${RES#*x} * 17 / 16 / 2 * 2))"
  if [ -n "$FITTE" ]; then
    # quelle già fuse si saltano; le altre restano in `fitti` finché non sono complete, così un giro interrotto riprende
    MANCANO="$(python3 "$QUI/strumenti/effetti/trailer_fitte.py" "$CARTELLA" "$FITTE" --mancano)"
    if [ -n "$MANCANO" ]; then
      gira "--riprese=$MANCANO" $((FPS * 4)) "$CARTELLA/fitti"
      python3 "$QUI/strumenti/effetti/trailer_fitte.py" "$CARTELLA" "$MANCANO"
    fi
  fi
  gira "$RIPRESE" "$FPS" "$CARTELLA/fotogrammi"
fi
python3 "$QUI/strumenti/effetti/trailer_audio.py" "$CARTELLA/suoni.json" "$CARTELLA/colonna.wav"
python3 - "$CARTELLA" "$FOGLI" <<'PY'
import json, sys
from pathlib import Path
d, fogli = Path(sys.argv[1]), sys.argv[2] == "1"
s = json.loads((d / "suoni.json").read_text())
fps = s["fps"]
if fogli:
    from PIL import Image, ImageDraw
    for r in s["riprese"]:
        quali = [i for i in range(r["primo"], r["fine"], fps // 10) if (d / f"fotogrammi/f{i:05d}.jpg").exists()]
        if not quali:
            continue
        im = [Image.open(d / f"fotogrammi/f{i:05d}.jpg") for i in quali]
        larga = 480 if im[0].width > im[0].height else 240
        alta = round(im[0].height * larga / im[0].width)
        col = 1920 // larga
        f = Image.new("RGB", (larga * col, alta * -(-len(im) // col)))
        for k, x in enumerate(im):
            x = x.resize((larga, alta), Image.LANCZOS)
            ImageDraw.Draw(x).text((5, 4), f"{r['numero']}  {quali[k] / fps:.2f}", fill=(255, 235, 90))
            f.paste(x, (k % col * larga, k // col * alta))
        f.save(d / f"foglio-{r['numero']}.jpg", quality=88)
PY
python3 "$QUI/strumenti/effetti/trailer_controlla.py" "$CARTELLA"      # un fotogramma che manca, vuoto o con la grana: non si monta
NOME="$CARTELLA/trailer-$RES.mp4"
N=$((FPS / 30))
# Ogni fotogramma finito è la media dei primi M disegnati nel suo trentesimo, poco più della metà: l'otturatore a 180 gradi del cinema, mosso
# ma nitido. Gli stacchi cadono sempre fra un gruppo e l'altro. A 60 non si fonde: due immagini sole si vedrebbero doppie.
M=$(((N * 5 + 7) / 8)); [ "$N" -lt 4 ] && M=1
FONDI=""; [ "$N" -gt 1 ] && FONDI="tmix=frames=$M,select='eq(mod(n\\,$N)\\,$((M - 1)))',setpts=N/30/TB,"
"$FFMPEG" -v error -y -framerate "$FPS" -i "$CARTELLA/fotogrammi/f%05d.jpg" -i "$CARTELLA/colonna.wav" \
  -vf "${FONDI}scale=in_range=full:out_range=tv:out_color_matrix=bt709" -r 30 -frames:v "$(python3 -c "import json;s=json.load(open('$CARTELLA/suoni.json'));print(s['riprese'][-1]['fine']*30//s['fps'])")" \
  -c:v libx264 -preset slow -crf 14 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -c:a aac -b:a 256k -movflags +faststart "$NOME"
echo "VIDEO: $NOME ($(wc -c < "$NOME") byte)"
