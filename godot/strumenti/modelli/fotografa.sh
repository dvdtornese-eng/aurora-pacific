#!/usr/bin/env bash
# Foto di un modello com'è nel gioco: fotografa.sh aereo/a6m /cartella/foto [--livrea=… --carrello=1 --profilo=mobile --lontano --viste=…]
# Serve GODOT_BIN; senza schermo usa xvfb-run con OpenGL. Misura: LATO=1600x900
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"; mezzo="$1"; foto="$(realpath -m "$2")"; shift 2; mkdir -p "$foto"
schermo=(); [ -n "${DISPLAY:-}" ] || [ "$(uname)" = Darwin ] || schermo=(xvfb-run -a -s "-screen 0 2600x1600x24")
"${schermo[@]}" "${GODOT_BIN:-godot}" --path "$qui" --rendering-driver opengl3 --audio-driver Dummy --resolution "${LATO:-1600x900}" \
  res://prove/modelli/foto_modello.tscn -- --mezzo="$mezzo" --foto="$foto" "$@" 2>&1 | grep -E "FOTO|ERROR|WARNING|at:" || true
