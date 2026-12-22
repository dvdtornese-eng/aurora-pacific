#!/usr/bin/env bash
# Dall'originale di Meshy ai due .glb del gioco (pieno e leggero). Circa due minuti a volto.
#   PYTHON=<python con bpy, numpy, scipy, pillow> rifai-volto.sh <usa|giap> <originale.glb>
# L'originale NON sta nel repository: è sul Mac di Davide, AURORA PACIFIC/MODELLI TRAILER W5/pilota-<chi>-a.glb
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"; P="${PYTHON:-python3}"; CHI="$1"; D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
V="$QUI/../../personaggi/pilota-$CHI"
"$P" -I "$QUI/estrai.py" "$2" "$D/busto.blend"
for v in "26000 2048 pilota-$CHI" "9000 1024 pilota-${CHI}_leggero"; do
  read -r TRI LATO NOME <<<"$v"
  "$P" -I "$QUI/volto.py" "$D/busto.blend" "$D/$NOME.blend" "$TRI" "$CHI"
  "$P" -I "$QUI/esporta.py" "$D/$NOME.blend" "$V/$NOME.glb" "$LATO" "$CHI"
done
echo "Ora: importare in Godot, texture «VRAM Compressed» (prova_forme_e_peso lo controlla), strumenti/prova.sh personaggi"
