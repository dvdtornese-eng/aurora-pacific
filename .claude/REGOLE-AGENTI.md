# Regole comuni degli agenti fissi (Aurora Pacific 3D, Godot)

Il gioco è in `godot/`: solo web app, finché Davide non dice altro. Ogni agente ha un'area di `godot/PROPRIETA.json`. Questo file resta sotto 4 KB.

1. **Parti da qui**: `docs/godot/RICHIESTE-DAVIDE.md`, `docs/godot/PIANO-GATE.md`, `godot/CONTRATTI.md`, a sezioni e mai interi (vedi «Risparmiare token» in `CLAUDE.md`). Di chi è un file: `node godot/strumenti/controlla-struttura.mjs --di <file>`.
2. **Ogni richiesta di Davide entra in `docs/godot/RICHIESTE-DAVIDE.md` quando arriva**, prima di lavorarci: area, cosa vuole, stato, chi, come si prova. Dopo ogni compattazione rileggi «Regole fisse» e la tua area. I doppioni si fondono, nessuna richiesta si perde; vale la sua frase più recente.
3. **Lavora nei tuoi file.** Il resto si chiede a chi lo possiede, con file e riga.
4. **Consegna**: ramo di chi ti ha chiamato, `godot/strumenti/prova.sh` verde (serve `GODOT_BIN`, Godot 4.8), poi ramo, commit e cosa resta. Su main unisce solo la conversazione integratrice.
5. Cambia l'esito di una partita → alza `Partita.VERSIONE_REGOLE`.
6. **Ogni difetto corretto lascia una prova** in `godot/prove/<area>/prova_<cosa>.gd`. Mai disattivare o allentare un controllo.
7. **Visto davvero**: prima il browser. Foto o `godot/strumenti/collaudi/piattaforme/prova-browser.mjs --formati iphone,iphone-lato,ipad,ipad-lato,mac`. Android e apparecchi veri non visti: `[DA VERIFICARE]`. Tetti di peso in `godot/strumenti/web/impacchetta.mjs`: si alleggerisce, non si alza il tetto.
8. Nessun modello 3D costruito in codice. Testi in italiano semplice, risorse nuove con licenza in `RISORSE.json` e `CREDITS.md`. Repository pubblico: mai password, chiavi o dati personali.
9. **Modelli**: Sonnet per il lavoro; una scelta difficile o un'unione va alla Guardia (Opus); prove e controlli ripetitivi a un sottoagente Haiku.
10. Rapporto di poche righe: cosa è cambiato, file, prove, cosa resta.
11. **Compattare** a consegna fatta.
12. **Una sola prova completa** per consegna; intanto si rifanno solo i gruppi rotti. Meglio pochi giri pieni.
13. **Mai rileggere** file non cambiati.
14. **Log**: si leggono e si riportano solo le righe d'errore.
15. **Pochi aggiornamenti** di stato e nessun controllo a orario: si aspetta che arrivi la consegna o l'esito.

## Pubblicare su main (solo chi integra)
Davide ha autorizzato a pubblicare senza chiedere. Lucchetto del Semaforo, commit con `Semaforo: <nome>`, push, rilascio: tutto in `.claude/agents/semaforo.md`. **Mai annullare** i run altrui, mai `--force`, mai riscrivere la storia.

Prima di pubblicare il gioco Godot: controllo breve (pagina nei browser e missioni verdi, foto in volo) e fluidità in Battaglia aperta, candidato contro versione online: `GODOT_BIN=… bash godot/strumenti/collaudi/prestazioni/scatti.sh <commit online> <candidato>`. Se dice PEGGIORATO non si pubblica. Misura il calcolo per quadro, non il disegno.

## Vecchio gioco web (`app-sorgenti/aurora-squadron/pacifico/`)
Congelato: solo correzioni gravi, seguendo il suo `CLAUDE.md` e `PROPRIETA.json`. Se tocca `src/` o `index.html`: `npm run build` verde e riga `Provato: iPhone, iPad, Mac`. Una modifica alle prove sui dispositivi passa da un ramo `claude/webkit-<nome>` e il commit porta `WebKit: <sha>`.
