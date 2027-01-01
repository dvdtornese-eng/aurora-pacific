#!/usr/bin/env bash
# Scarica i fogli di foto dei giri automatici («Prove Godot») dal registro dei lavori su GitHub, senza Godot in locale.
# Uso: foto-giro.sh [ID_RUN|ultimo] [CARTELLA] [RAMO]
#   ID_RUN   un run di godot-prove.yml; «ultimo» (predefinito) = l'ultimo completato che ha i lavori «giro»
#   CARTELLA dove scrivere i jpg (predefinita /tmp/foto-giro)
#   RAMO     con «ultimo», limita la ricerca a un ramo (es. main)
# Esce con 1 se non trova nessun foglio. Ogni jpg contiene le sei tappe (menu, partenza, duello, aeroporto, flotta, mare).
set -euo pipefail
REPO="dvdtornese-eng/aurora-pacific"
RUN="${1:-ultimo}"; OUT="${2:-/tmp/foto-giro}"; RAMO="${3:-}"
mkdir -p "$OUT"
lavori() { gh api "repos/$REPO/actions/runs/$1/jobs?per_page=100" --jq '.jobs[]|select(.name|test("giro"))|select(.conclusion=="success")|"\(.id)\t\(.name)"'; }
if [ "$RUN" = "ultimo" ]; then
	filtro=""; [ -n "$RAMO" ] && filtro="&branch=$RAMO"
	for r in $(gh api "repos/$REPO/actions/workflows/godot-prove.yml/runs?status=completed&per_page=15$filtro" --jq '.workflow_runs[].id'); do
		if [ -n "$(lavori "$r")" ]; then RUN="$r"; break; fi
	done
fi
[ "$RUN" = "ultimo" ] && { echo "FOTO-GIRO: nessun run con lavori giro"; exit 1; }
echo "run $RUN"
n=0
while IFS=$'\t' read -r id nome; do
	[ -z "$id" ] && continue
	file="$OUT/$(echo "$nome" | tr ' /' '__' | tr -cd '[:alnum:]_-').jpg"
	gh api "repos/$REPO/actions/jobs/$id/logs" 2>/dev/null \
		| awk '/INIZIO-FOGLIO/{f=1;next}/FINE-FOGLIO/{f=0}f' | cut -c30- | tr -d '\n ' | base64 -d > "$file" 2>/dev/null || true
	if [ -s "$file" ] && file "$file" | grep -q JPEG; then echo "  $file"; n=$((n+1)); else rm -f "$file"; echo "  $nome: nessun foglio"; fi
done < <(lavori "$RUN")
[ "$n" -gt 0 ] || { echo "FOTO-GIRO: nessun foglio letto"; exit 1; }
