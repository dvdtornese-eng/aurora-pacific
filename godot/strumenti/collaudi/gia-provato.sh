#!/usr/bin/env bash
# Questo stesso gioco è già stato provato tutto, e ne è rimasta la pagina pronta da caricare? Lo chiedono godot-prove.yml (per non rifare le prove
# quando un candidato verde arriva su main) e chi pubblica. Scrive impronta=… e giro=… (vuoto = no) in GITHUB_OUTPUT. Vuole GH_TOKEN e GITHUB_REPOSITORY.
# L'impronta è dei file, non del commit: lo stesso albero su un altro ramo ha la stessa.
set -euo pipefail
impronta="$(git ls-tree HEAD godot godot-prove package.json package-lock.json .github/actions .github/workflows/godot-prove.yml | sha256sum | cut -c1-12)"
giro=""
# il repository è pubblico: vale solo una pagina fatta da questo workflow, lanciato da chi può scrivere qui, e tutto verde. Mai quella di una copia altrui
for id in $(gh api "repos/$GITHUB_REPOSITORY/actions/artifacts?name=pagina-$impronta&per_page=20" --jq '.artifacts[] | select((.expired | not) and .workflow_run.head_repository_id == .workflow_run.repository_id) | .workflow_run.id'); do
  buono="$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$id" --jq '((.path | split("@")[0]) == ".github/workflows/godot-prove.yml") and (.event | IN("workflow_dispatch", "push", "schedule")) and .conclusion == "success" and .head_repository.full_name == .repository.full_name')"
  if [ "$buono" = true ]; then giro="$id"; break; fi
done
printf 'impronta=%s\ngiro=%s\n' "$impronta" "$giro" | tee -a "${GITHUB_OUTPUT:-/dev/null}"
