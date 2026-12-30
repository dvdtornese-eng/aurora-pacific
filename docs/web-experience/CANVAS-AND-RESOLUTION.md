# Canvas e risoluzione

| Voce | Regola attuale | File |
|---|---|---|
| Misura del canvas | segue la finestra (`html/canvas_resize_policy=2`) | `export_presets.cfg` |
| Proporzioni | `window/stretch/mode="canvas_items"`, `aspect="expand"`: niente bande, l'interfaccia si adatta | `project.godot` |
| Densità di pixel | `devicePixelRatio` limitato a 2 prima che parta il motore; chi la vuole chiede `auroraPagina.densita()` | `pagina.js` (`TETTO`) |
| 3D | disegnato a scala 0,75 (profilo `web`), gradini fino a 0,5 se i fotogrammi non arrivano; mai oltre `pixel_3d_max` | `comune/risoluzione.gd` |
| Interfaccia | sempre a piena risoluzione | idem |
| Ingrandimento del 3D | bilineare nel browser | idem |
| Schermo intero | il canvas si ridimensiona da solo all'evento di cambio | — |
| Zoom del browser | bloccato dal viewport (`user-scalable=no`) e dai gesti annullati (`gesturestart`, `dblclick`) | `pagina.html`, `pagina.js` |

## Da evitare (e come si vede nelle foto)
- Immagine sgranata: scala 3D scesa troppo → guardare `?misura=1` (mostra a quanto si disegna).
- Stiramento o bande vuote: `aspect` cambiato o canvas con misura fissa.
- Barre di scorrimento: qualche elemento fuori da `inset: 0`.
- Interfaccia tagliata: margini sicuri ignorati, o testi non a capo in piedi.

## Perché il tetto a 2
Un iPhone ha DPR 3: a 3 il canvas avrebbe 2,25 volte i pixel di DPR 2, con riempimento e memoria che il telefono non regge. L'interfaccia resta nitida perché si disegna a parte.
