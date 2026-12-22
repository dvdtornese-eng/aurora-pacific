# Strumenti IA del progetto

Il file `.mcp.json` nella radice configura tre server MCP **solo per questo progetto**. Servono alle sessioni di
Claude Code aperte nel repository sul Mac; le sessioni nel cloud del progetto non li caricano, ed è voluto.

- **Prima volta**: nelle sessioni normali Claude Code chiede di approvare i tre server; lo stato si vede con `/mcp`
  (o `claude mcp list`). Le esecuzioni senza finestra (`claude -p`, SDK) possono invece caricarli senza chiedere.
  Per spegnerne uno: `disabledMcpjsonServers` in `.claude/settings.local.json` (file personale, non va su git).
- **Serve `uv`** sul Mac (`uv` e `uvx`), per Godot e Blender. [DA VERIFICARE sul Mac]
- Il primo avvio scarica i programmi: se scade il tempo, avviare con `MCP_TIMEOUT=120000 claude`.
- Nessuna password o chiave va scritta nei file: il repository è pubblico.

## Godot

**A che serve.** Claude guarda e modifica il progetto **nell'editor Godot aperto**: albero della scena, nodi,
script, avvio del gioco, errori, schermate.

**Provenienza.** `hybridindie/godot-mcp` (MIT), pacchetto PyPI `godot-editor-mcp` **2026.12.11**, addon della
stessa versione. Le librerie da cui dipende sono prese com'erano al 20/12/2026 (`--exclude-newer`).
Due guide d'uso in `.claude/skills/godot-mcp-*` (stessa versione, con la loro licenza).

**Che cosa può fare e rischi.**
- Il server ascolta solo su `127.0.0.1:9080` e l'addon si collega a lui. Rifiuta le pagine web del browser, ma
  **non chiede una parola d'ordine**: un altro programma sul Mac potrebbe fingersi l'editor.
- Con le funzioni di scrittura può cambiare scene, script e impostazioni, ed **eseguire codice** (avviando il
  gioco o valutando espressioni). Può anche scaricare file da un indirizzo web (importazione risorse) e creare o
  ripristinare istantanee con git.
- All'inizio sono attive la lettura e poche funzioni di base (annulla, ripristino di istantanee, una diagnosi che
  **avvia il gioco** senza finestra). Gli altri gruppi li accende Claude da solo quando servono: non è una barriera.
- Le funzioni che cancellano chiedono `confirm=true`, che però **mette Claude da solo**: il vero controllo è la
  richiesta di permesso di Claude Code. Non mettere `mcp__godot` fra i permessi sempre concessi.
  (La modalità `auto`, con domanda diretta alla persona, nella prova non funzionava: l'operazione falliva.)
- Niente telemetria trovata nel codice; il controllo degli aggiornamenti è spento.

**Come si accende sul Mac.**
1. `bash strumenti-ia/installa-addon-godot.sh godot` dalla radice del repository (controlla l'impronta del file).
   L'addon non va nel repository (`.gitignore` lo esclude), quindi va installato su ogni computer.
2. In Godot: Progetto → Impostazioni progetto → Plugin → attivare «Godot Editor MCP - Addon», e lasciare
   l'editor aperto.
3. Aprire Claude Code nel repository. Godot è cercato in `/Applications/Godot.app` (altrimenti variabile `GODOT_BIN`).

Per provare il gioco dal vivo la guida fa aggiungere l'autoload `MCPRuntimeProbe` a `project.godot`: toglierlo
prima di salvarlo nel repository, perché senza addon darebbe errore. Un progetto alla volta (porta 9080).

**Stato.** Provato il 22/12/2026 in Linux con Godot **4.8** e un progetto di prova: collegamento, elenco degli
strumenti, lettura del progetto e della scena, cancellazione di un nodo con conferma.
Con Godot 4.7.2 su macOS: [DA VERIFICARE sul Mac].

## Blender

**A che serve.** Claude guarda e modifica il file aperto in Blender, fa render e schermate, cerca nel manuale.

**Provenienza.** Server ufficiale di Blender Lab, <https://projects.blender.org/lab/blender_mcp>, licenza
**GPL-3.0-or-later**, versione **v1.0.3** (commit `2cea8d566dde07fbac28a61d698909d69724e853`). Richiede Blender 5.1
o più recente. Lo script `strumenti-ia/avvia-blender-mcp.sh` lo copia al primo uso in `.strumenti-locali/` (non va
nel repository) e parte solo se il commit è quello. Il sorgente non blocca le versioni delle librerie: si prendono
com'erano al 20/12/2026.

**Che cosa può fare e rischi.**
- Avviso della pagina di Blender: **il server esegue in Blender il codice Python scritto dall'IA senza protezioni**
  contro la cancellazione dei dati o il loro invio a un computer remoto. Consigliano una macchina virtuale o un
  computer senza dati sensibili. La «sandbox debole» dell'add-on blocca pochi comandi (come la chiusura di
  Blender) e si può aggirare: non è una difesa.
- L'add-on apre una porta su `localhost:9876` **senza parola d'ordine**: finché è acceso, qualunque programma del
  Mac può mandargli codice da eseguire.
- Alcuni strumenti avviano anche un Blender in sottofondo. Le etichette «sola lettura» non sono una garanzia
  (il render scrive file).
- L'add-on parte solo se in Blender è consentito l'accesso online, che vale anche per il resto di Blender.
- Nel codice letto non risulta telemetria (letti i file principali, non tutti).

**Come si accende sul Mac.**
1. Scaricare `mcp-1.0.3.zip` dalla pagina della versione v1.0.3 e installarlo da Blender (Preferenze →
   Get Extensions → Install from Disk); consentire l'accesso online.
2. Nelle preferenze dell'add-on controllare che il server sia avviato (parte da solo). Spegnerlo quando non serve.
3. Aprire Claude Code nel repository. Servono `git` e `uv`. Blender è cercato in `/Applications/Blender.app`
   (altrimenti variabile `BLENDER_BIN`).
4. Salvare una copia dei file `.blend` importanti prima di lavorarci.

**Stato.** **Non provabile dal cloud** (projects.blender.org è bloccato): lo script è stato provato solo con un
deposito finto. Scaricamento, avvio e collegamento con Blender 5.3.0: [DA VERIFICARE sul Mac].

## GitHub

**A che serve.** Leggere da Claude file, issue, pull request e risultati delle Actions. **`gh` fa già lo stesso
lavoro**: questo server è facoltativo.

**Provenienza.** `github/github-mcp-server` (MIT), usato nella versione ospitata da GitHub
(`https://api.githubcopilot.com/mcp/`): non si installa niente, e la versione la decide GitHub (non si può fissare).

**Che cosa può fare e rischi.**
- Sola lettura (`X-MCP-Readonly: true`), solo i gruppi `context,repos,issues,pull_requests,actions`
  (`X-MCP-Toolsets`). Le richieste passano dai server di GitHub.
- Il repository è pubblico: issue e commenti possono contenere istruzioni scritte da estranei. `X-MCP-Lockdown`
  nasconde parte di quei testi, ma è un filtro, non una difesa.

**Come si accende sul Mac.**
1. Su GitHub creare un token **fine-grained** limitato a `dvdtornese-eng/aurora-pacific`, solo permessi di
   lettura (Contents, Issues, Pull requests, Actions, Metadata), con una scadenza.
2. Esportarlo come `AURORA_GITHUB_TOKEN` prima di aprire Claude Code (per esempio leggendolo dal Portachiavi).
   Mai in un file del repository.

Senza il token il server compare come «non riuscito»: è normale, il resto funziona.

**Stato.** Controllato solo che la configurazione venga letta. Collegamento col token e comportamento del filtro
`Lockdown` con un token di sola lettura: [DA VERIFICARE sul Mac].

## RTK

**A che serve.** Accorcia gli output lunghi del terminale (storia di git, ricerche, registri) prima che riempiano la memoria
della conversazione. È la skill `rtk`: si chiama a mano, `bash .claude/skills/rtk/scripts/rtk.sh git log -20`.

**Provenienza.** `rtk-ai/rtk` **0.50.0** (Apache-2.0, commit `1d87b8e`). Il programma non è nel repository: lo script lo scarica
al primo uso, controlla l'impronta SHA-256 e lo tiene in `.strumenti-locali/rtk/`.

**Che cosa può fare e rischi.** L'installazione normale (`rtk init`) riscriverebbe da sola ogni comando con un aggancio e
cambierebbe CLAUDE.md o i file globali: qui è spenta. Toglie righe dagli output, quindi **non si usa per prove, build e
controlli**. Telemetria spenta; la storia dei comandi resta sul computer, dentro il progetto.

**Stato.** Provato il 22/12/2026 in Linux: scaricamento, `git log`, `git diff`, `json`, codice di uscita, nessun file
scritto fuori dal progetto. Su macOS: [DA VERIFICARE sul Mac].

## Graphify

**A che serve.** Risponde a domande sul codice («chi chiama questa funzione», «che cosa si rompe se cambio questo»)
partendo da una mappa del repository.

**Provenienza.** Servizio di Graphify Labs, già collegato come connettore all'account di Davide: non c'è niente da installare
nel repository. Il 22/12/2026 è stato aggiunto anche `dvdtornese-eng/aurora-pacific` (pubblico), prima lettura avviata.

**Che cosa può fare e rischi.** Il codice del repository viene letto e conservato dal loro servizio: non collegare
repository privati senza deciderlo prima. Il piano gratuito ha un limite di grandezza (`tornil` lo supera).

## Non installato: Claude-Mem

`thedotmack/claude-mem` (Apache-2.0) non si può tenere solo in questo progetto: funziona con un programma sempre acceso e con
un comando installato nel computer (aggiunge una cartella al PATH), tiene i ricordi in `~/.claude-mem`, si aggiorna da solo e
ha le statistiche d'uso accese di partenza. Inoltre lavora con gli agganci automatici, che le conversazioni del progetto nel cloud non
eseguono, e farebbe un doppione della memoria del progetto.
