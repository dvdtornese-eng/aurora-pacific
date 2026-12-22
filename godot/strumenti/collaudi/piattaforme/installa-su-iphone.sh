#!/usr/bin/env bash
# Mette il gioco Godot sull'iPhone o iPad collegato a questo Mac, con l'account Apple gratuito. L'app dura 7 giorni: poi si rilancia questo comando.
#   installa-su-iphone.sh                  il gioco
#   installa-su-iphone.sh --prova          il gioco con il collaudo: foto e misure tornano in godot-prove/uscite/
#   installa-su-iphone.sh --prepara        esporta e compila tutto ciò che non chiede account né telefono: dopo, l'installazione dura poco
#   installa-su-iphone.sh --lunga 30       come --prova, più 30 minuti di volo per vedere se il telefono si scalda
# Serve, una volta sola: Xcode › Settings › Apple Accounts con il proprio account; sull'iPhone Impostazioni › Privacy e sicurezza ›
# Modalità sviluppatore accesa; dopo la prima installazione Impostazioni › Generali › VPN e gestione dispositivi › «Autorizza».
# Non scrive da nessuna parte account, team o nomi dei telefoni.
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"; RADICE="$(cd "$QUI/../../../.." && pwd)"
PROGETTO=gioco; PROVA=no; LUNGA=0; PREPARA=no
while [ $# -gt 0 ]; do case "$1" in
  --prova) PROVA=si;; --prepara) PREPARA=si;; --lunga) PROVA=si; LUNGA="$2"; shift;; --progetto) PROGETTO="$2"; shift;;
  *) echo "opzione sconosciuta: $1" >&2; exit 2;; esac; shift; done
NOME=AuroraPacific3D
# Nome diverso da quello dei negozi: un identificativo usato con l'account gratuito non passa più a un account a pagamento
BUNDLE=it.tornil.aurorapacific3d.casa; [ $PROVA = si ] && BUNDLE=$BUNDLE.prova

[ "$(uname -s)" = Darwin ] || { echo "Questo comando va lanciato sul Mac." >&2; exit 2; }
xcodebuild -version | head -1
# (il bash del Mac è vecchio: niente virgolette e programmi dentro $( … ), stanno in due variabili)
read -r -d '' LEGGI_TEAM <<'P' || true
import plistlib, sys
d = plistlib.loads(sys.stdin.buffer.read())   # load() vuole tornare indietro nel file e da un comando non si può
squadre = [t for k in ("IDEProvisioningTeamByIdentifier", "IDEProvisioningTeams") for v in (d.get(k) or {}).values() for t in (v if isinstance(v, list) else [v])]
squadre.sort(key=lambda t: not t.get("isFreeProvisioningTeam"))
print(squadre[0]["teamID"] if squadre else "")
P
read -r -d '' LEGGI_TELEFONI <<'P' || true
import json, sys
v = [d for d in json.load(open(sys.argv[1]))["result"]["devices"]
     if d["hardwareProperties"].get("platform") in ("iOS", "iPadOS") and d["hardwareProperties"].get("reality") == "physical"
     and d["connectionProperties"].get("tunnelState") != "unavailable"]
d = v[0] if v else {}
manca = "accoppiare" if d.get("connectionProperties", {}).get("pairingState") == "unpaired" else "modalita" if d.get("deviceProperties", {}).get("developerModeStatus") == "disabled" else "niente"
print(d["hardwareProperties"]["udid"], manca, d["hardwareProperties"]["deviceType"]) if v else print("- - -")
P
if [ $PREPARA = no ]; then
  if [ -z "${TEAM:-}" ]; then TEAM="$(defaults export com.apple.dt.Xcode - 2>/dev/null | python3 -c "$LEGGI_TEAM" 2>/dev/null || true)"; fi
  if [ -z "$TEAM" ]; then
    echo "Manca l'account Apple in Xcode. Apri Xcode › Settings › Apple Accounts, premi + e accedi con il tuo account (gratuito)." >&2
    open -a Xcode || true; exit 2
  fi
  LISTA="$(mktemp)"; xcrun devicectl list devices --json-output "$LISTA" > /dev/null
  TELEFONO="$(python3 -c "$LEGGI_TELEFONI" "$LISTA")"; rm -f "$LISTA"
  read -r UDID MANCA TIPO <<< "$TELEFONO"
  [ "$UDID" != - ] || { echo "Nessun iPhone o iPad collegato. Collegalo col cavo, sbloccalo e tocca «Autorizza»." >&2; exit 2; }
  echo "Dispositivo: $TIPO"
  case "$MANCA" in
    accoppiare) xcrun devicectl manage pair --device "$UDID" > /dev/null 2>&1 || true
      echo "Il telefono non conosce ancora questo Mac. Sbloccalo, tocca «Autorizza», scrivi il codice e rifai doppio clic." >&2; exit 2;;
    modalita) echo "Sul telefono manca la Modalità sviluppatore: Impostazioni › Privacy e sicurezza › Modalità sviluppatore, accendila, tocca «Riavvia» e dopo il riavvio «Abilita». Poi rifai doppio clic." >&2; exit 2;;
  esac
fi

unset GITHUB_ENV
# HOME spostata solo per Godot: i suoi modelli di esportazione (oltre 1 GB) restano nella cache, non nel Godot di chi usa questo Mac
CASA="$HOME/Library/Caches/aurora-godot-4.8"
GODOT="$(HOME="$CASA" "$QUI/installa-godot.sh" "$CASA" ios.zip | tail -1)"; export GODOT
OPZIONI=(--progetto "$PROGETTO" --per ios --rilascio true --impacchetta false --renderer-vero true)   # senza --shader: in 4.8.0 per Metal non serve ancora, vedi esporta.mjs
PACCO="$RADICE/godot-prove/pacchi/$PROGETTO-ios"
[ $PROVA = no ] && { OPZIONI+=(--puro true); PACCO="$PACCO-app"; }
# se il progetto non è cambiato dall'ultima volta si riparte da ciò che è già compilato
VERSIONE="$(git -C "$RADICE" rev-parse HEAD) $(git -C "$RADICE" status --porcelain -- godot | shasum | cut -c1-12)"
if [ "$(cat "$PACCO/versione.txt" 2>/dev/null)" != "$VERSIONE" ]; then HOME="$CASA" node "$QUI/esporta.mjs" "${OPZIONI[@]}"; echo "$VERSIONE" > "$PACCO/versione.txt"; fi
DIARIO="$PACCO/xcodebuild.log"
compila() {   # con --prepara: tutto tranne la firma
  xcodebuild -project "$PACCO/$NOME.xcodeproj" -scheme "$NOME" -configuration Debug PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE" -derivedDataPath "$PACCO/dd" "$@" build > "$DIARIO" 2>&1 \
    || { grep -E 'error:|Undefined|ld:' "$DIARIO" | sort -u | head -20; echo "Diario intero: $DIARIO" >&2; exit 1; }
}
if [ $PREPARA = si ]; then
  compila -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO
  echo "Pronto: $(du -sh "$(ls -d "$PACCO/dd/Build/Products/Debug-iphoneos/"*.app)" | cut -f1). Mancano solo l'account Apple in Xcode e il telefono collegato: poi rilancia senza --prepara."
  exit 0
fi
compila -destination "id=$UDID" -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
  DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY='Apple Development'
APP="$(ls -d "$PACCO/dd/Build/Products/Debug-iphoneos/"*.app)"
xcrun devicectl device install app --device "$UDID" "$APP" > /dev/null
echo "Installato. Scade tra 7 giorni."
if [ $PROVA = no ]; then
  xcrun devicectl device process launch --device "$UDID" "$BUNDLE" > /dev/null || echo "Apri tu il gioco sul telefono. La prima volta va autorizzato in Impostazioni › Generali › VPN e gestione dispositivi."
  exit 0
fi
ARG=(-- ++ "--collaudo-lunga=$LUNGA")   # «--» è per devicectl, «++» per Godot
echo "Collaudo in corso: tieni il telefono sbloccato e non toccarlo."
xcrun devicectl device process launch --device "$UDID" --console --terminate-existing "$BUNDLE" "${ARG[@]}" | grep --line-buffered COLLAUDO || true
DOVE="$RADICE/godot-prove/uscite/$PROGETTO/ios"; rm -rf "$DOVE"; mkdir -p "$DOVE"
xcrun devicectl device copy from --device "$UDID" --domain-type appDataContainer --domain-identifier "$BUNDLE" --source Documents/collaudo --destination "$DOVE" > /dev/null
[ -f "$DOVE/finito.txt" ] || { echo "Il collaudo non è arrivato in fondo: vedi $DOVE" >&2; exit 1; }
rm "$DOVE/finito.txt"
esito=0; [ -f "$DOVE/serie.json" ] && { mv "$DOVE/serie.json" "$RADICE/godot-prove/serie-$PROGETTO.json"; node "$QUI/../prestazioni/calore.mjs" "$RADICE/godot-prove/serie-$PROGETTO.json" || esito=$?; }
node "$QUI/../collauda.mjs" giudica || esito=$?
exit $esito
