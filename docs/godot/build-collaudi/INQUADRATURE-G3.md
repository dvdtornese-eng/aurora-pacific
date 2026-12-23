# Foglio delle inquadrature, G3 (operazioni 1-4)

23/12/2026. Primo giro: foto dalla partita vera, profilo telefono, iPhone orizzontale 844×390, a 3 e a 25 secondi, tutte le 32 missioni. Le sei con difetti sono state rifatte sull'ultima versione di main: i difetti ci sono ancora.
Immagini nei file del progetto, `aurora-pacifico/collaudi/g3-2312/`: `g3-cosa-stona.jpg` e `g3-32-missioni.jpg`.

## Va bene
- Mezzi: nessuna nave senza modello (`navi_classi.json`, `mancano` vuoto). Aerei e navi si riconoscono.
- Luoghi e ora: coerenti nelle foto e nei dati delle missioni.
- Nessun segnaposto visto.

## Cosa stona rispetto all'[Art Bible](../ART-BIBLE.md)
| # | Missione | Cosa si vede | Area |
|---|---|---|---|
| 1 | `op2-s2` (anche `op2-m1`) | La pioggia lontana è un rettangolo a strisce con i bordi netti | mondo: meteo |
| 2 | `op1-m1` | Prato verde brillante e uniforme ("mai verde prato") | mondo: terreno |
| 3 | `op1-g1` | Da 5000 m la foschia sbiadisce Luzon | mondo: foschia |
| 4 | `op4-m2` | Radure a macchie piatte, righe dritte sottili sul terreno | mondo: terreno |
| 5 | `op1-m4` | Contro sole le ali diventano bianche e le stelle spariscono | modelli e luce |
| 6 | `op1-m3` | All'alba le nuvole sono rosa confetto (giudizio di gusto) | mondo: nuvole |

## Da guardare [DA VERIFICARE]
- `op2-s1`, `op4-m4`: le nuvole vicine alla camera sono sfocate e sembrano aloni.

## Secondo giro: iPad, computer, iPhone verticale
Tutte le 32 missioni col renderer del browser (profilo web, `gl_compatibility`) a 390×844, 844×390, 820×1180, 1180×820 e 1440×900, in volo a 25 secondi; i filmati d'apertura anche con lo schermo verticale dall'inizio; il taccuino di missione (`op4-m2`) nei cinque formati.
- Nessun difetto nuovo legato a un formato: aereo, strumenti e taccuino stanno dentro lo schermo e si leggono.
- Un difetto più grave di quanto visto col primo giro: in `op1-m1` col renderer del browser i filari di ananas erano strisce rosso acceso (stesso punto 2).
- L'atollo di `op3-g1` ha la sua isola: non è un difetto.
- Per chi rifà le foto: un formato cambiato a partita aperta falsa l'inquadratura dei filmati e del taccuino; quelli vanno fotografati aprendo il gioco già a quella misura.

## Stato delle correzioni (23/12, 18:00 ora italiana)
Il punto 5 è su main e online. I punti 1, 2, 3, 4 e 6 sono corretti sul ramo dell'area mondo (`5731764d1`), non ancora su main.

## Non guardato
Safari vero; iPhone, iPad e computer veri. Fotogrammi al secondo su iPhone vero: li dà la schermata «Misure».
