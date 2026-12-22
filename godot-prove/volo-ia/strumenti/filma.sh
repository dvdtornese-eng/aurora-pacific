#!/usr/bin/env bash
# Filma la scena senza scheda grafica: schermo virtuale, disegno software, Movie Maker di Godot, poi ffmpeg.
# Uso: strumenti/filma.sh [nome] [secondi] [LARGHxALT] [argomenti per la scena, es. --da=9]
#   RENDER=vulkan (predefinito: renderer mobile con lavapipe, pacchetto mesa-vulkan-drivers) oppure RENDER=gl
#   (compatibility con llvmpipe)
set -euo pipefail
prova="$(cd "$(dirname "$0")/.." && pwd)"
nome="${1:-dimostrazione}"
secondi="${2:-14}"
misura="${3:-1280x720}"
shift $(( $# > 3 ? 3 : $# ))
fps=30
case "${RENDER:-vulkan}" in
	gl) disegno=(--rendering-method gl_compatibility --rendering-driver opengl3) ;;
	vulkan) disegno=(--rendering-method mobile --rendering-driver vulkan) ;;
	*) echo "RENDER deve essere gl oppure vulkan" >&2; exit 1 ;;
esac
for c in godot xvfb-run ffmpeg; do
	command -v "$c" >/dev/null || { echo "Manca $c" >&2; exit 1; }
done
[ -f "$prova/scena/modelli/giocatore-f4u.scn" ] || "$prova/strumenti/prendi-modelli.sh"
uscite="$prova/uscite"
fotogrammi="$uscite/$nome"
rm -rf "$fotogrammi"
mkdir -p "$fotogrammi"
inizio=$(date +%s)
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s "-screen 0 ${misura}x24" godot --path "$prova" "${disegno[@]}" \
	--audio-driver Dummy --resolution "$misura" --write-movie "$fotogrammi/f.png" --fixed-fps $fps \
	--quit-after "$(awk "BEGIN{print int($secondi*$fps)}")" -- "$@" 2>&1 | tee "$uscite/$nome.log"
ffmpeg -y -loglevel error -framerate $fps -i "$fotogrammi/f%08d.png" -c:v libx264 -preset slow -crf 19 -pix_fmt yuv420p \
	-movflags +faststart "$uscite/$nome.mp4"
quanti=$(ls "$fotogrammi"/*.png | wc -l)
echo "Fatto: $uscite/$nome.mp4 ($quanti fotogrammi, $(( $(date +%s) - inizio )) s in tutto)"
