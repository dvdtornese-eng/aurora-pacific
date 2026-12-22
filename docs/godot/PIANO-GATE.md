# Piano dei gate

Stati: ✅ verificato · 🟡 fatto, da verificare · ⏳ in corso · ⬜ da fare. Una riga diventa verde solo con la prova scritta accanto.

## G1, architettura ✅ superato il 22/12/2026

**Si supera quando** il progetto si apre e passa i controlli, e un aereo dagli originali arriva in Godot con parti mobili.

| Voce | Stato | Prova |
|---|---|---|
| Progetto Godot 4.8 con cartelle, proprietari e contratti | ✅ | `godot/strumenti/prova.sh`: 65 script e 11 shader compilati, 60 prove, oltre 23.000 controlli, 0 falliti (22/12) |
| Il gioco web non cambia | ✅ | `npm run build` verde dopo la modifica (22/12) |
| Architettura | ✅ | [G1-ARCHITETTURA](G1-ARCHITETTURA.md) |
| Game Design Document | ✅ | [GAME-DESIGN](GAME-DESIGN.md), [campagna](g1/campagna/GDD-CAMPAGNA.md) con controllo automatico delle date e delle fonti |
| Art Bible | ✅ | [ART-BIBLE](ART-BIBLE.md) |
| Camere e filmati sulla partita vera | ✅ | `prova_regia.gd`: aereo intero su sei schermi, orizzonte dritto in virata, origine che si sposta senza scatti; foto guardate |
| Personaggi che parlano | 🟡 | [VOLTI-PARLANTI](g1/personaggi/VOLTI-PARLANTI.md): bocca a tempo entro 5 ms, foto guardate; mancano iPhone vero e ascolto |
| Un aereo dagli originali in Godot, con parti mobili | ✅ | F6F Hellcat: dall'originale di Meshy (801.824 triangoli) a 54.224 da vicino e 2.598 da lontano; elica, alettoni, equilibratore, timone, flap, carrello e portelli si muovono dal verso giusto, lunghezza 10,28 m contro 10,24 storici; `prova_aerei.gd` 8 prove; foto guardate sui due renderer. Percorso: [PIPELINE-MODELLI](PIPELINE-MODELLI.md) |
| Volo e IA progettati | 🟡 | sul ramo del thread: volo arcade identico al gioco web, volo fisico, armi, danni e IA; 69 prove su 72 passano, restano due formazioni in virata |
| Missioni | ✅ | formato versione 2, `op3-m1`, `op3-m2`, `op3-m3` provate a secco con giocatori finti; 40 guasti messi apposta, 40 trovati |
| Mare, cielo, nuvole | 🟡 | sui due renderer, origine che si sposta senza differenze; le nuvole vanno migliorate |
| Piano piattaforme | ✅ | [PIANO-PIATTAFORME](PIANO-PIATTAFORME.md) |
| Controlli automatici nel cloud a ogni modifica | ✅ | «Prove Godot» verde su main a ogni commit; 15 guasti di struttura messi apposta, 15 trovati |

**Problemi aperti di G1**, nessuno blocca G2: apertura su iPhone e Android veri non ancora fatta; le voci non le ha ascoltate nessuno; dietro alla gamba del carrello dell'F6F resta una fessura scura quando è chiuso; l'F6F porta le insegne del 1943, per Midway serve la livrea del 1942.

## G2, fetta giocabile (in corso)

**Missione `op3-m1` «Sopra l'atollo»**, Midway, 4 giugno 1942: cinque minuti, F4F contro Kate e Zero, difesa dell'atollo.

| Pezzo | Area | È pronto quando |
|---|---|---|
| F4F volabile, arcade e realistico | volo-ia, modelli | stessi numeri del gioco web per l'arcade; superfici che si muovono |
| Kate, Zero, gregario | volo-ia, modelli | la partita automatica si vince e si perde a seconda dell'abilità |
| Atollo di Midway, mare, cielo, nuvole | mondo | cinque inquadrature dell'Art Bible approvate |
| Colpi, danni, esplosioni, contraerea | effetti, volo-ia | ogni evento del nucleo ha il suo effetto e il suo suono |
| Motori, armi, radio, musica | interfaccia | nessun suono che manca o si taglia; ascoltato |
| Strumenti a schermo, tocco, tastiera, controller | interfaccia | si gioca in piedi e di lato, su tutti i formati |
| Sequenza di apertura, 10-15 secondi | regia, campagna | si salta con un tocco, finisce nel gioco senza stacco |
| Build | build | aperta su iPhone vero e su Mac; fps, memoria e calore misurati per 30 minuti |

**A che punto è (22/12, ore 05:30)**

| Pezzo | Stato | Prova |
|---|---|---|
| Battaglia della missione | ✅ | giocata nove volte dal pilota finto a difficoltà media: mira pulita 3 vittorie su 3, media 2 su 3, scarsa 1 su 3; a mani ferme si perde; cinque minuti, circa 1 ms a passo |
| Kate, Zero, Dauntless, F6F al posto dell'F4F | ✅ | dagli originali di Meshy; foto guardate; F6F con la livrea dei Marines di Midway; l'F4F vero non c'è ancora |
| Atollo di Midway, mare, cielo, nuvole | 🟡 | sole all'altezza e nella direzione vere (scarto sotto 0,6 gradi); foto guardate; sul telefono le nuvole sembrano ancora un po' batuffoli |
| Colpi, danni, esplosioni, contraerea | ✅ | foto dalla partita vera: aerei che perdono pezzi e bruciano, navi che bruciano e affondano, schiuma, terra bruciata |
| Comandi, strumenti, pausa, ordini ai gregari | 🟡 | prove automatiche; carrello e ordini ora agiscono davvero e i gregari rispondono alla radio; gli strumenti costano circa 360 chiamate di disegno, il tetto è 60: riscrittura in corso |
| Audio | 🟡 | nessun suono mancante nelle prove; non ascoltato da nessuno |
| Filmato d'apertura | ✅ | si salta con un tocco, senza strumenti a schermo, finisce nella camera di gioco |
| Punto di ripresa, difficoltà, volti nel briefing | ✅ | prove automatiche e filmato guardato |
| Mac | 🟡 | M3 Pro, 2880x1800, High, battaglia vera (bb2807c): 40-51 fps nei primi 3 minuti, circa 20 vicino alle nuvole grandi, 1,2-1,5 GB di memoria video, primo avvio 9 s; in finestra piccola 109-115 fps. Corretto con la risoluzione che si adatta e le texture più leggere, **da rimisurare** |
| iPhone e iPad | 🟡 | nei simulatori (iPhone 17 e iPad, iOS 26.5) si apre, vola e combatte senza errori, 169-173 MB di memoria video su 320; **mai su un iPhone vero** |

Oltre alla missione di G2 si giocano già nel motore, senza grafica: `op3-m2` (siluranti) e `op3-m3` (tuffatori), vinte dal pilota finto che sgancia davvero. `op1-m1`, `m2`, `m3`, `m4` e `op1-s2` girano senza errori ma non sono tarate. Restano fuori dal menu finché mancano modelli e aerei.

**Si supera quando** tutto questo gira su un iPhone vero e sul Mac con i numeri scritti qui, e Davide l'ha provata. Le parti che non hanno bisogno di Davide vanno avanti comunque.

## Dopo

| Gate | Contenuto | Criterio |
|---|---|---|
| G3 | grafica: aerei, navi, isole, nuvole, effetti per l'Atto 1 | ogni modello con licenza, distanza e foto; nessun mezzo fuori epoca |
| G4 | tre profili di volo, danni completi, 12 tipi di missione, campagna, progressione | si gioca dall'inizio alla fine |
| G5 | account, salvataggi, classifiche con replay | prove di errore, sessione scaduta e cambio account |
| G6 | iPhone, iPad, Android | provate su dispositivi veri |
| G7 | Mac, Windows, controller, Steam | build aperte, pagina Steam pronta |
| G8 | collaudo di funzioni, grafica, prestazioni, stabilità | rapporto senza difetti gravi |
| G9 | licenze, audio e modelli definitivi, trailer di 15 secondi | versione candidata |
