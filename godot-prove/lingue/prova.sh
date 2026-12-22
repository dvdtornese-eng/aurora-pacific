#!/usr/bin/env bash
# prova.sh — un comando: rigenera testi.csv dai dizionari del gioco, rigenera gli attesi dal motore vero
# (src/lingua.js), importa il progetto Godot e lancia la prova. Esce 0 se VERDE, 1 se ROSSO.
# Uso:  bash prova.sh            (ci vogliono circa 90 secondi: gli attesi girano con il motore del gioco)
#       bash prova.sh --rapida   (non rigenera attesi.json: usa quello già presente)
set -u
QUI="$(cd "$(dirname "$0")" && pwd)"
GODOT="${GODOT:-/opt/godot/godot}"
cd "$QUI" || exit 1

echo "== 1/4 dizionari del gioco → testi.csv"
node converti.mjs || { echo "ROSSO: errori nei segnaposto (vedi sopra)"; exit 1; }

if [ "${1:-}" != "--rapida" ]; then
  echo "== 2/4 attesi dal motore del gioco (src/lingua.js) → attesi.json"
  node attesi.mjs || { echo "ROSSO: attesi.mjs non è riuscito"; exit 1; }
else
  echo "== 2/4 attesi: si usa attesi.json esistente"
fi

echo "== 3/4 importazione Godot"
"$GODOT" --headless --import --path "$QUI" > "$QUI/.import.log" 2>&1
if grep -q "ERROR" "$QUI/.import.log"; then grep "ERROR" "$QUI/.import.log" | head -5; echo "ROSSO: importazione Godot con errori (log: .import.log)"; exit 1; fi

echo "== 4/4 prova Godot (headless)"
"$GODOT" --headless --path "$QUI" -s res://prova.gd > "$QUI/.prova.log" 2>&1
codice=$?
grep -v -E "^\[ *[0-9]+%|loading_editor|Godot Engine|^$" "$QUI/.prova.log" | grep -v "OptimizedTranslation\|at: \|GDScript backtrace\|\[0\] " || true
if [ "$codice" -eq 0 ]; then echo "VERDE: tutte le prove passano"; else echo "ROSSO: la prova Godot non passa (log: .prova.log)"; fi
exit "$codice"
