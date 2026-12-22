# G0, audit tecnico di Aurora Pacific 3D

22/12/2026. Base: `main` a `4684658` (19/12, 01:07 UTC). Obiettivo già deciso da Davide: **portare il gioco su Godot**. Qui si fotografa com'è oggi, si dice che cosa si tiene e si mette in ordine il lavoro. Il passaggio non comincia in G0. Dettagli e inventari in [`g0/`](g0/README.md).

## 1. In breve

- Il gioco di oggi è un **buon gioco per browser**, compilabile e pubblicato, con una simulazione ordinata e separata dalla grafica. Non è un gioco commerciale di alto livello: mancano le tecniche di luce, i modelli sono alleggeriti, le particelle semplici, l'audio dei motori povero.
- Si recuperano **regole, numeri, dati, testi e suoni**. Si rifanno **scena, effetti, interfaccia, cabine e trailer**. I modelli vanno reimportati dagli originali, che quasi tutti esistono.
- **Godot 4.8 stabile e Blender 5.3 esistono.** Su iPhone la versione Godot deve essere un'**app**: dentro il browser verrebbe più povera del gioco di oggi.
- Il gioco web su tornil.it resta online com'è finché quello nuovo non lo supera.

| Inventario | File | A, si riusa | B, si migliora | C, si rifà | D, non serve |
|---|---|---|---|---|---|
| Gioco (codice, dati, stile, effetti) | 274 | 59 | 126 | 60 | 29 |
| Modelli 3D | 73 | 0 | 4 | 40 | 29 |
| Audio | 54 | 46 | 6 | 2 | 0 |
| Strumenti, prove, documenti | 296 | 67 | 79 | 102 | 48 |
| **Totale** | **697** | **172** | **215** | **204** | **106** |

Ogni file del repository compare una volta sola. D vuol dire «non serve in Godot»: non è stato cancellato niente.

## 2. Stato attuale

**Repository:** pubblico, senza licenza del codice, 697 file, 643 commit, 57 rami oltre `main`, storia di circa 450 MB. Il codice del gioco è in `app-sorgenti/aurora-squadron/pacifico/`: 218 moduli JavaScript, circa 60.500 righe (16.000 sono testi tradotti), un solo ciclo di dipendenze, nessuna vulnerabilità nota nelle librerie. Tecnologie: three.js 0.187, postprocessing, Jolt, Effekseer, Vite; i servizi online stanno in `tornil`, in PHP e SQLite.

**Commit:** 643 in quattro giorni (258 il 16/12, 56 il 17, 321 il 18, 8 il 19). Il 18/12 il gioco è stato riportato alla versione del 16 e le novità sono rientrate una alla volta: mancano ancora sommergibili, sbarchi ed effetti che aspettano i modelli.

**Rami:** 57, elenco in [`rami.csv`](g0/rami.csv). Due vanno tenuti per gli originali 3D (`claude/meshy-grezzi-1812`, `claude/meshy-caccia-1812`), 7 servono da riferimento, 5 hanno solo foto, 42 non hanno niente da recuperare, uno è quello di questo audit.

**Cartelle del gioco:** `src/sim` regole, `src/aerei` schede, `src/grafica` ed effetti, `src/audio` e `src/musica`, `src/apertura` trailer, `src/lingua` testi, `src/modelli`, `strumenti` prove e controlli. Ogni area ha un agente proprietario in `PROPRIETA.json`.

**Build e prove**

| Prova | Esito |
|---|---|
| `npm run build` | verde, 2 min 18 s, oltre 1.300 controlli, 10 «in attesa» |
| iPhone, iPad, Mac in 5 formati (Chromium) | 67 controlli superati, 0 falliti |
| WebKit 27.2 su Linux, nell'ultima pubblicazione | verde; Safari su un iPhone vero non è mai stato provato in automatico |
| Prove fuori dalla build | 14 verdi, **2 rosse**: `prova.mjs` e `prova-gregari.mjs` |
| Prove non concluse nel cloud | carta tattica, cinegiornale e comandi armi passano sui primi formati, poi il browser si chiude; `prova-nastri` e `prova-inquadrature` non sono partite |

**Prestazioni.** Sul Mac (M3 Pro, 2880×1800): 60 fps in alta, 120 in media. Misura presa a batteria con altri lavori in corso, da rifare. **Su iPhone vero non è mai stata misurata.** La scena Eastern su iPhone supera il limite di chiamate di disegno (155 e 165 contro 150).

**Stato delle funzioni**, in breve; elenco completo con le prove in [`funzioni.md`](g0/funzioni.md).

| Stato | Funzioni |
|---|---|
| Verificata | build, menu e volo in 5 formati, mare, isole e cielo |
| Testata | volo arcade, portaerei, armi, IA, danni di base, effetti, navi, campagna, scuola, carriera, hangar, foto, suoni, lingue, comandi touch |
| Implementata | cabine 2D, trailer, clip, controller, salvataggio nell'account, classifica locale |
| In sviluppo | gregari |
| Bloccata | sommergibili e sbarchi, aspettano i modelli |
| Non iniziata | volo realistico, danni al motore, collisioni, voci radio, ricognizione, pattuglia, difesa di una base, classifiche online, app per ogni piattaforma, misura su iPhone vero |

## 3. Problemi, in ordine di gravità

| # | Problema | Conseguenza | Stato |
|---|---|---|---|
| 1 | La pubblicazione di `tornil` rimetteva online la copia del gioco del 16/12 | il 19/12 online il gioco vecchio per 26 minuti | **Risolto e verificato** il 22/12: una pubblicazione completa di tornil non ha toccato il gioco |
| 2 | Codice e modelli di un gioco da vendere in un repository pubblico, con 16 brani Pixabay e un modello Sketchfab che non si possono ridistribuire da soli | chiunque copia il gioco; rischio sulle licenze | Aperto: resta pubblico (decisione 3) |
| 3 | 80 missioni su 100 partono senza gregari: la tabella copre 3 operazioni su 10 (`sim/gregari.js:28`) | campagna più povera di come è stata pensata | Aperto |
| 4 | 9 mezzi fuori epoca o teatro: Pantsir russo del 2012, Tiger II, incrociatore italiano Trento, T-28, Shinden e altri | gioco storico non credibile | Si tolgono in Godot |
| 5 | Modelli ancora costruiti in codice: eliche, uomini, jeep, edifici, basi, dettagli delle navi | vietato da Davide, qualità bassa | Si rifanno in Godot |
| 6 | Eastern fuori limite su iPhone, e il controllo che doveva avvisare chiama uno script inesistente ed è sempre verde | rallentamenti non segnalati | Aperto |
| 7 | Regola «stessi numeri su ogni macchina» violata in 11 righe (`sim/mondo.js:120-185`), prova non inclusa nella build | replay e classifiche possono divergere | Da non portare in Godot |
| 8 | Progressione aperta per le prove (`SBLOCCA_TUTTO`, `carriera.js:39`) | la carriera non si può giudicare | Da chiudere in G4 |
| 9 | Dopo un errore di sessione la carriera viene rispedita senza controllare l'account (`sincro.js:81-85`) | possibile scambio di carriere su un dispositivo condiviso | Aperto, dedotto dal codice |
| 10 | Nessun recupero se il telefono toglie la memoria grafica; cabine da 20 MB mai liberate | schermo fermo su iPhone | Non si porta in Godot |

## 4. Che cosa si recupera e che cosa si rifà

**Si recupera:** formule del volo e delle armi, comportamenti dell'IA, schede degli aerei, formato delle missioni, gradi e onori, testi in 7 lingue, 27 suoni e voci, 19 brani (dopo il controllo delle licenze), livelli del mixer, formule del mare, forme delle nuvole, ricette e tempi degli effetti, progetti Effekseer, misure delle inquadrature, originali 3D.

**Si rifà:** scena e luci, effetti in `GPUParticles3D`, interfaccia, cabine in 3D, edifici, equipaggi, carrelli, trailer (massimo 15 secondi, solo gioco vero), accesso a Tornil per le app. Modelli: 38 dagli originali, 5 da rigenerare su Meshy, 28 da togliere, 2 da importare così.

**Opportunità**
1. La simulazione è JavaScript puro: si porta a pezzi e si confronta con il gioco web, numero per numero.
2. Gli originali 3D hanno da 140.000 a 2 milioni di triangoli: il salto di qualità è già in casa.
3. Godot 4.8 gira anche nel cloud: build, prove e foto automatiche da subito. Provato con le skill nuove.
4. Il Mac è pronto per l'iPhone: M3 Pro, Xcode 27.3, Blender 5.3.

## 5. Che cosa comporta Godot

- **Il gioco su tornil.it** resta online e congelato: solo correzioni gravi. Davide continua a giocarci dall'iPhone.
- **Su iPhone** la versione nuova si installa come app. Per provarla sul proprio telefono bastano Xcode e un account Apple gratuito, reinstallandola ogni 7 giorni. TestFlight e App Store costano 99 USD l'anno.
- **Su tornil.it** la versione Godot per browser è possibile, ma ridotta: niente nebbia volumetrica, riflessi, profondità di campo. Si valuta a gioco finito, non prima.
- **Tempi di carico e peso:** il solo motore per browser pesa 7-10 MB compressi, prima di qualunque modello `[misura di terzi sulla 4.7.2]`.

## 6. Rischi

| Rischio | Probabilità | Che cosa si fa |
|---|---|---|
| Qualità AAA promessa e non raggiunta su iPhone | alta | G2 decide su un iPhone vero, con numeri, prima di produrre contenuti |
| Volo che perde il carattere di oggi | media | stesse prove numeriche sui due motori, poi si arricchisce |
| Lavoro doppio su due giochi | alta | gioco web congelato |
| Repository pubblico | alta | originali 3D e brani non ridistribuibili fuori dal repository |
| Modelli senza parti mobili | certa | taglio e perni in Blender, dagli originali |
| Componenti esterni non pronti per la 4.8 o per i telefoni (Terrain3D, nuvole, Effekseer) | media | si provano in G2, con un'alternativa interna pronta |
| Scontri tra tanti agenti sugli stessi file | media | una cartella per area e un solo thread che integra |
| Originali solo su iCloud o sul Mac | media | copia unica e inventario prima di G3 |

## 7. Decisioni di Davide (22/12/2026)

Il registro che fa fede è [DECISIONI](DECISIONI.md).

1. **Anni della campagna: dal 1941 al 1945**, con gli aerei che si sbloccano alla data giusta. Così Corsair, Hellcat, Mustang e B-25J restano, senza errori storici.
2. **Modelli: forma da Meshy, rifinitura in Blender** (pulizia, parti mobili, texture, livelli di dettaglio). Resta vietato costruire modelli in codice.
3. **Il repository resta pubblico.** Il consiglio era di tenere privata la versione Godot: il rischio su copia e licenze (problema 2) resta aperto e si riduce non caricando gli originali 3D e i brani che non si possono ridistribuire.
4. **Niente account Apple a pagamento per ora.** Su iPhone si prova con Xcode e l'account gratuito, reinstallando ogni 7 giorni; TestFlight e App Store restano fuori.

## 8. Piano di passaggio a Godot

| Gate | Che cosa si fa | È superato quando |
|---|---|---|
| **G1** Architettura | progetto Godot 4.8 con cartelle per area, documento di gioco, guida artistica, percorso dei modelli Meshy → Blender → Godot, volo e IA progettati, build e prove automatiche nel cloud | il progetto si apre e passa i controlli; un aereo dagli originali arriva in Godot con parti mobili |
| **G2** Fetta giocabile | un volo di 5 minuti con un aereo, un'isola, mare, cielo, un nemico, suono e una sequenza | gira su un iPhone vero e sul Mac; fps e memoria misurati; Davide la prova |
| **G3** Grafica | aerei, navi, isole, nuvole, effetti; via i mezzi fuori epoca | ogni modello ha licenza, livelli di dettaglio e foto; nessuno costruito in codice |
| **G4** Gioco e campagna | volo a tre profili, danni, 12 tipi di missione, campagna con fonti, progressione vera | la campagna si gioca dall'inizio alla fine |
| **G5** Tornil | accesso per app, salvataggi, classifiche protette, gioco senza rete | prove di errore, sessione scaduta e cambio account superate |
| **G6** Telefoni | iPhone, iPad, Android | build provate su dispositivi veri |
| **G7** Computer e Steam | Mac, Windows, controller, Steam | build provate, pagina Steam pronta |
| **G8** Collaudo | funzioni, grafica, prestazioni, stabilità | rapporto senza difetti gravi |
| **G9** Uscita | licenze, audio e modelli definitivi | versione candidata pronta |

**Priorità, nell'ordine:**
1. Aprire il progetto Godot 4.8 con build e prove automatiche.
2. Portare il volo e confrontarlo con il gioco web.
3. Portare un aereo dagli originali, con parti mobili, e il mare.
4. Misurare su iPhone il prima possibile: è la prova che decide tutto il resto.
5. Raccogliere in un posto solo gli originali 3D.

Sul Mac, prima di G2: Godot 4.8 con i pacchetti di esportazione e l'account Apple gratuito dentro Xcode.

## 9. Skill e strumenti, solo in questo progetto

Il 22/12 Davide ha chiesto di installare quelli elencati nella sezione 18 della direttiva. Ognuno è stato controllato per provenienza, licenza e sicurezza, da chi l'ha preparato e da un secondo revisore. Nessuno tocca i 9 agenti, CLAUDE.md o i controlli della build; niente installazioni globali. Provenienza e licenze in `CREDITS.md`, strumenti in `docs/strumenti-ia.md`.

| Strumento | Esito | Che cosa c'è |
|---|---|---|
| Skill per Godot (GodotPrompter, godot-claude-kit) | installate | 13 skill; provate su Godot 4.8 `godot-run`, `godot-headless-harness`, `godot-screenshot` |
| Claude Code Game Studios | installato in parte | 8 skill `ccgs-*`. Fuori i 49 agenti e gli agganci automatici, che si scontrano con i nostri |
| Everything Claude Code | installato in parte | 5 skill `ecc-*` utili qui, su 329. Fuori agenti, regole e agganci |
| Agent Skills | installato in parte | 8 skill di metodo su 26. Fuori quelle per il web e i doppioni |
| UI/UX Pro Max | installata | dati e ricerca per menu e HUD; vietata l'anteprima che carica caratteri da internet |
| Taste Skill | installata | versione compatta 2.6.0, per le pagine web |
| Archify | installato, ridotto | diagrammi; tolte le chiamate di rete e l'analisi del codice |
| RTK | installato, a mano | skill `rtk`; mai per prove e build |
| MCP Godot | configurato | provato nel cloud con Godot 4.8; sul Mac [DA VERIFICARE] |
| MCP Blender | configurato | server ufficiale di Blender Lab; solo sul Mac [DA VERIFICARE] |
| GitHub MCP | configurato, spento senza token | sola lettura; `gh` fa già lo stesso |
| Graphify | già collegato | connettore dell'account; il 22/12 è stato aggiunto anche questo repository, prima lettura avviata |
| Claude-Mem | **non installato** | non può stare in un solo progetto: programma sempre acceso, comando e cartella nel computer, aggiornamenti da solo, statistiche accese; doppione della memoria del progetto |

I server MCP funzionano nelle sessioni aperte sul Mac dentro il repository; le conversazioni del progetto nel cloud non leggono `.mcp.json`.

## 10. Che cosa non è verificato

- Fluidità su iPhone vero; misure del Mac con il caricatore.
- Servizi Tornil con il server vero, controller, ascolto dell'audio.
- Come si comporta oggi il sito dal vivo: dal cloud non è raggiungibile, si è visto solo dai registri di pubblicazione.
- Date e versioni di alcuni aerei e navi, 5 brani senza origine, licenza M71: segnate `[DA VERIFICARE]` negli inventari.
- EffekseerForGodot4 e Terrain3D sulla 4.8 e sui telefoni.
