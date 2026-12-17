# Aurora Squadron: Pacific 1942 — Passaggio del progetto (16/12/2026)

Scritto il 16/12/2026 poco dopo mezzanotte (UTC), su richiesta di Davide («ferma tutto, fai un file md per bene che passo
tutto il progetto altrove»). Serve a chi riprende Pacific **da zero, in un altro progetto o in un'altra chat**, senza aver
letto nessuna conversazione. È autosufficiente per partire; i dettagli stanno nei file citati.

- **Dove sta questo file**: nella cartella condivisa `/mnt/project-files/aurora-pacifico/PASSAGGIO-PROGETTO.md` e sul ramo
  `claude/project-thread-7y14sp` (commit `b99b0d80`). **Non è su `main`**: Davide ha fermato ogni pubblicazione il 16/12 alle 00:01 UTC.
  Il ramo ha anche il codice di B1.
- Stato verificato il 16/12 su `origin/main` = `961c884f` e sul ramo del lavoro B1 `f9f5e8ca`.
- Ciò che non si è potuto verificare è segnato `[DA VERIFICARE]`.
- Questo file **non sostituisce** `PIANO-MASTER.md` (ordine e stato del lavoro), `STATO-PROGETTO.md` (stato tecnico del
  codice), `REGOLE-GRAFICA.md`, `ALBERI.md`, `AGGIUNGERE-UN-AEREO.md`, `CREDITS.md`: li indica e dice dove sono i buchi.

## 0. In dieci righe

1. Pacific è un gioco di caccia della seconda guerra mondiale nel browser (three.js + Vite), Midway 1942. Sta nel
   repository privato `dvdtornese-eng/tornil`, cartella `app-sorgenti/aurora-squadron/pacifico/`, e gira su
   `https://www.tornil.it/apps/aurora-squadron/pacifico/` (dietro l'accesso del sito).
2. Un push su `main` compila tutto il sito e lo carica su Aruba via FTP («Pubblica su Aruba»). Non c'è Node sul server.
3. Il lavoro è guidato da `PIANO-MASTER.md`: fasi 0 → A → B → C → D → E → F, ognuna con un gate. **La fase 0 è chiusa; la A è
   quasi chiusa (gate non chiuso); la B è iniziata (B1 è su un ramo, non su `main`); C, D, E, F non sono iniziate.**
4. Su `main` oggi ci sono: selettore aereo «◀ P-51D ▶» (N6), catena per aerei nuovi parte 1 (N5), aiuto alla mira a tre
   livelli (D9), NEW PILOT (N1), audio rifatto (N4, `b794ca18`), Effekseer vero, alberi misti, radio come chat.
5. Fuori da `main`: **B1 carrello automatico + atterraggio + decollo + riarmo** (ramo `claude/project-thread-7y14sp`, regole 27,
   provato solo con prove da riga di comando, **non nel browser**), la sola grafica del carrello (ramo
   `claude/pacifico-carrello`, fatta sul Mac), le linee di traiettoria N3 (ramo `claude/project-thread-q8pbz5`, solo HUD,
   riviste, foto finali da fare) e il ramo dell'audio, che il coordinatore aggiunge in §7 quando arriva.
6. Davide non è uno sviluppatore: vuole il risultato finito, risposte **in italiano**, poche domande, niente messaggi
   a schermo in gioco (tutto via radio).
7. Prima di toccare la simulazione leggi §4 e §9: `VERSIONE_REGOLE`, determinismo, e le trappole dei permessi di push.
8. Il prossimo passo tecnico è chiudere B1 (§11), poi B2 (gregari), poi la scuola di volo (fase C).
9. Una parte del materiale (modelli Meshy originali, audio originale, trailer) **sta solo sul Mac di Davide** (§10).
10. Un'altra parte è nella cartella condivisa del progetto `/mnt/project-files/aurora-pacifico/` (foto e prove di ogni
    giro, piano del 12/12, copia di questo file); se il nuovo progetto non la vede, chiedila a Davide.

## 1. Che gioco è

- Combattimento aereo arcade nel browser, Pacifico 1942 attorno a Midway. Il giocatore pilota un caccia americano
  (oggi 4: P-51D, F4U, P-38, P-47; il P-51D è il primo e ha un costruttore suo, `src/grafica/mustang.js`). Nemici: Zero,
  bombardieri G3M, D3A, navi giapponesi in formazione, contraerea; alleati: B-17, pattuglia americana, navi.
- Modalità: **Dogfight** (l'unica sul telefono) e **volo libero** (Free Flight: tablet e PC), più la **campagna**
  (9 missioni in 3 capitoli, `src/sim/missioni.js`, solo con un account tornil.it), l'apertura cinematografica
  (trailer, `src/apertura/`), l'hangar, i trofei, gradi e punti.
- Il volo è **arcade**: niente stallo, rotazioni dolci, mouse come cloche (`src/mira.js`), livellamento delle ali. Dal
  15/12 (D9) l'aiuto alla mira ha tre livelli Facile / Medio / Difficile nelle impostazioni (§5).
- Il gioco è una prova interna, ma «va costruito come se fosse già pubblico»; l'obiettivo di Davide (6/12) è
  l'**Apple App Store** (gioco gratis, forse premium più avanti): niente asset con licenza NC/ND o di origine dubbia.
- Testi del gioco **in inglese**, codice e commenti **in italiano**, risposte a Davide in italiano.

## 2. Com'è fatto

### Cartelle (tutte sotto `app-sorgenti/aurora-squadron/pacifico/`)

| Percorso | Cosa c'è |
|---|---|
| `index.html`, `src/stile.css`, `src/menu/` | pagina unica, menu, HUD, pulsanti, fogli (nessuno script né stile dentro l'HTML: CSP) |
| `src/main.js` | ciclo di gioco, eventi della simulazione (`consumaEventi`), HUD (`aggiornaHud`), impostazioni, NEW PILOT |
| `src/sim/` | **simulazione deterministica**, 60 Hz, senza three.js: `volo.js` (regole del volo, spari, schianto), `mondo.js` (isole, piste, basi), `nemici.js`, `navi.js`, `battaglia.js`, `missioni.js`, `aerei-dati.js`, `numeri.js` (le uniche trigonometria e utilità), `pista.js` (nuovo, solo nel ramo B1) |
| `src/registro.js` | `VERSIONE_REGOLE` (27 nel ramo B1, 26 su `main`) e replay |
| `src/aerei/` | registro degli aerei: `p51.js`, `f4u.js`, `p38.js`, `p47.js`, `index.js` (campi `id`, `sigla`, `suonoMotore`, `vetro`, `crediti`, `carrello`, cabina) |
| `src/grafica/` | tutto ciò che si vede: scena, mare, terra, nuvole, piante, effetti (Effekseer, `fx/`), cabine, tettuccio di vetro, pilota, carrello (`carrello.js`, solo nel ramo), segni del collimatore (`segni.js`), HUD in `src/hud.js` |
| `src/audio/`, `src/colonna.js`, `src/musica/` | audio registrato (fogli mp3 `src/audio/fogli/` + `banca-dati.js`), musica adattiva, synth di riserva `suoni.js` |
| `src/radio.js` | la radio a sinistra dello schermo: `FRASI`, `PRIORITA`, `PAUSA`, `PASSO=8` s, `AL_MINUTO=4`, `VITA=12`, `RIGHE=3`, `BATTUTA=0.03` |
| `src/carriera.js`, `src/nuovo-pilota.js`, `src/sincro.js` | carriera, pilota di prova (NEW PILOT), sincronizzazione con l'account |
| `src/apertura/` | il trailer / apertura cinematografica |
| `src/modelli/` | modelli `.glb` ridotti (aerei, navi, isole, piante, `carrello-*.glb` nel ramo) |
| `strumenti/` | prove, misure e preparazione dei modelli (§3); `strumenti/aereo-nuovo/` catena per aerei nuovi |
| `prova.mjs` | prova di determinismo della simulazione (due voli uguali, stessa impronta) |
| `*.md` | `PIANO-MASTER.md`, `STATO-PROGETTO.md`, `REGOLE-GRAFICA.md`, `ALBERI.md`, `AGGIUNGERE-UN-AEREO.md`, `CREDITS.md`, questo file |

Il sito intorno (`/home/user/tornil`): `CLAUDE.md` della radice (mappa dei nodi, CSP, guscio fermo), `apps/apps.json`,
`server/` (PHP + SQLite su Aruba), `.github/workflows/pubblica.yml`. Il file `app-sorgenti/aurora-squadron/CLAUDE.md` dice
«non modificare `pacifico/`»: vale per i lavori sul gioco 2D Aurora Squadron; **per Pacific il lavoro è assegnato da
Davide**, i giri precedenti hanno sempre lavorato lì.

### Come funziona la simulazione (regole di ferro)

1. Dentro `src/sim/` niente three.js, niente `Math.random`, niente `Math.sin/cos/tan/atan/pow/exp/log/hypot/cbrt`, niente
   `Date.now`: si usano `sen`, `cos`, `atan2`, `clamp` di `sim/numeri.js` e il caso `casuale(seme)`. `prova.mjs` controlla anche questo.
2. Ogni cambio della simulazione **alza `VERSIONE_REGOLE`** in `src/registro.js`, con una riga che dice cosa cambia.
   I replay registrati con un'altra versione sono rifiutati.
3. L'impronta dello stato (`improntaStato`) aggiunge i campi nuovi **solo se diversi da zero**: così i voli che non
   usano la funzione nuova restano uguali al bit (B1 lo rispetta: `prova.mjs` invariata).
4. Orientamento: `qRotta(ang) = [cos(a/2), 0, sen(a/2), 0]`, avanti = (−sin a, −cos a); y in alto.
5. Comandi (bit): `FUOCO 1, TURBO 2, FRENO 4, FACILE 8, AUTOFUOCO 16, MANOVRA 32, DIFFICILE 64, PUNTA 128, CARRELLO 1024`
   (CARRELLO solo nel ramo B1, a fronte, cioè scatta una volta per pressione).
6. La grafica (`src/grafica/`, `scena.js`, `nemici3d.js`) non entra mai nella simulazione; lì `Math` si usa liberamente.

## 3. Come si compila, si prova e si pubblica

### Comandi (dalla radice del repository `tornil`)

```bash
npm ci                                   # nel cloud; sul Mac di Davide serve `npm install` per jolt-physics (vedi §10)
npm run build                            # controlla mappa e pesi, compila TUTTE le app (anche Pacific), controlla aerei e modelli
npx vite build --config app-sorgenti/aurora-squadron/pacifico/vite.config.js   # solo Pacific
#   → dist/_privato/apps/aurora-squadron/pacifico/ : servila con un server statico qualunque e apri index.html
bash strumenti/anteprima-locale.sh       # sul Mac di Davide: sito intero con posta finta (nessuna email vera)
```

Prove (cartella `app-sorgenti/aurora-squadron/pacifico/`):

```bash
node prova.mjs                           # determinismo; impronte attese oggi (le stesse prima e dopo B1): f6543e05 b79dbc64 50b1b992 85f18e19
node strumenti/prova-atterraggio.mjs     # (solo ramo B1) ciclo completo avvicinamento→atterraggio→riarmo→decollo; impronta af5e40a5
node strumenti/controlla-aerei.mjs       # scheda completa e file veri per ogni aereo (ferma la build)
node strumenti/controlla-modelli.mjs     # modelli scuri, normali rotte, pezzi staccati (ferma la build)
node strumenti/prova-nuovo-pilota.mjs    # NEW PILOT: carriera vera e localStorage identici
node strumenti/prova-nuovo-pilota-browser.mjs [nome W H tocco]   # lo stesso nel browser (serve il gioco compilato); è anche il modello per le prove nel browser
node strumenti/misura-scene.mjs --confronta=strumenti/misure-base.json   # budget per fotogramma (triangoli, chiamate, particelle, memoria)
node strumenti/prova-audio.mjs · prova-fx.mjs · prova-spari.mjs · foto-aerei.mjs · scatti.mjs · cadenza.mjs   # vedi STATO-PROGETTO §3
```

Parametri nell'indirizzo del gioco: `?debug` (fotogrammi, chiamate, `window.__scena`, `window.__volo`), `?q=alta|media|bassa`,
`?modalita=dogfight|esplora`, `?dpr=`, `?aa=`, `?carrello` (nel ramo: tiene il carrello giù, per le foto). L'interruttore di
prova `SBLOCCA_TUTTO` (`src/carriera.js`) sblocca tutto e mostra NEW PILOT; per l'App Store va spento (fase F).

Foto e misure nel cloud: Playwright con Chromium già installato (`/opt/node-tools/node_modules/playwright`), con
`--use-gl=angle --use-angle=swiftshader --enable-unsafe-swiftshader --ignore-gpu-blocklist`. È lento (circa 2 fotogrammi
al secondo): contano le proporzioni, non i tempi assoluti. Formati delle foto di ogni gate: telefono verticale 390×844,
orizzontale 844×390, PC 1280×720. Il telefono vero lo prova solo Davide.

### Pubblicazione

- `.github/workflows/pubblica.yml` («Pubblica su Aruba»): su ogni push a `main` (e a mano) fa `npm ci`, `npm run build` e
  carica su Aruba via FTP; i Secrets FTP stanno nel repository, mai in un file. Ultime pubblicazioni controllate il
  16/12: `961c884f`, `b794ca18`, `76f9a7b9`, `fa7269f4`, `54c52eb3` tutte verdi.
- Prima di pubblicare: `git fetch`, rebase su `origin/main`, **mai forzare `main`** (altre conversazioni pubblicano nello stesso
  repository). Poi controlla che l'azione sia verde:
  `gh api "repos/dvdtornese-eng/tornil/actions/workflows/pubblica.yml/runs?branch=main&per_page=5" --jq '.workflow_runs[]|[.head_sha[0:8],.status,.conclusion]|@tsv'`.
- Un push su un ramo qualunque diverso da `main` non fa partire niente (non costa minuti). Una richiesta di modifica verso `main` fa
  partire `verifica-control-center.yml` (costa minuti).
- Non toccare `apps/apps.json` (fa partire la compilazione macOS di GPU Monitor), `app-sorgenti/pulimac/**`, `apps/pdfviky/**`.
- La pubblicazione non tocca mai `_privato/dati/**`.
- Git: commit con righe finali `Co-Authored-By: <modello> <noreply@anthropic.com>` e `Claude-Session: <url>`; un hook
  (`fe-rail`) blocca `git add .` e `git add -A`: **aggiungi sempre i percorsi uno per uno**.

## 4. Le regole di Davide (tutte; valgono finché lui non le cambia)

### Come lavora con te
1. **Rispondi sempre in italiano.** Chiudi i thread finiti.
2. «Fallo e basta» (02/12 e 04/12): se ha già chiesto una modifica e il lavoro è provato, **va su `main` senza un'altra scheda**.
3. 15/12 22:11: «non mi chiedere, fai tutto, autorizzo tutto» per tutto `PIANO-MASTER.md`, fasi A→F. **16/12 00:01 ha detto «ferma tutto»:
   quel mandato è sospeso finché lui non lo riattiva** (vedi §0 e §11).
4. Regola del 09/12 (vale per i prompt nuovi fuori da quel mandato): prima di eseguire, se qualcosa non è chiaro fargli domande a scelta
   multipla; poi riscrivere il compito come prompt da ingegnere e **mostrarlo**; eseguire solo dopo il suo ok.
5. Poche domande, risultato finito, un messaggio breve a lavoro finito. Odia gli stop continui («non capisco perché ti stai fermando»).
6. Modelli (15/12): partire dal migliore meno uno (oggi Opus 5.5), scendere per thread (Sonnet per documenti e liste, Haiku per
   il banale); sforzo sempre xhigh; Opus per grafica, codice difficile, prove. Vedi la skill `torny-regola-modelli`.
   Le skill dell'account sono rinominate `torny-*`.
7. Spesso lavora da remoto (thread nel cloud: niente Blender né Unity, si sistemano i modelli con script). Quando è sul Mac si
   usano Blender e Unity sul Mac con una sessione Remote Control.
8. Se manca un modello o un asset, **cercalo o fallo tu su Meshy** (connettore `meshy-3d-agent`), non chiederlo a lui (06/12).
9. Privacy: niente chiavi o password in file; la chiave Groq per `strumenti/trascrivi.py` arriva dal filtro di rete.

### Cosa vuole dal gioco
1. **Niente messaggi a schermo.** Mai «arrivano i bombardieri», «ora succede questo»: ogni evento passa dalla **radio a sinistra**
   (chat con testo bianco veloce, che gli piace). Restano solo i riscontri dei comandi (MUSIC ON/OFF, VIEW, LOOK BACK).
   Lavoro non fatto: **N9** (§8).
2. **Vetro del tettuccio**: l'aereo del giocatore (e ogni nuovo aereo del giocatore; i nemici no) visto da fuori ha un tettuccio
   **trasparente di vetro** (mai opaco o metallico) con un **pilota visibile** dentro (modello semplice o immagine, mai cubi).
3. Il volo: arcade, senza stallo, rotazione senza scatti, mouse come cloche, tasto destro = manovra evasiva (il doppio clic non deve scattare).
4. Aiuto alla mira (D9, 15/12): **nessun pulsante nuovo**; un selettore a tre livelli nelle impostazioni. Facile: fuoco automatico acceso
   e linee di traiettoria (N3) sempre; Medio: come prima; Difficile: niente rombo, niente fuoco automatico, niente linee.
   Il livello Difficile tocca solo gli aiuti (Q2, risposta proposta e adottata). **Conseguenza da ricordare**: il vecchio «Hard» del
   volo libero (Zero più duri, punti ×1,5, trofeo «duro») non si raggiunge più dal selettore, solo con le missioni del capitolo III (`mis.livello`).
5. Contraerea: tanta, ma **mai dannosa** (salvo D4: dalle missioni d'attacco dall'operazione 3); la pesante mai sotto 380 m.
   Ogni nemico ha la barra della vita, navi lente ad affondare, Zero duri ed evasivi, isole di sfondo oltre il muro dell'arena.
6. Musica: non cambiare i brani se non lo chiede lui. Dal 14/12 ne ha chiesti di nuovi (cartella Pixabay): volo = 16 brani adattivi,
   il menu tiene i 3 brani di MacLeod. L'audio nuovo **non lo ha convinto del tutto** (§8).
7. Dispositivi: iPhone 16 Pro Max di Davide, ma deve girare fino a **iPhone X / 11**; tablet e PC un po' meglio dei telefoni (tablet
   con lato corto ≥ 600 px partono in «alta», telefoni in «media»); Dogfight unica modalità sul telefono. **Telefono per primo.**
8. Qualità: vuole un salto «da grande studio» e non perdere qualità per alleggerire; si misura, non si suppone (`REGOLE-GRAFICA.md`, 17 regole).
9. App Store: nessuna licenza NC/ND/dubbia; CC BY solo con il credito; i modelli Meshy di Davide sono suoi (piano a pagamento);
   ogni modello, texture, musica o dato esterno entra in `CREDITS.md` e nei crediti del menu; il catalogo «tutto sbloccato» dietro un solo interruttore.
10. Repository: **resta privato** (D10); si risparmiano minuti sistemando i flussi di lavoro (§9).

## 5. Stato di PIANO-MASTER.md, fase per fase (16/12)

I commit sono brevi, sono tutti su `main` salvo dove scritto.

| Fase | Contenuto | Stato | Prove / commit |
|---|---|---|---|
| **0** | W1 registro aerei, W2 scelta aereo, W3 radio a chat, W4 Effekseer vero, regole di rendering | **Chiusa** (gate 21:37 del 15/12) | `ac53788`, `151d052`, `668c5a7`, `ef3390d`, `5a39b0f` (audio e FX giro 3), `0469f62` (alberi misti) |
| **A** | N6 selettore, N3 linee di traiettoria, N4 suoni, N5 catena aerei, D9, N1, video trailer | **Fatta in gran parte; gate NON chiuso** | N6 `01376ce8`; N5 parte 1 `47928eaf`; D9 `76f9a7b9`; N1 `54c52eb3`; N4 `b794ca18` (audio rifatto, ma Davide non è contento, §8); **N3 non è su `main`** (ramo `claude/project-thread-q8pbz5`, `33ac0f0d`, §7); video del trailer non consegnato |
| **B1** | W8 + N2 carrello, atterraggio, decollo, riarmo; `VERSIONE_REGOLE` 27 | **In un ramo, provato solo da riga di comando** | `f9f5e8ca` (ramo `claude/project-thread-7y14sp`) |
| **B2** | W9 gregari, `VERSIONE_REGOLE` 28 | Non iniziata | — |
| **C** | W11 EARN YOUR WINGS (scuola) + gancio di NEW PILOT, `VERSIONE_REGOLE` 29 | Non iniziata | gancio: `nuovoPilota()` in `main.js`, commento in `src/nuovo-pilota.js` |
| **D** | D1 W7 bombe/razzi/contraerea D4 (30), D2 W10 20 missioni, D3 W10 fino a 100 | Non iniziata | — |
| **E** | grafica e pulizia (W12/W13 rimasti, «persi per strada» di §4 di PIANO-MASTER, trailer: aghi della cabina, danni progressivi agli Zero, sfocatura dello sfondo) | Non iniziata | — |
| **F** | verso l'App Store (involucro, licenze MIT/OFL nella build, niente NC, `SBLOCCA_TUTTO` spento, login e regola Apple 5.1.1(v)) | Non iniziata | — |

**Il registro di §2 di `PIANO-MASTER.md` non è stato riallineato** (dice ancora N2–N7 «non iniziate», W2 «da rifare»): va aggiornato
da chi riprende, riga per riga, con i commit di questa tabella.

### Gate A: cosa manca per chiuderlo
- foto Facile / Medio / Difficile nei tre formati (servono le linee di N3 per vedere il Facile completo);
- il giudizio di Davide su selettore, aiuti e audio dopo una prova sull'iPhone («Performance info» accesa, foto dello schermo);
- consegna del video finale del trailer (richiede il Mac collegato);
- riallineamento del registro `PIANO-MASTER.md` §2 e §4.

### Decisioni D5–D10 di Davide (15/12, 21:37 UTC)
D5 ok all'ordine delle fasi · D6 sì, carrello più vicino alla pista e solo sulla linea d'avvicinamento (distanza da tarare in prova)
· D7 sì all'atterraggio su pista nemica (niente riarmo, contraerea attiva, un trofeo) · D8 ok al pulsante «NEW PILOT» · D9 vedi §4
· D10 il repository resta privato. Testo completo in `PIANO-MASTER.md` §6.

## 6. Il lavoro B1 (carrello, atterraggio, riarmo): cosa c'è nel ramo

Ramo `claude/project-thread-7y14sp`, commit `f9f5e8ca` sopra `c76ae8d2` (grafica del carrello cherry-pick dal Mac). Il ramo è
**2 commit avanti e 2 indietro** rispetto a `main` (mancano `b794ca18` audio e `961c884f` laboratorio): serve un rebase.

**Regole implementate** (`src/sim/pista.js` costanti e geometria, `src/sim/volo.js` logica, `src/sim/mondo.js` esporta `PISTE_MIDWAY`):
- Il carrello **esce da solo** se: a ≤ 1500 m dalla soglia di una pista, rotta entro cos 0,82 dall'asse della pista, dentro il
  corridoio (`largo/2 + 40 + 0,05·distanza`), sotto 150 m, lento (BRAKE o velocità < 0,8 della crociera) e in discesa; **rientra da solo** sopra 60 m
  in salita o sopra 150 m fuori linea. **Tasto G** e **pulsante GEAR** lo forzano: la scelta a mano tiene per 600 passi (10 s).
- **Tocco** buono se: carrello giù, su una pista, allineato (cos ≥ 0,8), inclinazione ≤ 0,34, muso in [−0,25; 0,36], discesa ≤ 10 m/s;
  da 6 a 10 m/s è «duro» (−30 di salute, mai mortale); oltre: schianto.
- **Corsa a terra** (`passoRulla`): attrito 3, TURBO come manetta (+9), BRAKE (−14), sterzo, stacco a ≥ 38 m/s con la cloche indietro
  (o ≥ 62 da solo); fuori dalla zona della pista a ≥ 20 m/s = schianto, più lento = si ferma.
- **Riarmo**: fermi 5 s (300 passi) su una pista **amica** (indice < 3): salute piena + evento `riarmato`. Sulla pista nemica (indice 3) niente riarmo (D7).
- Eventi: `carrello`, `atterra`, `atterraggioDuro`, `decollo`, `riarmato`; frasi della radio nuove in `src/radio.js`
  («GROUND CREW» per il riarmo). Stato nuovo in `nuovaPartita`: `carrello, carrelloMan, carrelloTasto, rulla, pistaTerra, riarmo, atterraggi, atterraggiDuri, atterraggiNemici`.
  `s.aTerra` è già la lista degli aerei parcheggiati: il flag della corsa si chiama **`s.rulla`** (nome diverso apposta).
- Interfaccia: pulsante `#t-carrello` («GEAR», `.tasto.carrello` in `src/stile.css`, visibile se carrello giù, a terra o sotto 350 m),
  tasto `KeyG`, gamepad Y (pulsante 3), `chiediCarrello()` in `src/comandi.js`.
- Grafica del carrello (dal Mac): `src/grafica/carrello.js` (`caricaCarrello`, `collegaCarrello(clone)` restituisce `(dt, s)` e legge
  `s.carrello`; durata 1,6 s), `src/modelli/carrello-{p51,f4u,p38,p47}.glb`, `strumenti/prepara-carrello.mjs`, `strumenti/carrello-tolto.mjs`;
  agganciata in `grafica/caccia.js` e `grafica/mustang.js` con `u.muovi = (dt, s) => {...}`. Nelle schede degli aerei il campo `carrello` è
  l'indirizzo del `.glb` (`new URL('../modelli/carrello-<id>.glb', import.meta.url).href`); `controlla-aerei.mjs` ferma la build se manca o non è valido.

**Verificato (16/12):** `node prova.mjs` invariata; `node strumenti/prova-atterraggio.mjs` tutto in regola (carrello a 1367 m dalla soglia,
tocco a 52,8 m/s, fermo in 3,1 s, riarmo a 5,0 s con salute 40→100, stacco a 38,2 m/s, rientro a 61 m; atterraggio duro −30; schianti per discesa
13 m/s, 60° di traverso, carrello su, erba; scavalcamento della pista; ricomparsa dopo lo schianto; nessun carrello se veloce o fuori linea; G a fronte);
due esecuzioni stessa impronta `af5e40a5`; `controlla-aerei.mjs` 4 aerei in regola; `prova-nuovo-pilota.mjs` ok; `npm run build` completo verde.

**NON verificato** (segnalo come tale, non come fatto): prova nel browser di G e GEAR; foto del carrello nei tre formati e sui 4 aerei (la grafica
del Mac **non è mai stata vista in volo**); `strumenti/misura-scene.mjs`; atterraggio con mouse, tastiera e gamepad; atterraggio su iPhone;
pubblicazione. Ritocchi di taratura probabili: distanza di uscita del carrello (D6, «da tarare in prova»), tolleranze generose sotto i 400 m.

## 6b. L'hangar delle armi (16/12, regole 35)

Davide: «per le missioni libere tipo dogfight deve potere sparare missili [razzi d'epoca, niente missili guidati]… nelle open
battle anche le bombe per le navi… un'area hangar dove in base alla missione scegli armamento, pilota, tipo di munizioni…
HUD di aiuto anche per razzi o bombe a sgancio… aree di rifornimento a terra: atterrare, rifornire, ripartire».

- **Dati**: `src/sim/armi.js` (`CARICHI.aria` per Dogfight e missioni d'aria: pulito, 4 o 8 HVAR; `CARICHI.attacco` per OPEN
  BATTLE e missioni d'attacco: standard 4/2/8, bombe pesanti 6/0/4, grappoli 2/4/4, solo razzi 0/0/16, pulito; `NASTRI`:
  normale, tutti traccianti, senza traccianti, incendiario; `PILOTI`: il tuo, Hale +10% colpi, Moreno raggio bombe ×1,2,
  Novak −20% danni e riarmo in 3 s). Il peso del carico cambia la velocità (`vel`). La scuola ignora le scelte.
- **Carburante** (`volo.js`, `CARBURANTE`): nel volo libero e (regole 36) nel Dogfight, dove la pista 0 di Midway sta dentro l'arena (`pistaInArena`); non nelle missioni, lontane da Midway (lo porterà la portaerei amica). Prima della 36:
  solo il Dogfight, quindi lì non si vede). 10 min di crociera, turbo ×1,8; riserva al 25% (radio), a secco il motore non
  tira (62% della crociera). Fermi su una pista di Midway il riarmo rifà anche il pieno. Entra nell'impronta solo dalla
  prima riserva: i voli di prima restano identici (`prova.mjs`, `prova-atterraggio.mjs` uguali al bit).
- **Menu**: `src/hangar.js` (scelte in localStorage `aurora-pacifico:hangar`), foglio `carico` (LOADOUT) in `menu.js`, aperto
  dal pulsante LOADOUT dell'hangar a tutto schermo e dalla riga LOADOUT del briefing. Il registro scrive `carico`, `nastro`,
  `pilota` solo se diversi da quelli di partenza.
- **HUD**: `grafica/segni.js` (`armiAttacco`): punto d'impatto della bomba (cerchio a tacche) e dei razzi (croce); al livello
  Facile verdi con un nemico nel raggio e i puntini della caduta, al Medio solo i punti, al Difficile niente. Anello verde
  sulla pista più vicina in riserva o senza carico. Barra FUEL / SERVICE in `main.js` (`#carburante`). Il nastro cambia i
  traccianti in `scena.js`.
- **Regole 39**: `pistaInArena` conta ogni pista `amica` di `terreno.piste`, ponte della portaerei compreso: le 17 missioni con la
  portaerei dentro l'arena hanno il carburante. **Munizioni** (`MUNIZIONI` in `volo.js`, `s.cartucce`, −1 = senza conto): 480 colpi
  solo dove c'è il carburante, eventi `munizioni` (20%) e `winchester` (zero), rifatte dal riarmo e da `ricompari`; nell'impronta
  solo da quando sono poche. `serveBase` / `baseVicina` (solo grafica): anello verde in `segni.js` e freccia verde in `main.js`/`hud.js`
  (`freccia.amica`) verso la pista nostra più vicina in riserva, senza carico o senza colpi. Barra AMMO accanto a FUEL.
- **Prove**: `strumenti/prova-hangar.mjs` (riga di comando), `strumenti/prova-hangar-browser.mjs` (foto in tre formati).
- Non verificato: telefono vero, taratura dei numeri (peso, nastri, carburante) giudicata da Davide.

## 7. Rami aperti

| Ramo (origin) | Commit | Contenuto | Cosa farne |
|---|---|---|---|
| `claude/project-thread-7y14sp` | `f9f5e8ca` | N6, N5 parte 1 e D9 (già su `main`) + `c76ae8d2` grafica del carrello (cherry-pick del ramo del Mac, conflitti risolti in `src/aerei/{f4u,p38,p47}.js` e `controlla-aerei.mjs`) + **B1 non pubblicato** | rebase su `origin/main`, completare le prove (§11), poi push su `main` |
| `claude/pacifico-carrello` | `89132888` | Solo grafica del carrello dei 4 aerei dagli originali Meshy, fatta sul Mac. Manca la simulazione | **Non unirlo a `main` insieme al ramo precedente**: B1 ne contiene già una versione adattata; se si parte da `main` e dal solo ramo del Mac, i conflitti sono quelli risolti in `c76ae8d2` |
| `claude/project-thread-q8pbz5` (**N3**, linee di traiettoria) | `33ac0f0d` (sopra `bd7d5e77`; base `76f9a7b9`, cioè dopo D9; 2 avanti e 2 indietro rispetto a `main`, non unito) | Solo HUD, `VERSIONE_REGOLE` resta 26: in `src/grafica/segni.js` la **linea rossa puntinata** del percorso previsto del nemico e la **linea panna** dei propri colpi con la caduta; in `src/hud.js` da **1 a 3 chevron** che indicano la virata; `src/scena.js` (4 righe). Tutto attivo **solo con `vista.aiuto === 'facile'`**. Prova: `strumenti/prova-traiettorie.mjs`. Revisione Opus fatta. Foto parziali in `/mnt/project-files/aurora-pacifico/traiettorie-n3-1612/` | Restano: foto su PC del build finale (una prova è andata in errore per memoria esaurita), foto «prima» e in Medio/Difficile; riga N3 in `PIANO-MASTER.md` e `STATO-PROGETTO.md`; rebase e pubblicazione; prova su telefono vero. Verificare che in Difficile e Medio non si veda nulla, costo ≤ 0,1 ms e ≤ 2 chiamate in più |
| ramo dell'**audio** | `[DA COMPILARE dal coordinatore]` | seguito di `b794ca18` | vedi §8 |
| `claude/navi-1942-mac` | — | navi 1942 preparate sul Mac (worktree `TORNIL-navi1942`) | `[DA VERIFICARE]` cosa contiene rispetto a `main` |

## 8. Cose ancora aperte (in ordine di impatto)

1. **Chiudere B1** (§6 e §11): browser, foto, misure, rebase, pubblicazione, prova di atterraggio di Davide sull'iPhone.
2. **N9 · niente messaggi a schermo.** Da `main.js` `consumaEventi()` togliere i `messaggio(...)` degli eventi: «GUNS UPGRADED», i nomi delle manovre,
   «ZEROS INBOUND / MORE ZEROS INBOUND», «BOMBERS INBOUND», «PROTECT THE B-17s», «ZEROS AFTER THE B-17s» (righe ~1204–1234) e gli avvisi `#avviso` di
   `aggiornaHud` (`SHOT DOWN`, `CRASHED`, `TURN BACK`, `ARENA EDGE`, `STALL`, `PULL UP`, riga ~1348). Ognuno diventa una frase della radio con
   priorità (le urgenti saltano il `PASSO` di 8 s) e battuta più veloce, testo bianco. Si tengono solo i riscontri dei comandi (`messaggioVista`).
3. **Audio (16/12, giro «tripla A» FATTO, `[DA VERIFICARE: ascolto di Davide su telefono]`)**: peso a strati in `src/audio/peso.js` (tonfo, detriti, eco, saturazione), motori con sub, scoppi in `scoppio()` di `gioco.js`; il «bip» era il tono fisso dell'allarme radio all'evento 'incursione' (sostituito con la sirena), campione radio del trailer tolto. Anteprime e misure: `/mnt/project-files/aurora-pacifico/audio-aaa-1612/`. Testo precedente:  (dopo `b794ca18`). Cause trovate nel giro 15–16/12:
   fischio nel disturbo radio del trailer (`src/apertura/suoni/radio.mp3`, 0–0,42 s) e conflitto di nomi `buf.radio` fra il foglio e il campione del trailer;
   residuo debole a ~1,26 kHz. Il suono dell'esplosione della contraerea non gli piace (ora: 4 tagli reali, `G.flak 1.9`). 28 file su 29 suonano
   (Morse di Universfield non suona di proposito). Strumenti: `strumenti/suoni-gioco.py` (costruisce i fogli dalla cartella del Mac: gli originali non
   stanno nel repository), `strumenti/prova-audio.mjs`. Note e numeri: `/mnt/project-files/aurora-pacifico/audio-1612/LEGGIMI.md`.
4. **N3 linee di traiettoria**: scritte e riviste ma **non unite** (ramo `claude/project-thread-q8pbz5`, §7). Restano le foto finali nei tre formati (PC, prima e dopo, Medio/Difficile),
   le righe in `PIANO-MASTER.md` e `STATO-PROGETTO.md`, rebase, pubblicazione e la prova di Davide su telefono. La domanda Q1 (che comando tenere premuto per allungare la previsione a 3 s;
   proposta: il comando di mira già presente, altrimenti 3 s fissi) `[DA VERIFICARE: se il ramo l'ha risolta]`.
5. **N5 resti** (16/12: scheda creata e riferimenti corretti; resta solo la riga N6 di `PIANO-MASTER.md`, del thread della scuola di volo). Prima: `strumenti/aereo-nuovo/SCHEDA-MODELLO.md` mai creato; `AGGIUNGERE-UN-AEREO.md` righe 10 e 57, `STATO-PROGETTO.md` ~riga 132 e un commento in `src/aerei/p51.js` dicono ancora «fila di sagome»; riga N6 in `PIANO-MASTER.md` con la misura marcata `[DA VERIFICARE]`.
6. **Bug (RISOLTO, verificato 16/12: `apertura.js` usa `CABINA.url.p51`, nessun `p51d` rimasto nel codice)**: `src/apertura/apertura.js` usa `CABINA.url.p51d` ma l'id è `'p51'` (chiuso nel registro di PIANO-MASTER ma `[DA VERIFICARE]` nel codice): la richiesta immagine finisce su `/undefined`.
7. **B2 · W9 gregari** (`VERSIONE_REGOLE` 28): 2 nel capitolo 1, 1 nel capitolo 2, 0 nel 3; pulsante ATTACK / COVER / FORM UP; possono essere abbattuti; i loro abbattimenti non danno punti. Specifica in `/mnt/project-files/aurora-pacifico/piano-grande-aggiornamento-1212.md`.
8. **C · W11 EARN YOUR WINGS** + aggancio di NEW PILOT (`VERSIONE_REGOLE` 29): lezioni 1–7, 9, 10, 11, 12; la lezione 8 (bombe) con la fase D.
9. **D · W7** bombe, grappolo, razzi, attacco a terra, contraerea D4 (30); **W10** da 9 a 20 e poi 100 missioni, 10 finali scritti a mano.
10. **E · grafica**: occlusione dietro le isole, streaming a zone, aggiornamenti lenti da lontano, particelle morbide, scatter, sottobosco; trailer: aghi degli strumenti della cabina,
    danni progressivi sugli Zero (fori, fumo, pezzi che si staccano), sfocatura dello sfondo e raggi di luce; palla di fuoco color sabbia 0,15–0,3 s; compilazioni a metà prova;
    rottami Jolt che non urtano edifici e navi (costo su telefono non misurato, wasm 128 MB); Aki e Chungmu da sostituire; modelli Meshy sul Mac non usati.
11. **F · App Store**: licenze MIT (three.js, postprocessing) e OFL (caratteri) nella build, asset NC fuori, `SBLOCCA_TUTTO` spento, blocchi veri, login e regola Apple 5.1.1(v), involucro `[DA VERIFICARE: strada da scegliere]`.
12. **Misure su iPhone vero** di Effekseer, Jolt, audio, trailer, alberi misti, foschia, scatti della camera: mai fatte. Ogni gate chiede a Davide 5 minuti di gioco con «Performance info» e una foto.
13. **Infrastruttura**: minuti di GitHub Actions (§9); la correzione `--gpu` `a553030` sta solo su un ramo di prova; le schede di salvataggio delle skill `TORNY-*` aspettano il «Salva» di Davide.
14. **Stima del costo** (N7, `PIANO-MASTER.md` §3): gregari + 20 missioni ≈ 5–6 giri; 100 missioni con un teatro nuovo ≈ 20 giri; un «giro» è un thread di qualche ora con prove e pubblicazione.

## 9. Trappole note

1. **Filtro di sicurezza sul tema bellico**: i modelli più piccoli (Sonnet e Haiku) si sono rifiutati o sono stati bloccati più volte lavorando al gioco di guerra
   (segnalato dal coordinatore; Haiku già in giri precedenti). Se succede, ripiega sul modello più grande e descrivi il lavoro per quello che è: gioco arcade
   storico, nessuna istruzione operativa `[DA VERIFICARE: se il blocco dipende dal modello o dalla formulazione]`. Un caso diverso: il controllo automatico dei permessi
   ha negato il brief di un agente per l'audio con «Unauthorized Access»; non ripetere lo stesso incarico, il lavoro audio è passato a un altro thread.
2. **Push su `main` dal cloud**: il controllo automatico dei permessi può **rifiutare `git push origin HEAD:main`** anche con il «fai tutto» di Davide
   (successo il 08/12 e il 15/12 alle 23:52, passò dopo che Davide toccò «Sì, pubblica su main» su una scheda). La soluzione definitiva è una regola di permesso
   per il push su `main` nell'ambiente, **che può aggiungere solo Davide**. Se il push è rifiutato: chiedi al coordinatore, poi a Davide con una scheda.
3. **Minuti di GitHub Actions / fatturazione**: blocco dei minuti dal 27/11 al 01/12; blocco dei pagamenti il 15/12 dalle 12:57 alle 17:51 UTC
   (ogni lavoro falliva in 2 s senza passi; `gh api repos/dvdtornese-eng/tornil/check-runs/<id lavoro>/annotations` dice «recent account payments have failed…»).
   Lo risolve solo Davide (github.com/settings/billing); poi rilancia con `gh api -X POST repos/dvdtornese-eng/tornil/actions/runs/<run>/rerun-failed-jobs`.
   Dicembre 1–15: ≈ $12,57 di consumo, le pubblicazioni di Pacific ≈ $0,94: **rendere pubblico il repository farebbe risparmiare circa $2 al mese** e non conviene
   (licenze dei file Pixabay e Sketchfab, storia dei file). Da fare invece: `cancel-in-progress: true` in `pubblica.yml`, filtri `paths` sui controlli, macOS solo a mano, un budget di spesa (`PIANO-MASTER.md` §7). **Non fatto.**
4. **Agenti**: i sotto-agenti con `isolation:*` sono negati nel cloud; quelli senza isolamento condividono lo stesso albero: file diversi, niente `git add/commit/push`, niente `npm run build` dentro agenti.
5. **Contenitore cloud effimero**: tutto ciò che non è in un commit pushato o in `/mnt/project-files/` va perso (entro 30 giorni, ma anche prima se il contenitore viene riciclato). Salva sempre il lavoro sul ramo.
6. **Pixabay blocca `curl`** (403): leggi le pagine delle licenze con Firecrawl (`firecrawl_scrape`), che segue il rinvio per id.
7. **Conflitti di nome già visti**: `s.aTerra` (lista degli aerei parcheggiati) contro `s.rulla` (flag della corsa); `buf.radio` (foglio audio contro campione del trailer); chiavi duplicate in `src/aerei/p51.js` (le coglie `controlla-aerei.mjs`).
8. **Prove con `dir` della simulazione**: ogni passo la direzione si appiattisce verso il muso (conserva il 76,67%); nei test che simulano un tocco su erba o fuori pista va compensata (vedi `prova-atterraggio.mjs`).
9. **`ambienti.mp3`** (e ogni foglio in `src/audio/fogli/`) va aggiunto a git con gli altri: se manca un foglio, `Promise.all` fallisce e **tutto** l'audio registrato ricade sul synth.
10. **`node prova.mjs`** deve restare identica per ogni lavoro «solo grafica» e per ogni funzione nuova che non cambia i voli esistenti (impronta con campi opzionali solo se non zero).
11. **Orchestratore dei sotto-agenti** (istruzione del progetto Claude): prima di un lavoro grosso, se manca `~/.claude/orchestratore`, clonare `dvdtornese-eng/orchestratore-claude` in `~/orchestratore-claude` e lanciare `sh ~/orchestratore-claude/installa.sh --cloud`.

## 10. Cose che stanno solo sul Mac di Davide (dalla sessione del Mac, 16/12)

La sessione sul Mac si è fermata e non ha installato niente.

- Cartella base: `~/CLAUDE CODE`.
  - `TORNIL`: copia del repository tornil, su `main`. `TORNIL-navi1942`: worktree sul ramo `claude/navi-1942-mac`.
  - `AURORA PACIFIC/` (**non è in git**):
    - `MODELLI 3D - AURORA PACIFIC` (3,9 GB, originali Meshy)
    - `MODELLI NAVI 1942`
    - `MODELLI TRAILER W5`
    - `trailer-w5` (2,3 GB)
    - `AUDIO MUSICA EFFETTI` (i 29 file Pixabay originali)
- Originale del P-51D «Lil Abner»: in iCloud, `~/Library/Mobile Documents/com~apple~CloudDocs/DAVIDE ICLOUD /MESHY AI/Meshy Models/`
  (**lo spazio prima della barra fa parte del nome**).
- Note di memoria locali: `~/.claude/projects/-Users-davidetornese-CLAUDE-CODE/memory/` (file `aurora-modelli-3d.md`).
- Prima di compilare Pacific in `TORNIL` serve `npm install` per `jolt-physics`. Le librerie glTF si installano dalla cache con `npm i --offline`.
- `~/orchestratore-claude` è clonato sul Mac ma **non installato**.
- Sul Mac il repository `~/CLAUDE CODE/TORNIL` di solito sta sul ramo `anteprima`: non toccarlo, usa un worktree. Le misure vere della scheda grafica (Chrome, Apple M3 Pro)
  si fanno con `strumenti/audit-grafica.mjs --gpu`.

Per il carrello il Mac ha fatto **solo la grafica** (ramo `claude/pacifico-carrello`): modelli, `src/grafica/carrello.js`, `strumenti/prepara-carrello.mjs` e
`carrello-tolto.mjs`; i comandi per aggiungere un carrello a un aereo nuovo sono in `AGGIUNGERE-UN-AEREO.md`. Il carrello si muove quando lo stato del volo ha
`carrello` vero; con `?carrello` nell'indirizzo resta giù. Mancano la simulazione (fatta in B1) e la prova in volo e su iPhone.

## 11. Come riprendere B1 (passi esatti)

1. `git fetch origin` e porta il lavoro su `main`: `git checkout -B pacifico-b1 origin/claude/project-thread-7y14sp && git rebase origin/main`.
   Conflitti probabili ma piccoli in `index.html` e `src/main.js` (l'audio di `b794ca18` ha toccato i crediti e l'avvio dell'audio) `[DA VERIFICARE]`.
   `VERSIONE_REGOLE` deve restare **27** con la sua riga nel commento.
2. `npm ci`; `node app-sorgenti/aurora-squadron/pacifico/prova.mjs` (impronte invariate); `node …/strumenti/prova-atterraggio.mjs`; `node …/strumenti/controlla-aerei.mjs`;
   `node …/strumenti/prova-nuovo-pilota.mjs`; `npm run build`.
3. Scrivi `strumenti/prova-atterraggio-browser.mjs` copiando il modello di `strumenti/prova-nuovo-pilota-browser.mjs` (server finto di `dist/_privato/apps/aurora-squadron/pacifico/`,
   `/api/sessione.php`, ganci `window.__volo`: `partita()`, `modo()`, `comandi`, `radio()`): teletrasporta l'aereo sulla linea d'avvicinamento, tieni BRAKE, controlla che
   `partita.carrello` diventi vero, premi G e il pulsante GEAR, atterra, fermati 5 s, ridecolla; foto del carrello su tutti e 4 gli aerei nei 3 formati (con `?carrello` per tenerlo giù).
4. Taratura in prova: distanza di uscita (D6), tolleranze sotto i 400 m, visibilità del pulsante GEAR su telefono (posto a `right:180px; bottom:52px`, 50 px).
5. `strumenti/misura-scene.mjs --confronta=strumenti/misure-base.json` (nessuna scena oltre budget, memoria della scheda ≤ +15%).
6. Push su `main` (rebase, mai forzare; se negato vedi §9.2), controlla «Pubblica su Aruba» verde, aggiorna `PIANO-MASTER.md` §2 e §4, metti le prove in
   `/mnt/project-files/aurora-pacifico/gate-b-<data>/`, e dì a Davide in una riga cosa provare sull'iPhone (atterrare su Eastern Island con mouse/tastiera/gamepad e su una pista nemica).
7. Poi B2 (gregari, regole 28).

## 12. Dove trovare il resto

- `PIANO-MASTER.md` (qui) e copia in `/mnt/project-files/aurora-pacifico/PIANO-MASTER.md`; il piano del 12/12 con le specifiche W1–W15:
  `/mnt/project-files/aurora-pacifico/piano-grande-aggiornamento-1212.md`; prove di ogni gate e giro: sotto-cartelle di `/mnt/project-files/aurora-pacifico/`
  (`gate-a-1512/selettore/` con 15 foto del selettore, `audio-1612/`, `fase0-1212/`, `nuovo-pilota-1512/`…).
- Memoria del progetto (si legge con gli strumenti `memory_*` del thread): `aurora-piano-master-1512`, `aurora-pacifico`, `aurora-audio-rifatto-1612`, `aurora-audio-1412`,
  `aurora-nuovo-pilota-1512`, `aurora-appstore-carriera`, `aurora-carriera`, `aurora-effekseer-vero-1212`, `aurora-alberi-prova-1512`, `tornil-github`, indice storico `aurora-storico`.
- Licenze e crediti: `CREDITS.md` (tabella «ogni file → dove suona») e crediti nel menu in `index.html`. Pixabay: licenza dei contenuti, uso commerciale ammesso, 9 brani su 11
  «Content ID Registered» (solo reclami su YouTube), 2 brani segnalati «AI generated»; PWLPL 359217 pure «AI generated» (se lo store lo contesta si toglie solo quell'anello).
- Per un aereo nuovo: `AGGIUNGERE-UN-AEREO.md` + `strumenti/aereo-nuovo/nuovo-aereo.mjs`; la build si ferma se manca un pezzo.
- Prompt d'avvio di un thread di fase: `PIANO-MASTER.md` §8.

## 13. Prompt per aprire il nuovo progetto

> Riprendi **Aurora Squadron: Pacific 1942** (repository `dvdtornese-eng/tornil`, cartella `app-sorgenti/aurora-squadron/pacifico/`). Leggi per prima cosa
> `PASSAGGIO-PROGETTO.md`, poi `PIANO-MASTER.md` (sezioni 1, 2, 5) e `STATO-PROGETTO.md`. Rispondi sempre in italiano. Davide ha detto «ferma tutto» il 16/12 alle 00:01 UTC:
> **non pubblicare codice su `main` finché lui non riattiva il mandato**; il primo compito è chiudere B1 sul ramo, con le prove di §11, e portare a Davide il risultato.
> Prima di scrivere codice nuovo: domande a scelta multipla se qualcosa non è chiaro, poi il prompt da ingegnere da fargli approvare.

## Gregari, scuola, rifornimento, navi, carichi (17/12, regole 109)
Richieste di Davide e come sono risolte (se si riparte da zero, queste sono le decisioni):
- **Gregari bot sempre presenti**: 2 in ogni capitolo (1 nel III), 2 nel Dogfight e nel volo libero (`GREGARI_CAPITOLO`, `GREGARI_LIBERO`, `sim/gregari.js`). Volano leggermente DAVANTI al giocatore (COVER −60 m / 45 m di lato, FORM −40 / 30), così si vedono dalla camera dietro.
- **Ordini visibili**: ATTACK/MY TARGET senza Zero in vista mandano i gregari 1,1 km avanti (`posto.AVANTI`); `segniOrdini(s)` dà i segni 3D (anello sul bersaglio o sul punto «là davanti», rosso → verde quando lo stanno facendo; freccina sopra ogni gregario per 5 s dopo l'ordine), disegnati da `scuola-segni.js` anche fuori dalla scuola.
- **Segni 3D in profondità**: le frecce della scuola non sono più incollate allo schermo: sono punti nel mondo 320 m davanti al muso (`ref` in `segniScuola`), piccole come oggetti lontani, non coprono l'aereo; gli anelli scalano con la distanza.
- **Scuola breve**: 11 passi, ~96 s col pilota automatico (`prova-scuola.mjs`); atterraggio/decollo/bombardieri tolti (si imparano in volo); le bombe si montano solo al passo BOMB.
- **Rifornimento per difficoltà** (`opzioni.aiuto`, `volo.js` allestisci): FACILE niente carburante né munizioni da contare, MEDIO come prima (10 min), DIFFICILE 7 min. Il replay salva `aiutoVolo`.
- **Bombe e razzi solo dove servono**: il volo libero e il Dogfight partono puliti (solo mitragliatrici) se l'hangar non ha una scelta salvata; le missioni d'attacco partono col carico completo; la scuola ha le bombe solo al passo BOMB.
- **Navi che non si compenetrano**: `separaNavi` in `sim/navi.js` (scafi a capsula, ≥ 34 m, spinta non cumulativa) dopo il moto di ogni passo; la causa erano le navi ferite che restano indietro fino a 900 m e attraversano quelle dietro. Controllo: `strumenti/prova-navi-distanze.mjs` (completo: 12 teatri × 4 casi; `RAPIDA=1` nella build via `prova-regressioni.mjs` n. 6-7).
- Limiti: nessuna prova su telefono vero; foto della scuola 3D non fatte nel browser (verificato solo a codice e col pilota automatico); le navi fisse dello sbarco non si spostano (si sposta l'altra).
