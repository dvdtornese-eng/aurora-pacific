#!/usr/bin/env bash
# Dall'originale di Meshy al volto del gioco. Un quarto d'ora a volto su 4 nuclei, quasi tutto per cuocere la luce.
#   PYTHON=<python con bpy 5.3, numpy, scipy, pillow> rifai-volto.sh <usa|giap> <originale.glb> [lato] [campioni]
# Per provare in fretta: lato 512, campioni 8 (due minuti, con la grana). L'originale NON sta nel repository: è sul Mac di Davide,
# AURORA PACIFIC/MODELLI TRAILER W5/pilota-<chi>-a.glb
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"; P="${PYTHON:-python3}"; CHI="$1"; LATO="${3:-2048}"; N="${4:-56}"
D="$(mktemp -d)"; trap 'rm -rf "$D"' EXIT
"$P" -I "$QUI/estrai.py" "$2" "$D/busto.blend"
"$P" -I "$QUI/volto.py" "$D/busto.blend" "$D/volto.blend" 34000 "$CHI"
"$P" -I "$QUI/dividi.py" "$D/volto.blend" "$CHI" "$D/diviso.blend"
"$P" -I "$QUI/cuoci_luce.py" "$D/diviso.blend" "$D/cotta.npz" "$LATO" "$N" volto
"$P" -I "$QUI/cuoci_luce.py" "$D/diviso.blend" "$D/cotta.npz" "$LATO" "$((N / 2))" busto
"$P" -I "$QUI/esporta.py" "$D/diviso.blend" "$D/cotta.npz" "$CHI" "${USCITA:-$QUI/../../personaggi/pilota-$CHI/pilota-$CHI.glb}" "$LATO"
echo "Ora: importare in Godot, texture «VRAM Compressed» (prova_forme_e_peso lo controlla), strumenti/prova.sh personaggi"
