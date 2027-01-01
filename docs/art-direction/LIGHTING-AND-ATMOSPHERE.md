# Luce e atmosfera

Come è fatto oggi: `godot/cielo/` (cielo, sole, abbaglio, raggi), `godot/comune/aria.gdshaderinc` (foschia comune a mare, isole e mezzi), `godot/nuvole/luce.gdshaderinc`. Dettagli per area in `docs/godot/g1/mondo/ART-MONDO.md` (ore, maltempo).

## Regole
1. **Una sola luce principale: il sole vero** di quel luogo, giorno e ora (`sole_vero.gd`, variabili globali `sole_dir`, `sole_colore`). Il cielo riempie le ombre di azzurro (`AMBIENT_SOURCE_SKY`). Niente luci di riempimento finte.
2. **Ora di partenza: mezzogiorno**; ora e meteo li sceglie chi dirige dalla Regia. Ogni ora deve restare leggibile: all'alba niente nuvole rosa confetto.
3. **Il sole si vede**: disco nitido, abbaglio e raggio verso la camera quando lo si guarda (`abbaglio.gdshader`, `raggi.gdshader`). È l'unico punto dove si accetta un effetto forte.
4. **L'aria dà la distanza**: la foschia schiarisce e desatura con la distanza **senza lavare**: a 6 km un'isola è più azzurra e meno contrastata, non bianca. Tutti i materiali usano la stessa aria (`aria.gdshaderinc`), così mare, isole, navi e aerei sfumano nello stesso cielo. La «prospettiva aerea» di Godot resta spenta (nel renderer Mobile scuriva le navi lontane).
5. **Ombre**: solo dal sole. Le ombre delle nuvole sul mare sono parte del paesaggio. Sui mezzi l'ombra propria conta più di quella portata.

## Valori di oggi (base, da non cambiare senza foto prima/dopo)
| Voce | Valore | File |
|---|---|---|
| Tonemap | ACES, bianco 6,0 (hangar: Filmic, bianco 3,2) | `cielo.gd`, `interfaccia/hangar/sala.gd` |
| Esposizione | calcolata da altezza del sole, buio e tempesta (`esposizione()`) | `cielo.gd` |
| Bagliore | intensità 0,45, forza 0,85, solo sopra la soglia HDR (sole, lampi, esplosioni); spento nel profilo `web` | `cielo.gd`, `profili/web.tres` |
| Foschia di Godot | esponenziale, colore dall'aria comune, non tocca il cielo | `cielo.gd` |
| Ombre direzionali | atlante 4096 (2048 mobile), distanza 600 m web / 1500 m high | `project.godot`, profili |
| SSAO | solo Forward+ (in Compatibility esiste dal 4.6: da misurare) | `cielo.gd` |

## Riflessi sull'aereo
La forma dell'aereo si legge dal passaggio luce-ombra sul dorso e da un riflesso **largo e morbido** del cielo sulla vernice opaca. Niente lampo speculare stretto sulle ali (bocciato). Il vetro della cabina invece riflette nitido.

## Colore finale
Niente LUT «da film». La correzione colore (`adjustment`) resta quasi neutra: un filo di contrasto e saturazione, mai viraggi. Nel browser senza bagliore ogni materiale applica da sé la curva dello schermo: un effetto di post nuovo nel browser va pensato dentro i materiali o come quadrato a schermo intero, mai con `CompositorEffect` (non esiste in Compatibility).

## Fasce di colore
WebGL 2 lavora a 8 bit: il cielo fa fasce. `use_debanding` in Compatibility non è garantito dalla documentazione `[DA VERIFICARE nel browser]`: il rimedio sicuro è un dithering fermo dentro lo shader del cielo.

## Costi
Sole, abbaglio e aria sono calcoli per pixel già pagati. Aggiungere: ogni passata a schermo intero costa sul telefono più del 3D che copre; misurarla sempre (`docs/rendering/VISUAL-PROFILING-PROCEDURE.md`).
