#!/usr/bin/env bash
# Esegue una scena di prova da riga di comando, con la scheda grafica se c'è, altrimenti col processore (cloud, senza schermo).
#   strumenti/scatta.sh [--res 960x540] [--renderer forward_plus|mobile|gl_compatibility] [--passo FPS] [--scena res://…] [opzioni della scena …]
#   es.: strumenti/scatta.sh --res 960x540 --profilo=high --inquadrature=scoppio-aria --striscia=0.05,0.15,0.3,0.6,1.2,2.5 --foto=/tmp/foto
# Chi lavora insieme ad altri mette CHI=nome: il progetto viene copiato in /tmp/fx-<nome>/ e gira da lì, così le cache di
# Godot non si pestano i piedi. Nel cloud girano al massimo DUE Godot insieme (4 processori): chi arriva dopo aspetta.
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$(command -v godot || true)}"
[ -n "$GODOT" ] || { echo "Godot non trovato: metti il percorso in GODOT=" >&2; exit 2; }
RES=960x540; REND=""; PASSO=30; PROF=high; SCENA="res://prove/prova.tscn"; ALTRI=()
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES="$2"; shift 2;;
    --renderer) REND="$2"; shift 2;;
    --passo) PASSO="$2"; shift 2;;
    --scena) SCENA="$2"; shift 2;;
    --profilo=*) PROF="${1#*=}"; ALTRI+=("$1"); shift;;
    --foto=*) mkdir -p "${1#*=}"; ALTRI+=("--foto=$(cd "${1#*=}" && pwd)"); shift;;
    *) ALTRI+=("$1"); shift;;
  esac
done
if [ -n "${CHI:-}" ]; then
  mkdir -p "/tmp/fx-$CHI"
  rsync -a --delete --exclude .godot --exclude forno --exclude documenti --exclude '*.uid' "$QUI/" "/tmp/fx-$CHI/"
  PROG="/tmp/fx-$CHI"
else PROG="$QUI"; fi
[ -n "$REND" ] || REND="$(sed -n 's/^renderer = &"\(.*\)"/\1/p' "$PROG/profili/$PROF.tres")"
# l'importazione rifà solo i file cambiati
"$GODOT" --headless --path "$PROG" --import 2>&1 | grep -E 'SCRIPT ERROR|SHADER ERROR|Parse Error|ERROR: Failed' || true
COMANDO=("$GODOT" --path "$PROG" --rendering-method "$REND" --resolution "$RES" --audio-driver Dummy --windowed)
# con le foto il tempo avanza a passi fissi (stesso risultato a ogni giro); con le misure scorre davvero e senza vsync
case " ${ALTRI[*]-} " in *" --misura="*) COMANDO+=(--disable-vsync);; *) COMANDO+=(--fixed-fps "$PASSO");; esac
if [ "$(uname)" = Linux ] && [ ! -e /dev/dri ]; then
  export VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json}" GALLIVM_PERF=no_aos_sampling,no_lod_ellipse
  exec 8>/tmp/godot-posto-1.lock 9>/tmp/godot-posto-2.lock
  until flock -n 8 || flock -n 9; do sleep 0.3; done
  COMANDO=(timeout "${SCADE:-240}" nice -n 5 xvfb-run -a -s "-screen 0 ${RES}x24" "${COMANDO[@]}")
fi
"${COMANDO[@]}" "$SCENA" -- "${ALTRI[@]}" 2>&1 | grep -v -E 'ALSA|snd_|audio_driver|^$|All audio drivers|^Godot Engine|^Vulkan |xkbcommon' || true
exit "${PIPESTATUS[0]}"
