#!/usr/bin/env bash
# Copia i modelli veri del gioco in scena/modelli/ (ignorata da git) e li fa importare a Godot.
# Si usano i «giocatore-*.glb»: muso -z, in assetto di volo, misure vere, senza carrello e senza pale ferme. Gli «aereo-*.glb»
# sono le copie da battaglia: hanno muso -x, carrello giù e pale scolpite ferme, che il gioco toglie mentre gira (carrelli.js).
set -euo pipefail
prova="$(cd "$(dirname "$0")/.." && pwd)"
radice="$(cd "$prova/../../.." 2>/dev/null && pwd || true)"
sorgente="${MODELLI:-$radice/app-sorgenti/aurora-squadron/pacifico/src/modelli}"
[ -d "$sorgente" ] || { echo "Modelli non trovati in $sorgente (indicali con MODELLI=/percorso)" >&2; exit 1; }
mkdir -p "$prova/scena/modelli"
# Godot rifiuta in importazione i .glb che chiedono KHR_mesh_quantization (lo scrivono gli strumenti del gioco). I dati però
# li sa leggere: scena/converti.gd dichiara l'estensione, legge ogni file e lo salva come scena binaria di Godot.
mkdir -p "$prova/scena/modelli/sorgenti"
touch "$prova/scena/modelli/sorgenti/.gdignore"
rm -f "$prova/scena/modelli/"*.glb "$prova/scena/modelli/"*.glb.import
for m in f4u a6m f6f b25 g3m; do
	cp "$sorgente/giocatore-$m.glb" "$prova/scena/modelli/sorgenti/"
done
godot --headless --path "$prova" --import
godot --headless --path "$prova" --script res://scena/converti.gd
