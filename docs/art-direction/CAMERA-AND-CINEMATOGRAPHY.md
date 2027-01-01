# Camera e regia

Codice: una sola camera, `Regia` (`godot/regia/regia.gd`), contratto in `godot/CONTRATTI.md` §12; filmati in `dati/campagna/filmati/<id>.json` (formato in testa a `regia/filmato.gd`). Le sensazioni (inclinazione, tremito, campo che si stringe) sono uguali in ogni partita e si leggono con `Regia.sensazioni(p)`.

## Camera di gioco (inseguimento)
| Regola | Valore approvato |
|---|---|
| Posizione dell'aereo nello schermo | un poco sotto il centro (0,55 dell'altezza): non si sposta |
| Mira | i colpi vanno al centro dello schermo |
| Grandangolo | 14,3 mm equivalenti, regolabile 15,4-12,9 mm; nel duello più stretto, allargabile fino a quello normale |
| Direzione | da dietro guarda **sempre dritto** (bocciata la camera che si sporge in virata) |
| Orizzonte | in virata resta dritto; nel duello inclinazione massima 15° |
| Ritardo | morbido, mai più veloce di un occhio; niente parte o si ferma di colpo |

## Combattimento
- Il campo si stringe un poco quando si insegue (`sensazioni`), torna largo da soli.
- **Scossa**: solo per ciò che è vicino (`Regia.scuoti(forza, pos)`, la distanza la pesa la regia), minima allo sparo, regolabile fino a zero. Mai scossa continua.
- Cabine e postazioni di tiro: occhio al posto vero (`regia/cabine.json`, `torrette.json`), colpi dalle canne vere.

## Filmati e cinematica
- Campo 40-50° circa, inquadrature brevi, la partita continua sotto (gli aerei li muove la simulazione, il filmato muove solo la camera).
- Ogni inquadratura ha la versione per telefono in piedi (`in_piedi`). L'ultima con `"arrivo": "gioco"` scivola nella camera di gioco senza stacco.
- Un tocco salta (non prima di 0,6 s). Strumenti a schermo spenti durante il filmato.
- Grana, aberrazione e vignettatura: leggerissime nei filmati, **spente in volo**.

## Composizione
- In volo l'orizzonte si vede quasi sempre: dà velocità e assetto. Va fra un terzo e metà dello schermo in volo livellato.
- Il nemico inseguito deve stare nella metà alta, mai coperto dal proprio aereo né dai tasti.
- Nelle foto di presentazione: regola dei terzi, aereo che entra nello spazio libero, sole o isola come secondo soggetto.

## Passaggi
Da menu a volo, da filmato a gioco, fra viste (`cambia_vista()`): sempre in movimento continuo o con dissolvenza breve (≤0,3 s), mai uno stacco nero non voluto.

## Leggibilità prima dello spettacolo
Nessun effetto di camera può togliere il controllo o nascondere il nemico per più di un istante. Se un effetto piace ma confonde, si toglie.
