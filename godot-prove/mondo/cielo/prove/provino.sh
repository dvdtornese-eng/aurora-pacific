#!/usr/bin/env bash
# Provino del cielo: striscia di 8 ore, o confronto delle mappature dei toni.
#   cielo/prove/provino.sh [--res 480x270] [--profilo=high] --modo=ore|toni|uno --foto=FILE.png
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
RES=480x270; PROF=high; ALTRI=()
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES="$2"; shift 2;;
    --profilo=*) PROF="${1#*=}"; ALTRI+=("$1"); shift;;
    *) ALTRI+=("$1"); shift;;
  esac
done
REND="$(sed -n 's/^renderer = &"\(.*\)"/\1/p' "$QUI/profili/$PROF.tres")"
COMANDO=("${GODOT:-godot}" --path "$QUI" --rendering-method "$REND" --resolution "$RES" --audio-driver Dummy --windowed --fixed-fps 15 res://cielo/prove/provino.tscn)
if [ "$(uname)" = Linux ] && [ ! -e /dev/dri ] && [ -f /opt/lavapipe/lvp_icd.json ]; then
  export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json GALLIVM_PERF=no_aos_sampling,no_lod_ellipse
  exec 8>/tmp/godot-posto-1.lock 9>/tmp/godot-posto-2.lock
  until flock -n 8 || flock -n 9; do sleep 0.5; done
  COMANDO=(timeout "${SCADE:-280}" nice -n 5 xvfb-run -a -s "-screen 0 ${RES}x24" "${COMANDO[@]}")
fi
"${COMANDO[@]}" -- "${ALTRI[@]}" 2>&1 | grep -v -E 'ALSA|snd_|audio_driver|^$|All audio drivers' || true
