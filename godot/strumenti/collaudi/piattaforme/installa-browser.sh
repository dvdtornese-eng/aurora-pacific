#!/usr/bin/env bash
# Il browser di Playwright per le prove su GitHub:  installa-browser.sh chromium|webkit
# Le librerie di sistema si installano solo se il browser non si apre: con «--with-deps» sempre, il 22/12 lo scaricamento è rimasto fermo 8 minuti.
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"; cd "$QUI/../../../.."; M="$1"
si_apre() { node -e "require('playwright')['$M'].launch().then((b) => b.close()).catch((e) => { console.log(String(e.message).split('\n')[0]); process.exit(1); })"; }
[ -d node_modules/playwright ] || npm ci --no-audit --no-fund
for giro in 1 2 3; do timeout 180 npx playwright install "$M" && break; echo "browser non scaricato, giro $giro"; [ "$giro" -lt 3 ]; done
si_apre && exit 0
"$QUI/installa-pacchetti.sh" --comando npx playwright install-deps "$M"
si_apre
