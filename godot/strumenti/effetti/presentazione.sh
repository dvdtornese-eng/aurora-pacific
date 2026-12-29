#!/usr/bin/env bash
# Comprime gli originali del video di presentazione per la pagina del gioco (strumenti/web/presentazione): due passate, peso deciso prima.
#   strumenti/effetti/presentazione.sh ORIZZONTALE.mp4 VERTICALE.mp4 [CARTELLA_DI_USCITA]
# Gli originali li fa trailer.sh, meglio se grandi 1920x1080 e 1080x1920: rimpiccioliti a 1280x720 e 720x1280 i bordi escono puliti.
# Regole della pagina: H.264 yuv420p, 30 al secondo, AAC, faststart, 6 MB al massimo, prima immagine in webp sotto 120 kB.
# Le controlla prove/effetti/prova_presentazione.gd.
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
[ $# -ge 2 ] || { echo "servono l'originale orizzontale e quello verticale" >&2; exit 2; }
USCITA="${3:-$QUI/strumenti/web/presentazione}"; mkdir -p "$USCITA"
FFMPEG="${FFMPEG:-ffmpeg}"
PESO="${PESO:-5700000}"                                        # byte: resta margine sui 6 MB
LAVORO="$(mktemp -d)"; trap 'rm -rf "$LAVORO"' EXIT

comprimi() {                                                   # originale, nome, misura
  local durata kb
  durata="$({ "$FFMPEG" -hide_banner -i "$1" 2>&1 || true; } | sed -n 's/.*Duration: \([0-9:.]*\).*/\1/p' | awk -F: '{print $1*3600+$2*60+$3}')"
  kb="$(awk -v p="$PESO" -v d="$durata" 'BEGIN{print int((p*8/d-128000-4000)/1000)}')"
  local video=(-map 0:v:0 -vf "scale=${3/x/:}:flags=lanczos" -r 30 -c:v libx264 -preset veryslow -profile:v high -level:v 4.0 -pix_fmt yuv420p
    -b:v "${kb}k" -maxrate "$((kb * 3))k" -bufsize "$((kb * 6))k" -g 150 -aq-mode 3 -psy-rd "0.9:0.1"
    -color_primaries bt709 -color_trc bt709 -colorspace bt709)
  "$FFMPEG" -v error -y -i "$1" "${video[@]}" -pass 1 -passlogfile "$LAVORO/$2" -an -f mp4 /dev/null
  "$FFMPEG" -v error -y -i "$1" "${video[@]}" -pass 2 -passlogfile "$LAVORO/$2" -map 0:a:0 -c:a aac -b:a 128k -ar 48000 -movflags +faststart "$USCITA/$2.mp4"
  # la copia per iPhone, iPad e Mac: HEVC, etichetta hvc1
  "$FFMPEG" -v error -y -i "$1" -map 0:v:0 -vf "scale=${3/x/:}:flags=lanczos" -r 30 -c:v libx265 -preset slow -crf 28 -tag:v hvc1 -pix_fmt yuv420p -x265-params log-level=error -map 0:a:0 -c:a aac -b:a 128k -ar 48000 -movflags +faststart "$USCITA/$2-hevc.mp4"
  # la prima immagine: quella del video compresso, così quando parte non si vede il cambio
  "$FFMPEG" -v error -y -i "$USCITA/$2.mp4" -frames:v 1 "$LAVORO/$2.png"
  python3 - "$LAVORO/$2.png" "$USCITA/$2.webp" <<'PY'
import os, sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGB")
for q in range(88, 40, -4):
    im.save(sys.argv[2], quality=q, method=6)
    if os.path.getsize(sys.argv[2]) <= 110_000:
        break
PY
  echo "PRONTO: $USCITA/$2.mp4 $(wc -c < "$USCITA/$2.mp4") byte, ${kb} kbit/s; $2.webp $(wc -c < "$USCITA/$2.webp") byte"
}
comprimi "$1" orizzontale 1280x720 & A=$!
comprimi "$2" verticale 720x1280 & B=$!
wait "$A" && wait "$B"
