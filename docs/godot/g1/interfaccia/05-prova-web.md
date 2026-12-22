# 05 — Prova del gioco Godot nel browser (22/12/2026)

## A che punto siamo (22/12, mattina)

Il gioco nel browser si gioca dal menu al volo, col dito, col solo controller e con mouse e tastiera. **Mai provato: un iPhone o un iPad
veri, Safari, un controller vero.** Qui c'era solo Chromium senza scheda grafica, con le misure e il nome di quei dispositivi: i fotogrammi
al secondo e la memoria visti qui non dicono niente dell'iPhone.

Rifare la prova: `node godot/strumenti/interfaccia/web/prova-web.mjs --solo-pacchetto`, poi un processo per giro con
`--usa-pacchetto --giro=iphone|volo|ipad|controller|computer|audio` (1–4 minuti l'uno, due alla volta su 4 processori). Foto e numeri in `/tmp/foto-web/`.
Serve il gioco sotto `/apps/aurora-pacific-3d/gioco/` con una CSP come quella di tornil.it (niente eval) e una `auroraPagina` finta.

| Provato (Chromium) | |
|---|---|
| Tacca detta dalla pagina, in piedi e di lato, in menu, volo e account; iPad riconosciuto anche se Safari dice «Macintosh» | sì |
| Audio fermo fino al primo tocco; modulo account con campi veri, sopra la tastiera (`visualViewport`); sito finto | sì |
| Impostazioni e carriera dopo il ricaricamento; giapponese senza caratteri mancanti | sì |
| Volo con due dita; pausa; telefono girato in pausa e in volo | sì |
| Solo controller (DualSense finto, mappa «standard»): menu, opzioni, hangar, campagna, briefing, volo, pausa, vibrazione | sì |
| Pausa se il controller si spegne, se si cambia app, se Esc libera il puntatore; schermo intero sul computer | sì |

Cose del motore da ricordare: `RenderingDevice` e le classi `RD…` nel browser non esistono (uno script che le nomina non si compila: lo controlla
`prova_pagina_web`); i controller si chiamano tutti «Standard Gamepad Mapping», il nome vero è in `navigator.getGamepads()`; Godot non li fa
vibrare, lo fa `PaginaWeb`; su iPhone Safari non fa vibrare né telefono né controller `[DA VERIFICARE]`; gli shader non restano sul disco.

**Scorta audio** (`audio/driver/output_latency.web`). Senza thread il suono si prepara fra un fotogramma e l'altro. Quanto tace un tono fisso
se ogni fotogramma tiene occupato il gioco per tanti ms:

| Scorta | 15 ms | 25 ms | 33 ms | 45 ms | 60 ms |
|---|---|---|---|---|---|
| 50 (di serie, vera 46) | 1% | 20% | 36% | 51% | 62% |
| **100 (scelta, vera 93)** | 0% | 0% | 0% | 7% | 26% |
| 150 (vera 186) | 0% | 0% | 0% | 0% | 0% |

**Audio misurato** (differenza in dB rispetto al suono senza effetto; la prova di Stream senza thread varia di qualche dB sugli acuti)

| | computer | browser Stream senza thread | Stream con thread | Sample |
|---|---|---|---|---|
| Tettuccio, acuti | −20 | −20 | −20 | 0 |
| Radio, bassi / acuti | −28 / −61 | −20 / −47…−50 | −28 / −61 | 0 / 0 |
| Abbassamento, volume a metà | −10 / −6 | −10 / −6 | −10 / −6 | 0 / −6 |
| Picco col limitatore (dBFS) | −1,6 | −1,6 | −1,6 | **+12** (distorce) |
| Ritardo del suono | — | 44–81 ms | 67 ms | 0–12 ms |
| Silenzio dopo uno scatto di 250 ms | — | **260–285 ms** | 0 ms | 0 ms |

**Peso** (MB, con il solo F6F): motore `.wasm` 32 (gzip 9,6; brotli 6,8); `.pck` 197 (gzip 130); totale 230 (gzip 141).
Dentro il `.pck`: texture per computer (S3TC, BPTC) 75, per telefono (ETC2, ASTC) 75, modelli 14, mare 13, audio 6, nuvole 5.

| Da togliere per il telefono | MB (gzip) | Condizione |
|---|---|---|
| Texture da computer | 75 (45) | profilo di esportazione separato; non girerà sui computer senza ETC2 `[DA VERIFICARE]` |
| Aerei a 4096 | 41 (26) | profilo telefono corretto, e `vestito.gd` non deve dare errore se manca la piena |
| Piloti a piena misura | 27 (19) | restano i «leggero» |

Memoria in Chromium: WASM 137 MB, pagina circa 700 MB; non è quella di un iPhone. Menu dopo 10–16 s, seconda volta 8–9 s (locale, grafica software).

## Solo letto (iPhone vero non provato)

- WebGL 2 soltanto; thread solo con le due intestazioni; iOS 16 o più recente. [04-piattaforme.md §1]
- Memoria: Apple non dà un limite; Safari chiude o ricarica le pagine pesanti. [04 §1]
- Niente schermo intero né blocco dell'orientamento su iPhone; meglio «Aggiungi a Home». [04 §1]
- **Tasto silenzioso**: l'audio web tace, salvo `navigator.audioSession.type = "playback"` (iOS 17+). [bugs.webkit.org/show_bug.cgi?id=237322]
- **Inclinazione**: in Godot i sensori funzionano solo nelle app Android e iOS, non nel browser (documentazione `Input` 4.8; nel motore web non c'è
  nemmeno la richiesta di permesso). «Guida inclinando» nella pausa lì non fa nulla.
- Salvataggi cancellati dopo 7 giorni di uso di Safari senza tornare sul sito. [04 §1]
- Tastiera: Godot nel browser non ne sa l'altezza, il modulo non si sposta sopra `[DA VERIFICARE]`.

## Profilo di esportazione consigliato (per chi cura `export_presets.cfg`)

```
[preset.N]
name="Web"
platform="Web"
export_filter="all_resources"
include_filter="*.json, *.bin, *.comp"
exclude_filter="prove/*, uscite/*, android/*, PROPRIETA.json, *.md"
export_path="uscite/web/index.html"

[preset.N.options]
variant/extensions_support=false
variant/thread_support=true          ; false se il server non manda le due intestazioni
vram_texture_compression/for_desktop=true   ; false nel profilo solo telefono
vram_texture_compression/for_mobile=true
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=true
progressive_web_app/enabled=false
shader_baker/enabled=false
```

La pagina esportata ha uno script al suo interno: con le regole di sicurezza del sito va ammesso con la sua impronta (04 §1).
