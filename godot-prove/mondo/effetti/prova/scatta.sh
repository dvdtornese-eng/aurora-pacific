#!/usr/bin/env bash
# Strisce degli effetti da vicino (usa gli stessi posti in coda di strumenti/scatta.sh).
#   effetti/prova/scatta.sh --foto=/tmp/x [--profilo=high] [--tipi=a,b] [--tempi=0.05,1.2] [--res 480x270]
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
RES=480x270; PROF=high; ALTRI=()
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES="$2"; shift 2;;
    --profilo=*) PROF="${1#*=}"; ALTRI+=("$1"); shift;;
    --foto=*) mkdir -p "${1#*=}"; ALTRI+=("$1"); shift;;
    *) ALTRI+=("$1"); shift;;
  esac
done
REND="$(sed -n 's/^renderer = &"\(.*\)"/\1/p' "$QUI/profili/$PROF.tres")"
export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json GALLIVM_PERF=no_aos_sampling,no_lod_ellipse
exec 8>/tmp/godot-posto-1.lock 9>/tmp/godot-posto-2.lock
until flock -n 8 || flock -n 9; do sleep 0.5; done
timeout "${SCADE:-300}" nice -n 5 xvfb-run -a -s "-screen 0 ${RES}x24" godot --path "$QUI" res://effetti/prova/prova_effetti.tscn \
  --rendering-method "$REND" --resolution "$RES" --audio-driver Dummy --windowed --fixed-fps 30 -- "${ALTRI[@]}" 2>&1 \
  | grep -v -E 'ALSA|snd_|audio_driver|^$|All audio drivers' || true
