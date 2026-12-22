#!/usr/bin/env bash
# Avvia il server MCP ufficiale di Blender (Blender Lab, GPL-3.0-or-later). Lo chiama .mcp.json.
# La prima volta copia il sorgente in .strumenti-locali/ (fuori dal repository) al commit fissato.
# ATTENZIONE: lo standard output è il canale del protocollo MCP: ogni messaggio va su stderr.
set -euo pipefail

INDIRIZZO="https://projects.blender.org/lab/blender_mcp.git"
ETICHETTA="v1.0.3"
COMMIT="2cea8d566dde07fbac28a61d698909d69724e853"
# Il sorgente non ha un file di blocco: le librerie si prendono come erano a questa data.
DATA_LIBRERIE="2026-12-20T00:00:00Z"

radice="$(cd "$(dirname "$0")/.." && pwd)"
cartella="$radice/.strumenti-locali/blender_mcp"

errore() { echo "blender-mcp: $*" >&2; exit 1; }

# Le app aperte dal Dock di macOS spesso non hanno queste cartelle nel PATH.
PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin"
export PATH
command -v git >/dev/null 2>&1 || errore "manca git."
command -v uv >/dev/null 2>&1 || errore "manca uv (vedi docs/strumenti-ia.md)."

if [ ! -d "$cartella/.git" ]; then
  [ ! -e "$cartella" ] || errore "$cartella esiste ma non è una copia git: toglila a mano."
  mkdir -p "$radice/.strumenti-locali"
  nuova="$(mktemp -d "$radice/.strumenti-locali/scarico.XXXXXX")"
  trap 'rm -rf "$nuova"' EXIT
  echo "blender-mcp: scarico $ETICHETTA da projects.blender.org…" >&2
  git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$ETICHETTA" "$INDIRIZZO" "$nuova/copia" >&2
  [ "$(git -C "$nuova/copia" rev-parse HEAD)" = "$COMMIT" ] || errore "$ETICHETTA non punta al commit atteso $COMMIT: non avvio."
  mv "$nuova/copia" "$cartella"
  rm -rf "$nuova"
  trap - EXIT
fi

[ "$(git -C "$cartella" rev-parse HEAD)" = "$COMMIT" ] || errore "la copia in $cartella non è al commit $COMMIT: cancellala e riprova."
git -C "$cartella" diff --quiet HEAD -- >&2 || errore "i file in $cartella sono stati modificati: cancellala e riprova."

exec uv --directory "$cartella/mcp" run --exclude-newer "$DATA_LIBRERIE" blender-mcp
