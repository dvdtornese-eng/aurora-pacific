# 05 — Prova del gioco Godot nel browser (22/12/2026)

## Raccomandazione

**La via del browser funziona, ma non è ancora pronta per l'iPhone.** Prima servono, in ordine:
1. **Tre difetti** (sotto): profilo da computer sull'iPhone, nuvole che non si caricano, frasi dell'HUD non tradotte.
2. **Peso**: oggi 141 MB compressi; con i tagli per il telefono circa 50 (stima).
3. **Esportare con i thread**, se il server può mandare `Cross-Origin-Opener-Policy: same-origin` e `Cross-Origin-Embedder-Policy: require-corp`
   sulla cartella del gioco `[DA VERIFICARE sul server]`. Senza thread l'audio si interrompe quando il gioco scatta (provato con 250 ms).
4. **Audio in «Stream»** (lo fa già `BusAudio.adatta`). «Sample» no: ignora gli effetti e il limitatore.
5. Una prova su un **iPhone vero** prima di prometterlo: qui c'era solo Chromium con i dati di un iPhone.

Rifare la prova: `node godot/strumenti/interfaccia/web/prova-web.mjs [--con-thread]` (circa 2,5–3 minuti, foto in `/tmp/foto-web/`).
Il volo usa il **motore di volo finto** se quello vero manca, e il modello F6F preso da `origin/main`: la prova misura interfaccia, comandi e audio, non il volo.

## Provato qui (Chromium, profili iPhone 390×844 e computer)

| Cosa | Esito |
|---|---|
| Menu con hangar, rotazione, giapponese senza caratteri mancanti | sì |
| Audio fermo fino al primo tocco, poi acceso | sì |
| Modulo account: campo vero del browser chiesto dentro il tocco, password nascosta, risposta del server finto | sì |
| Impostazioni e carriera restano dopo il ricaricamento (IndexedDB) | sì |
| Due dita (leva + gas), rilascio, pausa, pausa e volo girati di lato | sì |
| Area sicura | la pagina non chiede `viewport-fit=cover`: il gioco legge margini zero e Safari tiene lui lo spazio della tacca `[DA VERIFICARE]` |
| Nessuna richiesta fuori dal sito | sì |
| Profilo grafico da telefono | **no**: `OS.has_feature("mobile")` è falso nel browser |
| Nuvole in volo | **no**: `nuvole/volume/effetto.gd` usa classi che nel browser non esistono, `nuvole.gd` non si carica |
| «PULL UP» e frasi dell'account tradotte | **no**, su tutte le piattaforme (`compress=1` in `hud.csv.import` e `conto.csv.import`) |

Con le tre correzioni, provate su una copia, la prova passa.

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
