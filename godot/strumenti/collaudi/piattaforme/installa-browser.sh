#!/usr/bin/env bash
# Il browser di Playwright per le prove su GitHub:  installa-browser.sh chromium|webkit
# Le librerie di sistema si installano solo se il browser non si apre: con «--with-deps» sempre, il 22/12 lo scaricamento è rimasto fermo 8 minuti.
set -euo pipefail
cd "$(dirname "$0")/../../../.."; M="$1"
si_apre() { node -e "require('playwright')['$M'].launch().then((b) => b.close()).catch((e) => { console.log(String(e.message).split('\n')[0]); process.exit(1); })"; }
[ -d node_modules/playwright ] || npm ci --no-audit --no-fund
for giro in 1 2 3; do timeout 180 npx playwright install "$M" && break; echo "browser non scaricato, giro $giro"; [ "$giro" -lt 3 ]; done
si_apre && exit 0
# un server che non risponde si lascia dopo 20 secondi, e se un'altra installazione è in corso si aspetta
printf 'Acquire::http::Timeout "20";\nAcquire::Retries "4";\nDPkg::Lock::Timeout "120";\n' | sudo tee /etc/apt/apt.conf.d/99-prove > /dev/null
for giro in 1 2 3; do
  # «timeout» dentro sudo: da fuori chiude solo npx, e apt resta vivo col suo lucchetto (22/12: i due giri dopo falliti in tre secondi)
  sudo env "PATH=$PATH" timeout -k 10 240 npx playwright install-deps "$M" > /tmp/librerie.log 2>&1 && si_apre && exit 0
  echo "librerie non installate, giro $giro"; tail -3 /tmp/librerie.log
  sudo dpkg --configure -a || true
  # il server vicino era lento (17 pacchetti in tre minuti): dal secondo giro si usa quello di Ubuntu
  [ ! -f /etc/apt/apt-mirrors.txt ] || sudo sed -i '/azure\./d' /etc/apt/apt-mirrors.txt
done
exit 1
