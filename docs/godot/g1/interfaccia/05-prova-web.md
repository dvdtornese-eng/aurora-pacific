# 05 — Prova del gioco Godot nel browser (22/12/2026)

## A che punto siamo (22/12, mattina)

Il gioco nel browser si gioca dal menu al volo, col dito, col solo controller e con mouse e tastiera. **Mai provato: un iPhone o un iPad
veri, Safari, un controller vero.** Qui c'era solo Chromium senza scheda grafica, con le misure e il nome di quei dispositivi: i fotogrammi
al secondo e la memoria visti qui non dicono niente dell'iPhone.

Rifare la prova: `node godot/strumenti/interfaccia/web/prova-web.mjs --solo-pacchetto`, poi un processo per giro con
`--usa-pacchetto --giro=iphone|volo|seconda|ipad|controller|computer|audio` (1–4 minuti l'uno, due alla volta su 4 processori). Foto e numeri in `/tmp/foto-web/`.
Serve il gioco sotto `/apps/aurora-pacific-3d/gioco/` con una CSP come quella di tornil.it (niente eval) e una `auroraPagina` finta.

| Provato (Chromium) | |
|---|---|
| Tacca detta dalla pagina, in piedi e di lato, in menu, volo e account; iPad riconosciuto anche se Safari dice «Macintosh» | sì |
| Audio fermo fino al primo tocco; modulo account con campi veri, sopra la tastiera (`visualViewport`); sito finto | sì |
| Impostazioni e carriera dopo il ricaricamento; giapponese senza caratteri mancanti | sì |
| Volo con due dita; pausa; telefono girato in pausa e in volo | sì |
| Solo controller (DualSense finto, mappa «standard»): menu, opzioni, hangar, campagna, briefing, volo, pausa, vibrazione | sì |
| Pausa se il controller si spegne, se si cambia app, se Esc libera il puntatore; schermo intero sul computer | sì |
| In volo la scheda grafica non prepara altro (`NATI_IN_VOLO`): ogni programma compilato volando è uno scatto. Resta 1, le scie di fumo | quasi |

Cose del motore da ricordare: `RenderingDevice` e le classi `RD…` nel browser non esistono (uno script che le nomina non si compila: lo controlla
`prova_pagina_web`); i controller si chiamano tutti «Standard Gamepad Mapping», il nome vero è in `navigator.getGamepads()`; Godot non li fa
vibrare, lo fa `PaginaWeb`; su iPhone Safari non fa vibrare né telefono né controller `[DA VERIFICARE]`; gli shader non restano sul disco.

**Programmi mai usati** (`strumenti/web/programmi.js`). Per ogni materiale Godot 4.8 compila quattro programmi con le opzioni di partenza e poi,
per disegnare, un quinto con quelle vere: i primi quattro non servono mai (il perché, con le funzioni del motore da rileggere a ogni versione
nuova, è in testa al file). La pagina glieli dà vuoti: 104 su 186. Compilare passa da 12,5 a 5,6 secondi in Chromium senza scheda grafica, e
la preparazione di menu e volo da 104 a 89. Su Safari `[DA VERIFICARE]`. Il giro `volo` è rosso se un programma vuoto disegna.

**L'apertura prepara solo il menu** (`attesa/preparazione.gd`, `del_menu()`). Nel browser mare, cielo, isole e mezzi aspettano la prima
missione (la prima volta la si prepara sempre, anche se non c'è niente da scaricare), e l'hangar costruito dall'attesa è quello che il menu
mostra (`HangarScena.prendi()`): prima se ne costruivano due. In `attesa.cfg` restano anche i tempi `avvio`, `schermata` e `menu`.
Su Safari `[DA VERIFICARE]`.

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

## L'attesa prima della missione (22/12, pomeriggio)

Dove se ne va: la console della pagina scrive `ATTESA <ms> in N passi: …` a ogni preparazione (`Preparazione.riassunto`). Dopo il tocco su
«Vola» in Safari erano circa 35 secondi. Che cosa si è tolto:

- **Si disegna solo il passo in corso**: mare, isole e mezzi già visti si nascondono, e la scena sotto la barra non si disegna affatto
  (`Preparazione._togli_di_mezzo`, `avvio/scarico.gd`). Le esplosioni si preparano quattro alla volta.
- **Dalla seconda missione** si prepara solo ciò che non si è ancora visto (giro `seconda`: da 49 a 3 secondi in Chromium).
- **Conti rifatti due o tre volte**: la barriera corallina (Midway da 985 a 126 ms, e una volta per mappa), il cielo delle nuvole (preparazione,
  volo, e il pilota del computer che cerca riparo a battaglia cominciata), l'ombra delle nuvole (cinque volte più veloce: si rifà anche in volo).
- **Programmi della scheda grafica in anticipo** (seconda parte di `strumenti/web/programmi.js`): la pagina porta con sé i testi, li fa compilare
  mentre scarica e Godot li trova pronti. Li raccoglie `prova-browser.mjs --registra true` prima di pubblicare, un elenco per WebKit e uno per
  gli altri: Safari chiede testi diversi da Chromium (0 uguali su 197), Mac e iPhone gli stessi. `window.auroraProgrammi` dice quanti ne ha
  usati; `?anticipo=0` spegne; `--ritorno true` misura la seconda apertura senza e con.
- **Solo ciò che la missione ha** (22/12): i volti di chi parla lì (`Preparazione.chi_parla`), pioggia e rovesci dove possono arrivare, le luci dove è buio
  (`Preparazione.tempo_di`). Una missione che non dice il suo tempo prepara tutto. `?prepara=tutto` prepara tutto comunque: lo usa
  `prova-browser.mjs --registra`, se no ai programmi in anticipo mancherebbero pioggia e notte.

## Solo letto (iPhone vero non provato)

- WebGL 2 soltanto; thread solo con le due intestazioni; iOS 16 o più recente. [04-piattaforme.md §1]
- Memoria: Apple non dà un limite; Safari chiude o ricarica le pagine pesanti. [04 §1]
- Niente schermo intero né blocco dell'orientamento su iPhone; meglio «Aggiungi a Home». [04 §1]
- **Tasto silenzioso**: l'audio web tace, salvo `navigator.audioSession.type = "playback"` (iOS 17+). [bugs.webkit.org/show_bug.cgi?id=237322]
- **Inclinazione**: in Godot i sensori funzionano solo nelle app Android e iOS, non nel browser (documentazione `Input` 4.8; nel motore web non c'è
  nemmeno la richiesta di permesso). «Guida inclinando» nella pausa lì non fa nulla.
- Salvataggi cancellati dopo 7 giorni di uso di Safari senza tornare sul sito. [04 §1]

Il profilo di esportazione vero è «Web» in `godot/export_presets.cfg` (serve `experimental_virtual_keyboard=true`, senza non si scrive).
