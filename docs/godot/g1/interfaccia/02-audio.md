# 02. Audio: cosa si può portare e come rifare il motore in Godot 4.8

Bozza tecnica del 22/12/2026. Il gioco non è stato modificato. Dettaglio file per file: `licenze-audio.csv` (100 righe: 54 mp3, 44 ritagli dei fogli, 2 video del repo).
`PAC` = `app-sorgenti/aurora-squadron/pacifico`. Non è una consulenza legale.

Riferimento: Direttiva 2.0 di Davide, §12 (audio). Repository pubblico per scelta di Davide (22/12): qui dentro solo suoni ripubblicabili (CC0, CC BY, Apache/OFL), mai Pixabay o Sonniss.

## 0. In breve

- **Nel gioco venduto**: 24 file verdi (Freesound CC0), 24 gialli, 6 rossi (i cinque brani di volo del 25/11 e il taglio del trailer: manca la pagina Pixabay).
- **Nel repository pubblico**: i 16 brani Pixabay interi (più il taglio) sono scaricabili da chiunque. La licenza lo vieta (§5, «Standalone»). Da risolvere subito, anche senza Godot.
- **Qualità**: nessun file è riusabile «così com'è» (classe A: zero). Si riparte dagli originali.
- **Motori**: due soli timbri per tutti gli aerei. È il buco più grande.

## 1. Inventario

Misure con `ffprobe`, `ffmpeg ebur128 peak=true` e spettro (numpy) su tutti i file, 22/12. LUFS integrato; picco vero in dBTP.

| Gruppo | File | Durata | Formato | LUFS | Picco | Peso | Dove suona | Classe |
|---|---|---|---|---|---|---|---|---|
| Registrazioni CC0 (`apertura/suoni`) | 24 | 1,2-11 s | mono 32 kHz 56k | −20,2…−14,0 | −8,2…−0,8 | 981 KB con le voci | trailer; 9 anche in volo; menu | B (2 in C: `passaggio3`, `tossisce`) |
| Voci `voce1-4` | 4 | 1,4-3,8 s | mono 32 kHz 48k | −17,7…−14,4 | ≥ −1,4 | (sopra) | trailer | B |
| Fogli `armi colpi motori passaggi radio ambienti` | 6 | 9,7-24 s | mono 32 kHz 80k | −22,4…−17,2 | −5,2…−0,5 | 1,08 MB | volo | D (il formato a foglio non serve) |
| Ritagli nei fogli | 44 | 0,05-8 s | idem | −35…−16 | −10,5…−1,1 | — | volo | B; motori C; elica lontana D |
| Musica di volo nuova | 11 | 44-159 s | stereo 44,1 96k | −15,5…−15,3 | ≤ −0,4 | | volo | B |
| Musica di volo del 25/11 | 5 | 125-513 s | stereo 44,1 96k | −15,6…−9,5 | fino a +0,9 | | volo | B; `muzaproduction`, `electroanimals` C |
| MacLeod | 3 | 143-199 s | stereo 44,1 96k | −17,4 | ≤ −0,4 | 6,7 MB | menu, fine volo | B |
| `apertura-epic-3` | 1 | 38 s | stereo 44,1 96k | −16,2 | −0,5 | 0,46 MB | trailer | D (si rimonta col video) |

Totale: 54 mp3, 37,9 MB (di cui musica 35,8 MB, 20 file, 49 minuti). Classi: A nessuno, B riusabile rifacendo il file, C da ricostruire, D da eliminare.

### Bastano gli mp3 mono 32 kHz a 56-80 kbps? No.

- A 32 kHz non esiste nulla sopra 16 kHz. Il 99% dell'energia sta molto più in basso: `boato` 777 Hz, foglio `colpi` 1,2 kHz, motori 1,6-2,7 kHz. Per boati e motori il limite conta poco; per spari, schegge, acqua e voci sì.
- `passaggio3` non ha quasi nulla sopra 4,9 kHz e `tossisce` sopra 4,1 kHz (soglia 60 dB sotto il massimo): suonano «chiusi». Lo stesso `electroanimals-air` (6,5 kHz).
- Sono copie di copie: mp3 di Pixabay o anteprima mp3 di Freesound → taglio → di nuovo mp3 a 56-80k. In Godot un'altra conversione peggiorerebbe.
- Anelli motore di 3,5-3,7 s (quadrimotore 7,5): la ripetizione si riconosce in un volo di minuti.
- `muzaproduction`: 16.561 campioni a fondo scala, −9,5 LUFS. `senormusica81`: 4.743, picco +0,5. Vanno riscaricati o rimasterizzati.
- Pre-eco e «acquosità» all'ascolto: **[DA VERIFICARE all'ascolto]**, i file non sono stati ascoltati.

**Regola per Godot**: rifare i tagli dagli originali; effetti brevi in **WAV 48 kHz 16 bit** (import QOA se il peso conta), musica e anelli lunghi in **OGG Vorbis**. Mai ricodificare gli mp3 attuali.
(Godot, «Importing audio samples», ramo 4.8, letto 22/12: WAV per effetti brevi e ripetuti, OGG per musica e file lunghi, MP3 costa meno CPU di OGG.)

## 2. Licenze (testi letti il 22/12/2026)

| Fonte | Gioco venduto | Credito | Ridistribuire il file da solo | Note |
|---|---|---|---|---|
| Pixabay Content License ([terms](https://pixabay.com/service/terms/), agg. 20/10/2026, §5) | sì («commercial or non-commercial purposes», perpetua) | no (§6) | **vietato** («Standalone basis»). Restano «Standalone» anche filtri e ritagli («cropping … remains Standalone use») | nessuna garanzia sui diritti; l'utente indennizza Pixabay (§12) |
| Freesound CC0 | sì | no | sì | licenza CC0 controllata oggi su tutte le 21 pagine (i 24 file) |
| [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/legalcode.en) (MacLeod) | sì | **sì**: autore, titolo, licenza, link, modifiche (§3(a)) | sì, col credito | §2(a)(5)(B): vietate misure tecniche che limitino chi riceve → protezione di App Store/Steam **[DA VERIFICARE con un legale]**; alternativa: [licenza Standard](https://incompetech.com/music/royalty-free/licenses/) (prezzo non controllato) |
| [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) | sì (pesi Apache 2.0) | non richiesto per l'audio prodotto | sì | dati di addestramento dichiarati permissivi, con audio sintetico di servizi chiusi: piccolo rischio |
| Holst, «Thaxted» | composizione di pubblico dominio per date (Holst †1934; [testo ufficiale non letto]) | — | — | la **registrazione** è di MacLeod, CC BY ([FAQ](https://incompetech.com/music/royalty-free/faq.html)) |

- **Repo pubblico**: brani interi = distribuzione «Standalone» (rosso sul repo, colonna `repo_pubblico`). Ritagli in fogli: rischio (§5). Togliere i file dall'ultimo commit **non** li toglie dalla storia git. Scelte: audio in un deposito privato, scaricato dalle Actions; e decidere se riscrivere la storia (decide Davide).
- **Content ID**: 9 brani nuovi su 11 sono registrati (non `dennish18`, `rinesh`); dei 5 vecchi non si sa. Chi fa un video o una diretta può ricevere reclami. MacLeod pre-registra i suoi: il reclamo si contesta col credito ([pagina](https://incompetech.com/music/royalty-free/youtube-contentid.html)). Per un gioco da trasmettere: interruttore «Musica sicura per le dirette» o solo musica senza Content ID.
- **IA**: Pixabay segna «AI generated» **tre** file, non due: `paulyudin-war`, `the-mountain-war` e l'effetto PWLPL dell'elica lontana (controllato oggi sulle pagine).
- **Steam** ([Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey), sezione Generative AI): va dichiarato il contenuto fatto con IA che esce col gioco, **suoni compresi**: voci Kokoro, i 3 file sopra, eventuali brani ACE-Step. Sono contenuti «pre-generati»: si promette che non violano diritti.
- **Apple** ([5.2](https://developer.apple.com/app-store/review/guidelines/)): solo contenuti propri o con licenza, e la prova va data se richiesta (5.2.2). **Google Play**: regole sull'IA non controllate **[DA VERIFICARE]**.
- **Prova di licenza**: per ogni file serve pagina, autore, data e copia della licenza. Per Pixabay c'è il «license certificate» nella pagina di download **[DA VERIFICARE]**. I «freesound_community» sono ripubblicazioni: conviene risalire alla pagina Freesound.
- `docs/media/*.mp4` (40 e 25 s, AAC): contengono audio di gioco, non ascoltato.

## 3. Suoni fatti in codice (WebAudio) e come si portano

«WAV» = pre-registrare una volta con pagine `OfflineAudioContext` sul modello di `strumenti/prova-audio.mjs` (opzione `--wav`; non eseguito in questo giro), poi importare. Si registrano 4-8 varianti dove c'è il caso.

| Cosa | Dove (`PAC/src/`) | Come si porta |
|---|---|---|
| Motore di riserva (seghe, quadre, formazione, LFO) | `suoni.js:51,63,83,93,184` | **buttare**: campioni veri (G7: niente suoni sintetici economici) |
| Colpo mitragliatrici, 4 varianti | `colpo-arma.js:39`, `suoni.js:140` | WAV, poi confronto a orecchio con registrazioni |
| Schianto, contraerea, cannone, flak, razzi, sgancio (riserva) | `suoni.js:196-227` | buttare: c'è la banca registrata |
| Boato, scoppio, raffica, crepitio, metallo, passaggio | `suoni.js:299-357` | buttare o WAV solo se manca il campione |
| Vento, pioggia, tuono, rombo d'ambiente | `suoni.js:229,243,290` | anelli registrati (CC0); volume e tono via codice |
| Telescrivente del briefing | `suoni.js:158` | WAV (clic e campanello separati, ritmo in GDScript) |
| Marcia di riserva | `musica.js:44-144` | non serve: in Godot i file sono nel pacchetto |
| Fanfara di vittoria e lamento (sempre usati) | `finale.js:10-44`, `colonna.js:63` | WAV/OGG stereo, o rifare con campioni orchestrali |
| Stridio gomme, rotolio, giunzioni, freni | `audio/terra.js:72,104` | stridio: WAV; rotolio e freni: anelli, `volume_db`/`pitch_scale` sulla velocità |
| Cavo d'arresto, vapore, fischio di ponte | `audio/ponte.js:33,39,45` | WAV |
| Tonfo, schiocco, detriti, schegge, eco 2,2 s, saturazione | `audio/peso.js:27,111,125,132,144,157` | WAV con coda già dentro; l'eco diventa `AudioEffectReverb` su un bus; saturazione già nel WAV |
| Filtro radio d'epoca (450-2800 Hz, fruscio, squelch; nemico distorto) | `audio/gioco.js:266-300` | effetti sul bus Radio + 3 WAV di squelch |
| Mare sulla scogliera, portaerei | `audio/gioco.js:209,222` | anello registrato |
| «Galoppo» al minimo, buchi, motore malconcio | `audio/gioco.js:210-216,754-757` | `volume_db` modulato in `_process` |
| Fischio dai fori, abitacolo, picchiata | `audio/gioco.js:207-208` | campioni già esistenti + filtro di bus |
| Colpo di sub 62→31 Hz del trailer | `apertura/fonica.js:241` | WAV (su iPhone si sente solo con un'armonica sopra) |

`AudioStreamGenerator` c'è ma **non** lo consiglio: il GDScript riempie il buffer a mano, costa CPU sul telefono e nel web «Sample» non funziona.

Radio parlata: oggi in volo è solo testo (`radio.js`, `radio-giap.js`). Il 16/12 c'era una voce del browser (commit `23ef2b7`, `speechSynthesis`, senza filtro possibile), poi tolta: in Godot si fa con file registrati.
Dei 21 commit della voce AU di `REINTRODUZIONE.md` (riga 426: armi 20/5", temporale, strati musicali, ambienti dei teatri, motori «firma»): **non** riportarli alla cieca. I motori sintetici furono spenti (`271da39`, toni fissi +18 dB). Si recuperano le idee, non il codice, e si ascoltano prima.

## 4. Progetto Godot 4.8

Classi verificate con `ClassDB` su `/opt/godot/godot` 4.8.stable (22/12): esistono tutte quelle citate. Il comportamento a orecchio e su iPhone è da provare.

### Bus

| Bus | Va in | Effetti |
|---|---|---|
| `Master` | — | `AudioEffectHardLimiter` (`ceiling_db` −1) |
| `Musica` | Master | `AudioEffectCompressor` con `sidechain = "Radio"`; `AudioEffectLowPassFilter` (intensità bassa) |
| `Effetti` | Master | `AudioEffectCompressor` (partenza da `gioco.js:107`: −16 dB, 2,5:1, 200 ms) |
| `Armi`, `Motore` | Effetti | — |
| `Esplosioni` | Effetti | `AudioEffectReverb` leggero |
| `Mondo` (tutto ciò che è fuori) | Effetti | `LowPassFilter` 3,2 kHz solo dall'abitacolo |
| `Radio` | Master | `HighPass` 450, `LowPass` 2800, `AudioEffectDistortion` (bus `RadioNemica` più sporco) |
| `Ambiente`, `Interfaccia` | Master | — |

- Cursori per l'utente: generale, musica, effetti, voci. `linear_to_db()` sul bus.
- Il limite di attacco del compressore è 2 ms (`attack_us` 20-2000): il JS usa 6 ms, quindi non si copia 1:1; si tara misurando.
- Il sidechain è **un solo** bus: per abbassare la musica su radio *e* esplosioni, il secondo caso si fa via codice (`volume_db` con Tween, come `gioco.js:409-418`).

### Suoni nello spazio

- `AudioStreamPlayer3D`: `attenuation_model` inverso, `unit_size` = distanza di riferimento, `max_distance`, `attenuation_filter_cutoff_hz` e `_db` per l'aria (oggi 650+15000·e^(−d/700) Hz).
- `doppler_tracking` va acceso **sul player e sulla camera/listener**. Limite JS 0,7-1,45: il Doppler di Godot non si limita per singolo suono → se stona, calcolarlo a mano in `pitch_scale`.
- Ritardo del suono d/343 (massimo 1,3 s, `gioco.js:44-45`): Godot non lo fa, serve un `Timer`/coda in codice.
- `max_polyphony` vale per **un nodo**, non per il gioco. Serve un gestore con il tetto di oggi (`gioco.js:91`): armi 12, nemici 14, scoppi 12, colpi 6, passaggi 2, radio 2, ambiente 4 (52). Priorità: radio > propri colpi e danni > motore proprio > esplosioni vicine > nemici > ambiente; si ruba la voce meno udibile.
- Proposta telefono: tetto 32 voci, niente riverbero, passaggi 1 **[DA VERIFICARE sul dispositivo]**.

### Motori, armi, musica

- **Motori**: `AudioStreamSynchronized` (fino a 32 flussi) con 3 regimi (minimo, crociera, pieno) + dentro/fuori; volumi incrociati sui giri e `pitch_scale` 0,9-1,1. Inerzia: salgono ~1 s, scendono ~1,5 s (`gioco.js:740`). Un profilo (`Resource`) per aereo.
- **Raffiche**: un `AudioStreamPlayer(3D)` con `AudioStreamPolyphonic`; `play_stream()` di un `AudioStreamRandomizer` («evita ripetizioni», ±0,5 semitoni) a ogni colpo, coda al rilascio. La precisione a 72-80 ms dipende dal fotogramma: misurarla; se balla, anello di raffica registrato + coda.
- **Musica**: `AudioStreamInteractive` (fino a 63 clip) con stati menu, pattuglia, contatto, battaglia, boss, fine; passaggi a `TRANSITION_FROM_TIME_NEXT_BAR` con dissolvenza. Richiede `bpm`, `beat_count`, `bar_beats` nell'import: i brani attuali non li dichiarano. Strati (`Synchronized`) solo con brani che hanno le tracce separate: oggi nessuno.
- **Radio**: coda con priorità (come `radio.js`), squelch → voce → squelch sul bus Radio; sempre con sottotitolo.

### Web (se si farà l'export)

Documentazione ramo 4.8, `exporting_for_web.rst` righe 110-124, letta 22/12. Il modo predefinito sul web è **Sample** (`audio/general/default_playback_type.web = 1`): niente effetti sui bus, niente riverbero né Doppler, niente audio generato, il suono posizionale può non andare. Forzare **Stream** ridà le funzioni ma con più latenza e scatti, specie senza thread.
Con Sample: filtro radio e abitacolo vanno **cotti nei file**. `Synchronized` e `Interactive` nel web Sample: **[DA VERIFICARE con un export]**.

### iPhone e iPad

- `audio/general/ios/session_category`: predefinito **0 = Ambient** → l'interruttore silenzioso zittisce il gioco. Il JS usa `playback` (`suoni.js:31-32`): mettere **3 = Playback** per restare uguali; `ios/mix_with_others = false`. Si sceglie all'avvio, non si cambia in corsa (proposta `godot-proposals#13458`).
- Chiamate: nel sorgente 4.8-stable (`drivers/apple_embedded/…app_delegate_service…mm`) l'interruzione ferma e riavvia il driver. Il gioco deve comunque andare in pausa su `NOTIFICATION_APPLICATION_PAUSED`/`FOCUS_OUT`.
- Cuffie staccate: in quei file non ho trovato l'osservatore del cambio di uscita → l'audio può passare all'altoparlante senza pausa. **[DA VERIFICARE sul telefono]**; se serve, piccolo plugin.
- Errore noto `godot#120842` (crash al ritorno in primo piano con driver finto), correzione `#124173`: presenza in 4.8 **[DA VERIFICARE]**.
- Bluetooth: latenza alta; non legare il gioco al suono al millisecondo.

## 5. Buchi rispetto alla direttiva (§12) e piano

| La direttiva chiede | Oggi | Serve |
|---|---|---|
| Motori | 2 timbri (`gioco.js:89`): Zero, F4F/F4U, B-25 suonano uguali | almeno 5 famiglie: Merlin/V-1710, R-2800, radiale giapponese (Zero), quadrimotore, silurante/picchiatore; 3 regimi, dentro e fuori |
| Armi ed esplosioni | .50 buone; cannoni 20 mm e navali scarsi | .50, 20 mm, mitragliere giapponesi, 25 mm, 5"; scoppi vicino/lontano; acqua, terra, nave |
| Comunicazioni | solo testo; 4 battute nel trailer | voci per eventi, 2 lati, IT/EN/JA; briefing parlato |
| Ambiente | mare, vento, fuoco, jeep | teatri (isola, portaerei, tempesta, notte), pioggia e tuono registrati |
| Musica | 16 brani slegati | 1 tema, stati e passaggi a battuta, strati per boss |
| Interfaccia | nessun suono di menu | 8-10 suoni anni '40 (tasto, leva, timbro, carta) |
| Cinematiche | solo il trailer | suoni per decollo, appontaggio, abbattimento, vittoria |
| «Niente sintetici» | telescrivente, fanfare, ponte, stridio | sostituire man mano (tab. §3) |

### Dove prendere i suoni (prezzi letti il 22/12, IVA esclusa; nessun acquisto)

| Fonte | Prezzo | Nota di licenza |
|---|---|---|
| Freesound CC0 (originali WAV) | 0, account gratuito | CC0 per singolo file: controllare ogni volta |
| [Sonniss GDC bundle](https://sonniss.com/gdc-bundle-license/) (v2.0, 27/8/2026) | 0 | commerciale sì, senza credito; **vietato** ridistribuire gli effetti, anche modificati → mai nel repo pubblico; vietato addestrare IA |
| [BOOM P-51 Mustang](https://www.boomlibrary.com/sound-effects/p51-mustang) | 69 $ (34 WAV 192 kHz) | la pagina scrive «/ year» e le aziende con più persone hanno l'abbonamento: leggere l'EULA prima |
| [BOOM WWII Firearms](https://www.boomlibrary.com/sound-effects/world-war-ii-firearms) | da 139 $ | no rivendita come audio |
| Pole Position su Sonniss: [P-51D](https://sonniss.com/sound-effects/north-american-p-51d-mustang) 299 $; Zero A6M5 449 $; Bearcat 449 $; Lancaster 649 $ ([elenco](https://sonniss.com/sound-effects-tag/world-war-ii)) | 299-649 $ | [licenza](https://sonniss.com/license/): giochi sì, file non cedibili |
| Firearm Foley WW2 (tag `ww2`) | 199 $ | idem |
| [asoundeffect WW2 Aircraft](https://www.asoundeffect.com/sound-library/ww2-aircraft) | 160 $ (listino 200, offerta al 7/1/2027) | EULA del sito |

Spesa indicativa: **0 $** (CC0 + GDC: copertura motori d'epoca incerta); **circa 750 $** (P-51D 299 + Zero 449) per i due motori simbolo; circa 1.400 $ aggiungendo Bearcat e armi.

### ACE-Step 1.5 (musica generata in locale)

- Codice **MIT** ([README](https://github.com/ace-step/ACE-Step-1.5)), pesi **MIT** ([scheda](https://huggingface.co/ACE-Step/Ace-Step1.5)); la scheda consente l'uso commerciale della musica prodotta.
- Addestramento (dichiarato dagli autori, **non** verificabile da noi): musica con licenza, senza royalty o di pubblico dominio, e audio sintetizzato da MIDI. Il README chiede di controllare l'originalità e dire che è IA.
- Requisiti: meno di 4 GB di VRAM per il modello 2B turbo; XL (4B) almeno 12 GB (20 consigliati); Python 3.11-3.12. Su **Mac Apple Silicon sì** (MLX/MPS, script `start_gradio_ui_macos.sh`); velocità sul Mac di Davide **[DA VERIFICARE]**. Brani 10 s-10 min.
- Uso consigliato: bozze e variazioni di un tema. Vantaggio: niente Content ID di terzi. Svantaggi: dichiarazione IA su Steam, rischio di somiglianze, strati separati non garantiti.

Voci: Kokoro (già usato) per inglese; italiano e giapponese: qualità **[DA VERIFICARE all'ascolto]**. Nessuna voce di persona reale imitata.

## 6. Pacchetti di lavoro (in ordine)

| # | Lavoro | Fatto quando | Prova automatica |
|---|---|---|---|
| A0 | Licenze: recuperare le 6 pagine mancanti e le prove; decidere il repo | 0 righe rosse; ogni file ha URL e data | script sul CSV: nessun `rosso`, nessun `[DA VERIFICARE]` in `url`; ogni file audio ha una riga |
| A1 | Depositare gli originali (fuori dal repo pubblico) e rifare i tagli | WAV 48 kHz / OGG; 0 campioni a fondo scala; picco ≤ −1 dBTP | ffprobe + ebur128 su tutta la cartella |
| A2 | Bus, gestore delle voci, limiter in Godot | 200 richieste insieme → ≤ 52 voci (32 su telefono); picco master ≤ −1 dBTP | prova headless che conta; WAV da Movie Maker misurato |
| A3 | Motori a strati per 5 famiglie | passaggio 0→100% senza buchi > 3 dB; anelli ≥ 8 s | prova che spazza i giri e misura il WAV |
| A4 | Armi, esplosioni, spazio (ritardo, aria, Doppler) | a 343 m il suono arriva dopo 1,0 s ±0,05; raffica con intervallo ±10 ms | scena di prova → WAV → ricerca degli attacchi |
| A5 | Suoni in codice → WAV (tab. §3) | tutti gli elementi «WAV» presenti | elenco atteso contro file presenti; durata e picco |
| A6 | Radio e voci | ogni evento ha testo e file in ogni lingua scelta; musica giù ≥ 8 dB sotto la voce | controllo chiavi; differenza RMS nel WAV |
| A7 | Musica a stati | cambio solo a inizio battuta; −18…−16 LUFS nel mix (proposta) | registrazione di un volo finto, ebur128 |
| A8 | iPhone: silenzioso, chiamata, cuffie, Bluetooth, 20 minuti | lista tutta spuntata; nessun crash; audio ≤ 2 ms per fotogramma [soglia proposta] | export su telefono (manuale) + `Performance` in un log |
| A9 | Steam/App Store: scheda IA, crediti in gioco | crediti generati dal CSV; elenco IA uguale alle righe marcate | script che confronta crediti e CSV |

Interfacce che servono dagli altri lavori: **volo** (tipo di aereo, giri 0-1, manetta, salute, velocità, dentro/fuori), **combattimento** (eventi con posizione, tipo e taglia), **regia** (intensità 0-1, stato di missione), **interfaccia** (cursori, sottotitoli, «musica sicura per le dirette»).

## 7. Decisioni per Davide

1. Repository pubblico: deciso, resta. Da decidere: togliere i brani Pixabay del gioco di oggi, e se riscrivere la storia git (operazione irreversibile).
2. Contenuti IA (voci, 2 brani, 1 effetto): tenerli e dichiararli, o sostituirli.
3. Budget suoni: 0, circa 750 o circa 1.400 dollari.
4. Ritrovare sul Mac la cartella degli originali Pixabay e le pagine dei 5 brani del 25/11.
5. iPhone: il gioco deve suonare col tasto silenzioso (come oggi)?

## 8. Il suono del gioco in Godot (22/12, sera)

I punti sopra descrivono il gioco web e il piano; qui c'è ciò che il gioco Godot fa adesso. **Nessuna persona lo ha
ascoltato**: tutto è controllato con misure (spettri, livelli, attacchi) e prove automatiche.

| Che cosa | Come |
|---|---|
| Motori | tre strati (minimo, crociera, pieno), fuori e dentro l'abitacolo, per radiali americani, radiale giapponese (più acuto), bimotori, quadrimotori; il motore in linea resta il Merlin di Freesound a due strati. Le altezze diverse da 1 sono timbri derivati |
| Armi | «pam pam pam»: anelli a 8 (.50), 10 (.30 e 7,7) e 6 (20 mm) colpi al secondo, gli stessi delle botte che si vedono; `colpo_di_ferro()`: un colpo vero della .50, ferro, schiocco e pochi bassi |
| Batterie | flak da 76 e 127 navale: un colpo per ogni sparo, non una raffica |
| Scoppi e impatti | tre esplosioni vicine, due lontane, quattro flak vicine e due lontane, colonna d'acqua, siluro, lamiera (diversa sulla propria), travi che si torcono, schianto a terra. Un siluro a vuoto non esplode |
| I miei colpi a segno | cinque proiettili nella lamiera (0,2 s), da registrazioni CC0 di urti veri; mai due volte di fila lo stesso, pause irregolari. Dal 22/12 sera: prima erano tre note finte ogni 0,09 s e a Davide suonavano «tin tin» come i Lego. Lo stesso per l'abbattimento (due schianti da 1 s) |
| Passaggio radente | parte prima del punto più vicino e segue l'aereo (entro 70 m, oltre 70 m/s) |
| Navi | macchine e onda di prua sulla più vicina (entro 700 m), allarme, sirena antiaerea quando bombardano a terra |
| Musica | segue le ondate, vedi sotto. Menu «Heroic Age» con la classe `MusicaMenu`, che tiene `Principale`: una sola per menu, hangar, briefing (8 dB sotto) e rapporto, tace col cinegiornale, sfuma andando in volo (23/12: non la creava nessuno). Nella pagina web il video iniziale parte muto e si accende col primo tocco, clic o tasto in un punto qualunque; se finito il video il browser tiene ancora spento l'audio compare «Tocca per la musica». Controlli: `prove/interfaccia/prova_audio_schermate.gd` e `strumenti/web/prova-pagina.mjs`, tutti e due misurano il suono. Cambi alla battuta |
| Carrello | di chi gioca, anche quando lo muove il secondo pilota: la meccanica gira finché `Aereo.carrello` si muove e a fine corsa c'è il colpo del blocco (`carrello_audio.gd`, registrazioni CC0). Sul bus dei motori: da 2 a 5 dB sopra il motore a tutta manetta sopra i 450 Hz, in tutto non più forte di lui. Nascita, ponte, salto e ruote fisse: muto (`prova_audio_carrello.gd`). Ascolto da iPhone [DA VERIFICARE] |
| Razzi | partenza vera (CC0, un bazooka): `SGANCIO` col nome `razzo`; la propria più forte (`su_di_me_per_nome`). Una coppia è una partenza sola |
| Radio di Honolulu (op1-s1) | chitarra hawaiana sintetizzata, melodia originale, timbro a onde medie; livelli per fase in `suoni.json` → `radio_am`; «silenzio» la spegne di colpo |

Dal 24/12 (Davide: il colpo a segno deve dare gusto e sentirsi sopra motore e raffica): file rielaborati con `secco()` di `prepara_suoni.py`, db -7 e -4/-3, e per un attimo armi e motori scendono di 7 dB (`conferme` in `suoni.json`). La conferma suona anche mitragliando cannoni, carri e mezzi da sbarco nemici, e `abbattuto` quando saltano o affonda una nave per mano di chi gioca. Misurato nella banda 450-6000 Hz nei primi 50 ms: il colpo a segno da -4,5/-7,5 a +5/+8 dB rispetto a motore e raffica, l'abbattimento da -3/-5 a +9/+12. Ascolto a orecchio e da iPhone [DA VERIFICARE].

**Niente campanelli.** Un colpo che contiene poche righe di spettro forti si sente come una nota. `senza_note()` in
`prepara_suoni.py` le abbassa, `prova_i_colpi_non_suonano_come_campanelli` misura ogni colpo (al massimo 15,5 dB sopra la
media della mezza ottava: le note di prima erano a 18, gli urti veri stanno fra 8 e 14).

**La musica guida la partita.** `audio/regia_musica.gd` (solo conti) sceglie, `musica_audio.gd` suona e cambia a battuta.

| Stato | Quando | Brano (Kevin MacLeod, CC BY 4.0) |
|---|---|---|
| calma | si vola e non c'è nessuno | «Americana» |
| tensione | un nemico a meno di 4,5 km (3,5 una nave) | «The Escalation» |
| ingaggio, ingaggio2 | si spara, si è colpiti o si è a meno di 700 m; a ogni battaglia si alternano | «Five Armies», «Exciting Trailer» |
| respiro, respiro2 | l'ondata è finita: un nemico è caduto da poco e più nessuno entro 3 km. È il finale dello stesso brano, 9 secondi | gli stessi due |
| ripresa | si riparte dopo una battaglia | «At Launch» |
| vittoria, sconfitta | fine del quadro | «Thaxted», «For the Fallen» |

Chi scappa non si festeggia: dalla battaglia si passa alla ripresa. Le distanze stanno in `suoni.json` → `musica.regia`.
Provata su 20 missioni vere col pilota automatico: con 6 km al posto di 3 l'ondata non finiva quasi mai, perché c'era sempre
qualcun altro in arrivo (`prova_la_musica_segue_le_ondate` lo controlla).

**Motore e spari in primo piano.** Non sono più alti di picco: `in_primo_piano()` li satura un poco, così i bassi hanno le
armoniche che anche l'altoparlante di un telefono sa suonare. Chi gioca ha le sue raffiche (`mg50_mia`, `mg77_mia`,
`cannone20_mia`) e mentre spara la musica scende di 5 dB.
**La musica si deve sentire** (Davide, 22/12: «non si sente la colonna sonora»): stava 10-15 dB sotto il resto e a ogni frase
alla radio scendeva di 16 dB. Ora parte a −1 dB e sotto le voci scende solo di 6 (`radio_abbassa_db`). Come da un telefono: motore
0-9 dB sopra la musica, spari almeno 8; la musica al massimo 10 dB sotto il resto in volo calmo e 14 in battaglia
(`analizza.py`, `primo_piano`; guasto `musica_bassa`; nel browser lo guarda `prova-web.mjs`). La saturazione dei propri spari resta leggera, se no i colpi si impastano (misura `cadenza`).

**Spari, rombo e sirene** (Davide, 23/12, R08-R11 e la sera il «ferro» scelto a orecchio). Tutte le armi automatiche sono lo stesso
colpo (`armi()` in `prepara_suoni.py`): cambiano altezza, ritmo e durata (misura `famiglia`). Fra un colpo e l'altro c'è il
vuoto, almeno 15 dB (`prova_gli_spari_sono_colpi_di_ferro`, che ferma anche il tamburo e il campanello), e mentre si spara il motore scende di 4 dB
(`motori_sotto_i_miei_spari_db`). Il motore ha il rombo (`rombo()`: i bassi pulsano) e sotto le voci scende di 10 dB invece di 16
(`radio_motori_db`); per fargli posto scoppi, contraerea e aerei altrui sono un poco indietro. La sirena parte con l'evento
`ALLARME` (una formazione a 6 km dal bersaglio), subito, e l'aria non le toglie gli acuti (`chiaro`): a 3 km sta sopra il
motore e si capisce da che parte è (misura `sirena`). La voce alla radio è 3 dB più bassa: arrivava a +3 dB, il limitatore
la schiacciava e il mondo non tornava al suo volume.

**La Battaglia aperta (28/12).** L'allarme dei tuoi non dipende dalla distanza: nave o base a 8-16 km erano mute (oltre
`max`) o sotto il motore. `sirena_mia` e `allarme_mio` (`"sempre": true`, evento `ALLARME` → `ai_miei`) stanno alla loro
`unit` sulla direzione vera e calano al massimo di 8 dB, con una pausa loro: la sirena di un nemico non le mangia.
L'abbattimento sotto un radiogramma scende di 4 dB e non di 16 (`conferme.radio_db`); i colpi a segno restano com'erano,
alzati coprivano le voci. Il caccia che cade ancora intero si vede scoppiare e ora si sente dal suo posto, col ritardo del
suono (`ABBATTUTO` → `scoppia`, scheda `scoppio_caduto`). La scena `atollo`
registra la partita vera col pilota delle prove e `analizza.py` ci guarda picco e volume, motore contro tutto il resto dal
telefono, musica dall'inizio e al passo, abbattimenti che si staccano (`--solo atollo`; guasti `conferme_fioche`,
`sirena_corta`).

**Da vicino resta il suo volume.** `max_db` di Godot è un tetto assoluto: a 0, uno scoppio a 20 metri usciva a tutto volume
qualunque fosse il suo `db`. Ora cresce al massimo di 3 dB dentro `unit` (`prova_da_vicino_resta_il_suo_volume`), e le varianti
dello stesso suono stanno entro 3,5 dB fra loro (una esplosione su tre era 6 dB sopra).

Per rifare solo una parte: `prepara_suoni.py --originali CARTELLA --solo a_segno,urti`.

Peso di `godot/audio/suoni`: 5,2 MB (tetto 6). Misure: `strumenti/interfaccia/audio/misura.sh`.

Mancano: **il respiro affannato** (non c'è una registrazione, né un respiro vero con cui confrontare una sintesi: non è
stato messo nulla), **l'avviamento** (nessuna missione parte da fermo e l'evento `DECOLLO` non viene mai emesso; gli
originali ci sono: G04-23 e G04-26), le gomme (mancano gli eventi). Da ascoltare su un iPhone vero.

### Ascolto lungo e ascolto dal browser (23/12)
- `prove/interfaccia/prova_audio_lunga.gd`: 150 s di battaglia vera. Nessun suono riparte a raffica, il proprio motore non tace,
  sirene e colpi a segno si sentono. La prova chiude i colpi singoli quando finirebbero nel gioco (corre più in fretta del tempo vero).
- `node strumenti/interfaccia/web/prova-web.mjs --giro=suoni`: registra dall'uscita del browser, in formato iPhone, menu, hangar,
  briefing e volo; controlla che si senta e che non ci sia un fischio fisso. Le registrazioni restano in `WEB_LAVORO/suoni`.
- Cannoni (23/12 notte): `cannoni()` in `prepara_suoni.py` monta botta, schiocco e rimbombo da originali CC0; la contraerea ha il suo colpo.
  Da lontano suonano `*_lontano` (riga `SALVA_NAVE` e `armi.colpi_lontani` in `suoni.json`).

