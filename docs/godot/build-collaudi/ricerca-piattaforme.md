# Godot 4.8: collaudi in automatico per piattaforma (ricerca del 22/12/2026)

Completa `g0-audit/godot-piattaforme.md`. Niente qui è stato provato su un runner: viene da fonti e dal sorgente `4.8-stable`.

## Che cosa possiamo provare in automatico gratis

| | In automatico (repo pubblico) | Solo su dispositivo vero |
|---|---|---|
| iPhone, iPad | Simulatore, **solo Compatibility**, con libreria del motore compilata da noi (punto 1) | Renderer Mobile/Metal, prestazioni, calore, tocco, audio, firma |
| Mac | Avvio su `macos-26`, Metal su GPU virtuale (Apple5), immagini | Prestazioni, Gatekeeper su file scaricato, shader per GPU Apple7+ |
| Android | APK/AAB; emulatore x86_64 con KVM, Vulkan software | GPU vere (Adreno, Mali), arm64, prestazioni |
| Windows | Avvio su `windows-latest` con D3D12/WARP o ANGLE | GPU e driver veri, SmartScreen |
| Extra (Linux) | Mobile/Forward+ su Vulkan software con `xvfb` ([esempio di un maintainer](https://github.com/godotengine/godot/issues/101773)) | |

## Le 5 trappole più probabili

1. **Il template ufficiale non gira nel Simulatore.** La cartella dice `arm64_x86_64`, la libreria è solo x86_64 (controllato aprendo `ios.zip` 4.8; [issue 126450](https://github.com/godotengine/godot/issues/126450), [122379](https://github.com/godotengine/godot/issues/122379)). I simulatori iOS 27 sono [solo arm64](https://github.com/godotengine/godot/issues/124919). Rimedio: compilare la slice arm64.
2. **Compilarla con Xcode 27 (Swift 6.4) dà un crash all'avvio** ([issue 124919](https://github.com/godotengine/godot/issues/124919), vista sulla 4.7.2; 4.8 [DA VERIFICARE]). Rimedio: `macos-26` con Xcode 26.x (Swift 6.3).
3. **Progetto Mobile nel Simulatore = schermo vuoto.** Il contesto OpenGL ES nasce solo se l'impostazione del progetto è `gl_compatibility` ([riga 96](https://github.com/godotengine/godot/blob/4.8-stable/platform/ios/display_layer_ios.mm#L96)); gli argomenti da riga di comando non bastano ([issue 126060](https://github.com/godotengine/godot/issues/126060), [correzione](https://github.com/godotengine/godot/pull/126066) segnata per una futura 4.8.x). Rimedio: in CI scrivere `rendering/renderer/rendering_method.mobile="gl_compatibility"` in `project.godot` **prima** dell'esportazione.
4. **Mac virtuale:** nebbia volumetrica in crash ([issue 126694](https://github.com/godotengine/godot/issues/126694), aperta): impostare `GODOT_MTL_DISABLE_IMAGE_ATOMICS=1`. Lo schermo nero da heap è [corretto](https://github.com/godotengine/godot/issues/124859). Shader «cotti» per Metal puntano ad [Apple7](https://github.com/godotengine/godot/blob/4.8-stable/editor/shader/shader_baker/shader_baker_export_plugin_platform_metal.cpp) e vengono [rifiutati su GPU più vecchie](https://github.com/godotengine/godot/blob/4.8-stable/drivers/metal/rendering_device_driver_metal.cpp#L1192): nelle build di prova niente baker.
5. **Android: `adb` non può passare argomenti** all'app normale. L'ingresso pubblico [li cancella](https://github.com/godotengine/godot/blob/4.8-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotActivity.kt) e `GodotApp` [non è esportata](https://github.com/godotengine/godot/blob/4.8-stable/platform/android/export/gradle_export_util.cpp). Rimedio: preset di prova con `command_line/extra_args`.

Altra trappola: `upload-artifact` [perde i permessi di esecuzione](https://github.com/actions/upload-artifact#permission-loss). Mettere l'app in un `.tar` o in uno `.zip` fatto da noi.

## 1. iOS nel Simulatore

- Renderer: Metal e Vulkan sono [spenti in compilazione](https://github.com/godotengine/godot/blob/4.8-stable/platform/ios/detect.py#L192-L209). Solo Compatibility ([documentazione](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html), [risposta di un maintainer](https://github.com/godotengine/godot/issues/126451)).
- Il ramo x86_64 nasce dallo [script ufficiale](https://github.com/godotengine/godot-build-scripts/blob/main/build-ios/build.sh): arm64 simulator è disattivato.
- Slice nostra: `scons platform=ios target=template_debug arch=arm64 simulator=yes accesskit=no` ([opzioni](https://github.com/godotengine/godot/blob/4.8-stable/platform/ios/detect.py)); poi sostituire `libgodot.a` nella cartella `*-simulator` dell'xcframework esportato ([esempio completo](https://github.com/PostHog/posthog-godot/blob/main/examples/mobile_smoke/README.md)). Tenerla in cache. Tempo sul runner [DA VERIFICARE].
- Alternativa senza compilare: runner Intel `macos-26-intel` con il template x86_64 [DA VERIFICARE]. Il runtime «universal» [non risulta più scaricabile con Xcode 27](https://www.reddit.com/r/iOSProgramming/comments/1wizgff/has_xcode_27_stopped_supporting_universal/) (fonte: utenti).
- Esportazione: `godot --headless --path . --export-debug "iOS" build/ios/Gioco.xcodeproj` con `application/export_project_only=true`.
- Team ID: **serve anche per il solo progetto** ([sorgente](https://github.com/godotengine/godot/blob/4.8-stable/editor/export/editor_export_platform_apple_embedded.cpp#L1752-L1753)). Per il Simulatore basta un segnaposto di 10 caratteri con `CODE_SIGNING_ALLOWED=NO` ([issue 126450](https://github.com/godotengine/godot/issues/126450)). Il vero Team ID va nei Secrets.
- Da Linux: il sorgente si ferma prima di `xcodebuild`, ma la [documentazione richiede macOS](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_ios.html). Esportare su macOS (Linux [DA VERIFICARE]).
- Compilare: `xcodebuild -project Gioco.xcodeproj -scheme Gioco -sdk iphonesimulator ARCHS=arm64 CODE_SIGNING_ALLOWED=NO -derivedDataPath dd build`.
- Avvio: `xcrun simctl launch --console-pty --terminate-running-process <UDID> <bundle> <argomenti>` ([sintassi](https://mobster.dev/blog/simctl-commands)). Variabili d'ambiente: prefisso `SIMCTL_CHILD_`. Argomenti tuoi dopo `++` o `--`, letti con [`OS.get_cmdline_user_args()`](https://github.com/godotengine/godot/blob/4.8-stable/main/main.cpp#L508).
- File di `user://`: `$(xcrun simctl get_app_container <UDID> <bundle> data)/Documents/` ([Godot usa Documents](https://github.com/godotengine/godot/blob/4.8-stable/drivers/apple_embedded/os_apple_embedded.mm#L398-L404)). Schermata: `xcrun simctl io <UDID> screenshot s.png`.
- Sul Mac di Davide (Xcode 27.3) serve la stessa slice scaricata dalla CI; che funzioni collegata con Xcode 27 [DA VERIFICARE].

## 2. macOS

- Da Linux si può. Firma: `codesign/codesign=1` «Built-in (ad-hoc only)»; `rcodesign` è l'opzione 2, un [programma separato](https://github.com/godotengine/godot/blob/4.8-stable/platform/macos/export/export_plugin.cpp#L516-L520).
- Per universal/arm64 attivare `rendering/textures/vram_compression/import_etc2_astc` ([controllo](https://github.com/godotengine/godot/blob/4.8-stable/platform/macos/export/export_plugin.cpp#L2968-L2976)); vale anche per iOS e Android.
- Runner: Metal parte su «Apple Paravirtual device»; con «Virtual» nel nome il motore [sceglie da solo la sincronizzazione sicura](https://github.com/godotengine/godot/blob/4.8-stable/drivers/metal/rendering_device_driver_metal.cpp#L2876). Riserva: `--rendering-driver vulkan`. Compatibility passa ad [ANGLE](https://github.com/godotengine/godot/blob/4.8-stable/platform/macos/display_server_macos.mm#L3978). Non usare `--headless` se servono immagini.
- Notarizzazione: [impossibile con firma ad-hoc](https://github.com/godotengine/godot/blob/4.8-stable/platform/macos/export/export_plugin.cpp#L125-L128); serve Developer ID, cioè il [programma a pagamento](https://developer.apple.com/support/compare-memberships/).

## 3. Android

- Requisiti ([documentazione 4.8](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html)): JDK 17, `platform-tools`, `build-tools/36.1.0`, `platforms/android-36`, `ndk/29.0.14206865`, `cmake/3.22.1`. NDK e Gradle servono per la build Gradle (AAB). `ubuntu-24.04` [li ha quasi tutti](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md).
- Percorsi: `export/android/java_sdk_path` e `export/android/android_sdk_path`; senza impostazioni dell'editor valgono [`JAVA_HOME` e `ANDROID_HOME`](https://github.com/godotengine/godot/blob/4.8-stable/platform/android/export/export.cpp#L58-L61).
- Chiave di prova: `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `_USER`, `_PASSWORD` (e `..._RELEASE_...` dai Secrets) ([documentazione](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html)).
- APK: `godot --headless --export-debug "Android" build/g.apk`. AAB: `gradle_build/use_gradle_build=true`, `gradle_build/export_format=1`, aggiungere `--install-android-build-template` ([opzione](https://github.com/godotengine/godot/blob/4.8-stable/main/main.cpp#L657)). Emulatore: `architectures/x86_64=true`.
- KVM su runner x86_64: [regola udev](https://github.blog/changelog/2024-04-02-github-actions-hardware-accelerated-android-virtualization-now-available). Grafica: `-no-window -gpu lavapipe` ([modi](https://developer.android.com/studio/run/emulator-acceleration); `swiftshader_indirect` è deprecato). Godot Mobile nell'emulatore: [DA VERIFICARE]; in 4.8 c'è una [correzione dello schermo nero](https://github.com/godotengine/godot/pull/121701).
- Avvio: `adb shell am start -n <pacchetto>/com.godot.game.GodotAppLauncher`. Con immagine `google_apis`, `adb root` e `--esa command_line_params` verso `.../GodotApp` dovrebbe passare argomenti [DA VERIFICARE]. File: `adb shell run-as <pacchetto> cat files/<nome>` [DA VERIFICARE].
- Google Play: [API 36 dal 31/8/2026](https://developer.android.com/google/play/requirements/target-sdk) (predefinita in Godot 4.8); [pagine da 16 KB obbligatorie per gli aggiornamenti dall'1/2/2027](https://developer.android.com/guide/practices/page-sizes) (Godot le supporta [con NDK r28+](https://github.com/godotengine/godot/pull/106358); controllare comunque l'AAB). Modulo base [200 MB compressi](https://support.google.com/googleplay/android-developer/answer/9859372). Account personale nuovo: [12 tester per 14 giorni](https://support.google.com/googleplay/android-developer/answer/14151465).
- Minimo SDK: 24; con Vulkan [consigliato 29](https://github.com/godotengine/godot/blob/4.8-stable/editor/export/android_sdk_manager.h).

## 4. Windows

- Da Linux si può. `application/modify_resources` scrive icona e versione [dentro Godot](https://github.com/godotengine/godot/blob/4.8-stable/platform/windows/export/export_plugin.cpp#L195-L204): `rcedit` non serve. Firma (`codesign/enable`) da Linux con `osslsigncode`.
- Runner senza GPU: D3D12 usa WARP e `opengl3_angle` usa ANGLE su WARP ([prova su runner GitHub](https://gpty.dev/blog/the-windows-fallback-was-already-there/)). Vulkan manca: serve [Mesa lavapipe](https://github.com/hi-godot/godot-ai/issues/586). `--headless` non disegna nulla.
- Argomenti utili: `--rendering-driver d3d12` oppure `--rendering-method gl_compatibility --rendering-driver opengl3_angle`.
- Firma: senza, SmartScreen blocca con avviso; anche firmato la reputazione [va costruita, EV compreso](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/smartscreen-reputation). OV 150-300 USD l'anno; Azure Artifact Signing circa 10 USD al mese ma [per privati solo USA e Canada](https://learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options). Microsoft Store firma gratis. Su Steam non è richiesta [DA VERIFICARE].

## 5. Runner GitHub

- Etichette: `macos-26` (predefinito), `macos-26-intel`, `macos-15`, `xcode-27` (macOS 27), `ubuntu-24.04`, `ubuntu-26.04`, `windows-latest` ([elenco](https://github.com/actions/runner-images)).
- [`macos-26`](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md): Xcode 26.6 predefinito, iOS 26.2/26.4/26.5 con iPhone 17, 17 Pro, Air e iPad (A16), Air, mini, Pro.
- [`xcode-27`](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md): Xcode 27.1 predefinito (anche 27.3 RC), iOS 27.0-27.2, iPhone 18 Pro, iPhone Duo, stessi iPad.
- macOS arm64: [3 CPU, 7 GB, 14 GB di disco](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), niente virtualizzazione annidata. Dai template (1,35 GB) estrarre solo ciò che serve.
- Minuti [gratis e illimitati nei repo pubblici](https://docs.github.com/en/billing/concepts/product-billing/github-actions) (runner standard). Insieme: [20 lavori, di cui 5 macOS](https://docs.github.com/en/actions/reference/limits). Cache [10 GB, tolta dopo 7 giorni senza uso](https://docs.github.com/en/actions/reference/workflows-and-actions/dependency-caching). Artefatti [90 giorni](https://docs.github.com/en/actions/how-tos/writing-workflows/choosing-what-your-workflow-does/storing-and-sharing-data-from-a-workflow): mettere `retention-days` basso; se la quota di 500 MB valga per repo pubblici [DA VERIFICARE].
- Binari: da [godot-builds 4.8-stable](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable), controllati con `SHA512-SUMS.txt` (`Godot_v4.8-stable_linux.x86_64.zip`, `..._macos.arm64.zip`, `..._win64.exe.zip`, `..._export_templates.tpz`).

## 6. Scadenze dei negozi

- Oggi: build con [SDK 26 o successivo](https://developer.apple.com/support/upcoming-requirements/). Da **aprile 2027**: [SDK iOS 27 e minimo iOS 15](https://developer.apple.com/app-store/submitting/). Xcode 27.3 [accettato dal 14/12](https://developer.apple.com/help/app-store-connect/release-notes).
- Privacy: obbligatorie le [ragioni d'uso delle API](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api); Godot ha le opzioni `privacy/*_access_reasons` e genera `PrivacyInfo.xcprivacy` ([sorgente](https://github.com/godotengine/godot/blob/4.8-stable/editor/export/editor_export_platform_apple_embedded.cpp)).
- [Dimensioni](https://developer.apple.com/help/app-store-connect/reference/app-uploads/maximum-build-file-sizes): app iOS 4 GB, eseguibile (testo) 500 MB; macOS 200 GB.
- Steam su Mac: [64 bit e notarizzazione](https://partner.steamgames.com/doc/store/application/platforms), più le due autorizzazioni per l'overlay.
- [Steam Deck Verified](https://partner.steamgames.com/doc/steamhardware/compat): tutto col controller, icone giuste, testo leggibile, 30 fps a 800p, nessun avviso di compatibilità.

## 7. Test GDScript

- [GUT](https://github.com/bitwes/Gut) (MIT): JUnit con `-gjunit_xml_file`, headless; il README arriva a 9.7.1 per la 4.7.x, 4.8 non dichiarata. Attenzione: [esce con 0 anche se non parte nessun test](https://www.openredsoftware.com/blog/run-godot-unit-tests-command-line).
- [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) (MIT): JUnit e HTML; la 6.2.x dichiara fino a 4.7.1, la 7.0 (in sviluppo) 4.8.dev7; headless con `--ignoreHeadlessMode`.
- Pro librerie: asserzioni, finti oggetti, segnali. Contro: dipendenza che insegue ogni versione di Godot.
- **Consiglio: tenere l'esecutore `prova_*`**, aggiungendo: errore se zero prove, errori di script intercettati con `Logger`, JUnit scritto da noi.

## 8. Novità utili (nomi esatti)

- [`OS.add_logger(logger)` / `OS.remove_logger`](https://docs.godotengine.org/en/4.8/classes/class_logger.html): classe `Logger` con `_log_message(message, error)` e `_log_error(function, file, line, code, rationale, editor_notify, error_type, script_backtraces)`; chiamata da più thread, usare `Mutex`. Tracce in release: `debug/settings/gdscript/always_track_call_stacks`.
- [`RenderingServer.get_rendering_info()`](https://docs.godotengine.org/en/4.8/classes/class_renderingserver.html) con `RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS`, `_MESH`, `_SURFACE`, `_DRAW`, `_SPECIALIZATION`. [Solo Forward+ e Mobile](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html).
- [`Image.compute_image_metrics(altra, use_luma)`](https://docs.godotengine.org/en/4.8/classes/class_image.html): `max`, `mean`, `mean_squared`, `root_mean_squared`, `peak_snr`.
- [`--fixed-fps <n>`, `--write-movie <file.avi|png>`, `--quit-after <n>`, `--disable-vsync`, `--log-file`](https://docs.godotengine.org/en/4.8/tutorials/editor/command_line_tutorial.html).
- [Shader baker](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html#shader-baker) (`shader_baker/enabled`): Windows cuoce Vulkan e D3D12, macOS Vulkan e Metal, Linux solo Vulkan. **Non funziona con `--headless`**, non con Compatibility, e l'editor deve usare [lo stesso renderer](https://github.com/godotengine/godot/blob/4.8-stable/editor/export/editor_export_platform_apple_embedded.cpp#L204-L209) del bersaglio.
- [Patch delta](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_pcks.html) (dalla [4.6](https://godotengine.org/releases/4.6)): `--export-patch <preset> <file> --patches <pck,...>`; i pacchetti base devono essere identici a quelli installati.
