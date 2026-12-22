#!/usr/bin/env bash
# La vernice nel browser è uguale a quella di Mobile? tara_browser.sh [cartella delle foto] [--senza_ombre]  → una riga per punto, poi TARA: PASS o FAIL
# Da rifare quando cambiano cielo.gd, aria.gdshaderinc o vernice.gdshader. Serve GODOT_BIN; senza schermo usa xvfb-run.
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"; dove="$(realpath -m "${1:-$(mktemp -d)}")"; mkdir -p "$dove"
schermo=(); [ -n "${DISPLAY:-}" ] || [ "$(uname)" = Darwin ] || schermo=(xvfb-run -a -s "-screen 0 2600x1600x24")
for motore in "--rendering-method mobile" "--rendering-driver opengl3"; do
	"${schermo[@]}" "${GODOT_BIN:-godot}" --path "$qui" $motore --audio-driver Dummy --resolution 900x500 res://prove/modelli/tara_browser.tscn -- --dove="$dove" ${2:+"$2"} >"$dove/diario.txt" 2>&1 || true
	grep -E "^(SHADER |SCRIPT )?ERROR" "$dove/diario.txt" && exit 1
done
grep TARA "$dove/diario.txt"
grep -q "TARA: PASS" "$dove/diario.txt"
