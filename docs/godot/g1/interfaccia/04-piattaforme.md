# 04 — Piattaforme: come arriva il gioco Godot sui dispositivi

Controllato il 21–22/12/2026. I numeri tra parentesi quadre [1]…[50] rimandano agli indirizzi in fondo.
**Verificato** = letto nella fonte ufficiale o provato qui (Godot 4.8 su Linux). `[DA VERIFICARE]` = non provato o fonte non ufficiale.
Niente è stato provato su un iPhone, in Safari o con Xcode.

## Risposta per Davide: come avrò il gioco su iPhone?

**Scelta di Davide del 22/12: niente account Apple a pagamento, per ora.** Quindi niente TestFlight, App Store, Accedi con Apple, Game Center e notifiche:
il gioco non deve dipendere da nessuno di questi. Restano due strade gratuite, e servono tutte e due.

| | App installata dal Mac (gratis) | Godot nel browser (Safari) |
|---|---|---|
| Come ci arrivi | iPhone collegato al Mac (cavo la prima volta), Xcode con l'ID Apple gratuito, «installa» | apri un indirizzo |
| Durata | **7 giorni**, poi si reinstalla dal Mac; massimo 3 app per telefono [1] | nessuna scadenza |
| Per chi | solo i telefoni che colleghi al tuo Mac | chiunque abbia l'accesso |
| Grafica | la migliore per telefono (motore «Mobile», Metal) | la più semplice (motore «Compatibility», WebGL 2) |
| Scaricamento | una volta per installazione | motore ~7–10 MB compressi (32 MB aperto) più il gioco |
| Schermo intero | sì | su iPhone no; solo aggiungendo il sito alla schermata Home |
| Vibrazione | sì | no |
| Audio | completo | ridotto (niente riverbero, filtri, Doppler), con un crash ancora aperto |
| Memoria | di più | poca: Safari chiude o ricarica la pagina se il gioco è pesante |
| Salvataggi | restano reinstallando sopra; si perdono togliendo l'app `[DA VERIFICARE]` | Safari può cancellarli dopo 7 giorni senza visite |
| Costo | 0 | 0 |

**Raccomandazione**
1. **L'app installata dal Mac è quella su cui si giudica il gioco** (grafica, fluidità, audio, comandi) a ogni tappa importante.
2. **La versione nel browser è quella di tutti i giorni**, più semplice: va tenuta leggera e provata presto su Safari, perché è l'unica che arriva sul telefono senza Mac.
3. **La versione di oggi su tornil.it resta dov'è** finché quella nuova non è almeno alla pari sul telefono di Davide.
4. L'account a pagamento (99 USD l'anno, poi TestFlight con versioni da 90 giorni [2][3]) torna sul tavolo solo se Davide lo chiede: i passi sono già scritti nel §2.

**Che cosa serve per la prima installazione gratuita:** Godot 4.8 con i pacchetti di esportazione sul Mac (oggi c'è la 4.7.2 senza pacchetti),
l'ID Apple gratuito dentro Xcode (lo inserisce Davide), il telefono in «modalità sviluppatore». Il Mac è già adatto: M3 Pro, Xcode 27.3 (audit G0).
Script di esportazione, pacchetti e firma sono del lavoro «compilazione»; qui restano i limiti e le regole.

## 1. Godot 4.8 nel browser su iPhone

Godot 4.8 è uscito stabile il 10/12/2026 [7].

| Voce | Stato | Fonte |
|---|---|---|
| Motore grafico | solo Compatibility su WebGL 2. Godot non usa WebGPU, anche se Safari 26 ce l'ha | [8][9] |
| Thread | esportazione **senza thread** (la normale dal 4.3): non servono intestazioni speciali. Con i thread servono COOP `same-origin` e COEP `require-corp` | [8] |
| Peso motore | `godot.wasm` 32,0 MB; gzip 9,6 MB; brotli 6,8 MB (misurato qui sul modello `web_nothreads_release`) | prova locale |
| Versione iOS minima | iOS 16 (istruzioni SIMD) | [10] |
| Memoria per scheda | Apple non dà un limite. Segnalazioni di terzi: stare ben sotto 1,5 GB; la memoria WASM non si restringe `[DA VERIFICARE sul tuo iPhone]` | [11][12] |
| Audio «Sample» (predefinito) | poca latenza, ma niente effetti sui bus, riverbero, Doppler, audio generato; posizione non sempre corretta | [8] |
| Audio «Stream» | tutte le funzioni, ma più ritardo, soprattutto senza thread | [8] |
| Schermo intero / orientamento | su iPhone manca lo schermo intero per gli elementi e il blocco dell'orientamento. Da schermata Home il sito si apre come app (iOS 26+) | [13][14][15] |
| Vibrazione | non disponibile in Safari iOS | [16] |
| Blocco puntatore | non disponibile (inutile col tocco) | [17] |
| Controller | sì; compare dopo la pressione di un tasto | [18][8] |
| Avvio | gli shader WebGL si compilano bloccando il caricamento (una segnalazione: ~6 s). Tempo sul gioco: `[DA VERIFICARE]` | [19] |
| Salvataggi | IndexedDB; non in navigazione privata. Cancellati dopo 7 giorni di uso di Safari senza interagire col sito; esenti le app aggiunte alla Home, che però hanno un archivio separato | [8][20] |
| Secondo piano | la scheda si ferma | [8] |

**Problemi aperti o recenti** (issue di godotengine/godot)

| Issue | Cosa | Stato letto |
|---|---|---|
| [21] #116750 | pagina che va in crash su iOS dopo 10–30 minuti di suoni ripetuti in modalità Sample (visto con 4.5.1) | aperta |
| [22] #126426 | immagine ferma dopo il primo fotogramma su iOS 18.1 | chiusa il 13/12 senza correzione confermata `[DA VERIFICARE]` |
| [23] WebKit 323104 | l'audio della scheda può morire senza errori | segnalata 1/9/2026 |
| [24] #124726 | scie Trail3D vuote nel web | risolta in 4.8 |

**Cosa serve su tornil.it per ospitare una prova web** (tornil in sola lettura, niente modificato)
- **Provato qui:** con le regole di sicurezza (CSP) che il gioco ha oggi il motore **non parte** (blocca lo script dentro la pagina); aggiungendo la sua impronta sha256 **parte** (Chromium, non Safari). Il server prevede già le impronte.
- Il server non conosce ancora il tipo di file `.pck` (i contenuti di Godot): va aggiunto prima di pubblicare una prova web `[DA VERIFICARE]`.

### Cosa si perde in grafica [25]

| Effetto | Forward+ (PC) | Mobile (telefono) | Compatibility (web) |
|---|---|---|---|
| Riflessi a schermo (SSR), nebbia volumetrica, SDFGI, SSIL | sì | no | no |
| Ombre da contatto, ombre morbide PCSS | sì | contatto no (nuove in 4.8 solo Forward+) | no |
| SSAO (ombre negli angoli) | sì | **no** | sì |
| TAA / FSR2 | sì | no | no |
| MSAA 3D | sì | sì | sì (senza alpha-to-coverage) |
| Decal | sì | sì | sì (novità 4.8: 8 per superficie) |
| Bagliore, nebbia semplice, correzione colore | sì | sì | sì |
| Profondità di campo, compute shader, effetti del compositor | sì | sì | no |
| Scie di particelle e collisioni SDF delle particelle | sì | in parte `[DA VERIFICARE]` | no |
| Calcolo dei colori in alta gamma (HDR) | sì | sì, ridotta | no (8 bit) |

## 2. App iOS nativa

| Cosa serve | Oggi | Fonte |
|---|---|---|
| Mac | sì, per compilare e firmare (Godot lo richiede) | [26] |
| Xcode per l'App Store | almeno Xcode 26 (SDK iOS 26). **Da aprile 2027: Xcode 27** | [27][28] |
| Xcode 27.3 | già presente sul Mac di Davide (audit G0) | [29] |
| Grafica | Metal nativo (predefinito), motore Mobile; Metal 4 su iOS 26+ | prova locale, [30] |
| Programma Apple | 99 USD/anno; persona (compare il nome legale) o azienda (serve codice D-U-N-S) | [2] |
| **Senza pagare (strada scelta)** | 10 identificativi, 3 dispositivi, 3 app per dispositivo, scadenza 7 giorni, niente TestFlight | [1] |
| TestFlight | 100 tester interni (senza revisione), 10.000 esterni (la prima versione è rivista); 90 giorni per versione | [3] |
| Privacy | indirizzo web della privacy obbligatorio e risposte sui dati. Godot genera `PrivacyInfo.xcprivacy` | [4], prova |
| Età | questionario; fasce 4+/9+/13+/16+/18+. Armi frequenti → 13+. Per noi probabile 9+ o 13+ `[DA VERIFICARE compilando]` | [5] |
| Crittografia | Godot scrive già `ITSAppUsesNonExemptEncryption = false` | [31], prova |
| Peso | massimo 4 GB non compressi. Oltre 200 MB su rete cellulare iOS chiede conferma (fonte non Apple) | [32][33] |
| Contenuti a parte | On-Demand Resources è deprecato: non usarlo (Apple indica Background Assets) | [34] |
| Europa (DSA) | se ti dichiari operatore commerciale, **indirizzo, telefono ed email diventano pubblici** sulla pagina App Store. Con solo TestFlight non si applica | [6] |

**Esportazione da Linux: provata qui, riuscita** (progetto minimo, `export_project_only`, squadra finta): escono il progetto `.xcodeproj`, le librerie e la privacy. Serve l'icona 1024 px. iOS minimo 15.0, iPhone e iPad. Non è stato compilato con Xcode.
**Compilare su GitHub Actions:** i Mac standard sono gratis e senza limiti per i repository pubblici [35]; Xcode 27 sta sull'immagine `xcode-27` [36]. Il procedimento (compila, firma, carica su TestFlight) è `[DA VERIFICARE]`: non è stato scritto né provato. Le chiavi stanno solo nei «Secrets» di GitHub, mai in un file.
**Da sapere:** tenere **spento lo «shader baker»** su iOS (crash sui chip A12/A13, iPhone XR/11/SE2) [37]. Il simulatore sui Mac Apple Silicon non compilava con i modelli 4.8 (chiusa, correzione `[DA VERIFICARE]`); il telefono vero sì [38].

**Passi in ordine.** Valgono 1 e 2; da 3 a 7 solo se un giorno si apre l'account a pagamento.

| # | Passo | Chi | Costo |
|---|---|---|---|
| 1 | Preparare l'esportazione iOS (icona, nome, identificativo, preset senza dati personali) | agenti | 0 |
| 2 | Prima installazione gratuita dal Mac col cavo; si ripete ogni 7 giorni | Davide mette l'ID Apple in Xcode, il resto gli agenti | 0 |
| 3 | Iscriversi al programma (ID Apple con doppia verifica, nome legale, accettare i contratti) | **solo Davide** | 99 USD/anno |
| 4 | Creare l'app in App Store Connect; creare la chiave API e metterla nei Secrets di GitHub | **solo Davide** | 0 |
| 5 | Scrivere e provare il procedimento su GitHub Actions | agenti | 0 |
| 6 | Installare TestFlight sull'iPhone e accettare l'invito | Davide | 0 |
| 7 | (Solo per l'App Store) pagina privacy, immagini, età, DSA, invio alla revisione | agenti preparano, Davide approva | 0 |

## 3. Le altre piattaforme

| Piattaforma | Cosa serve | Costo | Fonte |
|---|---|---|---|
| iPad | la stessa app dell'iPhone; interfaccia da adattare. Nel browser lo schermo intero c'è | compreso | [13] |
| Android | pacchetto AAB (compilazione Gradle); **target API 36** (dal 31/8/2026); 4.8 usa 36, minimo Android 7 (API 24) | account Play 25 USD una volta | [39][40], prova |
| Android, account personale nuovo | prova chiusa con **12 tester** iscritti per 14 giorni di fila, più un telefono Android per la verifica | — | [41] |
| Android, pagine da 16 KB | obbligo per gli aggiornamenti dal 1/2/2027; **Godot 4.8 le supporta** (librerie arm64 allineate a 0x4000, controllato qui) | 0 | [42], prova |
| macOS | firma «Developer ID» e notarizzazione, altrimenti il Mac blocca l'app. Godot può farle anche da Linux (rcodesign) | compreso nei 99 USD | [43] |
| Windows, sito proprio | senza firma c'è l'avviso SmartScreen; anche firmando resta finché il file non ha «reputazione». Certificato ~150–300 USD/anno; il servizio Azure economico per le persone è solo USA/Canada | 0 o 150–300/anno | [44] |
| Windows, Microsoft Store | pacchetto MSIX firmato gratis, senza avvisi; registrazione persona gratuita | 0 | [44][45] |
| Steam | 100 USD per gioco (rimborsati dopo 1.000 USD di ricavi); **almeno 21 giorni** dal pagamento all'uscita e pagina «in arrivo» per 2 settimane; la verifica può durare fino a 30 giorni | 100 USD | [46][47] |

**Steam**
- **GodotSteam:** licenza MIT, versione 4.24 con build per Godot 4.8; solo computer e Android, non iOS né web [48]. Serve solo per obiettivi, classifiche e simili.
- **Steam Deck «Verificato»:** tutto col controller e con le icone giuste, tastiera a schermo, 1280×800, testo minimo 9 px (consigliati 12), 30 fps fissi di base [49].
- **Cloud** e **Steam Input** funzionano anche senza codice (Auto-Cloud; emulazione gamepad). Non sincronizzare le impostazioni video [49].
- **IA:** vanno dichiarati i contenuti creati con l'IA e inclusi nel gioco (modelli Meshy, immagini, voci, traduzioni) [50]. Aiuti per scrivere il codice non sono il punto.

## 4. Licenze e store

| Cosa | Licenza | Obbligo / avvertenza |
|---|---|---|
| Godot | MIT | testo della licenza e avvisi delle librerie incluse in una schermata «Licenze» del gioco [51] |
| Jolt (dentro Godot) | MIT | come sopra [51] |
| Font (Courier Prime, Stardos Stencil, Noto Sans JP) | SIL OFL | si possono mettere nell'app con copyright e testo della licenza [52]; manca accanto in `public/font` il testo per Noto Sans JP |
| Modelli CC BY 4.0 | CC BY | nome dell'autore, licenza, indicare le modifiche (nel gioco, non solo in `CREDITS.md`) |
| CC BY e protezioni degli store | — | **zona grigia**: CC BY 4.0 vieta di aggiungere protezioni che limitino i diritti di chi riceve, e gli store ne mettono una loro [53]. Non è un parere legale. Riduce il rischio: modelli propri, CC0, Meshy con piano a pagamento, o permesso scritto dell'autore |
| Modelli Meshy | dipende dal piano | piano di Davide `[DA VERIFICARE]` (`CREDITS.md` del gioco) |
| IPAGothic nelle texture | — | usato solo come immagine; controllare la sua licenza prima degli store `[DA VERIFICARE]` |

La direzione «niente NC/ND» già presa nel gioco va mantenuta. Nessun DRM aggiunto da noi.

## 5. Profili grafici

Obiettivi della Direttiva 2.0, §19: computer **60 fps stabili**; telefoni moderni **60 dove sostenibile**; telefoni compatibili **30 come minimo**; Steam **60**.
I valori sotto sono **proposte da tarare sui dispositivi veri**, non misure. I profili definitivi li tiene il lavoro «compilazione» (`ProfiloGrafico` nel progetto comune).

| Impostazione di Godot 4.8 | Mobile (telefono) | Low (vecchi, web) | Medium (iPad, Deck) | High (PC, Mac) | Ultra (PC forte) |
|---|---|---|---|---|---|
| Motore | Mobile | Compatibility | Mobile (Deck: Forward+ da provare) | Forward+ | Forward+ |
| `scaling_3d/scale` | 0,75 | 0,67 | 0,85 | 1,0 | 1,0 |
| Ingrandimento | MetalFX spaziale su Apple, altrimenti FSR1 `[DA VERIFICARE]` | bilineare | MetalFX / FSR1 | FSR2 o MetalFX temporale se scale<1 | nessuno + TAA |
| MSAA 3D | 2× | spento | 2× | 2× | 4× |
| Ombra del sole (mappa) | 2048 | 1024 | 2048 | 4096 | 4096 |
| Distanza ombre (predefinita 100) | 150 | 80 | 250 | 500 | 800 |
| Distanza di visuale (mare/isole) | 6 km | 4 km | 8 km | 12 km | 16 km |
| Soglia LOD (`threshold_pixels`) | 2 | 4 | 1,5 | 1 | 1 |
| Particelle contemporanee | 1.500 | 800 | 2.500 | 4.000 | 6.000 |
| SSR / nebbia volumetrica / SSAO | no | no | no | sì | sì, qualità alta |
| Obiettivo fps | 60 su iPhone recente, mai sotto 30 | 30 stabili | 60 (Deck: ≥30 a 800p, richiesto da Valve) | 60 | 60 a risoluzione piena |

- MetalFX esiste in 4.8, spaziale e temporale, solo con Metal (iOS/macOS); FSR2 solo in Forward+ (prova locale). Supporto sui singoli chip `[DA VERIFICARE]`.
- Punto di partenza già usato dal gioco (`REGOLE-GRAFICA.md` §1): telefono ≤250.000 triangoli, ≤150 disegni, ≤1.500 particelle, logica ≤4 ms su A13; tablet/PC ≤450.000, ≤220, ≤4.000.
- Comando utile: `?q=bassa|media|alta` di oggi diventa i profili Low / Mobile / High, con «Automatico» e scelta a mano nelle opzioni.

**Dispositivi di prova:** il tuo iPhone (modello da dirci); un iPhone 11 o SE 2 (A13) come minimo, se si trova in prestito; un iPad; il tuo Mac; un Android medio; Steam Deck o PC Windows medio (solo quando si arriva lì).

## 6. Rischi, dal più grave

| # | Rischio | Rimedio |
|---|---|---|
| 1 | La grafica «telefono» delude: su Mobile mancano SSR, nebbia volumetrica, SSAO, TAA | progettare mare e cielo **prima per Mobile**; gli effetti da PC sono un di più. Prova precoce sull'iPhone |
| 2 | Si scopre tardi che sull'iPhone va piano, scalda o chiude l'app | installazione gratuita dal Mac già con la prima scena; misurare fps, memoria e calore ogni tappa |
| 3 | Versione di Xcode o di Godot che cambia le regole (aprile 2027) | usare Xcode 27 sul procedimento; restare su 4.8.x e aggiornare solo dopo prova |
| 4 | Modelli con licenza non adatta agli store (CC BY, Meshy gratuito, IPAGothic) | inventario prima del porting; sostituire i dubbi |
| 5 | L'app gratuita scade dopo 7 giorni e la firma non è mai stata provata | uno script solo per esportare e installare; prova subito con l'app vuota |
| 6 | Il web su iPhone è fragile (memoria, audio, immagine ferma) ma è l'unica via senza Mac | profilo leggero, prova su Safari vero prima di prometterlo, la versione di oggi resta online |
| 7 | Dati personali pubblici con la dichiarazione DSA | decidere prima dell'App Store (casella postale, contatti dedicati) |
| 8 | Si perdono i salvataggi passando dal sito all'app | definire il formato di esportazione (vedi §8) |

## 7. Decisioni che spettano a Davide

| Decisione | Spesa | Stato |
|---|---|---|
| Programma Apple a pagamento | 99 USD/anno | **deciso il 22/12: mai, per ora** |
| Repository | — | **deciso il 22/12: resta pubblico** (dentro solo materiale ripubblicabile) |
| Android | 25 USD + 12 tester | da decidere più avanti |
| Steam | 100 USD | da decidere dopo una versione PC completa |
| Windows fuori da Steam | 0 (Microsoft Store) o 150–300 USD/anno | consigliato Microsoft Store, niente certificato |
| Telefono di prova più vecchio | prestito o usato | consigliato in prestito |

Da dirci: modello di iPhone, se c'è un iPad o un Android.

## 8. Il gioco di oggi su tornil.it (proposta, niente modificato)

1. La versione three.js **resta online com'è** a `/apps/aurora-squadron/pacifico/`; solo correzioni di errori.
2. Il progetto Godot vive in una cartella sua: non sovrascrive `dist/` e non entra nel caricamento FTP di `pubblica.yml` (che oggi pubblica solo la cartella del gioco).
3. Un'eventuale anteprima web di Godot va a un indirizzo **diverso**, dietro l'accesso, con la sua eccezione di sicurezza (da fare in tornil).
4. Si cambia solo quando la versione Godot è almeno alla pari, controllata sull'iPhone di Davide; la vecchia resta raggiungibile.
5. I progressi non passano da soli dal sito all'app: per chi cura i servizi serve un formato di salvataggio con versione, esportabile (o sincronizzato con tornil) `[DA VERIFICARE]`.

## Indirizzi (letti il 21–22/12/2026)

[1] developer.apple.com/help/account/basics/about-your-developer-account · developer.apple.com/support/compare-memberships
[2] developer.apple.com/help/account/membership/program-enrollment
[3] developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview
[4] developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy
[5] developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions
[6] developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements
[7] godotengine.org/releases/4.8 · github.com/godotengine/godot/releases/tag/4.8-stable
[8] raw.githubusercontent.com/godotengine/godot-docs/4.8/tutorials/export/exporting_for_web.rst
[9] webkit.org/blog/17333/webkit-features-in-safari-26-0 (15/9/2025)
[10] github.com/godotengine/godot-docs/issues/12231
[11] github.com/mmotorny/volya-engine/issues/443 (25/11/2026, terzi)
[12] bugs.webkit.org/show_bug.cgi?id=300782
[13] caniuse.com/fullscreen · bugs.webkit.org/show_bug.cgi?id=328773 (24/10/2026)
[14] caniuse.com/wf-screen-orientation-lock
[15] come [9]
[16] caniuse.com/vibration
[17] caniuse.com/pointerlock
[18] caniuse.com/gamepad
[19] github.com/godotengine/godot-proposals/issues/15346
[20] webkit.org/blog/10218/full-third-party-cookie-blocking-and-more (24/3/2020) · webkit.org/tracking-prevention
[21] github.com/godotengine/godot/issues/116750 (25/2/2026)
[22] github.com/godotengine/godot/issues/126426
[23] bugs.webkit.org/show_bug.cgi?id=323104
[24] github.com/godotengine/godot/issues/124726
[25] raw.githubusercontent.com/godotengine/godot-docs/4.8/tutorials/rendering/renderers.rst
[26] docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
[27] developer.apple.com/support/upcoming-requirements/requirement-20260428a
[28] developer.apple.com/news?id=k1mtkt1k · developer.apple.com/app-store/submitting
[29] developer.apple.com/xcode/system-requirements
[30] docs.godotengine.org/en/stable/engine_details/architecture/internal_rendering_architecture.html
[31] developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption
[32] developer.apple.com/help/app-store-connect/reference/app-uploads/maximum-build-file-sizes
[33] newly.app/guides/ios-app-size-limit-cellular (21/10/2026, terzi)
[34] developer.apple.com/help/app-store-connect/reference/app-uploads/on-demand-resources-size-limits
[35] docs.github.com/en/actions/reference/runners/github-hosted-runners
[36] github.blog/changelog/2026-10-15-xcode-27-runner-image-generally-available
[37] github.com/godotengine/godot/issues/125691
[38] github.com/godotengine/godot/issues/126450
[39] support.google.com/googleplay/android-developer/answer/11926878
[40] support.google.com/googleplay/android-developer/answer/6112435
[41] support.google.com/googleplay/android-developer/answer/14151465
[42] developer.android.com/16kb-page-size · godotengine.org/article/godot-4-5-making-dreams-accessible
[43] raw.githubusercontent.com/godotengine/godot-docs/4.8/tutorials/export/exporting_for_macos.rst
[44] learn.microsoft.com/en-us/windows/apps/package-and-deploy/code-signing-options
[45] learn.microsoft.com/en-us/windows/apps/publish/whats-new-individual-developer
[46] partner.steamgames.com/doc/gettingstarted/appfee
[47] partner.steamgames.com/doc/gettingstarted/onboarding
[48] codeberg.org/godotsteam/godotsteam · godotsteam.com/blog/2026/12/13/godot-48-and-godotsteam-5
[49] partner.steamgames.com/doc/steamhardware/compat · /doc/features/cloud · /doc/features/steam_controller/steam_input_gamepad_emulation_bestpractices
[50] partner.steamgames.com/doc/gettingstarted/contentsurvey
[51] docs.godotengine.org/en/stable/about/complying_with_licenses.html · github.com/jrouwe/JoltPhysics
[52] openfontlicense.org/ofl-faq
[53] creativecommons.org/licenses/by/4.0/legalcode (sez. 2.a.5) · creativecommons.org/faq
