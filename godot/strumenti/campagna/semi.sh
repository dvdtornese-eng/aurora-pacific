#!/usr/bin/env bash
# Una missione giocata nel motore vero, senza grafica, dal pilota di prova: quante volte la vince.
#   strumenti/campagna/semi.sh op7-m1 [bravure, di partenza "0.5 0"] [semi, di partenza 8] [difficoltà, di partenza medio]
# È pronta quando a bravura 0.5 si vince almeno 6 volte su 8 e a 0 (vola dritto e basta) mai. PROCESSI=2 se la macchina è occupata.
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"; m="$1"; export GODOT="${GODOT_BIN:-godot}" qui m d="${4:-medio}"
for b in ${2:-0.5 0}; do for s in $(seq 1 "${3:-8}"); do echo "$b $s"; done; done | xargs -P "${PROCESSI:-4}" -L1 bash -c '
  r=$("$GODOT" --headless --path "$qui" res://prove/nucleo/racconta.tscn -- --missione="$m" --bravura="$0" --seme="$1" --difficolta="$d" --riassunto 2>&1 | grep -E "^esito|SCRIPT ERROR" || echo "nessun esito")
  echo "bravura $0 seme $1  ${r:0:90}"' | sort -V | tee /dev/stderr | awk '{ n[$2]++; v[$2] += /esito vittoria/ } END { for (b in n) printf "== bravura %s: vinte %d su %d\n", b, v[b], n[b] }'
