#!/usr/bin/env bash
# Registra il direttore dell'audio con Movie Maker e misura il risultato. Serve: xvfb, ffmpeg, python3 con numpy.
#   godot/strumenti/interfaccia/audio/misura.sh CARTELLA_ESITI [ascolto.mp3]
#   godot/strumenti/interfaccia/audio/misura.sh CARTELLA_ESITI --rompi    guasti voluti: ogni misura deve diventare rossa
#   SOLO="ascolto demo" godot/strumenti/interfaccia/audio/misura.sh CARTELLA_ESITI           registra solo queste scene (.wav), senza misure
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
registra() {  # nome scenario [guasto]: ognuna ha la sua cartella personale, se no si pestano la cache degli shader
	local C="$CASA/$1"; mkdir -p "$C"
	HOME="$C" XDG_DATA_HOME="$C" XDG_CONFIG_HOME="$C" XDG_CACHE_HOME="$C" timeout 900 xvfb-run -a -s "-screen 0 640x480x24" "$GODOT" --path "$PROGETTO" --rendering-method gl_compatibility \
		--audio-driver Dummy --resolution 64x64 --fixed-fps 60 --quit-after 7800 --write-movie "$E/$1.avi" \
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
		if [ "$m" = primo_piano ]; then registra ondate_mondo ondate senza_musica </dev/null; registra ondate_motore ondate solo_motore </dev/null; fi
		if [ "$m" = sirena ]; then registra allarme allarme </dev/null; registra allarme_muto allarme muta_allarme </dev/null; registra allarme_lontano allarme_lontano </dev/null; registra allarme_lontano_muto allarme_lontano muta_allarme </dev/null; fi
		if [ "$m" = atollo ]; then registra atollo_motore atollo solo_motore </dev/null; registra atollo_senza_motore atollo senza_motore </dev/null; fi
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
musica_forte ondate primo_piano
musica_bassa ondate primo_piano
sirena_fioca allarme sirena
sirena_corta allarme_lontano sirena
conferme_fioche atollo atollo
GUASTI
	[ $male = 0 ] && echo "OK: ogni guasto è stato visto" || echo "PROBLEMA: vedi sopra"
	exit $male
fi

# il tempo del filmato non è quello vero: le scene si possono registrare insieme, una per processore
# ondate_musica e ondate_mondo: la partita a due ondate, prima solo la musica e poi tutto il resto
# ascolto_muta: la scena di confronto senza la voce, ciò che resta è il mondo; picchiata_lineare: senza saturazione né limitatore
export -f registra; export E GODOT PROGETTO CASA
SCELTE="${SOLO:-[a-z_]+}"
grep -E "^(${SCELTE// /|}) " <<'SCENE' | xargs -P "${PROCESSI:-$(getconf _NPROCESSORS_ONLN)}" -L 1 bash -c 'registra "$@"' _ || exit 1
atollo atollo
atollo_motore atollo solo_motore
atollo_senza_motore atollo senza_motore
demo demo
ascolto ascolto
ascolto_muta ascolto muta_voce
ondate ondate
ondate_musica ondate solo_musica
ondate_mondo ondate senza_musica
ondate_motore ondate solo_motore
allarme allarme
allarme_muto allarme muta_allarme
allarme_lontano allarme_lontano
allarme_lontano_muto allarme_lontano muta_allarme
caos caos
picchiata picchiata
picchiata_lineare picchiata lineare
doppler doppler
radio radio
ritardo ritardo
cadenza cadenza
SCENE
[ -z "${SOLO:-}" ] || exit 0
python3 -I "$QUI/analizza.py" "$E" ${2:+"$2"}
