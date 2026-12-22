#!/usr/bin/env bash
# Pacchetti di Ubuntu per le prove su GitHub:  installa-pacchetti.sh mesa-vulkan-drivers xvfb
# Il server vicino alle macchine di GitHub a volte resta muto: il 22/12 «apt-get update» senza limiti ha tenuto fermo il lavoro venti minuti,
# fino all'annullamento (mail rossa). Qui ogni giro ha un tempo massimo e dal secondo si usa il server di Ubuntu.
set -euo pipefail
printf 'Acquire::http::Timeout "20";\nAcquire::Retries "4";\nDPkg::Lock::Timeout "120";\n' | sudo tee /etc/apt/apt.conf.d/99-prove > /dev/null
for giro in 1 2 3; do
  # «timeout» dentro sudo: da fuori apt resterebbe vivo col suo lucchetto
  if sudo timeout -k 10 90 apt-get update -qq > /tmp/pacchetti.log 2>&1 && sudo timeout -k 10 240 apt-get install -y -qq "$@" >> /tmp/pacchetti.log 2>&1; then exit 0; fi
  echo "pacchetti non installati, giro $giro"; tail -3 /tmp/pacchetti.log
  sudo dpkg --configure -a || true
  [ ! -f /etc/apt/apt-mirrors.txt ] || sudo sed -i '/azure\./d' /etc/apt/apt-mirrors.txt
done
exit 1
