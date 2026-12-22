#!/usr/bin/env bash
# Compila i progetti Xcode esportati, li installa e li avvia uno dopo l'altro nello stesso simulatore, poi riporta foto e rapporti.
#   simulatore.sh LIBRERIA.a iPhone|iPad USCITE PACCO…      (PACCO = cartella <progetto>-ios, o il suo .tar.gz)
# Il simulatore ci mette circa 4 minuti ad accendersi: lo si accende una volta sola, mentre Xcode compila.
set -uo pipefail
LIB="$1"; TIPO="$2"; USCITE="$3"; shift 3
NOME=AuroraPacific3D; BUNDLE=it.tornil.aurorapacific3d; SCADE="${SCADE:-1500}"   # 22/12: tre tappe in piedi e tre di lato vogliono circa 1120 s
xcodebuild -version
# il primo modello disponibile del tipo chiesto, sulla versione di iOS più recente
read -r RUNTIME MODELLO < <(xcrun simctl list -j runtimes | python3 -c '
import json,sys
r=[x for x in json.load(sys.stdin)["runtimes"] if x["isAvailable"] and x["platform"]=="iOS"][-1]
d=[t for t in r["supportedDeviceTypes"] if t["productFamily"]==sys.argv[1]]
pref=[t for t in d if t["name"] in ("iPhone 17","iPhone 18 Pro","iPad (A16)","iPad Air 11-inch (M3)")]
print(r["identifier"],(pref or d)[0]["identifier"])' "$TIPO")
UDID="$(xcrun simctl create "collaudo-$TIPO" "$MODELLO" "$RUNTIME")" || exit 1
echo "simulatore: $MODELLO, $RUNTIME"
trap 'xcrun simctl shutdown "$UDID"; xcrun simctl delete "$UDID"' EXIT
xcrun simctl bootstatus "$UDID" -b > /dev/null 2>&1 &
ACCENSIONE=$!

compila() {   # PACCO → APP
  local pacco="$1" diario="$1/xcodebuild.log" slice
  slice="$(ls -d "$pacco/$NOME.xcframework/"*simulator)"
  cp "$LIB" "$slice/libgodot.a"
  xcodebuild -project "$pacco/$NOME.xcodeproj" -scheme "$NOME" -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
    ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO -derivedDataPath "$pacco/dd" build > "$diario" 2>&1 \
    || { grep -E "error:|Undefined|ld:" "$diario" | sort -u | head -30; tail -15 "$diario"; return 1; }
  APP="$(ls -d "$pacco/dd/Build/Products/Debug-iphonesimulator/"*.app)"
  echo "app compilata: $(du -sh "$APP" | cut -f1), dopo $SECONDS s"
}

diagnosi() {   # CONSOLE DATI DOVE
  tail -40 "$1"; ls -laR "$2" 2>/dev/null | head -20
  xcrun simctl spawn "$UDID" log show --last 6m --style compact --predicate "process == \"$NOME\" AND NOT subsystem BEGINSWITH \"com.apple\"" 2>/dev/null | cut -c1-260 | tail -40
  local p; p="$(pgrep -f "$NOME.app/$NOME" | head -1)"
  if [ -n "$p" ]; then ps -o pid,%cpu,rss,time -p "$p"; sample "$p" 3 -mayDie 2>/dev/null | sed -n '/Call graph/,/Total number/p' | head -70; else echo "il processo non c'è più"; fi
  sips -Z 700 -s format jpeg -s formatOptions 60 "$3/schermo-$TIPO.png" --out /tmp/schermo.jpg > /dev/null && { echo INIZIO-FOGLIO; base64 -b 160 -i /tmp/schermo.jpg; echo FINE-FOGLIO; }
  find ~/Library/Logs/DiagnosticReports -name "$NOME*" -mmin -12 -exec sh -c 'head -c 3500 "$1"' _ {} \; 2>/dev/null | head -80
}

prova() {   # PROGETTO
  local dove="$USCITE/$1/ios" console dati lancio i esito
  mkdir -p "$dove"; console="$dove/diario-$TIPO.txt"
  xcrun simctl install "$UDID" "$APP" || return 1
  xcrun simctl launch --console-pty --terminate-running-process "$UDID" "$BUNDLE" > "$console" 2>&1 &
  lancio=$!
  dati="$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)/Documents/collaudo"
  for ((i = 0; i < SCADE; i += 2)); do [ -f "$dati/finito.txt" ] && break; kill -0 $lancio 2>/dev/null || { sleep 2; break; }; sleep 2; done
  xcrun simctl io "$UDID" screenshot "$dove/schermo-$TIPO.png" > /dev/null 2>&1
  [ -d "$dati" ] && cp -R "$dati/" "$dove/"
  if [ -f "$dati/finito.txt" ]; then echo "ok     $1 $TIPO: finito in $i s"; rm -f "$dove/finito.txt"; esito=0
  else echo "ERRORE $1 $TIPO: l'app non ha finito il collaudo in $i s"; diagnosi "$console" "$dati" "$dove"; esito=1; fi
  xcrun simctl spawn "$UDID" log show --info --last "$((i / 60 + 1))m" --style compact --predicate "process == \"$NOME\" AND eventMessage CONTAINS \"COLLAUDO\"" 2>/dev/null | sed -n 's/^.* \([0-9:]*\)\.[0-9]* .*\(COLLAUDO.*\)/       \1 \2/p' | sort -u | head -40   # dove va il tempo
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null; xcrun simctl uninstall "$UDID" "$BUNDLE"
  return $esito
}

TUTTO=0; ACCESO=""
for pacco in "$@"; do
  [ "$pacco" = "$1" ] || [ $TUTTO = 1 ] || break      # i pacchi dopo il primo dicono di chi è la colpa: si provano solo se il primo è rosso
  aperto=""; case "$pacco" in *.tar.gz) tar -xzf "$pacco" -C "$(dirname "$pacco")"; pacco="${pacco%.tar.gz}"; aperto=si;; esac
  pacco="$(cd "$pacco" && pwd)"; progetto="$(basename "$pacco" -ios)"
  compila "$pacco" || { TUTTO=1; continue; }
  if [ -z "$ACCESO" ]; then wait $ACCENSIONE || { echo "il simulatore non si è acceso"; exit 1; }; ACCESO=si; echo "simulatore acceso dopo $SECONDS s"; fi
  prova "$progetto" || TUTTO=1
  [ -z "$aperto" ] || rm -rf "$pacco"      # lo spazio della macchina è poco: si toglie solo ciò che si è aperto qui, il .tar.gz resta
done
exit $TUTTO
