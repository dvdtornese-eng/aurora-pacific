# Volo, IA, formazioni, combattimento e danni: progetto tecnico

22 dicembre 2026, sezioni 7, 8 e 9 della direttiva. Descrive il nucleo com'è in `godot/nucleo/` (regole 12), non un'intenzione: ciò che manca è nel capitolo 9. Le interfacce verso le altre aree sono in `godot/CONTRATTI.md`, il vocabolario delle missioni in `../campagna/FORMATO-MISSIONI.md`; qui non si ripetono.

## 1. In breve

- La simulazione è codice puro in GDScript tipizzato: nessun nodo di scena, nessuna fisica di Godot. Grafica, audio e HUD leggono lo stato e gli eventi, non decidono niente.
- Tre modelli di volo dietro la stessa interfaccia: quello **arcade del gioco web** per il giocatore, copiato bit per bit e poi esteso; uno leggero per gli aerei del computer; uno a forze e momenti, pronto ma non usato di partenza.
- Piloti del computer e giocatore hanno le stesse armi e gli stessi danni. Il computer vola però su un modello più leggero, con le sue prestazioni per tipo; fra un pilota e l'altro cambiano riflessi, vista e mira.
- JSBSim resta fuori dal gioco (`jsbsim-valutazione.md`): costo sopportabile, ma ripetibilità fra dispositivi non garantita, schede degli aerei non vendibili, nessuna prova su iPhone.
- **Nessun numero di questo documento viene da un telefono.**

## 2. Le parti e chi parla con chi

```
missione (motore_missione, compiti, insieme)      dice CHE COSA deve fare ogni gruppo
  └ coordinatore → squadriglia → formazione       dice DOVE e QUANDO
       └ pilota_ia → manovre                      dice COME, scrive Intento
            └ autopilota / volo_lontano           lo esegue; il giocatore invece scrive ComandiVolo
modello di volo ⇄ Aereo ⇄ armi → balistica → sagome → danni → Menomazioni → modello di volo
                              └────────── eventi → effetti, audio, radio, HUD
```

Due soli ponti, scelti apposta stretti:
- **`Intento`** (una direzione, una velocità, un tetto di g): l'IA non tocca mai le superfici.
- **`Menomazioni`** (otto numeri, 1 = intatto): i danni non conoscono il modello di volo e viceversa.

| Cartella | Righe | Che cosa contiene |
|---|---|---|
| `nucleo/volo/` | circa 2.300 | arcade, a forze, leggero, caduta, rullaggio, aiuti, autopilota, schede |
| `nucleo/ia/` | circa 2.800 | profili, situazione, pilota, manovre, squadriglia, formazione, coordinatore |
| `nucleo/combattimento/` | circa 1.700 | armi, balistica, sagome, danni, eventi |
| `nucleo/missione/` | circa 2.300 | compiti, storia, ordini, contraerea, bombe, navi, portaerei, resoconto |

## 3. Volo

| Modello | Chi lo usa | Come funziona | Costo |
|---|---|---|---|
| `VoloArcade` | il giocatore | porto di `sim/volo.js`: velocità che insegue un valore, stallo spento per scelta di Davide (22-24/11) | non misurato da solo |
| `VoloLontano` | tutti gli aerei del computer | porto di `gira()` di `nemici.js` più 12 numeri per tipo: virata, g, rollio, velocità, picchiata, quando i comandi si induriscono | circa 0,015 ms per aereo |
| `VoloFisico` | nessuno di partenza: si accende dalle impostazioni della partita (`realistica`, `personalizzata`) | portanza su due semiali, resistenza, elica, peso, stallo e vite; due sottopassi | circa 0,1 ms per aereo |
| `VoloCaduta` | chi è perduto | quattro cadute diverse: fumo, spirale, vite, senza un'ala | non misurato da solo |
| `Rullaggio` | chi ha le ruote su un ponte o una pista | nave che si muove, cavo, flap, corsa di decollo | non misurato da solo |

- Che cosa ha in più l'arcade rispetto al web: la salita costa velocità secondo il motore e la quota di tangenza (`salita_vera`; a 0 torna quello del web, ed è così che la prova lo confronta), l'emergenza, i freni di picchiata, il motore danneggiato, i confini della missione al posto dei muri del web.
- L'arcade tiene il suo stato a 64 bit e lo ricopia in `Aereo` a fine passo. Chi sposta un aereo da fuori deve richiamare `inizia()`.
- **Le schede di `VoloLontano` sono numeri di gioco**, scelti per i rapporti fra gli aerei (lo Zero gira più stretto e si indurisce in velocità, gli americani picchiano meglio). Quelle di `VoloFisico` partono dai dati storici dove c'è una fonte. Le une e le altre portano `[DA VERIFICARE]` riga per riga.
- Il profilo «realistico» chiesto dalla direttiva è `VoloFisico`: regge le sue prove, ma con gli aiuti di partenza è meno immediato dell'arcade. Prima di offrirlo va provato da Davide.

## 4. Piloti

**Chi è il pilota** (`profili_ia.gd`): esperienza × quattro tratti a seme (aggressività, disciplina, prudenza, precisione) × dottrina dell'aereo.

| | Novellino | Normale | Veterano | Asso |
|---|---|---|---|---|
| Riflessi, s | 1,8 | 1,0 | 0,6 | 0,35 |
| Errore di mira, millesimi di radiante | 55 | 28 | 13 | 8 |
| Si accorge di chi è in coda, a ogni sguardo | 3% | 10% | 28% | 45% |
| Apre il fuoco da, m | 600 | 450 | 400 | 350 |

**Come decide** (`pilota_ia.gd`): ogni 0,2-0,4 s guarda, dà un punteggio a nove obiettivi (pattuglia, attacca, energia, disimpegno, difesa, aiuto, rientro, ricongiungi, missione) e cambia solo se il nuovo vale abbastanza di più. Il caso entra nella percezione e negli errori, **mai nella scelta**: è ciò che la direttiva chiede quando vieta l'IA «solo casuale».

**Che cosa sa fare** (`manovre.gd`): 24 manovre con un inizio, delle fasi, una fine e un motivo. Inseguimenti, yo-yo alto e basso, picchia e risali, frontale, virata di rottura, forbici, mezzo rovesciamento, spirale, fuga in picchiata, sole alle spalle, rifugio dagli amici, attacco di fianco a chi ha un mitragliere, picchiata, siluro, bombardamento in quota.

**Dottrine**: energia (caccia americani), virata (A6M, A5M), attacco (SBD, D3A, D4Y), siluro (TBF, TBD, B5N, B6N), orizzontale (bombardieri). Contro uno Zero un Wildcat non gira: passa, spara e risale, come diceva l'Intelligence Summary 85 (`fonti-storiche.md`).

## 5. Formazioni e squadra

- **Formazioni** (`formazione.gd`): quattro dita, sezione, V, shotai, shotai in colonna, chutai, scaglione destro e sinistro, fronte, colonna, box dei bombardieri, linea dei siluranti, fila dei picchiatori. Le disposizioni hanno la fonte; le distanze sono scelte di gioco, più larghe del vero.
- **Tenere il posto**: il posto si sposta dolcemente mentre il capo vira (i gregari si scambiano di lato), con un'imperfezione a seme che cala con l'esperienza.
- **Non toccarsi mai**: separazione a ogni passo fra tutti gli aerei vivi e i relitti. Regola di Davide sui gregari, controllata dalle prove.
- **Ordini del giocatore**: copri, attacca, serra, il mio bersaglio, rompi, a casa.
- **Attacchi coordinati** (`coordinatore.gd`, `insieme.gd`): tenaglia e passaggi in successione; la tessitura di Thach come difesa a due. Sono **una scelta di chi scrive la missione** (`insieme`, `tesse`), non un comportamento automatico: le misure del capitolo 7 dicono perché.

## 6. Armi e danni

- **Armi** (`dati/armi/`): dieci, con velocità, cadenza, massa, dispersione, traccianti e fonte. Convergenza, armi in caccia e mitraglieri sono nella scheda dell'aereo; lo stesso aereo può avere più armamenti (`versione`: il B-25 di Doolittle ha una sola mitragliatrice nel muso e due canne finte in coda).
- **Proiettili** (`balistica.gd`): tabella a capienza fissa, gravità e resistenza secondo la densità dell'aria. Ogni colpo è vero: niente colpi «a tiro di dado».
- **Dove colpisce conta** (`sagome.gd`, `danni.gd`): dodici tipi di parte (motore, abitacolo, serbatoio, radice e punta dell'ala, alettone, fusoliera, coda, equilibratore, timone, radiatore, munizioni), con corazze e serbatoi autosigillanti per tipo di aereo.
- **I guasti crescono**: un serbatoio bucato perde, può incendiarsi; un motore senza olio o liquido scalda, perde potenza, grippa; un'ala indebolita cede se si tira troppo; un pilota ferito tira meno. Poi l'aereo cade nel modo che la sua ferita decide.
- **Perdita dei pezzi, paracadute, urti fra aerei, terreno, acqua e navi** sono nel nucleo; schegge e fumo li disegna l'area effetti leggendo gli eventi.
- **Tetti di gioco** (`sconto`, `pilota_tenace`, `cede_sotto`, `minimo`): sono campi leggibili di `Danni`, li scrive solo chi conduce la partita. Li usano il giocatore (pilota tenace) e i personaggi che una scena deve tenere in vita.

## 7. Prove e misure

Le prove stanno in `godot/prove/nucleo/` (28 file) e `godot/prove/campagna/`; girano con `strumenti/prova.sh`. I tre tipi che contano:

1. **Uguale al web**: l'arcade e il volo leggero contro i numeri registrati dal gioco web, bit per bit.
2. **Rifà la stessa partita**: stesso seme, stessi comandi, stesso esito, anche ripartendo da un ritratto a metà.
3. **Un guasto, una prova**: `prova_guasti.gd` e `prova_guasti_ia.gd` tengono fermi i 19 difetti trovati da due revisori indipendenti. Controprova: 14 guasti rimessi a mano nel codice, trovati tutti e 14.

**Attacchi coordinati** (4 contro 4, chi attacca parte 500 m più in alto; persi : abbattuti; 48 battaglie, «successione» 24):

| | Ognuno per sé | Tenaglia | Successione |
|---|---|---|---|
| Wildcat contro Zero | 89 : 26 | 61 : 81 | 3 : 92 |
| Zero contro Wildcat | 13 : 160 | 65 : 132 | 37 : 45 |

Stare insieme serve a chi combatte di energia e danneggia chi vira. «Successione» è fortissima per un motivo sbagliato: gli Zero del computer salgono incontro a chi sta sopra fino a restare quasi fermi.

**Tessitura di Thach** (4 Wildcat veterani sorpresi da 4 Zero, 12 battaglie): senza 20 : 18, con 20 : 33. Chi può andarsene in picchiata perde meno aerei (2 : 3).

**Costo**, macchina del cloud occupata anche da altro, ms per passo (il tetto che ci siamo dati è 4 sul telefono):

| Aerei | Media | Massimo |
|---|---|---|
| 27 | 2,1 | 3,9 |
| 40 | 2,1 | 4,1 |
| 40, di cui 8 a forze | 3,9 | 5,5 |
| 80 | 4,7 | 9,5 |

Le righe da 27 e 40 aerei sono quasi uguali perché la macchina non era ferma: valgono come ordine di grandezza.

**Difficoltà**: 31 missioni rigiocate con 8 semi da un pilota automatico di bravura 0,5, dopo le correzioni. 30 si vincono almeno 6 volte su 8. `op8-m1` è scesa da 8 a 5, tutte perse per tempo: con un minuto in più torna a 6.

## 8. Che cosa si è riusato del gioco web

Classi dell'audit (`../../g0/moduli.csv`): A si riusa, B si riscrive con miglioramenti, C riferimento.

| Modulo web | Classe | In Godot |
|---|---|---|
| `sim/volo.js` | B | `volo_arcade.gd`, identico bit per bit a estensioni spente |
| `sim/nemici.js` | B | la cinematica in `volo_lontano.gd`; il cervello rifatto da zero |
| `sim/gregari.js` | B | `squadriglia.gd` e `formazione.gd`, rifatti; restano gli stessi sei ordini |
| `sim/cervello.js` | B | `compiti.gd` e `portaerei.gd` (decollo, circuito, appontaggio) |
| `sim/armi.js`, `mitraglieri.js` | B | rifatti: colpi veri, dati nelle schede |
| `sim/numeri.js` | B | `numeri.gd`, bit per bit |
| schede `aerei/*.js` | A | `dati/aerei/*.json`, 23 aerei, con le fonti |

## 9. Punti deboli noti

1. **Mai misurato su un telefono**: né costo né piacere di guida.
2. **L'asso vale poco più del veterano.** Una correzione è stata provata con il criterio scritto prima; sui semi nuovi non lo ha superato (33-31 com'è, 35-28 corretto, ma peggio con lo Zero) e non è entrata.
3. **Gli Zero del computer salgono fin quasi allo stallo** dietro a chi sta più in alto. Un giocatore attento se ne accorge.
4. **Un motore fermo su due non fa deviare l'aereo**, e perdere bombe o benzina non lo alleggerisce: `Menomazioni` non ha né asimmetria né peso.
5. **I compagni decollano dalla portaerei ma non ci tornano.**
6. **Stesso risultato su dispositivi diversi: non provato.** Il nucleo usa solo `Numeri` e `Caso`, ma `nuvole/meteo.gd` usa il coseno di sistema: se una nuvola decide chi vede chi, due dispositivi possono dividersi. Conta per replay condivisi e classifiche.
7. **Molti numeri sono `[DA VERIFICARE]`** (schede di volo leggere, punti delle parti, corazze, settori dei mitraglieri). La scheda del F4F-4 è stata letta con un riconoscimento del testo da una scansione: va ricontrollata a occhio.
8. **Oltre 40 aerei il tetto di 4 ms è già superato sul computer del cloud** (80 aerei: 4,7). Il telefono è più lento.

## 10. Rischi e che cosa fare

| Rischio | Segnale | Rimedio previsto |
|---|---|---|
| Troppo lento sul telefono | passo medio sopra 4 ms | decisioni ogni 0,4 s invece di 0,2 per chi è lontano; poi griglia per la separazione; per ultimo, il nucleo in C++ |
| Un numero non valido che si propaga | `prova_mischia`, `prova_volo_fisico` | le prove si fermano al primo stato non valido; nessuna fisica di Godot (Jolt) nel nucleo, quindi un suo errore non può entrarci |
| Un cambio di regole rompe i replay | `VERSIONE_REGOLE` | il replay di una versione diversa viene rifiutato, non riprodotto male |
| Il terreno del nucleo e quello disegnato si separano | prove del mondo | leggono gli stessi file `dati/mappe/` |

## 11. Che cosa viene dopo

1. Misurare il costo su un iPhone vero, con la partita di 27 e di 40 aerei.
2. Correggere la salita degli Zero, poi rimisurare «successione» e tutte le missioni con caccia nemici.
3. Asimmetria e peso in `Menomazioni`.
4. Rientro dei compagni sulla portaerei.
5. Far provare a Davide il profilo realistico prima di metterlo nelle impostazioni.
