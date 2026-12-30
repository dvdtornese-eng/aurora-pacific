# Mare, cielo, nuvole, isole: Art Bible di area (bozza, 22/12)

Approfondisce `docs/art-direction/ART-DIRECTION.md`, `COLOR-PALETTE.md`, `ENVIRONMENT-ART-GUIDE.md` e `LIGHTING-AND-ATMOSPHERE.md`. Come si ottiene sta in `PROGETTO-TECNICO.md`.

## 1. Che cosa deve dire l'immagine
Il Pacifico è **grande, chiaro e vuoto**. L'aereo è piccolo dentro un cielo alto; l'isola è una riga chiara trovata dopo un'ora di
mare. La bellezza viene dalla luce e dallo spazio, non dalla quantità di cose.

1. **Tre valori sempre leggibili:** mare scuro, nuvole chiare, cielo in mezzo. Un aereo scuro deve staccare su tutti e tre.
2. **La distanza è aria azzurra**, mai nebbia bianca. A 6 km un colore perde un settimo della sua forza, a 12 un quarto.
3. **Un solo punto luminoso:** il sole o il suo riflesso. Il resto sta sotto.
4. **Il caldo è dalla parte del sole, il freddo dalla parte opposta**, soprattutto all'alba e al tramonto.

## 2. Le ore
| Momento | Luce | Ombre | Cielo | Che cosa evitare |
|---|---|---|---|---|
| Alba, sole sotto i 5 gradi | arancio caldo, radente | azzurre, lunghe, leggibili | oro verso il sole, azzurro grigio di spalle | nuvole nere, rosa su tutto il cielo |
| Mattino, 10-30 gradi | dorata chiara | azzurre | blu in alto, crema all'orizzonte | fascia rosa larga |
| Giorno | bianca, dura | nette, corte | blu pieno `#2B5F9E` allo zenit | azzurro pastello, mare slavato |
| Tramonto | arancio, il disco non bruciato | viola azzurro | giallo, arancio, poi viola in alto | sagome tutte nere |
| Notte | luna fredda e fioca | morbide | blu profondo, stelle, chiarore della luna sul mare | nero pieno: si deve poter volare |

Il sole sta dove stava davvero quel giorno a quell'ora. Se la radio dice «viene dal sole», viene dal sole.

## 3. Mare
- **Dall'alto:** blu quasi nero sotto l'aereo, sempre più chiaro verso l'orizzonte dove riflette il cielo.
- **Basso, sotto i 50 m:** onda lunga dell'oceano con sopra l'increspatura del vento, tutte e due visibili.
- **Riflesso del sole:** una strada di scintille che si allarga avvicinandosi, a chiazze.
- **Schiuma:** sulle creste solo da nuvoloso in su; a riva, solo dove l'onda può arrivare; mai in file o a griglia.
- **Profondità a colori:** acquamarina sulla sabbia fino a 4 m, turchese fino a 10, blu verde nei canali, blu scuro oltre la barriera.
- **Navi:** baffo di prua, scia chiara dritta, V larga. La scia resta dietro per oltre due chilometri: è il modo in cui si trova una nave.

## 4. Nuvole
- **Cumuli di aliseo:** base piatta a una quota sola (650 m), più scura e azzurra; cima bianca e tonda dalla parte del sole.
- **Poche grandi e molte piccole**, a gruppi in file lungo il vento, con larghi vuoti di mare. Mai distribuite in modo uguale.
- **Bordi:** duri dove il cumulo cresce, sfilacciati e trasparenti dove si scioglie. Le due cose nella stessa nuvola.
- **Bianco con misura:** la parte al sole non è mai bianca piena; dentro si leggono pieghe grigio azzurre.
- **Ombra sul mare** sotto ogni nuvola: a mezzogiorno è ciò che dà la misura della quota.
- **Si gioca:** dentro si perde la vista, e chi è dentro non viene visto. Quello che si vede è quello che la simulazione usa.

## 5. Maltempo
Il cielo si chiude per gradi: prima le nuvole basse si uniscono, poi il colore se ne va, poi arriva l'acqua. Il temporale è **grigio
verde e scuro**, con una striscia più chiara all'orizzonte. Un rovescio isolato è una colonna grigia sotto una nuvola: si può
aggirare o usare per nascondersi. Dentro: metà luce, un chilometro scarso di vista, righe di pioggia che cadono verso chi guarda.

## 6. Isole
| | Da lontano | Da vicino |
|---|---|---|
| **Midway** | un anello bianco di frangenti, laguna chiarissima, due macchie basse | sabbia di corallo, scaevola, casuarine, asfalto stinto, piazzole con terrapieno |
| **Wake** | una V di sabbia attorno a una laguna verde | macchia bassa e fitta, pista di corallo |
| **Roi e Namur** | due isole piatte unite da un filo di sabbia; Roi si riconosce solo dalle tre piste | corallo battuto, palme su Namur |
| **Oahu** | montagne verdi con la cresta fra le nuvole, il porto a trifoglio | canna da zucchero, terra rossa, campi regolari |

- **Vegetazione scura e secca**, mai verde prato. In scala: scaevola 1-2 m, erba sotto 0,9 m, casuarine 11-19 m.
- **Mai piante su piste, navi, mare.**
- **Un campo d'aviazione è usato:** strisce di gomma, tracce di ruote, terra battuta attorno alle piazzole.

## 7. Stessa scena su ogni schermo
Le nuvole stanno **negli stessi posti e con la stessa forma** su telefono e computer; cambiano solo morbidezza e dettaglio. Se una scena si
capisce sul computer e non sul telefono, si corregge la scena.

## 8. Come si giudica
Inquadrature fisse in `prove/mondo/inquadrature.json`, sempre le stesse, guardate a fianco prima e dopo su Alto e Mobile. Si
boccia se si vede anche una sola di queste cose: griglia o ripetizione, scalini, strisce all'orizzonte, bianco bruciato, nuvole tutte
uguali, un oggetto fuori scala.
