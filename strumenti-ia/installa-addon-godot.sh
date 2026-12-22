#!/usr/bin/env bash
# Installa l'addon di Godot Editor MCP in un progetto Godot, nella versione fissata.
# Uso:  bash strumenti-ia/installa-addon-godot.sh <cartella-del-progetto>   (quella con project.godot)
# L'addon non va nel repository: si scarica da qui, si controlla l'impronta sha256 e si scompatta.
# La versione deve restare uguale a quella del server scritta in .mcp.json.
set -euo pipefail

VERSIONE="2026.12.11"
IMPRONTA="5613eb979a7526cd3214c3da203bb11c5f81e6d5a4007d8b21d04e2914b1c5ac"
INDIRIZZO="https://github.com/hybridindie/godot-mcp/releases/download/${VERSIONE}/godot_mcp_addon.zip"

errore() { echo "Errore: $*" >&2; exit 1; }

[ $# -eq 1 ] || errore "uso: $0 <cartella-del-progetto-godot>"
[ -f "$1/project.godot" ] || errore "in «$1» non c'è project.godot."
progetto="$(cd "$1" && pwd)"
destinazione="$progetto/addons/godot_mcp"

# Se c'è già: stessa versione = niente da fare; altrimenti non si sovrascrive.
if [ -e "$destinazione" ] || [ -L "$destinazione" ]; then
  presente="$(sed -n 's/^version="\(.*\)".*/\1/p' "$destinazione/plugin.cfg" 2>/dev/null || true)"
  if [ "$presente" = "$VERSIONE" ]; then
    echo "L'addon $VERSIONE è già in $destinazione: non faccio niente."
    exit 0
  fi
  errore "in $destinazione c'è già un addon di versione «${presente:-sconosciuta}» (qui serve $VERSIONE). Controllalo e toglilo a mano."
fi

temporanea="$(mktemp -d "${TMPDIR:-/tmp}/addon-godot.XXXXXX")"
trap 'rm -rf "$temporanea"' EXIT

curl -fsSL --proto '=https' -o "$temporanea/addon.zip" "$INDIRIZZO" || errore "scaricamento non riuscito: $INDIRIZZO"

if command -v shasum >/dev/null 2>&1; then
  calcolata="$(shasum -a 256 "$temporanea/addon.zip" | cut -d ' ' -f 1)"
elif command -v sha256sum >/dev/null 2>&1; then
  calcolata="$(sha256sum "$temporanea/addon.zip" | cut -d ' ' -f 1)"
else
  errore "servono shasum o sha256sum."
fi
[ "$calcolata" = "$IMPRONTA" ] || errore "impronta diversa da quella attesa ($calcolata): non installo."

unzip -q "$temporanea/addon.zip" 'addons/godot_mcp/*' -d "$temporanea/dentro"
mkdir -p "$progetto/addons"
mv "$temporanea/dentro/addons/godot_mcp" "$destinazione"

echo "Addon $VERSIONE installato in $destinazione."
echo "Ora in Godot: Progetto → Impostazioni progetto → Plugin → attiva «Godot Editor MCP - Addon»."
