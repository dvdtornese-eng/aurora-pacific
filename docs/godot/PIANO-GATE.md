# Piano dei gate

Aggiornato il 23/12/2026 pomeriggio, su main `edcb37b19` (regole 31, online). Le richieste e chi le segue: [RICHIESTE-DAVIDE](RICHIESTE-DAVIDE.md). Unico obiettivo: la web app.
**Gate corrente: G4. Il G3 è ancora aperto.**

**Implementato** = è nel codice. **Provato** = usato con prove automatiche, browser o partite. **Verificato** = il criterio di chiusura è soddisfatto, con la prova scritta.

## G0 audit e G1 architettura: verificati
[G0-AUDIT](G0-AUDIT.md), [G1-ARCHITETTURA](G1-ARCHITETTURA.md).

## G2 fetta giocabile: provato, non verificato
- **Si chiude quando:** Davide gioca `op3-m1` dall'iPhone su tornil.it dal menu al rapporto, con tempo di apertura, memoria, almeno 30 fps e nessuna ricarica in 15 minuti.
- **Manca:** quelle misure su un iPhone vero.
- **Chi:** Davide per 15 minuti; misure a «Preparare build e collaudi automatici».

## G3 grafica dell'Atto 1: implementato in parte, non verificato
- **Si chiude quando:** le 32 missioni delle operazioni 1-4 hanno mezzi, luoghi e ora giusti, senza ripieghi visibili sotto i 2 km, con le inquadrature dell'[Art Bible](ART-BIBLE.md) guardate, almeno 30 fps su iPhone e il menu approvato da Davide.
- **C'è:** dal 23/12 ogni nave ha il suo modello (`prova_navi`).
- **Manca:** i 30 fotogrammi al secondo su iPhone vero e le misure di Davide. Il [foglio delle inquadrature](build-collaudi/INQUADRATURE-G3.md) è fatto (anche iPad, computer e iPhone in piedi), le correzioni sono online e il menu è approvato.
- **Chi:** misure: Davide su iPhone vero.

## G4 gioco e campagna: implementato in parte, provato
- **Si chiude quando:** le 80 missioni si finiscono (almeno 6 vittorie su 8 a mano media, 0 a mani ferme), con tre modi di volare e carriera che ricorda, più le richieste di Davide del 22/12.
- **C'è:** 80 missioni online, 12 tipi, volo arcade, realistico e su misura, carriera. Almeno 60 missioni rigiocate col pilota finto.
- **Manca, e chi lo fa** (aggiornato il 23/12 sera):
  - nemici con un cervello proprio (carrello, manovre): online e provato il 24/12 (`prova_pilota_ia`, `prova_agenti_ia`, `prova_schiva`, `prova_carrello_nemici`), resta il giudizio di Davide: «Provare e rifinire le battaglie»;
  - esplosioni, fumo e acqua: «Rendere realistici esplosioni, fumo e acqua»;
  - nuovo bilanciamento di danni e aiuto al tiro: «Rendere appassionante l'inseguimento nel dogfight»;
  - spari (suono metallico da scegliere): «Migliorare suoni e musica in volo»;
  - scaricare meno da iPhone: «Alleggerire il gioco su iPhone»;
  - controllo unico sulle 80 missioni (`godot/strumenti/campagna/tutte.sh`, su GitHub `godot-passata-missioni.yml`): «Giocare al nuovo gioco su tornil.it». Prima misura subito; **la passata finale dopo il nuovo bilanciamento**, e prima di quella le missioni non si ritoccano;
  - le prove di Davide sulle richieste «da provare» del [registro](RICHIESTE-DAVIDE.md) (il resto di quelle vecchie di questo elenco è online).

### G4 allargato il 23/12 ([DIRETTIVA-2312](DIRETTIVA-2312.md))
Entrano nel G4: Battaglia aperta a Midway, segni sui bersagli, suoni (R01-R12), officina pilota-aereo (R13-R17), poi mitragliere, sganciatore e battaglie dei bombardieri (R18-R22).
Stima: R01-R17 online il 24/12; R18-R22 il 25/12; **G4 chiuso il 25/12 sera**, se i thread non si fermano sui limiti del piano e dopo la sua prova. G5-G6 il 26, G8-G9 il 27-28.
Il laboratorio degli scenari (R23-R24) è di «Creare il laboratorio degli scenari»; la sua data non è compresa in questa stima.

## Dopo il G4, prima del G8: richieste arretrate
Scelta del pilota, traccianti, rifornimento a terra e posto di mitragliere sono online (da provare: vedi il registro). Oggi non resta nessuna richiesta senza gruppo.

## G5 account e salvataggi: provato contro il codice del sito in copia, manca il sito vero
- **Si chiude quando:** accesso, salvataggio, statistiche e classifica funzionano sul sito vero, anche con linea che cade, sessione scaduta e cambio account.
- **C’è:** accesso, salvataggio, statistiche e classifica provati col codice del sito in copia locale (password sbagliata, due apparecchi, sessione scaduta, linea che cade, cambio account, account disattivato). Nel browser: tornando nel gioco o col ritorno della linea si riallinea; uscire senza linea non finge; la sessione scaduta mentre scarica una missione chiede di rientrare.
- **Manca:** [DA VERIFICARE] su tornil.it vero, da iPhone, con l’accesso di Davide. Il replay in classifica non c’è (lo chiedeva il piano di prima, non la direttiva).
- **Chi:** «Salvare account e classifiche sul sito» (dal 23/12 sera).

## G6 web app su iPhone, iPad e Android: provato in parte
- **Si chiude quando:** la **sola web app** gira bene su iPhone, iPad e Android veri (Davide, 22/12).
- **C'è:** tocco, tacca, profilo del browser; Chromium e WebKit nei formati iPhone e iPad; Android in piedi e di lato (Chromium) in ogni giro. Prova lunga di 30 minuti in volo (23/12): Safari su Mac, 0 ricariche, pagina +15 MB e grafica ferma; Chromium in formato iPhone (scheda grafica finta) sale di 122-148 MB e poi si ferma quasi del tutto; WebKit nel cloud (grafica finta dentro la pagina) +203 MB, sopra la soglia di 150, ancora in lieve salita a fine prova. Buffer, immagini, vertici e programmi accesi restano stabili: la salita segue i programmi grafici preparati durante il volo, non è una perdita del gioco.
- **Programmi grafici in volo** (23/12, battaglia aperta): ne nascevano 4 (calotta del paracadute, figura lontana del paracadutista, ombre degli aerei), che ora si preparano all'attesa. Ricontrollo in Chromium, 10 minuti: 0. Ombre degli aerei in Safari vero [DA VERIFICARE]. Tetto: 2 (tetti.json «web», prova lunga).
- **Manca:** apparecchi veri (iPhone, iPad, Android) [DA VERIFICARE]; un errore di Safari visto una volta all'inizio del volo («ArrayBuffer has been detached», forse l'audio del motore mentre cresce la memoria) [DA VERIFICARE]: ora le prove ne scrivono il punto.
- **Chi:** «Preparare build e collaudi automatici in Godot».

## G7 Mac, Windows e Steam: rimandato, ma il progetto resta predisposto (Davide, 22/12)
- **Pronto:** esportazioni per Mac, Windows e Linux in `export_presets.cfg`; codice solo browser dietro `OS.has_feature("web")`; accesso e salvataggio con un ramo per le app; profili grafici separati dal web; tastiera, mouse e controller.
- **Non pronto:** nessuna build nativa dalla mattina del 22/12 (`godot-piattaforme.yml` parte solo a mano), quindi le novità dopo non sono verificate fuori dal browser; niente Steam (Steamworks, obiettivi, cloud); Mac non notarizzato e Windows senza firma.

## G8 collaudo: non iniziato
Si chiude con un rapporto senza difetti gravi: funzioni, grafica, prestazioni, stabilità, rete, apparecchi. Chi: «Collaudare tutto il gioco» (dal 23/12 sera).

## G9 versione candidata: non iniziato
Si chiude con licenze controllate, audio e modelli definitivi e apertura di 15 secondi al massimo. Chi: licenze «Verificare licenze e autori del gioco»; il resto da assegnare.

---
La tabella missione per missione di prima è nella storia di git.
