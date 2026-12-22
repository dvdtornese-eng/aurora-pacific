#!/usr/bin/env bash
# RTK (Rust Token Killer) 0.50.0, solo per questo progetto.
# Al primo uso scarica il programma dalla pagina ufficiale, controlla l'impronta e lo mette in .strumenti-locali/rtk/
# (cartella non salvata su git). Non installa niente nel computer, non aggiunge hook, telemetria spenta.
set -euo pipefail

VERSIONE="0.50.0"
RADICE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd -P)"
CARTELLA="$RADICE/.strumenti-locali/rtk"
PROGRAMMA="$CARTELLA/rtk-$VERSIONE"

errore() { echo "rtk.sh: $*" >&2; exit 1; }

# «init» e simili cambierebbero CLAUDE.md, le impostazioni o i file globali: qui sono spenti.
case "${1:-}" in
  init|telemetry|trust|config) errore "comando «$1» spento in questo progetto" ;;
esac

if [ ! -x "$PROGRAMMA" ]; then
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64)  PACCO="rtk-aarch64-apple-darwin";      IMPRONTA="fe54761a9950266e3a78ddb66a8af5e067251169da306a288e0751de63d836fe" ;;
    Darwin-x86_64) PACCO="rtk-x86_64-apple-darwin";       IMPRONTA="ac23e20024ab3c71e7f50069f8b34190aec1b2d8f0c2cc19834039b3dac73373" ;;
    Linux-x86_64)  PACCO="rtk-x86_64-unknown-linux-musl"; IMPRONTA="bc2b8902b0d9c796c82ef45f16ae2307e17757afeca5ee156235a3dc7bda5f89" ;;
    Linux-aarch64) PACCO="rtk-aarch64-unknown-linux-gnu"; IMPRONTA="d1cc49dfa2cd443fc32625444b59fe616b6c80478cca210985118347174dd758" ;;
    *) errore "computer non previsto: $(uname -s) $(uname -m)" ;;
  esac
  mkdir -p "$CARTELLA"
  ARCHIVIO="$CARTELLA/scarico-$$.tar.gz"
  curl -fsSL --max-time 180 -o "$ARCHIVIO" \
    "https://github.com/rtk-ai/rtk/releases/download/v$VERSIONE/$PACCO.tar.gz" || errore "scaricamento non riuscito"
  if command -v sha256sum >/dev/null 2>&1; then
    TROVATA="$(sha256sum "$ARCHIVIO" | cut -d' ' -f1)"
  else
    TROVATA="$(shasum -a 256 "$ARCHIVIO" | cut -d' ' -f1)"
  fi
  if [ "$TROVATA" != "$IMPRONTA" ]; then
    unlink "$ARCHIVIO"
    errore "impronta diversa da quella attesa: non lo uso"
  fi
  # Il pacco contiene un solo file, «rtk»: si estrae con un nome provvisorio e si mette a posto in un colpo.
  tar -xzOf "$ARCHIVIO" rtk > "$PROGRAMMA.parte-$$"
  chmod 755 "$PROGRAMMA.parte-$$"
  mv "$PROGRAMMA.parte-$$" "$PROGRAMMA"
  unlink "$ARCHIVIO"
fi

export RTK_TELEMETRY_DISABLED=1
export RTK_SUPPRESS_HOOK_WARNING=1
export RTK_DB_PATH="$CARTELLA/storia.db"
export RTK_RECALL_DB="$CARTELLA/recupero.db"
exec "$PROGRAMMA" "$@"
