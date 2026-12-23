#!/usr/bin/env bash
# Il controllo unico del G4 su tutte le missioni: nel motore vero almeno 6 vittorie su 8 a mano media (bravura 0.5) e nessuna a mani
# ferme (bravura 0: vola dritto e basta), 8 semi ciascuna, difficoltà media. Una partita dura circa un minuto: 80 missioni sono
# più di 5 ore su 4 processori, perciò su GitHub si divide in parti (.github/workflows/godot-passata-missioni.yml).
#   strumenti/campagna/tutte.sh                 tutte
#   PARTE=3/16 strumenti/campagna/tutte.sh      una parte sola
#   strumenti/campagna/tutte.sh op1-m1 op7-g2   quelle nominate
# Stampa una riga «PASSATA» per missione ed esce con 1 se qualcuna non passa.
set -euo pipefail
qui="$(cd "$(dirname "$0")/../.." && pwd)"; export GODOT="${GODOT_BIN:-godot}" qui
if [ $# -gt 0 ]; then missioni=("$@"); else
  mapfile -t missioni < <(ls "$qui"/dati/campagna/missioni/*.json | xargs -n1 basename | sed 's/\.json$//' | sort -V)
  p="${PARTE:-1/1}"; missioni=($(printf '%s\n' "${missioni[@]}" | awk -v i="${p%/*}" -v n="${p#*/}" '(NR - 1) % n == i - 1'))
fi
tmp="$(mktemp -d)"; export tmp; trap 'rm -rf "$tmp"' EXIT
for m in "${missioni[@]}"; do for b in 0.5 0; do for s in 1 2 3 4 5 6 7 8; do echo "$m $b $s"; done; done; done |
  xargs -P "${PROCESSI:-4}" -L1 bash -c '
    for giro in 1 2; do   # senza schermo Godot ogni tanto cade da solo: una partita senza esito si rigioca una volta
      r=$(timeout 900 "$GODOT" --headless --path "$qui" res://prove/nucleo/racconta.tscn -- --missione="$0" --bravura="$1" --seme="$2" --difficolta=medio --riassunto 2>&1 | grep -E "^esito|SCRIPT ERROR" | head -1 || true)
      [ -n "$r" ] && break
    done
    echo "${r:-nessun esito}" > "$tmp/$0_$1_$2"'
male=0
for m in "${missioni[@]}"; do
  medie=$(cat "$tmp/${m}_0.5_"* | grep -c "^esito vittoria" || true)
  ferme=$(cat "$tmp/${m}_0_"* | grep -c "^esito vittoria" || true)
  rotte=$(cat "$tmp/${m}_"* | grep -vc "^esito " || true)
  v=OK; { [ "$medie" -ge 6 ] && [ "$ferme" -eq 0 ] && [ "$rotte" -eq 0 ]; } || { v=NO; male=$((male + 1)); }
  echo "PASSATA $m medie $medie/8 ferme $ferme/8 rotte $rotte $v"
done
echo "PASSATA fine: ${#missioni[@]} missioni, $male non passano"
[ "$male" -eq 0 ]
