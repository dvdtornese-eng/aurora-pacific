#!/usr/bin/env bash
# Tutti i controlli del progetto Godot, senza finestra:  godot/strumenti/prova.sh [parte del percorso di una prova]
# SALTA=campagna/prova_op1.gd,…: gruppi da non rifare, perché già provati con lo stesso motore e gli stessi dati (il resoconto li elenca)
# PARTE=2/5: solo una prova ogni cinque, per dividerle fra più macchine (godot-prove.yml)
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
# le prove si dividono fra più processi, ognuno prende la prossima libera: ricompila tutto (3 s) e usa una cartella personale sua
mkdir "$CASA/coda"
QUANTI="${PROCESSI:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}"; [ "$QUANTI" -gt 4 ] && QUANTI=4
for i in $(seq "$QUANTI"); do
	C="$CASA/$i"; mkdir -p "$C"
	HOME="$C" XDG_DATA_HOME="$C" XDG_CONFIG_HOME="$C" XDG_CACHE_HOME="$C" timeout "${SCADE:-1200}" "$GODOT" --headless --path "$QUI" \
		res://prove/esegui.tscn -- --coda="$CASA/coda" ${1:+--filtro="$1"} ${SALTA:+--salta="$SALTA"} ${PARTE:+--parte="$PARTE"} >"$CASA/prove-$i.log" 2>&1 &
done
wait
MALE=0
for i in $(seq "$QUANTI"); do
	sed 's/\r$//' "$CASA/prove-$i.log" | grep -v -E '^(Godot Engine|$|PROVE:)' | { [ "$i" = 1 ] && cat || grep -v -E 'si compilano|^  saltata'; } || true
	grep -q '^PROVE: PASS' "$CASA/prove-$i.log" || { MALE=1; grep '^PROVE:' "$CASA/prove-$i.log" || echo "  FAIL  processo $i senza verdetto (crollato o oltre ${SCADE:-1200} s)"; }
done
grep -h '^PROVE:' "$CASA"/prove-*.log | awk -v male="$MALE" '{ gsub(",", ""); p += $4; c += $6; f += $8 } END { printf "PROVE: %s · %d prove, %d controlli, %d fallite\n", male ? "FAIL" : "PASS", p - NR + 1, c, f }'
exit "$MALE"
