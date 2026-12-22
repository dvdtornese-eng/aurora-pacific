#!/usr/bin/env bash
# Taglia i suoni del gioco (sola lettura) e li scrive in suoni/: WAV brevi, OGG per la musica.
# uso: ./prepara-suoni.sh [cartella pacifico del gioco]
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
PAC="${1:-$QUI/../../app-sorgenti/aurora-squadron/pacifico}"
python3 -I "$QUI/prepara_suoni.py" "$PAC" "$QUI/suoni"
