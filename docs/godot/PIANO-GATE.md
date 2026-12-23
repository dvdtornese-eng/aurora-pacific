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
- **Manca:** sei correzioni di mondo e modelli ([foglio delle inquadrature](build-collaudi/INQUADRATURE-G3.md), fatto il 23/12; il menu è approvato), iPad, computer e iPhone in piedi, e le misure di Davide.
- **Chi:** correzioni ai thread di mondo e modelli; misure: Davide su iPhone vero.

## G4 gioco e campagna: implementato in parte, provato
- **Si chiude quando:** le 80 missioni si finiscono (almeno 6 vittorie su 8 a mano media, 0 a mani ferme), con tre modi di volare e carriera che ricorda, più le richieste di Davide del 22/12.
- **C'è:** 80 missioni online, 12 tipi, volo arcade, realistico e su misura, carriera. Almeno 60 missioni rigiocate col pilota finto.
- **Manca, e chi lo fa:**
  - navi, aerei e carri che agiscono da soli: «Riempire ogni battaglia»;
  - obiettivo chiaro, guida in volo, scuola di volo: «Guidare il giocatore passo per passo»;
  - battaglia infinita sull'atollo: «Creare la battaglia infinita sull'atollo»;
  - volo raso terra: «Volare raso terra senza rimbalzi»;
  - colonna sonora che si sente: «Migliorare suoni e musica in volo»;
  - voci meno metalliche: «Far parlare i personaggi» (in registrazione);
  - ultima passata su tutte le missioni: «Migliorare il gioco giocando ogni missione».

### G4 allargato il 23/12 ([DIRETTIVA-2312](DIRETTIVA-2312.md))
Entrano nel G4: Battaglia aperta a Midway, segni sui bersagli, suoni (R01-R12), officina pilota-aereo (R13-R17), poi mitragliere, sganciatore e battaglie dei bombardieri (R18-R22).
Stima: R01-R17 online il 24/12; R18-R22 il 25/12; **G4 chiuso il 25/12 sera**, se i thread non si fermano sui limiti del piano e dopo la sua prova. G5-G6 il 26, G8-G9 il 27-28.
Il laboratorio degli scenari (R23-R24) è di «Creare il laboratorio degli scenari»; la sua data non è compresa in questa stima.

## Dopo il G4, prima del G8: richieste mai fatte (senza gruppo per ora)
Scelta del pilota e traccianti sono entrati nell'officina (ramo di «Personalizzazione e progressione», da unire). Restano il rifornimento a terra (atterro, rifornisco, riparto) e diverso per difficoltà, **mai nel duello**, che non ha benzina né atterraggio; sui bombardieri, passare al posto di un mitragliere. Le navi che si attraversano sono del G4, a «Riempire ogni battaglia».

## G5 account e salvataggi: implementato, provato con un server finto
- **Si chiude quando:** accesso, salvataggio, statistiche e classifica funzionano sul sito vero, anche con linea che cade, sessione scaduta e cambio account.
- **Manca:** la prova sul sito. Il replay in classifica non c'è (lo chiedeva il piano di prima, non la direttiva).
- **Chi:** nessuno, da assegnare.

## G6 web app su iPhone, iPad e Android: provato in parte
- **Si chiude quando:** la **sola web app** gira bene su iPhone, iPad e Android veri (Davide, 22/12).
- **C'è:** tocco, tacca, profilo del browser; Chromium e WebKit nei formati iPhone e iPad.
- **Manca:** apparecchi veri. Android non è provato: `prova-browser.mjs` non ha un formato Android.
- **Chi:** da assegnare a «Preparare build e collaudi automatici».

## G7 Mac, Windows e Steam: rimandato, ma il progetto resta predisposto (Davide, 22/12)
- **Pronto:** esportazioni per Mac, Windows e Linux in `export_presets.cfg`; codice solo browser dietro `OS.has_feature("web")`; accesso e salvataggio con un ramo per le app; profili grafici separati dal web; tastiera, mouse e controller.
- **Non pronto:** nessuna build nativa dalla mattina del 22/12 (`godot-piattaforme.yml` parte solo a mano), quindi le novità dopo non sono verificate fuori dal browser; niente Steam (Steamworks, obiettivi, cloud); Mac non notarizzato e Windows senza firma.

## G8 collaudo: non iniziato
Si chiude con un rapporto senza difetti gravi: funzioni, grafica, prestazioni, stabilità, rete, apparecchi. Chi: da assegnare.

## G9 versione candidata: non iniziato
Si chiude con licenze controllate, audio e modelli definitivi e apertura di 15 secondi al massimo. Chi: da assegnare.

---
La tabella missione per missione di prima è nella storia di git.
