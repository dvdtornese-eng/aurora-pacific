#!/usr/bin/env bash
# prova-rottura.sh — verifica che la prova diventi ROSSA quando si rompe qualcosa. Lavora su una COPIA in /tmp:
# il gioco e i dizionari veri non si toccano.
#  A) si toglie una traduzione italiana (riga «BACK TO TEST BUILD»)     → attesa: ROSSO
#  B) si toglie un segnaposto {} da una traduzione spagnola              → attesa: ROSSO
#  C) si toglie il ripiego dei font (lingua.gd): → ★ ▶ Ⓐ non ci sono    → attesa: ROSSO
# Uso: bash prova-rottura.sh   (circa un minuto; usa attesi.json già presente, quello del motore vero)
set -u
QUI="$(cd "$(dirname "$0")" && pwd)"
GODOT="${GODOT:-/opt/godot/godot}"
SRC_LINGUA="$QUI/../../app-sorgenti/aurora-squadron/pacifico/src/lingua"
[ -f "$SRC_LINGUA/dizionari.js" ] || { echo "manca $SRC_LINGUA"; exit 1; }
RADICE="$(mktemp -d /tmp/prova-rottura.XXXXXX)"
trap 'rm -rf "$RADICE"' EXIT

prepara() {   # $1 = nome; crea $RADICE/$1 con progetto, dizionari copiati e attesi veri
  local d="$RADICE/$1"
  mkdir -p "$d/dizionari"
  cp "$SRC_LINGUA"/*.js "$d/dizionari/"
  (cd "$QUI" && tar --exclude=.godot --exclude='*.log' -cf - .) | (cd "$d" && tar -xf -)
  cp "$QUI/attesi.json" "$d/attesi.json"
  echo "$d"
}
esito() {     # $1 = cartella del progetto copiato; stampa l'esito e torna 0 se ROSSO (la prova ha colto il guasto)
  local d="$1"
  (cd "$d" && node converti.mjs --dizionari "$d/dizionari/dizionari.js" --csv "$d/testi.csv" >/dev/null 2>&1; echo "conversione: $?" > /dev/null)
  (cd "$d" && "$GODOT" --headless --import --path "$d" >/dev/null 2>&1)
  (cd "$d" && "$GODOT" --headless --path "$d" -s res://prova.gd > "$d/prova.log" 2>&1)
  local c=$?
  grep -E "ERRORE|ESITO" "$d/prova.log" | head -3
  if [ "$c" -ne 0 ]; then echo "  → ROSSO (come atteso)"; return 0; fi
  echo "  → VERDE: la prova NON ha colto il guasto"; return 1
}

fallito=0
echo "A) traduzione italiana tolta"
d=$(prepara A)
sed -i '/"BACK TO TEST BUILD": "TORNA ALLA PROVA",/d' "$d/dizionari/it-menu.js"
grep -q "BACK TO TEST BUILD" "$d/dizionari/it-menu.js" && echo "  (riga non trovata: prova rotta)" && fallito=1
esito "$d" || fallito=1

echo "B) segnaposto {} tolto da una traduzione spagnola"
d=$(prepara B)
# la prima traduzione spagnola con un {} (senza toccare la chiave inglese)
python3 - "$d/dizionari/es-missioni.js" <<'PY'
import sys,re
p=sys.argv[1]; s=open(p,encoding='utf-8').read()
m=re.search(r'^(\s*"[^"\n]*\{\}[^"\n]*":\s*")([^"\n]*\{\}[^"\n]*)(",?)', s, re.M)
assert m, 'nessuna riga con {}'
s=s[:m.start(2)]+m.group(2).replace('{}','',1)+s[m.end(2):]
open(p,'w',encoding='utf-8').write(s)
PY
esito "$d" || fallito=1

echo "C) ripiego dei font tolto (Courier Prime da solo)"
d=$(prepara C)
sed -i 's/^\tFONT_LATINO.fallbacks = ripiego$/\tpass/' "$d/lingua.gd"
grep -q "FONT_LATINO.fallbacks = ripiego" "$d/lingua.gd" && echo "  (riga non cambiata: prova rotta)" && fallito=1
esito "$d" || fallito=1

if [ "$fallito" -eq 0 ]; then echo "VERIFICA: le tre rotture danno ROSSO. La prova regge."; else echo "VERIFICA NON RIUSCITA"; fi
exit "$fallito"
