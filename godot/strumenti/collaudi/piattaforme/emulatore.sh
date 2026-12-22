#!/usr/bin/env bash
# Installa e avvia l'APK di prova in un emulatore Android e riporta foto e rapporto.
#   emulatore.sh PACCO(cartella <progetto>-android) DISPOSITIVO(pixel_7, pixel_tablet) USCITE     (vuole un emulatore già acceso)
set -euo pipefail
PACCO="$1"; TIPO="$2"; USCITE="$3"
PKG=it.tornil.aurorapacific3d
PROGETTO="$(basename "$PACCO" -android)"
DOVE="$USCITE/$PROGETTO/android"; mkdir -p "$DOVE"
adb uninstall $PKG >/dev/null 2>&1 || true
adb install -r "$PACCO/AuroraPacific3D.apk"
adb logcat -c
adb shell am start -W -n $PKG/com.godot.game.GodotAppLauncher
fatto=no
for i in $(seq 1 150); do
  if adb shell "run-as $PKG ls files/collaudo/finito.txt" 2>/dev/null | grep -q finito; then fatto=si; break; fi
  [ "$i" -gt 5 ] && ! adb shell pidof $PKG >/dev/null && break
  sleep 2
done
adb logcat -d -s godot:V AndroidRuntime:E DEBUG:F libc:F > "$DOVE/diario-$TIPO.txt" || true
adb exec-out screencap -p > "$DOVE/schermo-$TIPO.png" || true
adb exec-out "run-as $PKG tar -C files -cf - collaudo" | tar -xf - -C "$DOVE" --strip-components=1 || true
if [ $fatto != si ]; then echo "ERRORE: l'app non ha finito il collaudo"; tail -60 "$DOVE/diario-$TIPO.txt"; exit 1; fi
rm -f "$DOVE/finito.txt"
