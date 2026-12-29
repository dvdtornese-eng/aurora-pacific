#!/usr/bin/env bash
# Un foglio di foto piccole, scritto anche nel diario di GitHub in base64 fra INIZIO-FOGLIO e FINE-FOGLIO: chi lavora dal cloud
# vede così le foto senza scaricare gli allegati. Serve ImageMagick.   foglio.sh tutte [misura colonne] | cambiate
set -euo pipefail
cd "$(dirname "$0")/../../../../godot-prove"
mkdir -p resoconto; LAVORO="$(mktemp -d)"
if [ "$1" = tutte ]; then
  (cd uscite && find . -name '*.png' | sort) > "$LAVORO/elenco"; cat "$LAVORO/elenco"
  foto=(); while read -r f; do foto+=("$f"); done < "$LAVORO/elenco"   # (il bash dei Mac non ha mapfile) uno per uno: le regole di ImageMagick su GitHub vietano l'elenco con @
  [ ${#foto[@]} -gt 0 ] || { echo "nessuna foto"; exit 0; }
  for c in /System/Library/Fonts/Supplemental/Arial.ttf /usr/share/fonts/truetype/dejavu/DejaVuSans.ttf; do [ -f "$c" ] && CARATTERE=(-font "$c"); done   # l'ImageMagick dei Mac non ne ha uno suo
  cd uscite; montage ${CARATTERE[@]+"${CARATTERE[@]}"} -label '%d/%t' "${foto[@]}" -geometry "${2:-330x240+4+4}" -tile "${3:-5x}" -pointsize 11 -quality 72 ../resoconto/foglio.jpg; cd ..
else
  n=0
  while read -r rif; do
    f="${rif#riferimenti/}"; [ -f "uscite/$f" ] || continue
    [ "$(identify -format '%wx%h' "$rif")" = "$(identify -format '%wx%h' "uscite/$f")" ] || { echo "misure diverse: $f"; continue; }
    compare -fuzz 4% "$rif" "uscite/$f" "$LAVORO/diff.png" 2>/dev/null || true
    n=$((n + 1)); echo "$n: $f"
    montage "$rif" "uscite/$f" "$LAVORO/diff.png" -geometry 460x460+4+4 -tile 3x1 "$LAVORO/riga-$(printf %02d $n).png"
    [ $n -lt 6 ] || break
  done < <(find riferimenti -name '*.png' | sort)
  [ $n -gt 0 ] || { echo "nessuna foto da mettere accanto"; exit 0; }
  convert "$LAVORO"/riga-*.png -append -quality 72 resoconto/foglio.jpg
fi
echo INIZIO-FOGLIO; base64 < resoconto/foglio.jpg | tr -d '\n' | fold -w 160; echo; echo FINE-FOGLIO
