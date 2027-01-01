# La Regia: preparare le scene del gioco, da dentro il gioco

Richiesta del 29/12/2026. Riusa lo studio delle missioni (`laboratorio/`, `docs/godot/STUDIO.md`): non se ne fa un secondo.

## Cosa deve poter fare chi la usa
1. Aprirla dal menu del gioco con un tocco (la matita), senza altre password, su computer, iPad e iPhone.
2. Scegliere la scena (Battaglia aperta o una missione) e spostare, aggiungere, togliere navi, mezzi, aerei e basi.
3. Cambiare ora del giorno (e quindi altezza del sole), nuvole, foschia e vento, vedendone un'anteprima.
4. Provare subito in volo ciò che ha cambiato.
5. «Salva»: da quel momento chi gioca quella scena la gioca così. La scena salvata è un file in `regia/scene/`, confermato su GitHub e pubblicato dalla repo (`regia-scene.yml`); le versioni di prima restano; «Torna all'originale» annulla.
6. Partendo dalla mappa a tutto schermo della battaglia, entrare nella modifica di quella scena.
7. Creare missioni e campagne nuove.

## Regole
- Sul sito scrive solo l'account amministratore (lo impone il server); gli altri lavorano su bozze nel loro browser.
- Si salvano solo le differenze dalla scena originale: ciò che altri migliorano dopo continua ad arrivare.
- Se una modifica salvata non è più leggibile dal gioco, si gioca l'originale.
- Le isole sono parte del terreno cotto: non si spostano dalla Regia.
- Niente passa dal sito privato: si pubblica solo da questa repo. Nessuna chiave nella pagina.

## Consegne
| n. | Cosa | Si prova con |
|---|---|---|
| 1 | Matita sempre visibile, Regia aperta a chi apre il gioco, guida al primo ingresso | `prova_sul_sito_la_matita_della_regia_c_e_per_tutti`, `online/prova-pagina.mjs` |
| 2 | «Salva» vale per chi gioca, «Torna all'originale» (punti 5) | prove del gioco sulle differenze, pagina online |
| 3 | Cielo e tempo con anteprima (punto 3) | `laboratorio/prova.mjs` |
| 4 | Dalla mappa a tutto schermo alla Regia (punto 6) | prova del gioco |
| 5 | Missioni e campagne nuove dalla Regia, con «Le tue missioni» nel menu (punto 7) | `prova_studio` |
