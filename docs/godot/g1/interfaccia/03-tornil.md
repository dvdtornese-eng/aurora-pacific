# Aurora Pacific in Godot — servizi Tornil (accesso, salvataggi, piattaforme)

Bozza del 22 dicembre 2026. Nessun servizio è stato modificato: le modifiche al server (§7) sono solo proposte.
Qui c'è il contratto che il client usa; i dettagli interni del server stanno in un file riservato, fuori da questo repo.

**Verificato** = letto nel codice attuale (PHP del sito, sola lettura; gioco: `PAC` = `app-sorgenti/aurora-squadron/pacifico`)
oppure provato: Godot 4.8 headless contro una copia temporanea e locale del server (PHP 8.3, solo HTTP), e `carriera.js` con Node.
Non provati: sito vero, HTTPS, iPhone, Android, export web. Il resto è `[DA VERIFICARE]`.

## In breve

- Il salvataggio nell'account funziona già da Godot senza toccare il server (accesso, lettura, scrittura, conflitto: provati).
- Un'app nativa così com'è chiede la password quasi a ogni sessione di gioco: serve un gettone di dispositivo (modifica da approvare).
- Due rischi da chiudere prima di scrivere dati dal client nuovo: il client web **cancella i campi che non conosce** (§4);
  Apple può rifiutare una campagna a giocatore singolo che obbliga all'accesso (§3).

## 1. Che cosa esiste e che cosa il gioco usa

Classi: A riutilizzabile, B dopo miglioramenti, C da ricostruire, D da eliminare.

| Servizio | Sul server | Usato dal gioco | Manca per Godot | Cl. |
|---|---|---|---|---|
| Accesso nome utente + password | sì | indirettamente (pagina del sito, poi ritorno al gioco) | schermata nel gioco | B |
| Accesso Google / Microsoft (web) | sì, se acceso dal sito | indirettamente | ritorno verso un'app | B |
| Sign in with Apple | no | no | solo se l'app mostra Google/Microsoft (§3) | C |
| Sessione (cookie + gettone anti-falsificazione) | sì | sì | sessione lunga per app | B |
| Salvataggio carriera (`giochi.salvataggio`, `giochi.salva`) | sì | sì (`PAC/src/sincro.js`) | niente | A |
| Progressione, trofei, medaglie, statistiche del pilota | dentro il salvataggio | sì (`carriera.js`, `onori.js`) | porting delle regole in GDScript | A dati, C codice |
| Classifica (`giochi.punteggio`, `giochi.classifica`) | sì, generica: un numero per app e persona | **no**: la classifica sopravvivenza è solo nella carriera | invio; verifica (§5) | B |
| Trofei e XP del sito (diversi da quelli del gioco) | sì | **no** | facoltativo | B |
| Statistiche di visita / errori del sito | sì | nessuna chiamata dal gioco | facoltativo | B |
| Cancellazione account (`account.elimina`) | sì | no (si fa dal sito) | pulsante nel gioco | A |
| Replay preferiti | no | no: solo sul dispositivo (`preferiti.js:8`) | niente | A |

## 2. Contratto

Base `https://www.tornil.it` (con `www`). Corpi e risposte JSON; `ok:true|false`, e in errore `errore` (testo in italiano).

| Chiamata | Intestazioni | Corpo | Risposta buona |
|---|---|---|---|
| `GET /api/sessione.php` | cookie, se c'è | — | 200 `{autenticato, utente, csrf, social, password_dimenticata, messaggio}` |
| `POST /api/accesso.php` | cookie, `Content-Type: application/json` | `{utente, password, csrf}` | 200 `{utente, csrf}` **e cookie nuovo** |
| `POST /api/esci.php` | cookie, `Content-Type` | `{csrf}` | 200, cookie cancellato |
| `GET /api/gestione.php?azione=giochi.salvataggio&app=aurora-pacifico` | cookie | — | 200 `{dati: oggetto\|null, giro, aggiornato}` |
| `POST /api/gestione.php?azione=giochi.salva` | cookie, `Content-Type`, `X-CSRF-Token` | `{app, dati, giro}` | 200 `{salvato:true, giro}` |
| `GET …?azione=giochi.classifica&app=…` | cookie | — | 200 `{righe, mio}` |
| `POST …?azione=giochi.punteggio` | come `salva` | `{app, punti}` | 200 `{record, nuovo_record, righe, mio}` |
| `POST …?azione=account.elimina` | come `salva` | `{conferma: nome utente}` | 200 `{eliminato:true}` |

| Caso | Che cosa arriva | Che cosa fa il client |
|---|---|---|
| Conflitto di giro | **200** `{salvato:false, dati, giro, aggiornato}` | unisce e riprova (al massimo 4 volte, `sincro.js:94-111`) |
| Sessione assente o scaduta | 401 | stato `uscito`, carriera tenuta in locale |
| Gettone anti-falsificazione sbagliato | 419 | richiede `sessione.php`, riprova una volta (`sincro.js:81-86`); su `accesso.php` il 419 porta già il `csrf` nuovo |
| Accesso: credenziali errate / troppi tentativi | 401 / 429 | mostrare `errore`, non ritentare da solo |
| Salvataggio troppo grande | 413 | massimo **64 KiB** di JSON |
| App sconosciuta o non visibile alla persona | 404 | errore, niente tentativi a raffica |
| Sezione spenta per la persona / richiesta rifiutata | 403 | messaggio, niente tentativi a raffica |
| `giro` non intero, `dati` non oggetto | 400 | errore di programmazione |

- **Cookie di sessione**: `HttpOnly`, `Secure`, senza scadenza propria. Il server chiude la sessione dopo qualche ora o se cambia la password:
  il client deve sempre saper tornare «ospite» senza perdere la carriera locale. Tempi e nomi esatti: file riservato del progetto.
- **CSRF**: il `csrf` sta nel corpo per `accesso.php` ed `esci.php`, nell'intestazione `X-CSRF-Token` per `gestione.php`.
- **CORS**: il server non manda intestazioni CORS. L'app nativa non ne ha bisogno (non aggiunga `Origin` o `Referer`).
- **Peso**: carriera vuota 552 byte; con tutte le 100 missioni e tutti gli elenchi al massimo **31 013 byte** (provato con Node): circa metà del limite.

## 3. Che cosa cambia per un'app nativa

| Tema | Fatto | Conseguenza |
|---|---|---|
| Cookie | `HTTPRequest` non li tiene (provato: vanno letti da `Set-Cookie` e rimandati in `Cookie`) | piccolo contenitore di cookie in `Servizi`; sostituire il cookie dopo l'accesso |
| Numeri JSON | `JSON.parse_string` rende `float`; rimandando `giro: 1.0` il server risponde **400** (provato) | `int()` sul giro; riportare a intero i numeri interi prima di scrivere |
| Durata sessione | 2 h / 12 h | password quasi a ogni partita: inaccettabile su telefono |
| Export web, stessa origine | `fetch` senza `credentials` = `same-origin` ([sorgente 4.8](https://raw.githubusercontent.com/godotengine/godot/4.8-stable/platform/web/js/libs/library_godot_fetch.js)): il cookie lo gestisce il browser | niente contenitore di cookie; indirizzi completi presi da `window.location.origin` `[DA VERIFICARE]` |
| Export web, altra origine | niente CORS e cookie `Lax` | **non funziona**: pubblicare il gioco sotto lo stesso sito |
| Export web, regole di pagina del sito | niente script scritti nella pagina; la pagina HTML standard di Godot 4.8 li ha (verificato nel template) | pagina HTML propria con script in file; export **senza thread** (il sito non manda le intestazioni di isolamento) `[DA VERIFICARE]` in browser |

### Accesso: soluzioni a confronto

| Soluzione | Sicurezza | Lavoro sul server | Regole degli store |
|---|---|---|---|
| A. Nome utente e password nel gioco | la password passa dal gioco; chi ha solo Google deve prima crearsene una («Password dimenticata?», serve l'email sull'account) | nessuno | nessun accesso di terzi: la 4.8 non scatta; resta la sessione breve |
| **B. Browser di sistema dentro l'app + ritorno con schema proprio + codice monouso + PKCE** | è la pratica corrente per app native ([RFC 8252](https://datatracker.ietf.org/doc/html/rfc8252)): la password non tocca il gioco | pagina di consenso, scambio del codice, gettone | vedi sotto |
| C. Codice di abbinamento mostrato dal gioco e confermato sul sito ([RFC 8628](https://datatracker.ietf.org/doc/html/rfc8628)) | rischio di inganno a distanza; la RFC dice che **non** sostituisce il browser su telefoni capaci | avvio, attesa, conferma, gettone | utile su TV o console; Apple `[DA VERIFICARE]` |
| D. Pagina di accesso in una webview | **vietata** da [Google](https://developers.google.com/identity/protocols/oauth2/policies) e dalla RFC 8252 | — | scartata |

**Raccomandata: B.** Su iOS `ASWebAuthenticationSession`, su Android Chrome Custom Tab: non `OS.shell_open` (Apple scrive che mandare
al browser esterno per accedere non è appropriato: [eliminazione account, domande frequenti](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-account-deletion)).
Su computer ritorno su `127.0.0.1`; sul web non serve (stessa sessione del sito). La pagina di consenso per l'app mostra **solo nome utente e password**.
Finché il server non cambia: A, solo per le prove interne.

Plugin da provare (nessuno installato): [godot-oauth2](https://github.com/godot-mobile-plugins/godot-oauth2), licenza MIT, browser interno, PKCE e
deposito sicuro; le note di versione dichiarano Godot 4.7, **4.8 `[DA VERIFICARE]`**. In alternativa per iOS
[GodotApplePlugins](https://github.com/xibbon/GodotApplePlugins) (MIT), 4.8 `[DA VERIFICARE]`.

### Regole Apple e Google (consultate il 22/12/2026)

| Regola | Che cosa dice | Per noi |
|---|---|---|
| [App Store 4.8](https://developer.apple.com/app-store/review/guidelines/) (testo del 16/10/2026) | chi usa un accesso di terzi per l'account principale deve offrirne uno equivalente che si limiti a nome ed email, permetta di nascondere l'email e non tracci; esente chi usa **solo** il proprio sistema di account | solo account Tornil = esente. Con i pulsanti Google/Microsoft: aggiungere Sign in with Apple (se basti l'accesso Tornil `[DA VERIFICARE]`) |
| App Store 5.1.1(v) | senza funzioni importanti legate all'account, si deve poter usare l'app senza accesso; se si possono creare account, **eliminazione dall'app** | **rischio**: oggi «Campagna solo con account» (`sincro.js:1`). Proposta: nell'app campagna anche da ospite, salvata in locale e unita al primo accesso. Pulsante «Elimina account» |
| App Store, app con accesso | ai revisori serve un account di prova o una modalità dimostrativa | oggi ci si iscrive su invito: serve un account di prova |
| App Store 3.1.1 | sbloccare contenuti = solo acquisto in app | oggi niente acquisti; gli aerei `premium` futuri (`carriera.js`, `statoAereo`) passano da StoreKit |
| [Google Play, dati utente](https://support.google.com/googleplay/android-developer/answer/13327111) | se si creano account (anche rimandando al web): eliminazione **nell'app e da un indirizzo web** | pulsante nel gioco + pagina web che spiega come fare |
| [Google Play, pagamenti](https://support.google.com/googleplay/android-developer/answer/18977446) | contenuti digitali = Play Billing, salvo eccezioni | come Apple |

## 4. La carriera salvata (versione `v: 1`, `carriera.js:205-222`)

| Campo | Contenuto | Unione (`unisci`, riga 557) |
|---|---|---|
| `v`, `agg`, `dal` | versione; ms dell'ultima scelta; primo giorno | `v` fissa a 1; `agg` massimo; `dal` minimo |
| `pilota{nome≤20, nominativo≤12}`, `aereo`, `rotta` | profilo | di chi ha `agg` più alto (`rotta` vuota: l'altra) |
| `punti voli vittorie migliore secondi bombardieri terra navi portaerei appontaggi atterraggi abbattuto schianti` | contatori interi | massimo (non somma) |
| `lato`, `missioni{id:{stelle[3], volte, riuscite, tempo, sfide[2]}}` | carriera del lato dell'aereo scelto | stelle e sfide: O; conti: massimo; tempo: minimo non zero |
| `altro{missioni, fronte}` | l'altro lato (USA/Giappone) | ogni lato col suo omonimo |
| `fronte{pen[]}` | pressione sulle isole | di chi ha più voli |
| `trofei`, `medaglie` `{id: data}` | — | unione, data più vecchia; poi ricontrollati |
| `diario[≤60]` | una riga per volo | unione senza doppioni, ordinata |
| `squadra[≤24]`, `reclute` | compagni | per `id`: più voli, poi più abbattimenti, poi stato peggiore |
| `sopravvivenza{partite, record, onda, top[≤10], giorno}` | classifica locale | classifiche insieme, conti massimi, giorno più recente |

`pulisci()` (riga 299) ricostruisce la carriera **da zero**: solo le voci note, numeri interi tra 0 e un tetto, testi senza
caratteri di controllo né `<>`, date `AAAA-MM-GG`, solo missioni/trofei/medaglie esistenti; stelle azzerate se la prima manca.

### I compagni di squadriglia (`servizi/compagni.gd`)

La carriera del gioco web aveva già `squadra` e `reclute` (`squadriglia.js`): il gioco nuovo usa gli stessi campi, gli stessi nomi e lo
stesso ordine di arrivo, quindi la squadriglia è una sola nei due giochi. Differenze volute:

- volano al massimo tre compagni, quelli con lo stesso aereo del giocatore; chi comanda la formazione è un personaggio, non un compagno;
- la sorte la decide il volo (`resoconto()["compagni"]`): paracadute aperto = ferito, salta due voli vinti; chiuso = caduto, resta in memoria;
- contano solo le missioni vinte: una persa si rigioca con gli stessi uomini;
- i giapponesi sono un'altra squadriglia, in `godot.giappone` (`squadra`, `reclute`), unita con le stesse regole.

Si vedono nel briefing (obiettivi), nel rapporto finale e nel libretto del pilota. Prove: `prova_compagni`, `prova_menu`, `prova_menu_schermate`.

### Ritrovare la carriera, e convivenza delle due versioni

Un giocatore di oggi la ritrova entrando con lo stesso account (stesso `app=aurora-pacifico`). La carriera dell'ospite sta solo in memoria.
Replay e preferiti restano sul vecchio dispositivo. L'export web, essendo sulla stessa origine, può leggere le chiavi `aurora-pacifico:*` di `localStorage` `[DA VERIFICARE]`.

**Rischio provato con Node:** un campo sconosciuto sparisce dopo `unisci`, una missione sconosciuta dopo `pulisci`, `v:2` torna 1.
Il client web poi riscrive l'account (`sincro.js:94-111`): **ciò che Godot aggiunge viene cancellato**.

**Scelto (22/12/2026, codice in `godot/servizi/`).** La campagna Godot è nuova (`opN-mN`, da zero); punti, grado, medaglie e statistiche restano.

1. Un solo documento sul sito (`app=aurora-pacifico`): i campi `v:1` come li scrive il web, più il blocco `godot` `{f:1, missioni, aerei, aereo, grado, vittorie, agg}`.
2. Il web scarta il blocco; per ciò che il web non conosce **comanda la copia sul dispositivo**: alla sincronizzazione dopo, Godot lo unisce e lo rimette.
3. I campi del web si uniscono con le regole di `unisci` (parità provata su 48 coppie generate dal codice web). Nel blocco: stelle in O,
   volte e riuscite al massimo, tempo minimo; il grado non scende mai.
4. I campi sconosciuti di primo livello si conservano. Se `v>1` o `godot.f>1`, Godot non riscrive l'account e chiede di aggiornare il gioco.
5. File locale: formato numerato, scrittura a parte e poi cambio di nome, riserva con l'ultima versione buona.

**Limite che resta:** se l'unico dispositivo Godot si perde o si disinstalla dopo che il web ha riscritto l'account e prima di una nuova
sincronizzazione, la campagna nuova nell'account è persa (punti e medaglie no).
**Per toglierlo (NON fatto):** `carriera.js` conserva la chiave `godot` in `pulisci` e `unisci` (poche righe, ma il gioco web è congelato),
oppure il server accetta una seconda app `aurora-pacifico-godot` solo per la campagna nuova.

## 5. Il client in Godot

**`Servizi`** (autoload): una coda di richieste, una alla volta; cookie; `csrf`; scadenza 10 s; `max_redirects = 0`; TLS verificato;
indirizzo base unico. Espone `sessione()`, `accedi()`, `esci()`, `leggi_salvataggio()`, `scrivi_salvataggio(dati, giro)`, `elimina_account()`,
e gli esiti come `enum`, non come codici HTTP sparsi.

**`Salvataggio`** (autoload): copia di lavoro in `user://carriera.json` (scrittura su file temporaneo poi rinomina), `pulisci`, `unisci`,
e stato della sincronizzazione persistente (`conto`, `giro`, impronta dell'ultima copia allineata). Segnale `stato_cambiato(stato, carriera_cambiata)`.

| Stato | Quando | Uscite |
|---|---|---|
| `controllo` | avvio | `account`, `ospite`, `errore` |
| `ospite` | nessun accesso | accesso fatto → `controllo` |
| `account` | allineata | modifica → `attesa` |
| `attesa` | da mandare (parte dopo 2 s) | `account`, `errore`, `uscito` |
| `errore` | rete o server | riprova al ritorno in primo piano o dopo 30 s (con attesa crescente) |
| `uscito` | 401 dopo un accesso | nuovo accesso → `controllo` |

- **Coda offline**: non serve un registro di operazioni. La carriera è uno stato intero: basta «da mandare» salvato su disco, poi leggi → unisci → scrivi.
- **Cambio di account** sullo stesso telefono: come `sincro.js:136-139`, si prende quella del nuovo account, senza unire. Dopo «Elimina account» si cancella la copia locale.
- **Uscita dall'app**: non c'è il `keepalive` del browser. Prima si salva su disco, poi si tenta l'invio su `NOTIFICATION_APPLICATION_PAUSED`; al rientro si riallinea.
- **Rinnovo**: oggi non esiste; al 401 si richiede l'accesso senza fermare il gioco. Con il gettone (§7) il rinnovo è automatico.
- **Conservare il gettone**: fase A, cookie solo in memoria (nessun plugin). Con il gettone lungo: Portachiavi iOS (solo questo dispositivo) e Keystore Android,
  tramite plugin: quello di godot-oauth2 (sopra) o [GodotSecureStorage](https://github.com/MarcellGu/GodotSecureStorage) (Apache-2.0, dichiara 4.7.1,
  progetto di luglio 2026: poco maturo; 4.8 `[DA VERIFICARE]`). Un file cifrato con una chiave dentro il gioco **non** basta.
- **Mai nel client**: password salvata, segreti Google/Microsoft/email, chiavi di amministrazione, chiavi «anti-trucco» (si estraggono), dati di altri.

### Classifiche non falsificabili

- Oggi il gioco registra seme e comandi (`registro.js`) ma **non li manda**: il server non rigioca nulla. La verifica è un'intenzione (`sim/numeri.js:1-6`).
- Finché non c'è, una classifica in rete del Pacifico va presentata come amichevole, non come certificata.
- **Fatta e spenta** (22/12): `SchermoClassifica`, dal libretto del pilota. Un numero per account, i punti di carriera, con le chiamate che il sito
  ha già (`giochi.punteggio`, `giochi.classifica`): nessuna modifica al sito. Si entra in classifica solo aprendola la prima volta. Provata col sito
  finto delle prove e con una copia locale del server vero. Si accende con `Archivio.con_classifica`, dopo il sì di Davide.
- Per verificare serve rigiocare la simulazione: sull'hosting c'è solo PHP, quindi o un porting in PHP (costo alto, doppia manutenzione)
  o un controllore separato che gira altrove (es. Godot headless in un lavoro pianificato) `[DA PROGETTARE]`.
- Determinismo in Godot (col thread volo): `float` di GDScript a 64 bit; **niente `Vector3`/`Basis` dentro la simulazione** (32 bit nelle build standard);
  `sin/cos/atan2/exp/pow` da un porting di `numeri.js`, non dalle librerie di sistema; `Math.imul` e `>>>` rifatti con maschere a 32 bit;
  `Math.round` di JS e `round` di Godot differiscono sui mezzi negativi. Uguaglianza bit per bit tra iPhone, Android e PC: `[DA VERIFICARE]` con un'impronta.
- Già oggi `sim/mondo.js` usa `Math.sin/cos/atan2/hypot` (righe 120-185: vento, temporali, rotta della nave), contro la regola di `numeri.js`: da segnalare al thread volo.
- I replay JavaScript non vanno considerati validi in Godot: nuova numerazione delle regole.

## 6. Game Center, Google Play Giochi, Steam Cloud

| Servizio | Darebbe | Contro | Verdetto |
|---|---|---|---|
| Tornil | stessa carriera su web, iPhone, Android, PC | sessione da allungare | **unica fonte del salvataggio** |
| Game Center ([plugin MIT](https://github.com/xibbon/GodotApplePlugins)) | obiettivi, classifiche, salvataggi Apple | solo Apple; due salvataggi da riconciliare | non ora; semmai solo obiettivi |
| Play Giochi ([plugin MIT](https://github.com/godot-sdk-integrations/godot-play-game-services)) | idem su Android | solo Android; configurazione in Console | non ora |
| Steam Cloud (Auto-Cloud senza codice, o GodotSteam) | copia di `user://` | sovrascrive file, non unisce: può riportare indietro la carriera | solo se si va su Steam, e senza includere lo stato di sincronizzazione |

Le loro classifiche non sono di per sé non falsificabili: il punteggio lo manda il client. Versioni per 4.8 `[DA VERIFICARE]`.

## 7. Modifiche da proporre sul server (NON fatte), in ordine

| # | Modifica | Motivo | Rischio |
|---|---|---|---|
| 1 | Gettone di dispositivo: lungo, rinnovato a ogni uso, valido **solo per le azioni del gioco**, revocabile dalle Impostazioni, annullato al cambio password | senza, l'app nativa chiede la password di continuo | nuova porta d'ingresso: va progettata e provata con cura; database da migrare |
| 2 | Pagina di consenso per app + scambio codice monouso con PKCE (ritorno: schema proprio, `127.0.0.1`) | soluzione B | ritorno intercettato se manca PKCE; indirizzi di ritorno da elenco fisso |
| 3 | Sign in with Apple (con revoca all'eliminazione) | solo se l'app mostra Google/Microsoft | costo e account sviluppatore Apple; email nascosta da gestire |
| 4 | Pagina web pubblica su come eliminare l'account | richiesta da Google Play | minimo |
| 5 | Classifica del Pacifico con registrazione e verifica | classifica credibile | carico sull'hosting, versioni delle regole |
| 6 | Voce per uno slug nuovo | solo se formato incompatibile | carriere divise |
| 7 | Verifica delle ricevute degli store | solo con acquisti | denaro: progetto a parte |

Non proposto: aprire CORS (l'export web sta sullo stesso sito).

## 8. Pacchetti di lavoro

| # | Pacchetto | Accettazione | Prova automatica |
|---|---|---|---|
| T1 | `Servizi`: HTTP, cookie, csrf, errori | accesso, lettura, scrittura, conflitto, 401, 419, 413, 404 gestiti | `--headless` contro copia locale del server con account finto |
| T2 | `pulisci`/`unisci` in GDScript + campi sconosciuti | stesso risultato di JS; idempotente; niente perso | casi campione generati da `carriera.js` con Node, confrontati campo per campo |
| T3 | `Salvataggio` e stati | taglio di rete a metà, riavvio, due dispositivi: nessun progresso perso | server finto che risponde 500, 401, conflitto, non risponde |
| T4 | Client web conserva i campi sconosciuti | campo e missione inventati sopravvivono a un giro | nuovo caso in `prova-regressioni` |
| T5 | Export web sotto lo stesso sito | parte con le regole del sito e usa la sessione esistente | copia locale del server + Playwright: zero errori in console |
| T6 | Schermata accesso (A), uscita, eliminazione account, ospite | tutto fattibile a tocco su iPhone | prova headless dei comandi; poi mano su iPhone |
| T7 | Browser interno, deposito sicuro (dopo #1 e #2) | riaprendo il giorno dopo si è ancora dentro; revoca dal sito efficace | protocollo con server finto; portachiavi solo su dispositivo vero |
| T8 | Impronta della simulazione tra piattaforme (col thread volo) | stessa impronta su Linux, web, iPhone, Android | replay campione rigiocato; sui telefoni a mano |

Ordine: T1 → T2 → T4 → T3 → T6 → T5; T7 solo dopo il sì alle modifiche; T8 prima di promettere classifiche.

## Decisioni per Davide

1. Sì o no alle modifiche 1 e 2 (senza, niente app comoda).
2. Nell'app la campagna si gioca anche senza account? (consigliato sì, per la regola Apple 5.1.1(v)).
3. Nell'app solo account Tornil (consigliato) o anche Google/Microsoft, e quindi Apple?
4. Classifica in rete: amichevole presto, o certificata dopo?
