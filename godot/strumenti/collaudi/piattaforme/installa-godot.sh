#!/usr/bin/env bash
# Scarica Godot 4.8 ufficiale e controlla l'impronta SHA512. Vale per Linux, Mac e Windows (Git Bash).
#   installa-godot.sh CARTELLA [file dei template da tenere, es.: ios.zip macos.zip windows_debug_x86_64.exe]
# Stampa alla fine il percorso del programma. Con GITHUB_ENV lo scrive in GODOT e GODOT_BIN per i passi dopo.
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
DOVE="$1"; shift
mkdir -p "$DOVE"; DOVE="$(cd "$DOVE" && pwd)"
URL=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
impronta() { if command -v sha512sum >/dev/null; then sha512sum "$1"; else shasum -a 512 "$1"; fi | cut -d' ' -f1; }
prendi() { # nome del file
  local vera; vera="$(awk -v f="$1" '$2 == f { print $1 }' "$QUI/SHA512-SUMS.txt")"
  [ -n "$vera" ] || { echo "impronta di $1 non scritta in SHA512-SUMS.txt" >&2; exit 1; }
  for giro in 1 2 3; do
    curl -fsSL --retry 3 -o "$DOVE/$1" "$URL/$1" && [ "$(impronta "$DOVE/$1")" = "$vera" ] && return 0
    echo "scaricamento di $1 non riuscito (giro $giro)" >&2; sleep 5
  done
  echo "$1: impronta diversa da quella ufficiale" >&2; exit 1
}
case "$(uname -s)" in
  Linux)  FILE=Godot_v4.8-stable_linux.x86_64.zip; BIN="$DOVE/Godot_v4.8-stable_linux.x86_64"; MODELLI="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.8.stable";;
  Darwin) FILE=Godot_v4.8-stable_macos.arm64.zip; BIN="$DOVE/Godot.app/Contents/MacOS/Godot"; MODELLI="$HOME/Library/Application Support/Godot/export_templates/4.8.stable";;
  *)      FILE=Godot_v4.8-stable_win64.exe.zip; BIN="$DOVE/Godot_v4.8-stable_win64_console.exe"; MODELLI="$APPDATA/Godot/export_templates/4.8.stable";;
esac
if [ ! -e "$BIN" ]; then prendi "$FILE"; unzip -oq "$DOVE/$FILE" -d "$DOVE"; rm "$DOVE/$FILE"; fi
if [ $# -gt 0 ]; then
  mkdir -p "$MODELLI"
  mancano=(); for f in "$@"; do [ -e "$MODELLI/$f" ] || mancano+=("templates/$f"); done
  if [ ${#mancano[@]} -gt 0 ]; then
    prendi Godot_v4.8-stable_export_templates.tpz
    unzip -oqj "$DOVE/Godot_v4.8-stable_export_templates.tpz" templates/version.txt "${mancano[@]}" -d "$MODELLI"
    rm "$DOVE/Godot_v4.8-stable_export_templates.tpz"
  fi
fi
"$BIN" --version >&2
if [ -n "${GITHUB_ENV:-}" ]; then
  via="$BIN"; command -v cygpath >/dev/null && via="$(cygpath -m "$BIN")"
  echo "GODOT=$via" >> "$GITHUB_ENV"; echo "GODOT_BIN=$via" >> "$GITHUB_ENV"
fi
echo "$BIN"
