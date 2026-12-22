#!/usr/bin/env bash
# Accende un emulatore Android senza finestra e aspetta che sia pronto. Prova un disegnatore dopo l'altro finché uno parte.
#   accendi-emulatore.sh NOME_AVD DIARIO
set -uo pipefail
for grafica in lavapipe swiftshader swangle; do
  echo "emulatore con -gpu $grafica" | tee "$2"
  nohup emulator -avd "$1" -no-window -no-audio -no-boot-anim -no-snapshot -no-metrics -memory 4096 -cores 4 -gpu $grafica >> "$2" 2>&1 &
  P=$!
  for i in $(seq 1 90); do
    kill -0 $P 2>/dev/null || { echo "l'emulatore si è chiuso"; break; }
    if [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; then
      echo "pronto dopo $((i * 3)) s: $(adb shell getprop ro.product.model | tr -d '\r'), $(adb shell wm size | tail -1)"
      adb shell settings put global window_animation_scale 0
      adb shell settings put system screen_off_timeout 1800000
      exit 0
    fi
    sleep 3
  done
  tail -25 "$2"
  kill $P 2>/dev/null; sleep 4; adb kill-server
done
echo "nessun disegnatore è partito"; exit 1
