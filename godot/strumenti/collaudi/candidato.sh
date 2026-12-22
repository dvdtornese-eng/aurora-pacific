#!/usr/bin/env bash
# Prova su GitHub ciò che hai in stage (o l'ultimo commit), su molte macchine insieme, senza toccare la tua cartella di lavoro:
#   godot/strumenti/collaudi/candidato.sh          spinge il candidato sul tuo ramo e lancia «Prove Godot», solo=consegna
#   godot/strumenti/collaudi/candidato.sh esito    com'è messo l'ultimo giro del tuo ramo (esce con 0 verde, 1 rosso, 2 ancora in corso)
#   godot/strumenti/collaudi/candidato.sh spingi   spinge soltanto (quando il ramo su GitHub contiene un candidato che la tua cartella non ha)
# Il candidato ha per genitori il tuo commit e ciò che c'è già sul ramo: non serve mai forzare. Su main non lavora.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
RAMO="${RAMO:-$(git branch --show-current)}"
[ -n "$RAMO" ] && [ "$RAMO" != main ] || { echo "serve un ramo tuo, non main (RAMO=…)" >&2; exit 2; }
R="$(git remote get-url origin | sed -E 's#\.git$##; s#.*[:/]([^/]+/[^/]+)$#\1#')"

if [ "${1:-}" = esito ]; then
  read -r ID STATO FINE COMMIT < <(gh api "repos/$R/actions/workflows/godot-prove.yml/runs?branch=$RAMO&per_page=1" --jq '.workflow_runs[0] | "\(.id) \(.status) \(.conclusion) \(.head_sha[:8])"')
  echo "giro $ID · $COMMIT · $STATO $FINE"
  gh api "repos/$R/actions/runs/$ID/jobs?per_page=60" --jq '.jobs[] | select(.conclusion != "skipped") | "  \(if .status != "completed" then "…" elif .conclusion == "success" then "ok" else "ROSSO" end)  \(.name)\(if .conclusion == "failure" then "  · lavoro \(.id): " + ([.steps[] | select(.conclusion == "failure") | .name] | join(", ")) else "" end)"'
  [ "$STATO" = completed ] || exit 2
  [ "$FINE" = success ]; exit
fi

git fetch -q origin "$RAMO" 2>/dev/null || true
SU="$(git rev-parse -q --verify "refs/remotes/origin/$RAMO" || true)" T="$(git write-tree)"
if [ "$T" = "$(git rev-parse 'HEAD^{tree}')" ] && { [ -z "$SU" ] || git merge-base --is-ancestor "$SU" HEAD; }; then C="$(git rev-parse HEAD)"
elif [ -n "$SU" ] && [ "$T" = "$(git rev-parse "$SU^{tree}")" ] && git merge-base --is-ancestor HEAD "$SU"; then C="$SU"
else C="$(git commit-tree "$T" -p HEAD ${SU:+-p "$SU"} -m "${MESSAGGIO:-Candidato: albero da provare su GitHub}")"; fi
git push -q origin "$C:refs/heads/$RAMO"
echo "candidato $(git rev-parse --short "$C") su $RAMO (albero ${T:0:10})"
[ "${1:-}" != spingi ] || exit 0
gh api -X POST "repos/$R/actions/workflows/godot-prove.yml/dispatches" -f ref="$RAMO" -f 'inputs[solo]=consegna'
echo "lanciato: fra una quindicina di minuti «candidato.sh esito»"
