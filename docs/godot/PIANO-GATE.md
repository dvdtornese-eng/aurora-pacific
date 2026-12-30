# Piano dei gate

Aggiornato il 28/12/2026 notte, gioco online da `main` `e8798c103` (regole 55). Le richieste e chi le segue: [RICHIESTE-DAVIDE](RICHIESTE-DAVIDE.md). Unico obiettivo: la web app.
**Gate corrente: G4. G2 e G3 sono ancora aperti** (mancano le misure su iPhone vero). Il 28/12 Davide ha chiesto di riattivare tutto in parallelo: riaperti anche G5, G8 e G9; G7 resta rimandato. Le date stimate il 23/12 non valgono più.
Banco di prova (25/12): la Battaglia aperta di Midway, su computer, tablet e iPhone.

**Implementato** = è nel codice. **Provato** = usato con prove automatiche, browser o partite. **Verificato** = il criterio di chiusura è soddisfatto, con la prova scritta.

## G0 audit e G1 architettura: verificati
[G0-AUDIT](G0-AUDIT.md), [G1-ARCHITETTURA](G1-ARCHITETTURA.md).

## G2 fetta giocabile: provato, non verificato
- **Si chiude quando:** Davide gioca `op3-m1` dall'iPhone su tornil.it dal menu al rapporto, con tempo di apertura, memoria, almeno 30 fps e nessuna ricarica in 15 minuti.
- **Manca:** quelle misure su un iPhone vero.
- **Chi:** Davide per 15 minuti; misure a «Preparare build e collaudi automatici».

## G3 grafica dell'Atto 1: implementato in parte, non verificato
- **Si chiude quando:** le 32 missioni delle operazioni 1-4 hanno mezzi, luoghi e ora giusti, senza ripieghi visibili sotto i 2 km, con le inquadrature dell'[lista visiva](../art-direction/VISUAL-QUALITY-CHECKLIST.md) guardate, almeno 30 fps su iPhone e il menu approvato da Davide.
- **C'è:** dal 23/12 ogni nave ha il suo modello (`prova_navi`); dal 28/12 nella Battaglia aperta l'iPhone va a 30 fotogrammi al secondo fissi (`prova_ritmo`), non ancora misurato su un iPhone vero.
- **Manca:** la prova dei 30 fotogrammi su iPhone vero e le misure di Davide; sulle navi il «445» dei caccia Fletcher e Porter, Aoba e Takao (registro, 17/12). Il [foglio delle inquadrature](build-collaudi/INQUADRATURE-G3.md) è fatto e il menu è approvato.
- **Chi:** misure: Davide su iPhone vero.

## G4 gioco e campagna: implementato in parte, provato
- **Si chiude quando:** le 80 missioni si finiscono (almeno 6 vittorie su 8 a mano media, 0 a mani ferme), con tre modi di volare e carriera che ricorda, più le richieste di Davide del 22/12.
- **C'è:** 80 missioni online, 12 tipi, volo arcade, realistico e su misura, carriera. Passata finale del 28/12: 80 su 80 si finiscono col pilota di prova, nessuna vinta a mani ferme.
- **C'è anche:** online le richieste per la Battaglia aperta fino al 28/12 (spari, contraerea, segni, visuale, missioni e basi a Midway, isole, rottami con Jolt, 30 fotogrammi fissi su iPhone).
- **Manca:** il giudizio di Davide sulle righe «da provare» del [registro](RICHIESTE-DAVIDE.md).

### G4 allargato il 23/12 ([DIRETTIVA-2312](DIRETTIVA-2312.md))
Entrano nel G4: Battaglia aperta a Midway, segni sui bersagli, suoni (R01-R12), officina pilota-aereo (R13-R17), poi mitragliere, sganciatore e battaglie dei bombardieri (R18-R22).
R01-R24 sono online (da provare: vedi il registro).

## Dopo il G4, prima del G8: richieste arretrate
Scelta del pilota, traccianti, rifornimento a terra e posto di mitragliere sono online (da provare: vedi il registro). Oggi non resta nessuna richiesta senza gruppo.

## G5 account e salvataggi: provato contro il codice del sito in copia, manca il sito vero
- **Si chiude quando:** accesso, salvataggio, statistiche e classifica funzionano sul sito vero, anche con linea che cade, sessione scaduta e cambio account.
- **C’è:** accesso, salvataggio, statistiche e classifica provati col codice del sito in copia locale (password sbagliata, due apparecchi, sessione scaduta, linea che cade, cambio account, account disattivato). Nel browser: tornando nel gioco o col ritorno della linea si riallinea; uscire senza linea non finge; la sessione scaduta mentre scarica una missione chiede di rientrare.
- **Rifatto il 28/12** (da unire): il volo si salva appena finisce; quello rimasto a metà (gioco chiuso in volo) conta al menu dopo; atterraggi, appontaggi e schianti ora si contano; un errore del server non fa più chiedere di rientrare.
- **Manca:** [DA VERIFICARE] su tornil.it vero, da iPhone, con l’accesso di Davide. Il replay in classifica non c’è (lo chiedeva il piano di prima, non la direttiva).
- **Chi:** «Salvare account e classifiche sul sito» (riaperto il 28/12).

## G6 web app su iPhone, iPad e Android: provato in parte
- **Si chiude quando:** la **sola web app** gira bene su iPhone, iPad e Android veri (Davide, 22/12).
- **C'è:** tocco, tacca, profilo del browser; Chromium e WebKit nei formati iPhone e iPad; Android in piedi e di lato (Chromium) in ogni giro. Prova lunga di 30 minuti in volo (23/12): Safari su Mac, 0 ricariche, pagina +15 MB e grafica ferma; Chromium in formato iPhone (scheda grafica finta) sale di 122-148 MB e poi si ferma quasi del tutto; WebKit nel cloud (grafica finta dentro la pagina) +203 MB, sopra la soglia di 150, ancora in lieve salita a fine prova. Buffer, immagini, vertici e programmi accesi restano stabili: la salita segue i programmi grafici preparati durante il volo, non è una perdita del gioco.
- **Programmi grafici in volo** (23/12, battaglia aperta): ne nascevano 4 (calotta del paracadute, figura lontana del paracadutista, ombre degli aerei), che ora si preparano all'attesa. Ricontrollo in Chromium, 10 minuti: 0. Ombre degli aerei in Safari vero [DA VERIFICARE]. Tetto: 2 (tetti.json «web», prova lunga).
- **Manca:** apparecchi veri (iPhone, iPad, Android) [DA VERIFICARE]; un errore di Safari visto una volta all'inizio del volo («ArrayBuffer has been detached», forse l'audio del motore mentre cresce la memoria) [DA VERIFICARE]: ora le prove ne scrivono il punto.
- **Chi:** «Preparare build e collaudi automatici in Godot».

## G7 Mac, Windows e Steam: rimandato, ma il progetto resta predisposto (Davide, 22/12)
- **Pronto:** esportazioni per Mac, Windows e Linux in `export_presets.cfg`; codice solo browser dietro `OS.has_feature("web")`; accesso e salvataggio con un ramo per le app; profili grafici separati dal web; tastiera, mouse e controller.
- **Non pronto:** nessuna build nativa dalla mattina del 22/12 (`godot-piattaforme.yml` parte solo a mano), quindi le novità dopo non sono verificate fuori dal browser; niente Steam (Steamworks, obiettivi, cloud); Mac non notarizzato e Windows senza firma.

## G8 collaudo: riaperto il 28/12, nessun rapporto finale
Si chiude con un rapporto senza difetti gravi: funzioni, grafica, prestazioni, stabilità, rete, apparecchi. Chi: «Collaudare tutto il gioco».

## G9 versione candidata: licenze riaperte il 28/12, il resto non iniziato
Si chiude con licenze controllate, audio e modelli definitivi e apertura di 15 secondi al massimo. Chi: licenze «Verificare licenze e autori del gioco»; il resto da assegnare.

---
La tabella missione per missione di prima è nella storia di git.
