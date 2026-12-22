#!/usr/bin/env bash
# Prove del motore audio. uso: ./prova.sh                 tutte le prove (uscita 0 = verde)
#                             ./prova.sh --rompi         guasta apposta ogni cosa: ogni prova DEVE diventare rossa
#                             ./prova.sh --demo X.mp3    come la prima, e salva l'ascolto dimostrativo
set -uo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
GODOT="${GODOT:-/opt/godot/godot}"
E="$QUI/esiti"
mkdir -p "$E"
[ -f "$QUI/suoni/asso.ogg" ] || "$QUI/prepara-suoni.sh" || exit 1
timeout 300 "$GODOT" --headless --path "$QUI" --import >"$E/import.log" 2>&1 || { cat "$E/import.log"; exit 1; }

rendi() {  # nome scenario fps [argomenti]
	local nome="${1:?}" sc="${2:?}" fps="${3:?}"; shift 3
	timeout 600 xvfb-run -a -s "-screen 0 640x480x24" "$GODOT" --path "$QUI" --audio-driver Dummy --resolution 64x64 \
		--fixed-fps "$fps" --write-movie "$E/$nome.avi" -- --scenario="$sc" "$@" >"$E/$nome.log" 2>&1
	if ! grep -q '^ESITO ' "$E/$nome.log" || grep -q 'SCRIPT ERROR' "$E/$nome.log"; then
		echo "ROSSO: scenario $nome non finito"; tail -20 "$E/$nome.log"; return 1
	fi
	ffmpeg -v error -y -i "$E/$nome.avi" -vn -c:a pcm_s16le "$E/$nome.wav" && rm -f "${E:?}/${nome:?}.avi"
}
misura() { python3 -I "$QUI/analizza.py" "$E" "$@"; }

if [ "${1:-}" = "--rompi" ]; then
	male=0
	# guasto | scenario | fps | misura
	while read -r guasto sc fps m; do
		rendi "$sc" "$sc" "$fps" "--rompi=$guasto" --telefono </dev/null || { male=1; continue; }
		if [ "$m" = cadenza ]; then rendi cadenza30 cadenza 30 "--rompi=$guasto" </dev/null || { male=1; continue; }; fi
		if [ "$m" = volume ]; then cp "$E/$sc.wav" "$E/demo.wav"; fi
		echo "guasto «$guasto»:"
		if misura "$m" </dev/null; then echo "  >>> la prova NON si è accorta del guasto"; male=1; fi
	done <<'GUASTI'
limitatore tetto 60 volume
doppler doppler_tono 60 doppler_tono
doppler doppler_motore 60 doppler_motore
radio radio 60 radio
regime regime 60 regime
cadenza cadenza 60 cadenza
passo cadenza 60 cadenza
taglio cadenza 60 cadenza
ritardo ritardo 60 ritardo
tetto tetto 60 tetto
cabina cabina 60 cabina
aria aria 60 aria
musica musica 60 musica
GUASTI
	[ $male = 0 ] && echo "OK: ogni guasto è stato visto" || echo "PROBLEMA: vedi sopra"
	exit $male
fi

male=0
for sc in doppler_tono doppler_motore radio regime cabina aria ritardo cadenza musica demo; do rendi "$sc" "$sc" 60 || male=1; done
rendi cadenza30 cadenza 30 || male=1
rendi tetto tetto 60 --telefono || male=1
misura volume doppler_tono doppler_motore radio regime cadenza ritardo tetto cabina aria musica || male=1
if [ "${1:-}" = "--demo" ]; then ffmpeg -v error -y -i "$E/demo.wav" -c:a libmp3lame -b:a 160k "${2:?manca il file}" && echo "ascolto: $2"; fi
[ $male = 0 ] && echo "PROVE VERDI" || echo "PROVE ROSSE"
exit $male
