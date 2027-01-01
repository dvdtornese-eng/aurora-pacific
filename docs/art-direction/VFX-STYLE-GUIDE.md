# Effetti: regole di stile

Codice in `godot/effetti/` (scoppi, traccianti, scie, nastri, rottami, chiazze, colonne, danni, notte, pioggia), fogli animati in `effetti/fogli/`. Tecnica: skill `particles-vfx`, `shader-basics`. Le scelte già giudicate qui sotto **non si cambiano** senza nuovo giudizio.

## Principi
1. **Scala vera**: uno scoppio da 20 mm, una bomba da 250 kg e una nave che esplode hanno dimensioni diverse e coerenti; misurarle in metri, non a occhio.
2. **Tempo vero**: ogni effetto ha attacco rapido e coda lunga.
3. **Colore**: dal bianco caldo all'arancio al nero, mai blu o viola nel fuoco; vedi `COLOR-PALETTE.md`.
4. **Leggibilità**: un effetto non copre il nemico più di un istante; il bagliore non lava lo schermo.

## Ricette per tipo
| Effetto | Come deve essere | Mai |
|---|---|---|
| Colpi del giocatore | minuscoli, dritti, portata lunga, scia leggera che sparisce subito | gialli, spessi, a cono, «stecchini» |
| Colpi di navi e terra | max 4-5 per nave, sottili ma non aghi, **senza fumo**, tiro impreciso e umano | aghi luminosi, pioggia uniforme |
| Lampo alla bocca | 1-2 fotogrammi, piccolo, dalla canna vera | lampo che copre l'aereo |
| Colpo a segno | scintille e schegge **nel punto colpito**, piccole | numeri o scritte |
| Esplosione | quattro tempi: lampo (1 fotogramma) → palla di fuoco (<1 s) → fumo nero che sale → pezzi con la loro scia | palla arancione piena che resta |
| Fumo di danno | bianco = benzina, grigio = olio, nero = fuoco, dal punto colpito | fumo uguale per tutti i danni |
| Flak | nuvoletta nera con cuore arancio, cortina visibile da lontano, più fitta sopra la nave, fra quota minima e massima | nuvole grigie morbide |
| Acqua colpita | colonne alte e sottili per i proiettili, larghe per le bombe | spruzzi a carta piatta |
| Scie | scie di condensa solo in quota e con freddo vero; fumo di scarico leggero | shock diamonds, vapor cone |
| Lampi di navi e terra | piccoli e con volume | lampi grandi e piatti |
| Polvere e nebbiolina raso | solo volando bassi su pista e mare | — |

## Danni visibili
Pezzi che si staccano (`Pezzo_*`), fuoco che cresce, fumo che cambia colore col danno, rovina degli edifici. La gravità del danno si legge senza barra.

## Effetti d'ambiente
Pioggia, gocce sull'obiettivo, fulmini, proiettori notturni (uno per zona, leggeri, ad attacco iniziato): tutti con la stessa aria e lo stesso tono della scena.

## Bilancio
Numero massimo di particelle per profilo (`particelle_max`: web 1500, high 6000) e luci dei lampi (`luci_lampo_max`: web 2). Nel browser niente scie di particelle native (`trail` e collisione SDF non esistono in Compatibility): si usano i nastri di `effetti/nastri/`.

## Controllo
Ogni effetto nuovo: foto o video a tre distanze (50 m, 500 m, 2 km), accanto a uno già approvato, e misura del costo nel momento più pieno della Battaglia aperta.
