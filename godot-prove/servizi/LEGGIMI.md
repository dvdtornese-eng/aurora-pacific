# Prova «servizi»: carriera e account Tornil in Godot 4.8

Lancio: `bash prova.sh` (servono Godot, Node, Python, openssl). Uscita: 0 verde, 1 rosso.
La prova contro una copia locale del server vero sta nei file riservati del progetto, non qui: 31 controlli su 31 il 22/12.

| File | Cosa fa | Originale |
|---|---|---|
| `carriera.gd` | `pulisci`, `unisci`, `carriera_vuota` | `PAC/src/carriera.js` (+ onori, fronte, squadriglia) |
| `dati_gioco.gd` | missioni, aerei, trofei, maiuscole (generato) | `strumenti/genera_dati.mjs` |
| `servizi.gd` | autoload: accesso, stati, giro, 401/419, coda | `PAC/src/sincro.js` |
| `salvataggio.gd` | file in `user://`, scrittura atomica, riserva | `localStorage` |

Indirizzo del server: impostazione `tornil/server` in `project.godot` (solo https, http solo da localhost).

## Risultato ottenuto (22/12/2026, cloud Linux, PHP 8.3)
- Parità: 500 coppie, 2000 testi JSON identici carattere per carattere (anche col seme 7).
- File, indirizzi, cookie: 33 su 33. Certificato non valido e rimando: 4 su 4.
- Server PHP vero (copia in `/tmp`): 31 su 31, compreso il vero `sincro.js` come secondo dispositivo.

## Differenze note dal web
- Emoji tagliata a metà dal limite di lunghezza: il web lascia mezzo carattere, Godot la toglie.
- Numeri non interi o enormi finiti in un testo (file manomessi): resa uguale solo per i casi comuni.
- `aereo` con valori assurdi (`"toString"`, `["p51"]`): il web li tiene, Godot mette `p51`.
- Niente pilota di prova, vista giocatore, `contaVolo`, BACKUP su file, vecchio libretto del 4/12.
- Senza `keepalive`: chiudendo l'app la modifica resta su disco e parte al prossimo accesso.
- L'evento «online» non c'è: in «errore» si riprova ogni 30 s.

## Limiti
- Campi sconosciuti della carriera: tolti, come nell'originale. Se il web ne aggiunge uno e l'app è vecchia, l'app lo cancella.
- Cookie solo in memoria: chiusa l'app nativa, si rientra con la password.
- `[DA VERIFICARE]`: export web e iOS, server vero Aruba (https, filtri sullo User-Agent), pausa/ripresa su iPhone.
