# Lo studio delle missioni: che cosa si fa senza di noi

Richiesta di Davide, 23/12: creare da solo, senza scrivere richieste all'IA, nuove campagne, capitoli, missioni e partite. Regola che ne
segue: **tutto ciò che definisce una missione sta nei dati**, non nel codice. Le 80 missioni del gioco non cambiano mai.

## Che cosa sta già nei dati

| Cosa | Dove | Nello studio oggi |
|---|---|---|
| Missione nuova da zero o partita singola: mappa, il tuo aereo, che cosa c'è da fare (otto obiettivi), nemici, quanti, bravura, compagni, ora, tempo | missione (`nuova` nella bozza) | sì, col tasto «Nuova» |
| Campagne e capitoli tuoi: nome e numero di ogni missione | `campagna`, `capitolo`, `numero` nella bozza | sì |
| Dove sta ogni cosa: navi, aerei, edifici, contraerea, partenza | missione (JSON) | sì, sulla carta |
| Ora, tempo, foschia, vento, mappa (fra quelle pronte) | missione | sì |
| Nemici: quanti, quanto bravi, quanti ti attaccano insieme, contraerea | missione | sì |
| Obiettivi: uno o più, chi o dove, quanti, se servono per vincere, le parole | missione + testi | sì, «Gli obiettivi» |
| Il posto di tutta la partita sulla mappa, con le stesse distanze | missione | sì, «Sposta tutto» nella barra |
| Come si comporta il gioco (duello, resistenza, camera, compagni) | `godot/dati/volo/regole.json`, uguale per tutte le partite | no, è il predefinito |
| Ciò che una partita cambia di quel predefinito: quanti ti attaccano insieme, benzina | missione, `regole` | sì |
| Stelle, che cosa succede e quando (inneschi) | missione | no |
| Titolo, luogo, briefing, obiettivi, stelle, finale | testi della missione (`testi` nella bozza) | sì, con parole tue in ogni lingua (il finale solo nelle missioni nuove, per ora) |
| Filmato d'apertura | `apertura` nella bozza | sì: nessuno, quello della missione, o fino a quattro riprese scelte (di chi, come, quanti secondi); l'ultima passa ai comandi |
| Radio | `testi` (frasi del gioco riscritte), `radio` + inneschi (frasi nuove) | sì: chi parla, parole (16 al massimo), quando (secondi, nemici caduti, vicino a, obiettivo); le frasi tue si leggono senza voce |
| Battaglia aperta di Midway | `dati/modi/midway.json` | sì: «Gioca» la prova; «Salva» la cambia per tutti (dalla repo, `regia/scene/`) |

## Che cosa è ancora nel codice

- La campagna del gioco è fissa a 10 operazioni e 80 missioni: le campagne nuove stanno a parte, in Campagna, tasto «Nuove».
- I voli liberi (duello, sopravvivenza, battaglia libera) si generano da codice.

## Che cosa resta a noi

Mappe nuove, aerei e navi nuovi, voci registrate (una frase nuova si legge a schermo senza voce), tipi di obiettivo che il gioco non ha.
Una Battaglia aperta su un'altra mappa: si cambia quella di Midway; le altre partite si fanno su ogni mappa con «Nuova».

## Come arriva online una tua missione

1. **Bozza**: una copia nello studio. L'originale non si tocca.
2. **Prova**: il controllo del gioco (lo stesso delle 80) e i piloti automatici, che dicono se si vince.
3. **Giocala**: il gioco apre la bozza nel tuo browser. Non salva progressi né punti.
4. **Pubblica**: la missione diventa un file della repo pubblica (`regia/missioni/`), con una conferma su GitHub; il workflow la carica
   accanto al gioco, per tutti: niente codice, niente IA. Compare in Campagna, tasto «Nuove», per campagna e capitolo, e non salva
   progressi né punti. «Ritira» la toglie. Le bozze restano sul sito (amministratore) o nel browser.

Sul sito non c'è Node: il controllo del punto 2 gira nel browser, e il server controlla chi sei e la forma del file.

## Ordine dei pezzi

1. **Fatto**: copiare una missione, cambiarla, controllarla (`node laboratorio/lab.mjs apri` sul nostro computer).
2. **Fatto**: giocare la bozza nel browser (`godot/avvio/bozza.gd`).
3. **Fatto**: scrivere titolo, luogo, briefing, obiettivi e stelle dalla pagina. Obiettivi: `laboratorio/obiettivi.mjs`.
4. **Fatto**: studio su tornil.it con il tuo accesso, «Gioca» e «Pubblica», e il tasto con la matita nel menu del gioco (solo per te).
5. **Fatto**: missione nuova da zero, capitoli e campagne (finestra «Campagne»), e il tasto «Nuove» nella Campagna del gioco.
6. **Fatto** (prima versione): partite singole con «Nuova»: mappa, aerei, nemici, quanti, bravura, compagni, ora, tempo. Una
   missione senza campagna sta sotto «Partite singole».
7. **Fatto**: obiettivi delle missioni nuove: abbattere, scortare, difendere una nave o l'aeroporto, affondare, colpire a terra,
   atterrare, appontare. Il gioco vero li gioca nelle prove (`godot/prove/base/prova_nuove.gd`).
8. **Fatto**: lo scenario di Midway dallo studio online, con la prova nel gioco (`godot/prove/base/prova_bozza.gd`).
9. **Fatto**: filmato d’apertura e radio nelle missioni tue (`laboratorio/scena.mjs`; il gioco li legge in
   `godot/avvio/bozza.gd`, prove `scena_nuova.json`).
