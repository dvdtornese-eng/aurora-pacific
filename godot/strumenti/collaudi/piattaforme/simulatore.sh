#!/usr/bin/env bash
# Compila il progetto Xcode esportato, lo installa e lo avvia in un simulatore, poi riporta foto e rapporto.
#   simulatore.sh PACCO(cartella <progetto>-ios) LIBRERIA.a iPhone|iPad USCITE
set -euo pipefail
PACCO="$(cd "$1" && pwd)"; LIB="$2"; TIPO="$3"; USCITE="$4"
NOME=AuroraPacific3D; BUNDLE=it.tornil.aurorapacific3d
PROGETTO="$(basename "$PACCO" -ios)"
DD="$PACCO/dd"; DIARIO="$PACCO/xcodebuild.log"
SLICE="$(ls -d "$PACCO/$NOME.xcframework/"*simulator)"
cp "$LIB" "$SLICE/libgodot.a"
xcodebuild -version
xcodebuild -project "$PACCO/$NOME.xcodeproj" -scheme "$NOME" -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO -derivedDataPath "$DD" build > "$DIARIO" 2>&1 \
  || { grep -E "error:|Undefined|ld:" "$DIARIO" | sort -u | head -30; tail -15 "$DIARIO"; exit 1; }
APP="$(ls -d "$DD/Build/Products/Debug-iphonesimulator/"*.app)"
echo "app compilata: $(du -sh "$APP" | cut -f1)"
# il primo modello disponibile del tipo chiesto, sulla versione di iOS più recente
read -r RUNTIME MODELLO < <(xcrun simctl list -j runtimes | python3 -c '
import json,sys
r=[x for x in json.load(sys.stdin)["runtimes"] if x["isAvailable"] and x["platform"]=="iOS"][-1]
d=[t for t in r["supportedDeviceTypes"] if t["productFamily"]==sys.argv[1]]
pref=[t for t in d if t["name"] in ("iPhone 17","iPhone 18 Pro","iPad (A16)","iPad Air 11-inch (M3)")]
print(r["identifier"],(pref or d)[0]["identifier"])' "$TIPO")
UDID="$(xcrun simctl create "collaudo-$TIPO" "$MODELLO" "$RUNTIME")"
echo "simulatore: $MODELLO, $RUNTIME"
trap 'xcrun simctl shutdown "$UDID" || true; xcrun simctl delete "$UDID" || true' EXIT
xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl install "$UDID" "$APP"
DOVE="$USCITE/$PROGETTO/ios"; mkdir -p "$DOVE"
CONSOLE="$DOVE/diario-$TIPO.txt"
xcrun simctl launch --console-pty --terminate-running-process "$UDID" "$BUNDLE" > "$CONSOLE" 2>&1 &
LANCIO=$!
DATI="$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)/Documents/collaudo"
for i in $(seq 1 240); do [ -f "$DATI/finito.txt" ] && break; kill -0 $LANCIO 2>/dev/null || { sleep 2; break; }; sleep 2; done
xcrun simctl io "$UDID" screenshot "$DOVE/schermo-$TIPO.png" || true
[ -d "$DATI" ] && cp -R "$DATI/" "$DOVE/"
if [ ! -f "$DATI/finito.txt" ]; then
  echo "ERRORE: l'app non ha finito il collaudo"; tail -40 "$CONSOLE"; ls -laR "$DATI" 2>/dev/null | head -20
  P="$(pgrep -f "$NOME.app/$NOME" | head -1 || true)"
  if [ -n "$P" ]; then ps -o pid,%cpu,rss,time -p "$P"; sample "$P" 3 -mayDie 2>/dev/null | sed -n '/Call graph/,/Total number/p' | head -70; else echo "il processo non c'è più"; fi
  sips -Z 700 -s format jpeg -s formatOptions 60 "$DOVE/schermo-$TIPO.png" --out /tmp/schermo.jpg > /dev/null && { echo INIZIO-FOGLIO; base64 -b 160 -i /tmp/schermo.jpg; echo FINE-FOGLIO; }
  find ~/Library/Logs/DiagnosticReports -name "$NOME*" -newer "$DIARIO" -exec sh -c 'head -c 3500 "$1"' _ {} \; 2>/dev/null | head -80
  exit 1
fi
rm -f "$DOVE/finito.txt"
