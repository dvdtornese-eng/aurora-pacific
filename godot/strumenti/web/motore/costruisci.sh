#!/usr/bin/env bash
# Compila il motore del gioco per il browser (motore.zip) dalla sorgente ufficiale di Godot, con la ricetta qui accanto.
#   bash godot/strumenti/web/motore/costruisci.sh [cartella di lavoro]
# Servono Linux x86-64, circa 6 GB liberi, python3, node con Playwright e Godot 4.8 (GODOT_BIN). Con 4 processori: circa 10 minuti la prima volta.
set -euo pipefail
QUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAVORO="${1:-${TMPDIR:-/tmp}/aurora-motore}"
GODOT_SORGENTE="https://github.com/godotengine/godot/releases/download/4.8-stable/godot-4.8-stable.tar.xz"
GODOT_IMPRONTA="c2686fa37cee39830d25424722d9d17a2c942e062efab5792cc0faeae43303d4"
# Emscripten 6.0.12, lo stesso dei modelli ufficiali di Godot 4.8
SDK="https://storage.googleapis.com/webassembly/emscripten-releases-builds/linux/6e9f6885cb17a3d6c8fd488a5cff730f50aba61d/wasm-binaries.tar.xz"
SDK_IMPRONTA="7b073a102b07eca5a0fe344037681e53162639f3540432456874c0446a5e8fa7"
mkdir -p "$LAVORO"; cd "$LAVORO"
prendi() { # indirizzo, impronta, file
	[ -f "$3" ] && echo "$2  $3" | sha256sum -c --quiet - 2>/dev/null && return
	curl -fL --retry 4 -o "$3" "$1"
	echo "$2  $3" | sha256sum -c --quiet -
}
prendi "$GODOT_SORGENTE" "$GODOT_IMPRONTA" godot.tar.xz
prendi "$SDK" "$SDK_IMPRONTA" wasm.tar.xz
[ -d src ] || { mkdir src.parte; tar -xf godot.tar.xz -C src.parte --strip-components=1; mv src.parte src; }
[ -d sdk ] || { mkdir sdk.parte; tar -xf wasm.tar.xz -C sdk.parte; mv sdk.parte sdk; }
[ -d py ] || { python3 -m venv py; py/bin/pip install --quiet scons==4.11.1 zstandard==0.26.0; }
printf "LLVM_ROOT = '%s'\nBINARYEN_ROOT = '%s'\nNODE_JS = '%s'\n" "$PWD/sdk/install/bin" "$PWD/sdk/install" "$(command -v node)" > em.cfg
export EM_CONFIG="$PWD/em.cfg" PATH="$PWD/py/bin:$PWD/sdk/install/emscripten:$PWD/sdk/install/bin:$PATH"
cp "$QUI/ricetta.py" src/custom.py
cp "$QUI/aurora.gdbuild" src/aurora.gdbuild
(cd src && scons -j"$(nproc)" platform=web target=template_release)
cp src/bin/godot.web.template_release.wasm32.nothreads.zip "$QUI/motore.zip"
node "$QUI/classi.mjs"
