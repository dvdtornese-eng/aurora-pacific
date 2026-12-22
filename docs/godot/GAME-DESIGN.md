# Game Design Document

*Aurora Pacific 3D, versione Godot. Prima stesura 22/12/2026. Campagna, missioni, filmati e trailer sono in [GDD-CAMPAGNA](g1/campagna/GDD-CAMPAGNA.md): qui non si ripetono.*

## 1. Il gioco in una frase

**Sei un pilota nella guerra del Pacifico, dal 1941 al 1945: decolli da una portaerei, combatti sopra isole e flotte vere, e in dieci minuti hai vissuto una missione che ricordi.**

Per chi: chi ama gli aerei e la storia ma non vuole un manuale di 200 pagine. Si gioca con un pollice su iPhone e con la leva su PC, con la stessa missione.

## 2. I quattro pilastri

| Pilastro | Vuol dire | Non vuol dire |
|---|---|---|
| **Volare è bello** | l'aereo ha peso, il mare corre sotto, si vola volentieri anche senza nemici | simulatore punitivo |
| **Ogni colpo si sente** | colpi, scossa, pezzi che volano, suono pieno, il nemico che reagisce | esplosioni a caso |
| **La storia è vera** | luogo, data, mezzi giusti; ogni fatto ha la sua fonte | lezione di storia |
| **Sembra un film** | luce, camera, radio, piloti vivi | filmati che tolgono il comando |

Una funzione che non serve nessuno dei quattro non entra.

## 3. Il ciclo di gioco

- **Ogni 10 secondi:** vedo, mi metto in coda, sparo, schivo.
- **Ogni 2 minuti:** una fase della missione cambia la situazione; la radio me lo dice.
- **Ogni 6-10 minuti:** missione finita, stelle, che cosa è successo davvero.
- **Ogni ora:** un aereo nuovo, un grado, una medaglia, una livrea.
- **Ogni operazione:** un filmato, un cinegiornale con i miei numeri, un nuovo teatro.

## 4. Modi di gioco

| Modo | Che cos'è | Dal |
|---|---|---|
| **Campagna** | 80 missioni, 10 operazioni, due lati | G2 la prima, G4 tutte |
| **Dogfight** | solo aria: colpi infiniti, niente carburante, niente atterraggio, niente bombe | G2 |
| **Battaglia libera** | si sceglie tutto: aereo, carico, meteo, ora, nemici | G4 |
| **Turni di pattuglia** | missioni brevi generate, sempre diverse; una è la sfida del giorno | G4 |
| **Scuola di volo** | impara volando, una cosa alla volta; si può saltare | G4 |
| **Hangar** | scena 3D: l'aereo si vede cambiare, si personalizza lì | G4 |
| **Archivio storico** | foto, fatti e fonti delle missioni giocate | G4 |

Fuori dalla prima versione: gioco in rete tra persone, editor di missioni.

## 5. Volo

Tre profili, sulla stessa macchina:

| | Arcade | Realistico | Personalizzato |
|---|---|---|---|
| Per chi | tutti, telefono | chi vuole la sfida | chi vuole scegliere |
| Aereo | formule del gioco di oggi, già giudicate da Davide | portanza, resistenza, peso, energia, stallo e vite | ogni aiuto si accende o si spegne |
| Quota e velocità | semplificate | quelle vere di ogni aereo | a scelta |
| Aiuti | livellamento, virata coordinata, avviso di quota | nessuno, solo l'appontaggio si può chiedere | a scelta |

Regole comuni: ogni aereo è diverso (lo Zero gira stretto e brucia, il P-47 picchia e incassa); le superfici si muovono con i comandi; un danno all'ala si sente nella leva; perdere un pezzo grande vuol dire cadere.

## 6. Combattimento

- **Armi di bordo:** colpi veri uno per uno, con caduta e convergenza. Un tracciante ogni cinque colpi.
- **Aiuto alla mira:** forte sul telefono, regolabile, spento nel profilo realistico. È un aiuto a tenere il bersaglio, non spara da solo.
- **Danno per parti:** motore (fumo, poi fuoco, poi si ferma), ali, coda, comandi, pilota, serbatoi. Il giocatore vede **che cosa** ha colpito.
- **Bombe, razzi, siluri:** solo nelle missioni d'attacco e nella battaglia libera.
- **Navi:** torri e contraerea si mettono fuori uso una a una; tre stati di danno visibili, poi l'affondamento.
- **Abbattuto:** ci si può lanciare. In campagna si riprende dal punto a metà missione.

## 7. Avversari e compagni

Un pilota nemico decide in base a quota, energia, posizione, sole e coraggio. Le doti cambiano: recluta, pilota, veterano, asso. **La difficoltà cambia la mira e le scelte, mai la fisica:** nessun aereo bara.

I gregari ci sono in tutte le missioni che li prevedono. Coprono, attaccano, tengono la formazione; si comandano con sei ordini, a voce o con un tasto. Se un gregario muore resta morto per l'operazione.

## 8. Che cosa vede e sente il giocatore

- **Niente cartelli in volo.** Parla la radio. Sullo schermo restano strumenti, mirino, minimappa, barre e frecce verso ciò che conta.
- **Camere:** da dietro, cabina, muso, libera, e rallentatore su colpi importanti. Si torna sempre al comando in meno di 3 secondi.
- **Radio e voci:** gregari e controllo, in italiano e inglese; le altre lingue con sottotitoli.
- **Musica:** cresce con l'azione e tace quando il silenzio dice di più.
- **Volti:** i comandanti nei briefing e il pilota in cabina parlano e si muovono davvero.

## 9. Progressione e onestà

Aerei, gradi e medaglie si guadagnano giocando. **Nessun acquisto dentro il gioco, nessuna energia che finisce, nessuna attesa.** Se e come vendere il gioco lo decide Davide.

## 10. Per tutti

- Sette lingue: inglese, italiano, spagnolo, francese, tedesco, giapponese, portoghese.
- Colori per daltonici, scossa della camera regolabile fino a zero, sottotitoli, comandi rimappabili, testo ingrandibile, gioco con una mano sola nel profilo arcade.
- Nessuna festa sui morti, nessuna missione suicida, nessun bersaglio civile.

## 11. La prova che il gioco funziona

| Domanda | Si misura con | Bersaglio |
|---|---|---|
| Si capisce subito? | tempo dal primo tocco al primo nemico colpito | sotto 90 secondi |
| Si vola bene? | giudizio di Davide su iPhone | «sì», senza riserve |
| È fluido? | fotogrammi al secondo, 30 minuti di fila | 60 su iPhone recente, mai sotto 30 |
| È stabile? | un'ora di partite automatiche | zero blocchi, memoria che non cresce |
| È onesto? | stesso seme, stessa partita su ogni macchina | sempre |
