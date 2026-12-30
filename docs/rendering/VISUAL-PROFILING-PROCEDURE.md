# Procedura di misura visiva

Ogni miglioria visiva porta i suoi numeri. Si misura **prima e dopo nello stesso momento della partita**, alternando le due versioni (i tempi nel cloud ballano del 20%) o lanciandole in parallelo.

## Momento di riferimento
Battaglia aperta, momento pieno (sotto la flotta, con contraerea e duello). Per scene particolari, il momento del giro automatico che le mostra (partenza, duello, aeroporto, flotta, mare).

## Che cosa si misura e come
| Misura | Strumento | Dove vale |
|---|---|---|
| Fotogramma medio, p99, fps | `?misura=1` nel browser (schermata «Misure»: fotogrammi, memoria, tocco → schermo) | browser, anche iPhone vero |
| Fotogramma per fotogramma e finestre peggiori | script dei momenti pieni (memoria «fluidità»: `--seme=1 --fino=180`, `--sotto=45`) | nativo nel cloud |
| Tempo CPU per funzione | `godot -d` + `--funzioni=1` (contano le righe dopo «ACCUMULATED») | nativo |
| Tempo della GPU | `RenderingServer.viewport_get_measured_render_time_gpu` (già acceso in `risoluzione.gd`) | Forward+/Mobile; nel browser non affidabile `[DA VERIFICARE]` |
| Comandi di disegno, triangoli | `strumenti/mondo/browser.mjs PACCHETTO --come iphone --res 844x390 --url "missione=…&scena=volo" --conta tempi`; `prove/prestazioni/nodi.gd`, `triangoli.gd` | browser / nativo |
| Memoria | `?misura=1`; `prove/prestazioni/memoria.gd`; giro «misura memoria» (`godot-misura-memoria.yml`) | entrambi |
| Texture in memoria | `rilievi.mjs`, tetti di `impacchetta.mjs` | pubblicazione |
| Costo di uno shader | spegnerlo e confrontare (`prove/prestazioni/pesi.gd` lo fa per bagliore, SSAO e altri) | entrambi |
| Costo delle particelle | `prove/prestazioni/folla.gd` o confronto con `particelle_max` ridotto | entrambi |
| Caricamento | riga «fermi sul menu, scaricati X MB» dei giri; tempo al menu | browser |
| Tremolio dell'immagine | `prove/prestazioni/tremolio.gd` | nativo |

## Passi
1. Scegli il momento e i dispositivi (profilo `web` sempre).
2. Misura prima (3 volte o in parallelo con il dopo).
3. Applica il cambiamento, misura dopo nelle stesse condizioni.
4. Scrivi: medio, p99, comandi, triangoli, memoria, MB; differenza in ms e %.
5. Se peggiora oltre 1 ms nel momento pieno del profilo `web`: alleggerisci o dichiaralo e fallo decidere.
6. Allega i numeri alla consegna e alla lista `docs/art-direction/VISUAL-QUALITY-CHECKLIST.md` (sezione D).

## Onestà
Un numero preso nel cloud non è un numero di iPhone: si scrive da dove viene. «Non misurato» si scrive così.
