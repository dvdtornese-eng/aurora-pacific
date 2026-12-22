# Prova «mondo»: mare, cielo, nuvole, isole, luce ed effetti in Godot 4.8

Progetto Godot isolato, preparazione di G1. Non è il gioco, non viene pubblicato, non tocca `app-sorgenti/`.
La migrazione vera parte solo dopo G0 verificato.

## Usarlo
- Foto: `strumenti/scatta.sh --res 960x540 --profilo=high --inquadrature=laguna,alba --foto=/tmp/foto`
- Misure (scheda grafica vera): `strumenti/scatta.sh --res 1920x1080 --profilo=high --misura=10 --rapporto=/tmp/m.json`
- A mano: `strumenti/scatta.sh --pilota` (WASD, tasto destro, frecce per ora e tempo)
- Solo alcune parti: `--solo=cielo,oceano`. Striscia di un effetto: `--striscia=0.05,0.15,0.3,0.6,1.2,2.5`

Nel cloud disegna il processore (llvmpipe): forma e colore valgono, **i tempi no**.

## Patto tra i componenti
Unità in metri, Y in alto, mare a quota 0, nord = -Z, est = +X. GDScript tipizzato, commenti in italiano.
Ogni parte è una cartella con una scena omonima (`oceano/oceano.tscn`…). La monta `prove/prova.gd`, che chiama se ci sono
`imposta_camera(c: Camera3D)` e `imposta_profilo(p: ProfiloGrafico)`. Nessuno tocca la cartella di un altro.

| Parte | Scrive | Offre |
|---|---|---|
| `comune/` | variabili globali `sole_dir ora_giorno buio tempesta copertura vento tempo_mondo nebbia_densita` | autoload `Mondo`, segnale `cambiato`, `ProfiloGrafico` |
| `cielo/` | `sole_colore`, `cielo_lut`, luce del sole, `Environment` (nebbia, toni, bagliore) | `comune/aria.gdshaderinc`: colore del cielo e aria tra camera e punto, usato da tutti |
| `nuvole/` | `nuvole_ombra`, `nuvole_ombra_rettangolo` | nuvole volumetriche (Medium e oltre) e a sagome cotte (Low, Mobile) |
| `isole/` | `fondale_mappa`, `fondale_rettangolo`, `fondale_quote` | `quota(x, z) -> float` |
| `oceano/` | `scie_mappa`, `scie_rettangolo` | `altezza(x, z) -> float`, `aggiungi_scafo(nodo, lungo, largo, nodi)` |
| `effetti/` | | `lancia(tipo, pos, verso, scala)` |

**Mondo di prova**: isola vulcanica col centro in (2500, -3000), raggio circa 2,2 km, cima circa 780 m; laguna con barriera corallina sul
lato ovest e sud-ovest (verso l'origine); pista militare sulla piana costiera a sud-ovest; atollo basso col centro in (-3800, -4900), raggio circa
1,8 km; attorno all'origine mare aperto profondo. Mappa del fondale: 16 km × 16 km, da (-8000, -8000).

`fondale_mappa`: R = quota del suolo tra `fondale_quote.x` e `.y` (0..1), G = distanza con segno dalla costa (0,5 = riva, ±512 m),
B = corallo (0..1), A = libero.

## Regole
- Modelli 3D di aerei, navi, edifici e mezzi: solo quelli esistenti (Meshy). In codice si fanno terreno, acqua, cielo, nuvole ed effetti.
- Niente erba o alberi fuori scala: palma 9,5 m, albero 11 m, erba al massimo 1,3 m, mai su piste, navi o mare.
- Ogni risorsa nuova va in `documenti/RISORSE.md` con origine, licenza, misura e come rifarla.
- Ogni numero di prestazioni dice dove è stato misurato. Senza misura si scrive «stima» o `[DA VERIFICARE]`.
