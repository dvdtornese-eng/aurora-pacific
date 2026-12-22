# Piano dei gate

Stati: ✅ verificato · 🟡 fatto, da verificare · ⏳ in corso · ⬜ da fare. Una riga diventa verde solo con la prova scritta accanto.

## G1, architettura (in corso)

**Si supera quando** il progetto si apre e passa i controlli, e un aereo dagli originali arriva in Godot con parti mobili.

| Voce | Stato | Prova |
|---|---|---|
| Progetto Godot 4.8 con cartelle, proprietari e contratti | ✅ | `godot/strumenti/prova.sh`: 39 script compilati, 21 prove, 736 controlli, 0 falliti (22/12) |
| Il gioco web non cambia | ✅ | `npm run build` verde dopo la modifica (22/12) |
| Architettura | ✅ | [G1-ARCHITETTURA](G1-ARCHITETTURA.md) |
| Game Design Document | ✅ | [GAME-DESIGN](GAME-DESIGN.md), [campagna](g1/campagna/GDD-CAMPAGNA.md) con controllo automatico delle date e delle fonti |
| Art Bible | ✅ | [ART-BIBLE](ART-BIBLE.md) |
| Camere e filmati sulla partita vera | ✅ | `prova_regia.gd`: aereo intero su sei schermi, orizzonte dritto in virata, origine che si sposta senza scatti; foto guardate |
| Personaggi che parlano | 🟡 | [VOLTI-PARLANTI](g1/personaggi/VOLTI-PARLANTI.md): bocca a tempo entro 5 ms, foto guardate; mancano iPhone vero e ascolto |
| Percorso dei modelli | ⏳ | [PIPELINE-MODELLI](PIPELINE-MODELLI.md) scritto; manca l'F4U arrivato in Godot |
| Volo e IA progettati | ⏳ | prove isolate del thread volo |
| Piano piattaforme | ✅ | [PIANO-PIATTAFORME](PIANO-PIATTAFORME.md) |
| Controlli automatici nel cloud a ogni modifica | ⏳ | thread build |

## G2, fetta giocabile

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
