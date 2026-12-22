# Dal modello Meshy al gioco

Scelta di Davide, 22/12: **la forma viene da Meshy, Blender la rifinisce.** Nessun modello si costruisce in codice.

## 1. Il percorso

| Passo | Che cosa si fa | Strumento | Si passa se |
|---|---|---|---|
| 1. Origine | originale in alta definizione: archivio Meshy di Davide, community Meshy con licenza adatta, poi i crediti rimasti (324, nessun acquisto) | Mac | licenza e autore scritti in `RISORSE.json` |
| 2. Storia | si controllano versione, misure, periodo e insegne sulle fonti | `dati/`, `mezzi-storici.json` | il mezzo esisteva in quel luogo e in quella data |
| 3. Pulizia | scala vera, muso a −z, zero nel baricentro, buchi e doppioni tolti | Blender, senza finestra | apertura e lunghezza entro l'1,5%: lo script si ferma se no |
| 4. Taglio | eliche, alettoni, equilibratore, timone, flap, carrello, tettuccio, torrette, con il perno sulla cerniera; pezzi che si staccano | Blender | nomi dei CONTRATTI, nessuna fessura a riposo e a fine corsa |
| 5. Riduzione | vicino (uno solo, entro il tetto del telefono: ai passaggi intermedi pensa Godot) e lontano | Blender | tetti di triangoli dei CONTRATTI |
| 6. Trasferimento | dettaglio dell'originale in normali e occlusione; colore, ruvidità e metallo separati | Blender (Cycles) | niente luci dipinte nel colore |
| 7. Uscita | `.glb` con animazioni dei meccanismi, `scheda.json` | Blender | si apre in Godot senza avvisi |
| 8. Prova | foto in otto angoli, tutte le parti al massimo della corsa, distanza lontana | `strumenti/modelli/` | guardata da una persona o da un revisore diverso da chi l'ha fatta |

I passi da 3 a 7 sono `godot/strumenti/modelli/prepara_aereo.py`: un aereo nuovo è una ricetta di misure in `ricette/<id>.json`, sei minuti di calcolo. Il passo 8 si fa con `prove/modelli/foto.tscn` (dieci pose) e `prove/modelli/prova_aerei.gd` vale per ogni aereo della cartella.

Ogni passo è uno **script Blender ripetibile**: se arriva un originale migliore si rilancia, non si rifà a mano.

## 2. Il dettaglio che fa la differenza

Un aereo si guarda da vicino in cabina, nell'hangar, nel replay e nel trailer. Per questo il modello del giocatore ha:

- texture 4K su computer e 2K su telefono, con pannelli, rivetti e usura nelle normali e nella ruvidità, non solo nel colore;
- vetro separato, con riflesso proprio;
- cabina 3D con strumenti che si muovono (oggi è una foto);
- interno dei vani del carrello chiuso: nessuno sfondo visibile attraverso l'aereo;
- insegne come strato a parte: una livrea nuova non chiede un modello nuovo.

## 3. Ordine di produzione

1. **F6F Hellcat**: banco di prova di tutto il percorso, è il criterio di G1 (l'originale dell'F4U sta sul Mac; quello dell'F6F era già in un ramo). Fa da controfigura al Wildcat finché manca.
2. **F4F Wildcat, A6M2 Zero, classe Yorktown**: la missione di G2.
3. Poi l'ordine della campagna, al capitolo 11 di [GDD-CAMPAGNA](g1/campagna/GDD-CAMPAGNA.md).

Fuori dal gioco, perché di un'altra epoca o di un altro teatro: Pantsir, Tiger II, incrociatore Trento, T-28 e gli altri elencati in G0. Se un modello manca si usa una controfigura **dichiarata nella scheda della missione**, mai un mezzo sbagliato in silenzio.

## 4. Peso

Bersaglio per aereo del giocatore: 12 MB su telefono, 30 MB su computer. Texture compresse per piattaforma (ASTC sui telefoni, BC7 su computer) da Godot all'importazione.
