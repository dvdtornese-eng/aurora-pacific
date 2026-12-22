#!/usr/bin/env bash
# Il giro completo su un computer con la scheda grafica vera: foto, filmato e misure. Scrive tutto in una cartella.
#   GODOT=/percorso/di/Godot strumenti/giro-mac.sh CARTELLA [foto|film|misure …]      (senza elenco: foto e film)
set -uo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"; USCITA="${1:?cartella di uscita}"; shift || true
[ $# -gt 0 ] || set -- foto film
mkdir -p "$USCITA"
for cosa in "$@"; do case "$cosa" in
  foto)
    "$QUI/scatta.sh" --res 1920x1080 --profilo=ultra --attesa=24 --foto="$USCITA/foto-ultra"
    "$QUI/scatta.sh" --res 1920x1080 --profilo=high --attesa=24 --foto="$USCITA/foto-high"
    # il profilo del telefono, con le proporzioni dell'iPhone di lato (844x390 a 3x)
    "$QUI/scatta.sh" --res 2532x1170 --profilo=mobile --attesa=12 --foto="$USCITA/foto-mobile" ;;
  film)
    "$QUI/scatta.sh" --res 1920x1080 --profilo=high --passo 30 --uscita "$USCITA/filmato-high.avi"
    "$QUI/scatta.sh" --res 1920x1080 --profilo=mobile --passo 30 --uscita "$USCITA/filmato-mobile.avi" ;;
  misure)
    for p in ultra high medium low mobile; do
      r=1920x1080; [ "$p" = mobile ] && r=2532x1170
      "$QUI/scatta.sh" --res "$r" --profilo="$p" --misura=6 --rapporto="$USCITA/misure-$p.json" \
        --inquadrature=mare-basso,laguna,spiaggia,atollo,nuvole-dentro,cumulonembo,temporale,flotta,combattimento,nave-fuoco
    done ;;
esac; done
ls -la "$USCITA" "$USCITA"/* | tail -80
