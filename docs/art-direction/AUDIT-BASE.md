# Fase 0 — Esame della grafica (30/12/2026)

Punto di partenza misurato sul codice di `main` (`aaaffa0b`) e sulle foto dei giri automatici del 30/12 (Safari Mac, WebKit iPhone 844×390, WebKit iPad di lato: lavoro «Prove Godot» 52665589782, sei momenti: menu, partenza, duello, aeroporto, flotta, mare). Niente qui è stato provato su un iPhone vero.

## Architettura che conta per la grafica

| Voce | Stato verificato | Dove |
|---|---|---|
| Motore | Godot 4.8, motore web ricompilato senza le parti non usate | `godot/project.godot`, `godot/strumenti/web/motore/` |
| Renderer | Forward+ (computer), Mobile (telefoni nativi, fermi), **Compatibility/WebGL 2 nel browser**, l'unica piattaforma pubblicata | `project.godot` `[rendering]`, `CONTRATTI.md` §11 |
| Profili | `ultra`, `high`, `medium`, `low`, `mobile`, `web` (solo numeri, classe `ProfiloGrafico`) | `godot/profili/`, `comune/profilo_grafico.gd` |
| Scala 3D | dinamica a gradini 1,0→0,5; web parte da 0,75; DPR del browser limitato a 2 | `comune/risoluzione.gd`, `strumenti/web/pagina.js` (`TETTO`) |
| Antialias | campo `antialias` del profilo: 1 FXAA, 2 MSAA 2x, 3 TAA+FSR/MetalFX (solo Forward+). Profilo `web`: MSAA 2x in volo (TAA e FXAA non esistono in Compatibility) | `avvio/scena_volo.gd` `applica_profilo`, `risoluzione.gd` |
| Cielo e luce | cielo procedurale con tabella cuocita, sole vero per luogo/ora, abbaglio, raggi; tonemap da `cielo.gd`, esposizione calcolata; foschia esponenziale propria (non la prospettiva aerea di Godot) | `godot/cielo/` |
| Colore | ogni shader passa da `da_foto()`/`al_motore()` (`comune/colore.gdshaderinc`); nel browser senza bagliore la curva la mette ogni materiale | `comune/colore.gdshaderinc`, `cielo.gd` |
| Mare | shader unico opaco e `unshaded` con luce propria: onde a cascate, scie, schiuma, caustiche, barriera corallina dal fondale | `godot/oceano/mare.gdshader` + include |
| Nuvole | volume con `Camera3D.compositor` su Forward+; sagome a carte nel browser (`nuvole_sagome_max` 350) | `godot/nuvole/` |
| Isole | terreno cuocito, piante a distanza variabile, vulcani | `godot/isole/` |
| Mezzi | 30 cartelle di aerei, 44 di navi, edifici, cannoni, ordigni; PBR a tre mappe `_colore`/`_normali`/`_orm`; tetto 1024 px (512 edifici) | `godot/mezzi/`, `strumenti/pacchetti/rilievi.mjs` |
| Materiali speciali | vernice, vetro, elica e disco dell'elica, abitacolo | `godot/mezzi/materiali/` |
| Effetti | 14 cartelle (scoppi, traccianti, scie, nastri, rottami, chiazze, colonne, danni, notte…), fogli animati | `godot/effetti/` |
| Shader | 60 file `.gdshader` | — |
| Interfaccia | menu a carte con hangar 3D, HUD con quadranti, mappa a cerchio, tre tasti grandi su telefono; 5 famiglie di carattere in locale | `godot/interfaccia/`, `interfaccia/tema/font/` |
| Pagina web | guscio proprio: attesa con video, barra vera sui pezzi scaricati, errori con «Riprova», audio sbloccato al tocco, schermo intero dove esiste, diario delle cadute | `godot/strumenti/web/pagina.{html,css,js}` |
| Prove visive | giri automatici in Safari e WebKit con foglio di foto nel registro del lavoro; rossi automatici per cielo nero, carrelli, navi lontane, console | `.github/workflows/godot-prove.yml`, `godot/avvio/controllo_vista.gd` |
| Skill e agenti | 54 skill (molte importate, generiche), 9 agenti fissi per area | `.claude/` |

## Qualità di partenza (dalle foto)

**Punti forti**
- Mare: blu profondo convincente, turchese della barriera, schiuma sulla riva. È il pezzo più «da gioco finito».
- Isole con giungla irregolare, spiagge, vulcano col pennacchio: luogo riconoscibile.
- Menu: impaginazione da prodotto (carte, tasto VOLA, titolo forte, hangar 3D).
- Colori di schermo già decisi e coerenti coi gusti: nemici rossi, amici blu.
- Scoppi del flak e colonne d'acqua leggibili.

**Mancanze principali**
1. **Aria e cielo piatti nel browser.** Orizzonte lattiginoso uniforme, cielo a sfumatura senza strati; nuvole solo come fila bassa all'orizzonte. Manca profondità (Pilastro D).
2. **Aereo del giocatore poco «premium» da dietro.** Sagoma scura e un po' sgranata a scala 0,75 senza antialias; pochi riflessi di forma (non bagliore). Prima cosa che si guarda.
3. **Interfaccia con tre linguaggi diversi.** Carte color carta con macchina da scrivere (Courier), quadranti d'ottone, tasti scuri con bordo, numeri a stencil: sembrano di tre giochi. Il menu ne usa un quarto (Barlow corsivo pieno).
4. **Effetti di scala diversa fra loro.** Lo scoppio arancione è grande e pieno accanto a sbuffi grigi piccoli; mancano le quattro fasi dell'esplosione in modo uniforme.
5. **Nitidezza nel browser.** Scala 0,75 con MSAA 2x lascia bordi seghettati su ali, alberi delle navi e foglie (MSAA in Compatibility non ha alpha to coverage). Oltre a MSAA in Compatibility c'è solo la scala (SSAA).
6. **Pagina web**: è già curata (video di presentazione diverso in piedi e di lato mentre scarica, barra vera, guasti con «Riprova», margini sicuri, audio al primo tocco). Stacca dal gioco: la pagina scrive con il carattere di sistema (`system-ui`) e un oro `#d9a441`, il gioco con Barlow e `AMBRA` `#ffb53d` (`pagina.css`, `tema_ui.gd`). I giri non fotografano l’attesa: le foto partono dal menu.

**Coerenza dell'identità**: buona su mare/isole/menu, debole su cielo, interfaccia in volo ed effetti.

## Possibilità non sfruttate (verificate sulla documentazione di Godot 4.8)
- **SSAO in Compatibility** dal 4.6 (versione semplificata): oggi acceso solo su Forward+ (`cielo.gd`). Da misurare sul telefono prima di accenderlo.
- **Decal in Compatibility** dal 4.8 (8 per superficie, 64 per vista): fori e bruciature sui mezzi anche nel browser.
- **MSAA 4x** al posto del 2x sul computer nel browser: costo da misurare (oggi 2x in volo, profilo `web`).
- `use_debanding` è chiesto in `cielo.gd` ma la documentazione lo dà come assente in Compatibility `[DA VERIFICARE nel browser]`: le fasce del cielo vanno tolte nello shader del cielo.

## Prestazioni (dai documenti di memoria e dai tetti)
- Tetti di peso e memoria per pacchetto in `CONTRATTI.md` §11, fermano la pubblicazione.
- La fluidità su iPhone nella Battaglia aperta è già il limite principale: ogni miglioria visiva deve portare la sua misura (vedi `docs/rendering/VISUAL-PROFILING-PROCEDURE.md`).

## Strumenti che esistono già
`godot-screenshot` (foto da finestra vera), `godot-headless-harness` (parse gate), `prova-browser.mjs --tappe giro` (sei momenti in Safari/WebKit), `controllo_vista.gd`, `ccgs-perf-profile`, `ccgs-asset-audit`, catena Blender `rivesti_aereo.py`, `rilievi.mjs`. Non c'è Godot installato nel cloud di questo thread: le foto vengono dai giri su GitHub.
