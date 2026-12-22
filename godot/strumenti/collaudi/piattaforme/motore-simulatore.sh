#!/usr/bin/env bash
# Compila la libreria di Godot 4.8 per i simulatori di iPhone e iPad sui Mac con chip Apple: quella ufficiale è solo per Mac Intel.
#   motore-simulatore.sh FILE_FINALE.a        (serve Xcode 26; con Xcode 27 il motore 4.7 si chiudeva all'avvio, issue 124919)
set -euo pipefail
FINALE="$1"
[ -s "$FINALE" ] && { echo "già compilata: $FINALE"; exit 0; }
SORGENTI="$(mktemp -d)/godot"
git clone -q --depth 1 --branch 4.8-stable https://github.com/godotengine/godot.git "$SORGENTI"
cd "$SORGENTI"
case "$(git rev-parse HEAD)" in 6b1d9928d*) ;; *) echo "il sorgente non è quello di 4.8-stable: $(git rev-parse HEAD)" >&2; exit 1;; esac
python3 -m venv "$SORGENTI/../venv" && "$SORGENTI/../venv/bin/pip" -q install 'scons==4.10.1'
"$SORGENTI/../venv/bin/scons" platform=ios target=template_debug arch=arm64 simulator=yes accesskit=no debug_symbols=no -j"$(sysctl -n hw.ncpu)" --quiet
ls -la bin
mkdir -p "$(dirname "$FINALE")"
cp "$(ls bin/libgodot.ios.template_debug.arm64.simulator*.a | head -1)" "$FINALE"
lipo -info "$FINALE"
