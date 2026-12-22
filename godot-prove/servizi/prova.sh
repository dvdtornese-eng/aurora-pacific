#!/usr/bin/env bash
# Un comando: bash prova.sh. Esce 0 = verde, 1 = rosso. Variabili facoltative: GODOT, PACIFICO (cartella del gioco).
# La prova contro il server vero sta fuori dal repository pubblico (file riservati del progetto).
set -u
QUI="$(cd "$(dirname "$0")" && pwd)"
RADICE_REPO="$(cd "$QUI/../.." && pwd)"
GODOT="${GODOT:-/opt/godot/godot}"
PACIFICO="${PACIFICO:-$RADICE_REPO/app-sorgenti/aurora-squadron/pacifico}"
LAVORO="$(mktemp -d /tmp/servizi-prova.XXXXXX)"
ROSSO=0; TRAPPOLE=""

pulizia() {
  [ -n "$TRAPPOLE" ] && kill "$TRAPPOLE" 2>/dev/null
  rm -rf "$LAVORO"
}
trap pulizia EXIT

# dati utente di Godot dentro la cartella temporanea
export XDG_DATA_HOME="$LAVORO/dati"
godot() { timeout 600 "$GODOT" --headless --path "$QUI" "$@"; }

# uno script che non si compila non esce da solo con errore: si controlla anche il registro
passo() {
  local nome="$1"; shift
  echo; echo "=== $nome"
  "$@" 2>&1 | tee "$LAVORO/passo.log" | grep -v -e '^Godot Engine' -e '^$'
  local esito=${PIPESTATUS[0]}
  cat "$LAVORO/passo.log" >> "$LAVORO/tutto.log"
  if [ "$esito" -ne 0 ] || grep -q -e 'SCRIPT ERROR' -e 'Parse Error' "$LAVORO/passo.log"; then echo "ROSSO: $nome"; ROSSO=1; fi
}

echo "=== dati del gioco aggiornati?"
node "$QUI/strumenti/genera_dati.mjs" "$PACIFICO" "$LAVORO/dati_gioco.gd" || ROSSO=1
if cmp -s "$LAVORO/dati_gioco.gd" "$QUI/dati_gioco.gd"; then echo "  ok  dati_gioco.gd è quello del gioco di adesso"
else echo "ROSSO: dati_gioco.gd è vecchio (node strumenti/genera_dati.mjs <gioco> dati_gioco.gd)"; ROSSO=1; fi

passo "(a) parità: genera i casi" node "$QUI/strumenti/genera_casi.mjs" "$PACIFICO" "$LAVORO/casi.json" 500 "${SEME:-1942}"
passo "(a) parità: confronta" godot -s res://prove/parita.gd -- "$LAVORO/casi.json"
passo "(c) file locale, indirizzi, cookie" godot -s res://prove/file.gd -- "$LAVORO/file"

porta() { python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'; }

P1=$(porta); P2=$(porta); P3=$(porta)
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=localhost -addext subjectAltName=DNS:localhost \
  -keyout "$LAVORO/chiave.pem" -out "$LAVORO/cert.pem" 2>/dev/null
python3 -I "$QUI/strumenti/finto_rete.py" "$P1" "$P2" "$P3" "$LAVORO/cert.pem" "$LAVORO/chiave.pem" "$LAVORO/rete.log" > "$LAVORO/trappole.log" 2>&1 &
TRAPPOLE=$!
for _ in $(seq 50); do grep -q pronti "$LAVORO/trappole.log" 2>/dev/null && break; sleep 0.1; done
passo "certificato e rimandi" godot -s res://prove/rete.gd -- "$P1" "$P3" "$LAVORO/rete.log" "$LAVORO/rete"
kill "$TRAPPOLE" 2>/dev/null; wait "$TRAPPOLE" 2>/dev/null; TRAPPOLE=""

echo
if [ $ROSSO -ne 0 ]; then echo "ESITO: ROSSO"; exit 1; fi
echo "ESITO: VERDE"
