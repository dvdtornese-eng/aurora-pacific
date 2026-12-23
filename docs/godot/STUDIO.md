# Lo studio delle missioni: che cosa si fa senza di noi

Richiesta di Davide, 23/12: creare da solo, senza scrivere richieste all'IA, nuove campagne, capitoli, missioni e partite. Regola che ne
segue: **tutto ciò che definisce una missione sta nei dati**, non nel codice. Le 80 missioni del gioco non cambiano mai.

## Che cosa sta già nei dati

| Cosa | Dove | Nello studio oggi |
|---|---|---|
| Dove sta ogni cosa: navi, aerei, edifici, contraerea, partenza | missione (JSON) | sì, sulla carta |
| Ora, tempo, foschia, vento, mappa (fra quelle pronte) | missione | sì |
| Nemici: quanti, quanto bravi, quanti ti attaccano insieme, contraerea | missione | sì |
| Obiettivi, stelle, che cosa succede e quando (inneschi) | missione | no |
| Titolo, briefing, messaggi radio (7 lingue) | testi della missione | solo il titolo della bozza |
| Filmato d'apertura | filmati | no |
| Battaglia aperta di Midway | `dati/modi/midway.json` | si vede e si cambia; il gioco la leggerà quando è pronta |

## Che cosa è ancora nel codice

- Il gioco non sa aprire una bozza: legge solo le sue missioni.
- Il menu mostra solo le missioni della campagna; la campagna è fissa a 10 operazioni e 80 missioni.
- I voli liberi (duello, sopravvivenza, battaglia libera) si generano da codice.

## Che cosa resta a noi

Mappe nuove, aerei e navi nuovi, voci registrate (una frase nuova si legge a schermo senza voce), tipi nuovi di obiettivo.

## Come arriva online una tua missione

1. **Bozza**: una copia nello studio. L'originale non si tocca.
2. **Prova**: il controllo del gioco (lo stesso delle 80) e i piloti automatici, che dicono se si vince.
3. **Giocala**: il gioco apre la bozza nel tuo browser. Non salva progressi né punti.
4. **Pubblica**: lo studio sta su tornil.it dietro l'accesso, solo per te. Il server salva la missione e tiene le versioni di prima.
   Il gioco la scarica da lì: niente codice, niente IA. Compare in «Le tue missioni», fuori dalla campagna. «Ritira» la toglie.

Sul sito non c'è Node: il controllo del punto 2 andrà portato nel browser, e il server controlla chi sei e la forma del file.

## Ordine dei pezzi

1. **Fatto**: copiare una missione, cambiarla, controllarla (`node laboratorio/lab.mjs apri` sul nostro computer).
2. **Fatto**: giocare la bozza nel browser (`godot/avvio/bozza.gd`).
3. Scrivere titolo, briefing e obiettivi dalla pagina.
4. **Pronto, da mettere online**: studio su tornil.it con il tuo accesso, «Gioca» e «Pubblica». Le missioni pubblicate non compaiono ancora
   nel menu del gioco.
5. Missione nuova da zero, capitoli e campagne tue.
6. Partite singole: scegli mappa, aerei e nemici.
