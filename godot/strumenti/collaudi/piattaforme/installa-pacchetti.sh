#!/usr/bin/env bash
# Programmi di Ubuntu per le prove su GitHub, senza restare fermi:  installa-pacchetti.sh xvfb imagemagick
# Oppure un comando che li installa da sé:                          installa-pacchetti.sh --comando npx playwright install-deps webkit
# Il 22/12 il server vicino di GitHub si è fermato quattro volte (17 pacchetti in tre minuti, poi 8 e 10 minuti senza dire niente).
set -uo pipefail
if [ "${1:-}" = --comando ]; then shift; else
  dpkg -s "$@" > /dev/null 2>&1 && exit 0      # ci sono già tutti
  set -- bash -c 'apt-get update -qq && apt-get install -y -qq "$@"' apt "$@"
fi
# un server che non risponde si lascia dopo 20 secondi, e se un'altra installazione è in corso si aspetta
printf 'Acquire::http::Timeout "20";\nAcquire::Retries "4";\nDPkg::Lock::Timeout "120";\n' | sudo tee /etc/apt/apt.conf.d/99-prove > /dev/null
REGISTRO="$(mktemp)"
for limite in 120 240 240; do
  # «timeout» dentro sudo: da fuori chiude solo il primo comando, e apt resta vivo col suo lucchetto
  sudo env "PATH=$PATH" DEBIAN_FRONTEND=noninteractive timeout -k 10 "$limite" "$@" > "$REGISTRO" 2>&1 && exit 0
  echo "non installati in $limite secondi:"; tail -3 "$REGISTRO"
  sudo dpkg --configure -a || true
  # dal secondo giro il server di Ubuntu al posto di quello vicino
  [ ! -f /etc/apt/apt-mirrors.txt ] || sudo sed -i '/azure\./d' /etc/apt/apt-mirrors.txt
done
exit 1
