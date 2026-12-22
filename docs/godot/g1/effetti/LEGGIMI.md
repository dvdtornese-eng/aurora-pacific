# Effetti di combattimento: bozza tecnica (22/12)

Codice in `godot/effetti/`, prove in `godot/prove/effetti/`, foto con `godot/strumenti/effetti/scatta.sh`.
Le ragioni dei limiti, con le fonti: `godot-prove/effetti-combattimento/documenti/LIMITI-IPHONE.md`.

## Come funziona
- La simulazione manda eventi (`Evento`), gli effetti li disegnano e basta: stessa missione, stesse immagini.
- Ogni sbuffo è una riga scritta una volta, alla nascita. Dove si trova, quanto è largo e di che colore lo calcola la scheda grafica dal
  tempo: niente lavoro per fotogramma sul processore, e rallentatore e pausa funzionano da soli.
- Uno scoppio intero (lampo, fuoco, fumo, schegge) è **una chiamata di disegno**. Una sola chiamata anche per tutti i traccianti e le
  vampe, una per tutti i colpi piccoli, una per tutte le scie.
- La scia di un aereo colpito è un nastro continuo. Gli sbuffi compaiono solo quando sono così larghi da toccarsi: mai palline in fila.
- I disegni sono cotti da noi (`fogli/`, licenze in `effetti/RISORSE.json`), con sei direzioni di luce: il fumo prende il sole giusto.

## Che cosa c'è
| Effetto | Evento | Stato |
|---|---|---|
| Traccianti e vampe per arma | SPARO | foto, prova |
| Colpi su lamiera, mare, terra | COLPO_AEREO, COLPO_MARE, COLPO_TERRA, COLPO_NAVE | foto, prova |
| Fumo, fuoco, caduta | FUMO, INCENDIO, ABBATTUTO | foto anche in missione, prova |
| Esplosione in volo | ESPLOSIONE | foto anche in missione, prova |
| Caduta in acqua e a terra | SCHIANTO_MARE, SCHIANTO_TERRA | foto isolata, prova |
| Bombe su mare, terra, nave | SCOPPIO_BOMBA | foto isolata, prova |
| Contraerea | SCOPPIO_FLAK | foto isolata, prova |
| Incendio con colonna | INCENDIO di un edificio | foto isolata, prova |
| Schiuma che resta, terra bruciata, rottami, danni sull'aereo | | **da fare** |

## Limiti sul telefono
| Voce | Limite nel codice | Misurato |
|---|---|---|
| Scoppi vivi insieme | 14 (28 su PC) | +1 chiamata ciascuno |
| Aerei che fumano insieme | 8 (16 su PC) | +1 chiamata ciascuno, più il nastro comune |
| Texture degli effetti | 12 MB, la prova si ferma sopra | 11,5 MB |
| Forza massima del colore | 2,0 (oltre, il renderer Mobile taglia) | nella ricetta |
| Lettura di profondità o schermo | mai | nessuna |
| Chiamate in tutto, missione op3-m1 senza strumenti | | da 14 a 86, aerei compresi |
| Chiamate in tutto, con gli strumenti a schermo | 400 (`G1-ARCHITETTURA.md`) | **da 395 a 443**: circa 350 sono dell'interfaccia |

Conteggi presi con il renderer Mobile a 844×390 su una scheda grafica simulata: valgono come numeri di chiamate, **non come velocità**.

## Non verificato
- Fotogrammi al secondo, calore e memoria su iPhone vero; sovradisegno col fumo addosso alla camera.
- Foto di notte e con il telefono in piedi.
- Lampi: il limite di 3 al secondo per l'epilessia non ha ancora un controllo automatico.

## Scoperto provando in missione
La sagoma che riceve i colpi sta 2,6-2,8 m davanti al modello visibile (a6m, f6f). `effetti/sul_modello.gd` riporta il disegno sul
modello e una prova lo controlla. I dati sono dell'area volo, che è avvisata: quando li corregge, lo spostamento diventa zero da solo.

## Foto (profilo telefono, missione op3-m1)
![Abbattimento visto dal giocatore](foto/missione-abbattimento.jpg)
![Formazione sotto attacco](foto/missione-formazione.jpg)
![Scia di un aereo in fiamme](foto/missione-scia-in-fiamme.jpg)
