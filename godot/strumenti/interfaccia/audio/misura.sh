#!/usr/bin/env bash
# Registra il direttore dell'audio con Movie Maker e misura il risultato. Serve: xvfb, ffmpeg, python3 con numpy.
#   godot/strumenti/interfaccia/audio/misura.sh CARTELLA_ESITI [ascolto.mp3]
#   godot/strumenti/interfaccia/audio/misura.sh CARTELLA_ESITI --rompi    guasti voluti: ogni misura deve diventare rossa
# Con il secondo argomento salva anche l'ascolto di un minuto e, accanto, i minutaggi (.txt). Esce con 0 solo se è tutto verde.
set -uo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
PROGETTO="$(cd "$QUI/../../.." && pwd)"
GODOT="${GODOT_BIN:-$(command -v godot)}"
E="${1:?serve la cartella degli esiti}"
mkdir -p "$E"
CASA="$(mktemp -d)"; trap 'rm -rf "$CASA"' EXIT
export HOME="$CASA" XDG_DATA_HOME="$CASA" XDG_CONFIG_HOME="$CASA" XDG_CACHE_HOME="$CASA"
"$GODOT" --headless --path "$PROGETTO" --import >"$E/import.log" 2>&1 || { tail -20 "$E/import.log"; exit 1; }
registra() {  # nome scenario [guasto]
	timeout 900 xvfb-run -a -s "-screen 0 640x480x24" "$GODOT" --path "$PROGETTO" --rendering-method gl_compatibility \
		--audio-driver Dummy --resolution 64x64 --fixed-fps 60 --quit-after 5000 --write-movie "$E/$1.avi" \
		res://strumenti/interfaccia/audio/misura.tscn -- --scenario="$2" ${3:+--rompi="$3"} >"$E/$1.log" 2>&1
	if ! grep -q '^ESITO ' "$E/$1.log" || grep -q '^SCRIPT ERROR\|^ERROR' "$E/$1.log"; then
		echo "ROSSO: scenario $2 non finito"; grep -m5 -A3 'ERROR' "$E/$1.log"; tail -5 "$E/$1.log"; exit 1
	fi
	ffmpeg -v error -y -i "$E/$1.avi" -vn -c:a pcm_f32le "$E/$1.wav" && rm -f "${E:?}/${1:?}.avi"
}

if [ "${2:-}" = "--rompi" ]; then
	male=0
	# guasto | scenario | misura
	while read -r guasto s m; do
		if [ "$m" = voce ]; then registra ascolto_muta ascolto muta_voce </dev/null; fi
		if [ "$m" = picchiata ]; then registra picchiata_lineare picchiata lineare </dev/null; fi
		registra "$s" "$s" "$guasto" </dev/null
		echo "guasto «$guasto»:"
		if python3 -I "$QUI/analizza.py" "$E" --solo "$m" </dev/null; then echo "  >>> la misura NON se n'è accorta"; male=1; fi
	done <<'GUASTI'
limite caos volume
abbassa radio radio
suono doppler doppler
suono ritardo ritardo
cadenza cadenza cadenza
voce_bassa ascolto voce
comprimi picchiata picchiata
GUASTI
	[ $male = 0 ] && echo "OK: ogni guasto è stato visto" || echo "PROBLEMA: vedi sopra"
	exit $male
fi

for s in demo caos doppler radio ritardo cadenza ascolto picchiata; do registra "$s" "$s"; done
registra ascolto_muta ascolto muta_voce     # la scena di confronto senza la voce: ciò che resta è il mondo
registra picchiata_lineare picchiata lineare   # la picchiata senza saturazione né limitatore
python3 -I "$QUI/analizza.py" "$E" ${2:+"$2"}
