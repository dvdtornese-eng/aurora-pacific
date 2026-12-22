#!/usr/bin/env bash
# Cuoce i fogli animati di fuoco e fumo: compila il simulatore, simula, disegna, scrive in effetti/fogli/.
#   forno/fluidi.sh                    tutti (scoppio fumo flak fiamma)
#   forno/fluidi.sh scoppio [chiave=valore ...]   uno solo, magari con parametri di prova (n=64 = veloce)
# Seme fisso: rifarlo dà lo stesso risultato. Processori: OMP_NUM_THREADS (di partenza 3). Appoggio: GREZZI (/tmp/forno-fluidi/grezzi).
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"; GREZZI="${GREZZI:-/tmp/forno-fluidi/grezzi}"; USCITA="${USCITA:-$QUI/../effetti/fogli}"
export OMP_NUM_THREADS="${OMP_NUM_THREADS:-3}" OMP_WAIT_POLICY="${OMP_WAIT_POLICY:-passive}"
mkdir -p "$QUI/bin" "$GREZZI" "$USCITA"
if [ ! -x "$QUI/bin/fluidi" ] || [ "$QUI/fluidi.cpp" -nt "$QUI/bin/fluidi" ]; then
  g++ -std=c++17 -O3 -march=x86-64-v3 -ffast-math -fopenmp -Wno-unknown-pragmas -o "$QUI/bin/fluidi" "$QUI/fluidi.cpp"
fi
# opzioni di impacchettamento: calore = gamma,forza,soglia; perno e raggio (metri, metà lato della griglia)
declare -A FOGLIO=(
  [scoppio]="--calore 0.5,0.28,0.18 --perno 0.51,0.505 --raggio 10"
  [fumo]="--calore 0.5,0,0 --perno 0.43,0.56 --raggio 6"
  [flak]="--calore 0.5,2.2,0.2 --perno 0.455,0.5 --raggio 6"
  [fiamma]="--calore 0.5,0.26,0.05 --perno 0.5,0.90 --perno-basso --raggio 3"
)
CHI=(scoppio fumo flak fiamma); [ $# -gt 0 ] && { CHI=("$1"); shift; }
for f in "${CHI[@]}"; do
  [ -n "${FOGLIO[$f]:-}" ] || { echo "foglio ignoto: $f" >&2; exit 2; }
  nice -n 5 "$QUI/bin/fluidi" "$f" "$GREZZI" "$@"
  nice -n 5 python3 "$QUI/fluidi_fogli.py" "$GREZZI" "$f" "$USCITA" ${FOGLIO[$f]}
  rm -f "$GREZZI/$f.img" "$GREZZI/$f.moto"
done
