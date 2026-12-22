#!/usr/bin/env bash
# Il giro completo su un Mac con la scheda grafica vera: filmato di presentazione, foto e misure. Scrive tutto in CARTELLA.
#   godot/strumenti/mondo/giro-mac.sh CARTELLA [film|foto|misure …]        (senza elenco: film)
# Godot si cerca in GODOT_BIN, poi nel PATH, poi in /Applications. Le navi di prova in MODELLI (predefinito: quelle di
# godot-prove). Va bene il bash 3.2 del Mac.
set -uo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
USCITA="${1:?uso: giro-mac.sh CARTELLA [film|foto|misure …]}"; shift
[ $# -gt 0 ] || set -- film
mkdir -p "$USCITA" || exit 2
USCITA="$(cd "$USCITA" && pwd)"
export GODOT_BIN="${GODOT_BIN:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
[ -x "$GODOT_BIN" ] || { echo "Godot 4.8 non trovato: metti il percorso in GODOT_BIN" >&2; exit 2; }
MODELLI="${MODELLI:-$QUI/../godot-prove/mondo/modelli}"
NAVI=()
if [ -f "$MODELLI/portaerei.glb" ] && [ -f "$MODELLI/fletcher.glb" ]; then
  NAVI=("--modelli=$(cd "$MODELLI" && pwd)")
else
  echo "ATTENZIONE: non trovo le navi di prova in $MODELLI: il mare resterà vuoto" >&2
fi
SCATTA="$QUI/strumenti/mondo/scatta.sh"
MALE=""
unset SCENA

echo "Preparo il progetto (importazione)…"
"$GODOT_BIN" --headless --path "$QUI" --import >"$USCITA/importazione.log" 2>&1 || MALE="$MALE importazione"

# esegue scatta.sh, tiene il registro e segna se qualcosa è andato storto
esegui() {
  local nome="$1"; shift
  "$SCATTA" "$@" ${NAVI[@]+"${NAVI[@]}"} 2>&1 | tee "$USCITA/$nome.log"
  if [ "${PIPESTATUS[0]}" != 0 ] || grep -q -E '^(SCRIPT ERROR|SHADER ERROR)' "$USCITA/$nome.log"; then MALE="$MALE $nome"; fi
}

for cosa in "$@"; do case "$cosa" in
  film)
    export SCENA=res://prove/mondo/filmato.tscn
    for p in high mobile; do
      avi="$USCITA/filmato-$p.avi"; rm -f "$avi" "${avi%.avi}.mp4"
      esegui "film-$p" --res 1920x1080 --profilo="$p" --passo 30 --uscita "$avi"
      [ -s "$avi" ] || { MALE="$MALE film-$p"; continue; }
      # un .mp4 più leggero, se sul Mac c'è di che farlo (ffmpeg, altrimenti avconvert di sistema); l'avi resta
      if command -v ffmpeg >/dev/null 2>&1; then
        ffmpeg -loglevel error -y -i "$avi" -c:v libx264 -crf 17 -pix_fmt yuv420p "${avi%.avi}.mp4"
      elif command -v avconvert >/dev/null 2>&1; then
        avconvert --source "$avi" --output "${avi%.avi}.mp4" --preset Preset1920x1080 >/dev/null 2>&1 || rm -f "${avi%.avi}.mp4"
      fi
    done
    unset SCENA ;;
  foto)
    esegui foto-ultra --res 1920x1080 --profilo=ultra --attesa=24 --foto="$USCITA/foto-ultra"
    esegui foto-high --res 1920x1080 --profilo=high --attesa=24 --foto="$USCITA/foto-high"
    # il profilo del telefono, con le proporzioni dell'iPhone di lato (844x390 a 3x)
    esegui foto-mobile --res 2532x1170 --profilo=mobile --attesa=12 --foto="$USCITA/foto-mobile" ;;
  misure)
    for p in ultra high medium low mobile; do
      r=1920x1080; [ "$p" = mobile ] && r=2532x1170
      esegui "misure-$p" --res "$r" --profilo="$p" --misura=6 --rapporto="$USCITA/misure-$p.json" \
        --inquadrature=missione-parte,missione-atollo,missione-bassa,eastern-campo,sand-basso,midway-laguna,campo-cumuli,nuvole-dentro,tramonto,temporale,flotta
    done ;;
  *) echo "non so fare «$cosa»: film, foto o misure" >&2; MALE="$MALE $cosa" ;;
esac; done

ls -la "$USCITA"
if [ -n "$MALE" ]; then echo "GIRO: con errori in:$MALE (guarda i .log)"; exit 1; fi
echo "GIRO: fatto, in $USCITA"
