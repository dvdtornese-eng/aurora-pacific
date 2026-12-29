# Piano

## Dati (contratto fra pagina, workflow e gioco)
- `chiave`: `m` + 14 cifre (`m20261229160000`), scritta nel documento alla prima pubblicazione. Le copie ne prendono una nuova.
- `regia/missioni/<chiave>-<14 cifre>.json`: il documento dello studio (`studio`, `titolo`, `base`, `missione` o `scenario`, …,
  `campagna`, `capitolo`, `numero`, `chiave`); ritiro: `{"studio":1,"chiave":…,"via":true}`.
- `regia/missioni/ordine-<14 cifre>.json`: `{"ordine":{"<chiave>":{"campagna","capitolo","numero"}}}`.
- `laboratorio/online/scene.mjs` scorre i file in ordine di data e scrive accanto a `scene.txt` il file `missioni.txt`:
  `{"missioni":[{"chiave","titolo","campagna","capitolo","numero","documento"}]}` (`documento` = testo del file),
  ordinato per campagna (le partite singole in fondo), capitolo, numero, chiave.
- Il gioco legge `/apps/aurora-pacific-3d/scene/missioni.txt` e tiene l'ultima copia in `user://`.

## Pagina (`laboratorio/`)
`campagne.mjs` (nuovo): logica pura (raggruppa, sposta, togli, rinomina, ordine) e finestra «Campagne». Pochi agganci in
`app.mjs`, `online/fonte.mjs`, `index.html`, `stile.css`, `online/pubblica.mjs`, `regia-scene.yml`. Le bozze restano dove sono.

## Gioco (`godot/`)
`interfaccia/conto/missioni_salvate.gd` (nuovo, come `avvio/scene_salvate.gd`), `conto/studio.gd` diventa l'elenco delle
missioni nuove, tasto «Nuove» in `campagna/campagna.gd`, poche righe in `menu.gd` e `servizi/chiamate_tornil.gd`.

## Limiti
Pubblica chi può scrivere nella repo. Le bozze restano sul sito (amministratore) o nel browser.
