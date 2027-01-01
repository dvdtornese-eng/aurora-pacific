# Manovre acrobatiche riconosciute dai comandi

Richiesta del 01/01/2027: volo con più massa, figure acrobatiche riconosciute dai comandi, camera che le accompagna. Prima nella Battaglia aperta.

## Storie
1. **Tonneau (P1)**: chi gioca butta la leva in diagonale in alto e ve la tiene, o dà due colpi secchi dalla stessa parte: l'aereo fa una botte intera e prosegue sulla rotta di prima.
2. **Looping e Immelmann (P1)**: tira a fondo e tiene: passata la salita ripida l'aereo completa il giro. Se in cima lascia la leva o la porta di lato, si raddrizza lì e ha invertito la rotta.
3. **Split-S (P2)**: leva di scatto in diagonale in basso, tenuta: si rovescia e richiama sotto, con la rotta invertita.
4. **Virata stretta (P2)**: tenendo la leva tutta di lato l'aereo si inclina di più, con continuità.
5. **Camera (P1)**: durante la botte l'orizzonte resta fermo e gira l'aereo; nelle altre figure la camera segue morbida.

## Requisiti
- R1 Stessi gesti con dito, tastiera, mouse e controller: si guarda la leva, mai il dispositivo.
- R2 Una virata, anche tirata, e le correzioni di mira non fanno partire niente. Con un nemico nel mirino valgono solo i due colpi.
- R3 La leva dalla parte opposta interrompe la figura in quel passo; sparo, TURBO e FRENO valgono sempre.
- R4 Nessuna figura cambia la velocità voluta: contano solo peso, quota e sforzo.
- R5 Lenti o bassi la figura non parte (split-S: serve la quota per richiamare). Nessun blocco contro terra e mare.
- R6 Risposta all'angolo con più inerzia; gli aerei pesanti di più. Salire costa, scendere rende. I nemici volano come oggi: il duello non cambia.
- R7 La camera non si sporge mai di lato e non si gira da sé; il campo si allarga di pochi gradi con la velocità.
- R8 Si accende con la regola `acrobazie`; dove è spenta il volo resta identico bit per bit.

## Riuscita
- Ogni gesto riconosciuto in meno di 0,6 s; 10 virate strette di fila senza figure.
- Rotta dopo la botte entro 10 gradi da prima, dopo Immelmann e split-S entro 20 gradi dall'opposta.
- Il calcolo per passo non peggiora in modo misurabile.
- Il duello resta com'è: distanza e tempo nel quadro nei limiti delle prove che ci sono già.
