# Prova «effetti di combattimento» in Godot 4.8

Progetto Godot isolato, preparazione di G1. Non è il gioco, non viene pubblicato, non tocca `app-sorgenti/`.
Esplosioni, fuoco, fumo, traccianti, impatti, scie degli aerei, detriti, danni visibili, scossa della camera.
Mare, cielo, isole e scie delle navi sono del progetto `godot-prove/mondo`; chi colpisce chi e quanto è del progetto
`godot/prove/volo-ia`: qui si disegna e basta. La cartella `effetti/` si copia così com'è dentro `mondo/`.

## Usarlo
- Striscia di un effetto: `CHI=mio strumenti/scatta.sh --res 960x540 --profilo=high --inquadrature=scoppio-aria --striscia=0.05,0.15,0.3,0.6,1.2,2.5 --foto=/tmp/foto`
- Altra scena: `--scena res://prove/<nome>.tscn` · Profili: `ultra high medium low mobile` (i due ultimi col renderer Mobile)
- `CHI=nome` copia il progetto in `/tmp/fx-<nome>/` e lo esegue da lì: obbligatorio quando si lavora in più di uno.
- Nel cloud disegna il processore (llvmpipe): forma, colore, chiamate e memoria valgono, **i tempi no**.

## Le quattro regole
1. **Una formula, non una simulazione.** Una particella è una riga di dati scritta alla nascita; dov'è, quanto è grande e
   di che colore è lo calcola lo shader dal tempo (`tempo_mondo`). Costo del processore per fotogramma: zero. Rallentatore,
   pausa, replay all'indietro e kill cam funzionano da soli. Niente `GPUParticles3D` né `CPUParticles3D`, niente `randf()`
   senza seme (`RandomNumberGenerator` con seme derivato dalla posizione e dal tempo).
2. **Una esplosione = una chiamata di disegno.** Fuoco, fumo, scintille e detriti nello stesso `MultiMesh`, con l'alfa
   premoltiplicata (il fuoco somma luce, il fumo copre).
3. **Niente lettura della profondità dello schermo** su Mobile: su iPhone costringe a salvare e rileggere tutto il
   fotogramma. Dove fumo e schizzi toccano mare o terra si sfumano con la quota (mare a 0, terra da `fondale_mappa`).
4. **Mai modelli costruiti in codice.** I rottami sono pezzi veri dei modelli Meshy, tagliati da uno strumento.

Renderer: si progetta per **Mobile** (Metal su iPhone) e si arricchisce per Forward+. Su Mobile il colore dello schermo
arriva al massimo a 2,0: oltre si taglia, quindi la forza del fuoco si costruisce con i valori, non con numeri enormi.

## Chi scrive che cosa (nessuno tocca i file di un altro)
| Pezzo | File | Offre |
|---|---|---|
| Base | `comune/`, `profili/`, `prove/prova.*`, `prove/palco*`, `strumenti/`, `project.godot` | scena di prova, foto, misure |
| Nucleo e ricette | `effetti/effetti.*`, `effetti/particelle/`, `effetti/ricette/` | `lancia(tipo, pos, verso, scala)`, `svuota()` |
| Forno fluidi | `forno/fluidi*`, `effetti/fogli/{scoppio,fumo,flak,fiamma}*` | animazioni cotte da una simulazione vera |
| Forno schizzi | `forno/schizzi*`, `effetti/fogli/{acqua,terra,minuti}*` | colonna d'acqua, terra, pezzi piccoli |
| Nastri e traccianti | `effetti/nastri/`, `effetti/traccianti/`, `prove/nastri*`, `prove/traccianti*` | scie continue, traccianti, vampe di bocca |
| Danni e rottami | `effetti/danni/`, `effetti/rottami/`, `prove/danni*`, `prove/rottami*`, `strumenti/frantuma*` | fori, bruciature, ali tagliate, pezzi che volano |
| Scossa | `effetti/scossa/`, `prove/scossa*` | scossa della camera, contraccolpo |

## Formato dei fogli animati (`effetti/fogli/<nome>.webp`)
Immagine 4096×2048: due strati affiancati da 2048×2048 (sinistra **A**, destra **B**), importata come `2d_array_texture`
(1 riga, 2 colonne, VRAM compressa di alta qualità, mipmap). Ogni strato ha **6×6 = 36 fotogrammi**, celle da **341 px**
(i 2 px in più restano vuoti a destra e in basso), ordine per righe, y verso il basso; bordo vuoto di almeno 12 px in ogni cella.
- **A**: R luce da destra, G luce da sinistra, B luce dall'alto, A copertura (alfa).
- **B**: R luce dal basso, G luce da dietro (verso la camera), B luce da davanti (dalla camera), A calore (0 freddo, 1 bianco).
- Le sei luci dicono quanto rimbalza verso la camera un sole di forza 1 da quella parte, col fumo bianco: **moltiplicate per
  l'alfa** e salvate con la radice quadrata (`salvato = sqrt(luce·alfa)`); lo shader eleva al quadrato. L'alfa e il calore sono lineari.
- `<nome>_moto.webp`, 510×510 (celle da 85 px): RG = spostamento da questo fotogramma al successivo in frazioni di cella,
  `0,5 + 0,5·v/moto_max` (x a destra, y in basso), dilatato fuori dalla sagoma. Serve a fondere i fotogrammi senza scatti.
- `<nome>.json`: `{"colonne":6,"righe":6,"moto_max":…, "durata":secondi, "raggio":…, "perno":[x,y], "ciclo":false}`; `raggio` = metà lato
  della cella in metri nella simulazione, `perno` = punto della cella (0..1, y in basso) dove sta il centro dello scoppio.
- `minuti.webp` è 1024×1024, 4×4 celle ferme da 256 px, RGBA normale (RGB già moltiplicato per l'alfa); l'elenco sta in `minuti.json`.
Tutto nasce da programmi con seme fisso in `forno/`: rifarlo dà lo stesso risultato. Nessuna foto o risorsa di altri.

## Codice
GDScript tipizzato ovunque, tabulazioni, commenti in italiano semplice. Niente creazione di oggetti per fotogramma. I colori si
scrivono lineari negli shader. Ogni shader applica l'aria (`comune/aria.gdshaderinc`, `aria_verso`) o da lontano gli effetti
sembrano incollati. Ogni numero di prestazioni dice dove è stato misurato; senza misura si scrive «stima» o `[DA VERIFICARE]`.
