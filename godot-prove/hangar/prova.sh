#!/usr/bin/env bash
# Prova dell'hangar con un comando: prepara i modelli, importa, controlla coi due renderer. «prova.sh foto» rifà anche le foto.
set -uo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
GODOT="${GODOT:-/opt/godot/godot}"
export VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json}"
"$QUI/prepara-modelli.sh" || exit 1
timeout 300 "$GODOT" --headless --path "$QUI" --import >/dev/null 2>&1
esito=0
lancia() { timeout 400 xvfb-run -a -s "-screen 0 1600x1300x24" "$GODOT" --path "$QUI" --audio-driver Dummy --rendering-method "$1" "${@:2}" 2>&1; }
for r in gl_compatibility mobile; do
  uscita="$(lancia "$r" -s res://prova.gd)"; codice=$?
  echo "$uscita" | grep -v -E "^$|V-Sync|set_use_vsync|^Godot Engine|^OpenGL|^Vulkan"
  if [ $codice -ne 0 ] || echo "$uscita" | grep -q "SCRIPT ERROR"; then esito=1; fi
  if [ "${1:-}" = "foto" ]; then
    n=compat; [ "$r" = mobile ] && n=mobile
    lancia "$r" -s res://foto.gd -- "$n" | grep -E "foto/|ERROR"
  fi
done
[ $esito -eq 0 ] && echo "ESITO: VERDE" || echo "ESITO: ROSSO"
exit $esito
