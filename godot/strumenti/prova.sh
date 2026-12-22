#!/usr/bin/env bash
# Tutti i controlli del progetto Godot, senza finestra:  godot/strumenti/prova.sh [parte del percorso di una prova]
# Prima la struttura (Node, un secondo), poi Godot: importa, compila tutto, esegue le prove. Esce con 0 solo se tutto passa.
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT_BIN:-$(command -v godot || true)}"
[ -n "$GODOT" ] || { echo "Godot 4.8 non trovato: metti il percorso in GODOT_BIN" >&2; exit 3; }
case "$("$GODOT" --version 2>/dev/null)" in 4.8.*) ;; *) echo "Serve Godot 4.8, questo è: $("$GODOT" --version 2>/dev/null) ($GODOT)" >&2; exit 3;; esac   # con un altro numero riscrive i file .import
node "$QUI/strumenti/controlla-struttura.mjs"
node "$QUI/strumenti/prova-controlli.mjs"   # e i controlli stessi si accorgono degli errori?
# cartella personale finta: le prove non leggono e non toccano le impostazioni di chi le lancia
CASA="$(mktemp -d)"; trap 'rm -rf "$CASA"' EXIT
export HOME="$CASA" XDG_DATA_HOME="$CASA" XDG_CONFIG_HOME="$CASA" XDG_CACHE_HOME="$CASA"
"$GODOT" --headless --path "$QUI" --import >"$CASA/import.log" 2>&1 || { tail -30 "$CASA/import.log"; exit 1; }
if grep -E '^(ERROR|SCRIPT ERROR|SHADER ERROR)' "$CASA/import.log"; then echo "PROVE: FAIL · errori durante l'importazione"; exit 1; fi
set +e
timeout "${SCADE:-600}" "$GODOT" --headless --path "$QUI" res://prove/esegui.tscn -- ${1:+--filtro="$1"} >"$CASA/prove.log" 2>&1
USCITA=$?
set -e
sed 's/\r$//' "$CASA/prove.log" | grep -v -E '^(Godot Engine|$)'
[ "$USCITA" = 0 ] && grep -q '^PROVE: PASS' "$CASA/prove.log"
