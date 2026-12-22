# G0, area simulazione: volo, IA, combattimento, missioni

Base letta: main `4684658`. Percorsi sotto `app-sorgenti/aurora-squadron/pacifico/src/`. Classi pensate per la versione Godot: A si riusa, B si riusa dopo miglioramenti, C da ricostruire, D non serve. File per file in `moduli.csv`. Le classi valide sono quelle dei CSV; qui sono riassunte per sistema.

## Che cosa c'è

| Sistema | File | Classe | Stato | Verso Godot |
|---|---|---|---|---|
| Volo e pista | `sim/volo.js`, `sim/pista.js` (1.334 righe) | B | testata nella build | formule da riscrivere in GDScript, poi arricchire |
| Nemici e cervello | `sim/nemici.js`, `sim/cervello.js` | B | testata | logica da riscrivere |
| Gregari | `sim/gregari.js` | B | testata, con un difetto (sotto) | logica da riscrivere |
| Battaglia, navi, mitraglieri | `sim/battaglia.js`, `sim/navi.js`, `sim/mitraglieri.js` | B | testata | logica da riscrivere |
| Armi | `sim/armi.js` | B | testata | regole da riscrivere, tabelle da convertire |
| Missioni | `sim/missioni-dati.js`, `sim/missioni.js` | B | testata | dati da convertire, contenuto da rivedere con le fonti |
| Mondo, numeri, rilievi, sole | `sim/mondo.js`, `numeri.js`, `rilievi.js`, `sole.js` | B | testata, con un difetto | formule da riscrivere |
| Schede degli aerei | `aerei/*.js` (16) | A quasi tutte, B dove mancano dati veri | implementata | dati da convertire in risorse `.tres` |
| Squadre, lato, registro, scuola | `squadre.js`, `lato.js` (A), `registro.js`, `sim/scuola.js` (B) | A e B | testata | dati e regole |
| Mira | `mira.js` | A | testata | formule da copiare |
| Comandi | `comandi.js` | B | testata | curve e zone morte da tenere, ingressi da rifare |
| Navigazione, comandante, finale | `navigazione.js`, `comandante.js`, `finale.js` | C | implementata | legati al browser: riferimento |

La simulazione è JavaScript puro: non importa three.js e dipende da fuori solo per `squadre.js` e `lato.js`. È un vantaggio grosso: si può portare a pezzi e confrontare numero per numero con il gioco web.

## Come funziona oggi

- **Volo:** arcade per scelta di Davide (22-24/11). Lo stallo è spento (`sim/volo.js:413`, `s.stallo = 0`), la velocità insegue un valore bersaglio (`volo.js:526`). Non ci sono portanza, massa, superfici mobili. Quota massima 2.600 m.
- **IA:** 5 stati, 3 livelli di abilità, assi, coppie, attacco dal sole, 6 manovre evasive, formazioni a V, 6 ordini ai gregari. Fino a 82 aerei. Costo 0,07-0,16 ms per passo (prova Node nel cloud).
- **Danni:** salute, ala, carrello. Mancano motore, incendio progressivo, paracadute, collisioni tra aerei.
- **Campagna:** 100 missioni, 10 operazioni da 10, inventate o ispirate alla storia.

| Tipo di missione | Oggi | | Tipo di missione | Oggi |
|---|---|---|---|---|
| Combattimento aereo | 9 | | Attacco a installazioni | 15 |
| Miste con bombardieri | 34 | | Operazioni da portaerei | 1 |
| Intercettazione | 8 | | Ricognizione | 0 |
| Scorta | 11 | | Pattugliamento | 0 |
| Difesa della flotta | 8 | | Siluri obbligatori | 0 |
| Attacco a navi | 14 | | Difesa di una base, bombardamento in quota | 0 |

## Difetti verificati

1. **80 missioni su 100 senza gregari.** `sim/gregari.js:28,58` ha una tabella solo per i capitoli 1, 2 e 3 (2, 1 e 0 gregari), mentre la campagna ha 10 operazioni. Risultato contato: 10 missioni con 2 gregari, 10 con 1, 80 con 0. La regola «gregari sempre presenti» del 17/12 è rientrata solo in parte dopo il ritorno alla versione del 16/12 (`REINTRODUZIONE.md:57`). `strumenti/prova-gregari.mjs:31` ha dentro la stessa tabella sbagliata.
2. **Regola dei numeri uguali su ogni macchina violata.** `sim/mondo.js:120-185` usa in 11 righe `Math.sin/cos/atan2/hypot` (15 chiamate), vietati dal progetto. La prova che lo trova, `prova.mjs`, non fa parte di `npm run build`.
3. **`prova-gregari.mjs` fallisce:** in COVER i gregari non restano in formazione (281 e 569 m). Anche questa non è nella build.
4. **`PORTAEREI` è uno stato globale** (`sim/mondo.js:63,90`), e la grafica lo sposta (`grafica/senza-nave.js:9`). In Godot va dentro la partita.
5. **`SBLOCCA_TUTTO = true`** (`carriera.js:39`): la progressione non è quella vera.
6. La radio fa parlare la «Lady Lex» (`radio.js:85-114`), affondata a maggio 1942, in un gioco ambientato da giugno 1942.

## Che cosa manca rispetto alla direttiva

Profili arcade, realistico e personalizzato; superfici di controllo animate; danni a motore e superfici con perdita di controllo; collisioni; sei tipi di missione; obiettivi secondari e dinamici; fonti storiche scritte accanto a ogni missione.
