#!/bin/bash
# Un comando: ./prova.sh  — esce 0 se è tutto verde. Servono Godot 4.8, Node e il gioco (sola lettura); xvfb per le foto.
# GODOT=percorso di godot, PAC=cartella del gioco (di serie: quella di questo repository).
set -u
cd "$(dirname "$0")"
GODOT="${GODOT:-/opt/godot/godot}"
PAC="${PAC:-$(cd ../.. && pwd)/app-sorgenti/aurora-squadron/pacifico}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
ROSSI=0

# corri NOME ATTESO(0|1) comando... : un errore di script nel registro è sempre rosso
corri() {
  local nome="$1" atteso="$2"; shift 2
  "$@" >"$T/log" 2>&1; local esito=$?
  if grep -qE "SCRIPT ERROR|Parse Error" "$T/log"; then esito=99; fi
  if [ "$esito" = "$atteso" ]; then echo "VERDE  $nome  | $(grep -vE '^(Godot Engine|OpenGL|WARNING| |ROSSO|ERROR|DIVERSO|$)' "$T/log" | tail -1)"
  else echo "ROSSO  $nome (uscita $esito, attesa $atteso)"; tail -15 "$T/log"; ROSSI=$((ROSSI+1)); fi
}
g() { timeout 180 "$GODOT" --headless --path . "$@"; }

corri "importazione" 0 g --import
corri "testi dai dizionari del gioco" 0 node prove/genera-testi.mjs "$PAC" testi.json
corri "(a) casi da comandi.js" 0 node prove/genera-parita.mjs "$PAC" "$T/casi.json"
corri "(a) parità comandi.gd" 0 g -s res://prove/parita.gd -- "$T/casi.json"
corri "(a) controprova: zona morta 0,061 deve dare rosso" 1 g -s res://prove/parita.gd -- "$T/casi.json" --sabota
corri "(b) disposizione" 0 g -s res://prove/disposizione.gd
corri "(b) controprova: pausa fuori schermo" 1 g -s res://prove/disposizione.gd -- --sposta=pausa,60,-60
corri "(b) controprova: FIRE sopra BOOST" 1 g -s res://prove/disposizione.gd -- --sposta=FUOCO,-60,0
corri "(b) controprova: VIEW di 40 pt" 1 g -s res://prove/disposizione.gd -- --rimpicciolisci=vista,40
corri "(c) tocco, mouse, tastiera" 0 g -s res://prove/tocco.gd -- --sicura=47,0,34,0 --tocco=1
corri "(d) foto" 0 timeout 180 xvfb-run -a -s "-screen 0 1600x1300x24" "$GODOT" --path . --rendering-method gl_compatibility --audio-driver Dummy -s res://prove/foto.gd

[ $ROSSI = 0 ] && echo "TUTTO VERDE" || echo "$ROSSI PROVE ROSSE"
exit $((ROSSI > 0))
