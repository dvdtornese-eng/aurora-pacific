#!/usr/bin/env bash
# La Battaglia aperta è diventata più pesante? Confronta due versioni, nello stesso momento sulla stessa macchina, così il
# rumore si annulla: tempo di ogni quadro (media, 95 e 99 su cento) da computer e da telefono.
#   GODOT_BIN=… bash godot/strumenti/collaudi/prestazioni/scatti.sh PRIMA DOPO     (commit, rami o cartelle del progetto)
# Esce con 1 e scrive PEGGIORATO se DOPO costa più di PRIMA oltre il rumore. Dura 4-6 minuti con 4 processori.
# Non vede il disegno della scheda grafica né il motore del browser (quello lo controlla web/motore/controlla-motore.mjs).
set -euo pipefail
[ $# -eq 2 ] || { echo "uso: scatti.sh PRIMA DOPO" >&2; exit 2; }
: "${GODOT_BIN:?serve GODOT_BIN (Godot 4.8)}"
QUI="$(cd "$(dirname "$0")" && pwd)"; RADICE="$(cd "$QUI/../../../.." && pwd)"
LAVORO="${SCATTI_LAVORO:-${TMPDIR:-/tmp}/aurora-scatti}"; FINO="${FINO:-120}"
mkdir -p "$LAVORO"
TOLTI=()
pulisci() { for d in "${TOLTI[@]:-}"; do [ -n "$d" ] && git -C "$RADICE" worktree remove --force "$d" >/dev/null 2>&1 || true; done; }
trap pulisci EXIT
prepara() {   # $1 = commit o cartella, $2 = nome
  local dove
  if [ -d "$1/godot" ]; then dove="$(cd "$1" && pwd)/godot"
  elif [ -d "$1" ] && [ -f "$1/project.godot" ]; then dove="$(cd "$1" && pwd)"
  else
    git -C "$RADICE" worktree add --force --detach "$LAVORO/$2" "$1" >/dev/null 2>&1 || { echo "non trovo $1" >&2; exit 2; }
    TOLTI+=("$LAVORO/$2"); dove="$LAVORO/$2/godot"
    # le importazioni già fatte valgono per i file uguali: senza, ogni volta si rifanno tutte
    [ -d "$RADICE/godot/.godot" ] && cp -a "$RADICE/godot/.godot" "$dove/.godot"
  fi
  mkdir -p "$dove/prove/prestazioni"; cp "$RADICE/godot/prove/prestazioni/misura_scatti.gd" "$RADICE/godot/prove/prestazioni/misura_scatti.tscn" "$dove/prove/prestazioni/" 2>/dev/null || true
  timeout 900 "$GODOT_BIN" --headless --path "$dove" --import >"$LAVORO/import-$2.log" 2>&1 || { echo "importazione di $1 non riuscita: $LAVORO/import-$2.log" >&2; exit 2; }
  eval "DIR_$2=\"\$dove\""
}
prepara "$1" prima
prepara "$2" dopo
for v in prima dopo; do
  for t in 0 1; do
    d="DIR_$v"
    timeout 900 "$GODOT_BIN" --headless --path "${!d}" res://prove/prestazioni/misura_scatti.tscn -- --telefono=$t --fino=$FINO >"$LAVORO/$v-$t.log" 2>&1 &
  done
done
wait
node - "$LAVORO" <<'JS'
const fs = require('fs'), dir = process.argv[2];
// quanto può ballare una misura uguale a sé stessa, presa nello stesso momento. Il 95 e il 99 da soli ballano anche di più:
// contano solo se peggiorano insieme
const SOGLIE = { media: 1.08, p95: 1.12, p99: 1.20 };
let peggio = false;
for (const [t, nome] of [[0, 'computer'], [1, 'telefono']]) {
  const v = {};
  for (const quale of ['prima', 'dopo']) {
    const m = fs.readFileSync(`${dir}/${quale}-${t}.log`, 'utf8').match(/^SCATTI quadro (\S+) (\S+) (\S+) (\S+)/m);
    if (!m) { console.error(`nessuna misura: ${dir}/${quale}-${t}.log`); process.exit(2); }
    v[quale] = { media: +m[1], p95: +m[2], p99: +m[3], max: +m[4] };
  }
  const oltre = k => v.dopo[k] / v.prima[k] > SOGLIE[k];
  if (oltre('media') || (oltre('p95') && oltre('p99'))) peggio = true;
  const righe = Object.entries(SOGLIE).map(([k, s]) => { const r = v.dopo[k] / v.prima[k]; return `${k} ${v.prima[k].toFixed(1)} → ${v.dopo[k].toFixed(1)} ms (${r >= 1 ? '+' : ''}${Math.round((r - 1) * 100)}%${r > s ? ' TROPPO' : ''})`; });
  console.log(`${nome}: ${righe.join(', ')}, peggiore ${v.prima.max} → ${v.dopo.max}`);
}
console.log(peggio ? 'PEGGIORATO' : 'NON PEGGIORATO');
process.exit(peggio ? 1 : 0);
JS
