#!/bin/bash
# Un giro di missioni giocate col pollice finto (prove/giocate/gioca.tscn), senza finestra: mezzo minuto o un minuto l'una.
#   strumenti/collaudi/giro.sh CARTELLA [missione[:seme] …]     senza missioni le gioca tutte, col seme 1
# In fondo elenca solo quelle da guardare: perse o senza fine, oltre 15 s senza un segno da seguire (muto), oltre 90 s senza niente
# da fare (vuoto). Il racconto di ognuna resta in CARTELLA/<missione>-s<seme>.log. Una missione si giudica con due o tre semi.
#   INSIEME=3 quante alla volta · FINO=700 secondi di gioco al massimo · GODOT_BIN il motore
set -u
[ $# -ge 1 ] || { sed -n '2,6p' "$0"; exit 2; }
mkdir -p "$1"; export DOVE; DOVE=$(cd "$1" && pwd); shift
cd "$(dirname "$0")/../.." || exit 2
export GODOT_BIN=${GODOT_BIN:-godot} FINO=${FINO:-700}
[ $# -gt 0 ] || set -- $(ls dati/campagna/missioni | sed 's/\.json$//')
printf '%s\n' "$@" | xargs -P "${INSIEME:-3}" -I{} bash -c 'x={}; m=${x%%:*}; s=1; [ "$x" = "$m" ] || s=${x##*:}
	timeout 600 nice -n 5 "$GODOT_BIN" --headless --path . --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 \
		res://prove/giocate/gioca.tscn -- --profilo=web --missione=$m --tocco=1.5 --fino=$FINO --seme=$s > "$DOVE/$m-s$s.log" 2>&1'
male=0
for x in "$@"; do
	m=${x%%:*}; s=1; [ "$x" = "$m" ] || s=${x##*:}; f="$DOVE/$m-s$s.log"
	esito=$(grep -aoE 'FINE +esito [a-z]+' "$f" | awk '{print $3}')
	muto=$(grep -aoE 'MUTO +[0-9]+' "$f" | awk '{print $2}')
	vuoto=$(grep -aoE 'più lungo [0-9]+' "$f" | awk '{print $3}')
	if [ "$esito" != vittoria ] || [ "${muto:-99}" -gt 15 ] || [ "${vuoto:-0}" -gt 90 ]; then
		male=$((male + 1)); echo "$m seme $s: ${esito:-senza fine}, muto ${muto:-?} s, vuoto ${vuoto:-0} s"
	fi
done
echo "giocate $#, da guardare $male"
