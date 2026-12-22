#!/usr/bin/env bash
# Rifà i fogli di acqua, terra e minuti (seme fisso: il risultato è sempre lo stesso).
# uso: forno/schizzi.sh [minuti] [acqua] [terra]     (senza argomenti: tutti e tre)
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
SCARTI="${SCARTI:-/tmp/forno-schizzi}"
FOGLI="$QUI/../effetti/fogli"
mkdir -p "$SCARTI" "$FOGLI"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-2}"
COSE=("$@")
[ ${#COSE[@]} -gt 0 ] || COSE=(minuti acqua terra)
nice g++ -std=c++17 -O3 -march=native -ffast-math -fopenmp -I "$QUI" -o "$SCARTI/schizzi" "$QUI/schizzi.cpp"
for c in "${COSE[@]}"; do
	inizio=$(date +%s)
	nice "$SCARTI/schizzi" "$c" "$SCARTI" 2>"$SCARTI/$c.log"
	tail -n 1 "$SCARTI/$c.log"
	nice python3 "$QUI/schizzi_converti.py" "$SCARTI" "$FOGLI" "$c"
	echo "$c: $(($(date +%s) - inizio)) s"
done
