#!/usr/bin/env bash
# Esegue la scena di prova da riga di comando, con la scheda grafica se c'è, altrimenti col processore (cloud, senza schermo).
#   strumenti/scatta.sh [--res 960x540] [--renderer forward_plus|mobile] [--passo FPS] [opzioni di prove/prova.gd …]
#   es.: strumenti/scatta.sh --res 640x360 --profilo=high --solo=cielo,oceano --inquadrature=mare-basso --foto=/tmp/foto
# Il renderer, se non lo si dice, è quello scritto nel profilo. Nel cloud girano al massimo DUE Godot insieme (4 processori).
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$(command -v godot || true)}"
[ -n "$GODOT" ] || { echo "Godot non trovato: metti il percorso in GODOT=" >&2; exit 2; }
RES=1280x720; REND=""; PASSO=15; PROF=high; FILM=""; ALTRI=()
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES="$2"; shift 2;;
    --renderer) REND="$2"; shift 2;;
    --passo) PASSO="$2"; shift 2;;
    --uscita) FILM="$2"; shift 2;;   # registra un filmato (.ogv o .avi) invece di mostrare la finestra
    --profilo=*) PROF="${1#*=}"; ALTRI+=("$1"); shift;;
    --foto=*) mkdir -p "${1#*=}"; ALTRI+=("--foto=$(cd "${1#*=}" && pwd)"); shift;;
    *) ALTRI+=("$1"); shift;;
  esac
done
[ -n "$REND" ] || REND="$(sed -n 's/^renderer = &"\(.*\)"/\1/p' "$QUI/profili/$PROF.tres")"
COMANDO=("$GODOT" --path "$QUI" --rendering-method "$REND" --resolution "$RES" --audio-driver Dummy --windowed)
# con le foto il tempo avanza a passi fissi (stesso risultato a ogni giro); con le misure scorre davvero e senza vsync
case " ${ALTRI[*]-} " in *" --misura="*) COMANDO+=(--disable-vsync);; *) COMANDO+=(--fixed-fps "$PASSO");; esac
if [ -n "$FILM" ]; then COMANDO+=(--write-movie "$FILM"); ALTRI+=(--filmato); fi
if [ "$(uname)" = Linux ] && [ ! -e /dev/dri ] && [ -f /opt/lavapipe/lvp_icd.json ]; then
  export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json GALLIVM_PERF=no_aos_sampling,no_lod_ellipse
  # due posti: si prende il primo libero
  exec 8>/tmp/godot-posto-1.lock 9>/tmp/godot-posto-2.lock
  until flock -n 8 || flock -n 9; do sleep 0.5; done
  COMANDO=(timeout "${SCADE:-170}" nice -n 5 xvfb-run -a -s "-screen 0 ${RES}x24" "${COMANDO[@]}")
fi
[ -d "$QUI/.godot/imported" ] || "$GODOT" --headless --path "$QUI" --import >/dev/null 2>&1 || true
"${COMANDO[@]}" -- ${ALTRI[@]+"${ALTRI[@]}"} 2>&1 | grep -v -E 'ALSA|snd_|audio_driver|^$|All audio drivers' || true
exit "${PIPESTATUS[0]}"
