#!/usr/bin/env bash
# Copia i modelli Meshy VERI del gioco in modelli/ e li converte per Godot 4.8 (che non legge KHR_mesh_quantization):
#   npx @gltf-transform/cli@4.5.1 dequantize entra.glb esce.glb
# Le texture WebP restano (Godot le legge). Copia anche i due caratteri del gioco (OFL) con la loro licenza.
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
PAC="${PAC:-$QUI/../../app-sorgenti/aurora-squadron/pacifico}"
GT="${GT_DIR:-/tmp/gltf-transform-4.5.1}"
mkdir -p "$QUI/modelli" "$QUI/font"
[ -x "$GT/node_modules/.bin/gltf-transform" ] || npm install --prefix "$GT" --no-audit --no-fund @gltf-transform/cli@4.5.1 >/dev/null
for n in edificio-hangar giocatore-f4u giocatore-f6f giocatore-a6m carrello-f4u carrello-f6f carrello-a6m; do
  entra="$PAC/src/modelli/$n.glb"; esce="$QUI/modelli/$n.glb"
  [ -f "$esce" ] && [ "$esce" -nt "$entra" ] && continue
  "$GT/node_modules/.bin/gltf-transform" dequantize "$entra" "$esce" >/dev/null
  echo "convertito $n"
done
cp "$PAC/src/font/stardos-stencil-latin-700-normal.woff2" "$PAC/src/font/courier-prime-latin-400-normal.woff2" "$QUI/font/"
cp "$PAC/public/font/LICENZA-stardos-stencil.txt" "$PAC/public/font/LICENZA-courier-prime.txt" "$QUI/font/"
du -sh "$QUI/modelli" | cut -f1
