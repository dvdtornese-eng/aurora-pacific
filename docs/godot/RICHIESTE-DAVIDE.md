# Richieste, regole e scelte di Davide

Registro unico. **Ogni richiesta di Davide entra qui quando arriva**, prima di lavorarci: area, cosa vuole, stato, chi la segue, come si prova. Si rilegge dopo ogni compattazione e prima di dire «finito». Doppioni: si fondono senza perdere dettagli. Se due frasi sue si contraddicono vale la più recente. Gli id R01-R24 sono quelli del messaggio del 23/12 ([criteri e sue parole](DIRETTIVA-2312.md)).

Stati: **aperta** · **in corso** · **da unire** (fatta, non su main) · **da provare** (online, senza prova che la confermi) · **provata** (prova automatica, foto o giudizio suo).
Aggiornato il 23/12/2026 (date italiane), su main `e15a47f72`, regole 36. Le prove `prova_*` stanno in `godot/prove/`. «Chi» è il thread, in breve: Volo = Volare raso terra; Recupero = funzioni del vecchio gioco; Visuali = visuali bomba e nemico agganciato; Inseguimento = dogfight; Effetti = esplosioni, fumo e acqua; Interfaccia = interfaccia, audio e Tornil; Battaglie = Riempire ogni battaglia; Prove di gioco = Giocare al nuovo gioco; Mitragliere = mitragliere e bombardiere; Isole, Modelli, Personaggi, Menu, Suoni, Midway (Battaglia aperta), Guida (il giocatore), Officina (personalizzazione), Studio (laboratorio), Integratore (base in Godot), Riordino (gate e memoria).

## Regole fisse
**Lavoro**
- 16/12, 22/12: autorizzato tutto («pre-approvo»); pubblicare su main senza chiedere. Solo lui comanda il repository (pubblico); mai Actions a pagamento.
- 16/12, 23/12: swarm, avanti finché il gioco non è finito («sei lento», alle 20:07 «battendo la fiacca»): più agenti e più thread, seguendo struttura e flusso concordati. Il gioco va finito il prima possibile. Nessun thread fermo a metà: controllarli, riattivare quelli in sospeso, chiudere ciò che non serve, riprendere ciò che si è perso.
- 16/12 → 23/12: economia di token. Repository ordinato; sessioni, memoria e documenti corti (`CLAUDE.md` entro 4 KB), giri pieni, una prova completa, nessun controllo a orario.
- 17/12, 23/12: lavoro da studio serio; decisioni nei file, strutturate e armonizzate, per ripartire da zero.
- 17/12: usare il suo Mac acceso, senza chiedergli clic. 18/12, 22/12: usare le skill che ha dato, installate solo in questo progetto.
- 18/12: semaforo, uno solo pubblica alla volta.
- 22/12: le decisioni si chiedono con domande a risposta multipla. In ogni aggiornamento: gate, cosa manca, prossima azione (e quanto ci vuole). Solo lavoro che chiude il gate; non perdersi nei dettagli: fargli vedere qualcosa e dirige lui.
- 22/12: Opus per unione e scelte difficili, Sonnet per il resto, Haiku per le prove.
- 24/12 01:04: «la priorità la devi dare alle cose che ti chiedo io poi torni ai gate». Giri piccoli, uno appena il pezzo è pronto; il resto dopo. Lo sparo nuovo va online solo dopo il suo sì al video.

**Prodotto**
- 17/12: ogni modifica provata su Mac, iPhone e tablet (gioca da iPhone); ogni difetto corretto ha un controllo.
- 16/12, 22/12: solo web app; niente app store né account Apple a pagamento.
- 06/12: nessuna risorsa NC, ND, di origine ignota o presa da altri giochi. 09/12: nei menu niente marrone o rosso dominanti.
- 18/12: mai modelli «a blocchi» né creati dagli agenti; prima modelli gratuiti, poi Meshy image-to-3D da foto del mezzo vero (mai text-to-3D, stop sotto 30 crediti, nessun acquisto). 23/12: c'è Blender, usarlo.
- 22/12: campagna 1941-45; voci inglesi e giapponesi, sottotitoli nella lingua di chi gioca.
- 22/12, 23/12: **niente dinamicità finta**: tutto ciò che si vede agire è vero, si colpisce e si distrugge.
- 22/12, 23/12 (fase di prova, finché non dice altro): i colpi nemici non fanno danni, campagna tutta aperta; lo schianto invece vale.

## Volo e telecamera
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 22/12, 23/12 | Volo raso terra senza rimbalzi né blocchi: «PULL UP» avvisa soltanto, ci si schianta (terra, mare, navi), ci si posa e si riparte | da provare (25/12: chi si schiantava restava intero sull'acqua per 7 secondi, corretto, `prova_chi_si_schianta_non_resta_intero_sull_acqua`; atterraggio, rifornimento e decollo provati nella Battaglia aperta) | Volo | `prova_schianto`, `prova_suolo`; passata bassa su iPhone |
| 18/12 | Carrelli giusti (di solito solo i due sotto le ali) e atterraggio coerente | provata 23/12 (foto di 27 aerei, corretti P-51, F4U, A5M, D3A, TBD, P-40, TBF); atterraggio su iPhone vero da guardare | Modelli | `prova_carrello`, `prova_aerei`; `foto_carrello.tscn` |
| 16/12, 17/12 | Rifornimento a terra (atterro, rifornisco, riparto), diverso per difficoltà; mai nel duello | da provare | Recupero | `prova_benzina` |
| 16/12 | Scie alle ali in virata stretta, linea unica e non puntini | provata 23/12 | | vista in virata |
| 16/12 | Atterraggio e decollo veri: rimbalzo leggero, gomme che stridono, fumo dalle ruote, motore, distacco graduale | provata (prove e foto; suono mai ascoltato) | Visuali | `prova_atterra`, `prova_piste`, `prova_effetti`; foto 844x390 |
| 23/12 | Sgancio bombe: linea di caduta e telecamera ferma sul punto di caduta; tasto per guardare il nemico agganciato, come in Ace Combat | provata (prove e foto; manca iPhone vero) | Visuali | `prova_visuali` |
| 23/12 | Molti spunti da Ace Combat (solo meccaniche, mai nomi, grafica o suoni). Scelti da lui, in ordine: due tocchi sull'occhio = nemico successivo; segno sul bordo di chi ti sta in coda e spara; sei assi con nome, livrea, radio ed emblema se li abbatti | provata (prove e foto; manca iPhone vero) | Visuali | `prova_visuali`, `prova_assi`, `prova_gregari` |
| 18/12 | Modo foto: girare attorno, scattare col mouse, salvare | provata 23/12 | | `prova_foto` |
| 18/12 | Su iPhone di lato si vede l'aereo intero | provata | | foto 844x390 |

## Combattimento e contraerea
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 22/12, 23/12 | Dogfight divertente: avversario alla mia velocità, colpito non rallenta troppo né mi arriva addosso; inseguire, piroette, agganciare, sparare, rigirare | da provare (online il 23/12) | Inseguimento | `giocata.mjs`, `prova_inseguimento`, `prova_dietro_la_coda`; suo giudizio |
| 18/12 | Duello senza atterraggio, colpi infiniti, senza razzi né bombe | provata 23/12 | | `prova_dotazione` |
| 22/12 | I colpi devono colpire; spari con fisica e particelle | provata (gli piacciono) | | `prova_combattimento` |
| 22/12, 23/12 | Colpo a segno: segno sul mirino, poco fumo (deve vedere dove colpisce) | fumo provato 23/12 (online; in missione vera il bersaglio colpito resta ben visibile) | Effetti | foto in duello |
| 23/12 | Aiuto al tiro un po' più debole e meno vistoso | superata il 24/12: l'aiuto al tiro è tolto del tutto | Interfaccia | `giocata.mjs` prima e dopo |
| 23/12 | Il nemico non deve cadere con 2 o 3 colpi né restare su per un quarto d'ora: la via di mezzo, insieme all'aiuto al tiro | da provare (online dal 23/12) | Inseguimento | `prova_un_bombardiere_non_cade_subito`, `giocata.mjs`; suo giudizio |
| 23/12 | Dai video di riferimento: nel duello il nemico più grande quando lo si insegue e gli si spara; orizzonte inclinato fino a 15° e tremolio minimo mentre si spara, solo nel duello (scheda «Prova leggera, solo nel duello») | da provare (online dal 23/12) | Inseguimento | `prova_regia`; da giudicare giocando |
| 23/12 | Gli spari devono andare dritti fino a una distanza giocabile, senza caduta visibile, e arrivare molto più lontano | da unire (colpi di chi gioca) | Inseguimento; aspetto: Effetti; navi e contraerea: Battaglie | `prova_caduta_e_tempo`; suo giudizio |
| 24/12 | Niente aiuto al tiro, mai: i colpi vanno dove punta il muso (resta lo sparo automatico sul telefono, che non tocca la mira) | annullata il 24/12 12:52: l'aiuto torna, minimo (riga sotto) | Inseguimento | |
| 24/12 12:52 | L'aiuto al tiro torna, ma più fine: i colpi vengono girati un minimo verso il nemico, meno di com'era prima; un buon mix da affinare. Banco di prova: la Battaglia aperta di Midway | provata da Davide il 25/12: «va bene», ancora un poco più leggera (riga del 25/12) | Inseguimento | `prova_l_aiuto_e_un_minimo`, `prova_l_aiuto_si_spegne_piano`, `prova_alla_torretta_l_aiuto_e_un_minimo`; numeri in `dati/volo/tiro.json` (`aiuto`, `margine_m`); suo giudizio |
| 24/12 12:52 | «L'esplosione, il click, il rumore che fa piacere all'orecchio»: colpire e abbattere devono dare gusto. Colpo a segno: scintille arancio più lunghe e pezzi; chi cade scoppia (fuoco, lamiera), poi scende in fiamme; colpo secco sopra motore e raffica, anche su cannoni, carri e barche | online, da provare | Esplosioni e colpi a segno | `prova_chi_cade_scoppia`, `prova_audio_volo`, `prova_audio_suoni`, scena `abbatte`; suo giudizio, col suono, nella Battaglia aperta |
| 24/12 | Più grandangolo nella camera di chi gioca, per una cosa più da cinema | da unire (76 gradi, 82 col telefono in piedi, mai stretto) | Inseguimento | `prova_il_campo_e_largo_e_si_regola`; suo giudizio |
| 24/12 | Ancora più grandangolo nella vista da dietro, e un cursore per regolarlo (poco, sempre dal lato largo) | da unire (cursore 72-82 nelle Impostazioni, scheda Volo) | Inseguimento | `prova_il_campo_e_largo_e_si_regola`; suo giudizio |
| 24/12 | Per la sensazione di gioco il riferimento è il gioco web di prima (three.js), solo per la giocabilità, che era più da «web» | da provare: comandi, visuale e duello nella riga «Esperienza e sensazione di gioco» del 24/12, mira e visuale del 25/12 online, inseguimento nella riga qui sotto | Giocare al nuovo gioco su tornil.it, Inseguimento | confronto col vecchio; suo giudizio |
| 24/12 12:52 | Il succo del gioco è l'inseguimento: deve dare gusto e far tornare a giocare. Nella Battaglia aperta il caccia che punti scappa, vira, si fa agganciare e riprendere come nel duello: lo fa subito anche chi stava mitragliando l'aeroporto, scortando i bombardieri o si era appena staccato dal ponte (prima 15 su 56 tiravano dritto, dopo nessuno su 52) | online, da provare | Inseguimento | `prova_chi_ha_un_ordine_lo_lascia`; suo giudizio |
| 23/12 | Contraerea solo da terra, navi e aeroporti dove è stata messa; tattica militare realistica | provata 23/12 (online) | Contraerea | `prova_contraerea_vera`, `prova_contraerea_campagna` |
| 23/12 | Tanta contraerea dalle navi nemiche quando mi avvicino (mitragliere, cannoncini, pezzi pesanti), più fitta più sono vicino; in campagna e in battaglia aperta | da provare (colpi e scoppi in più da navi e terra, si vedono e scuotono, senza danno) | Battaglie | `prova_fuoco_di_bordo` |
| 24/12 | Gli scoppi in aria della contraerea li devo vedere davanti a me, «deve essere tutto scenico» | da provare (scoppi avanti e ai lati della rotta) | Battaglie | `prova_fuoco_di_bordo` |
| 24/12 | Le navi sparano con tante mitragliatrici ciascuna, non una alla volta; stessa cosa per cannoncini e mitragliatrici a terra; colpi sottili che spariscono subito | canne e durata: da provare; sottili e rossi: in corso (Effetti) | Battaglie, Effetti (disegno) | `prova_tante_canne_insieme` |
| 23/12 | Il proiettile è minuscolo e si vede solo il tracciante, una linea breve che sparisce; colpi dritti e portata molto più lunga, per il mio aereo, le navi e terra | navi e terra: da provare (il fuoco in più è teso e lungo; i pezzi della missione restano com’erano); disegno ed aereo: in corso | Battaglie (navi e terra), Effetti (disegno) | `prova_fuoco_di_bordo` |
| 18/12 | Nemici con un cervello proprio (carrello, manovre): anche siluranti e picchiatori si scansano sotto tiro, i caccia che rientrano si difendono (23/12) | provata 23/12 (online) | Battaglie | `prova_agenti_ia`, `prova_pilota_ia`, `prova_schiva`, `prova_carrello_nemici` |
| 17/12 | Gregari sempre presenti, un po' davanti, che eseguono gli ordini con segni 3D | da provare (nella Battaglia aperta arrivava dopo un minuto e mezzo: ora c'è dal primo secondo, `prova_il_gregario_c_e_da_subito`, 25/12; online il 25/12 alle 18:09, regole 52: mandato all'attacco inseguiva anche per 6 km e non sentiva più COPRI, ora lì resta entro circa 3 km e sente sempre, `prova_il_gregario_attacca_senza_sparire`; online il 23/12: in ogni missione tranne 3; sul telefono un tocco sull'occhio dà ATTACCA/COPRI, due cambiano nemico) | Webapp | `prova_gregari`; foto |
| 16/12 | Se volo giapponese: gregari giapponesi e nemici americani, e viceversa | provata 23/12 | | prove dei modi |
| 17/12, 18/12 | Niente compenetrazioni: né aerei tra loro né navi tra loro | provata 23/12 (aerei; navi su tutte le missioni e l'atollo) | Battaglie | `prova_formazioni`, `prova_navi_scansano`, `prova_navi_campagna` |
| 17/12 | Carichi solo dove previsti: mai nel menu, nel video o nel duello | provata | | `prova_dotazione` |
| 18/12 | Sui bombardieri i mitraglieri sparano da soli ai nemici vicini | provata | Mitragliere | `prova_combattimento`; battaglia dei bombardieri giocata (23/12) |
| 18/12, 23/12 | R18-R20 Sui grandi aerei passare a mitragliere o sganciatore, l'aereo vola da solo attorno alla missione, e si finisce la missione così | provata | Mitragliere | vinte senza pilotare da iPhone, orizzontale e verticale (23/12): battaglia, op1-g2, op7-g1, op2-m1. A bassa quota (op5-m3, op5-m4) dal traguardo si sgancia ma non basta: si pilotano |
| 23/12 | Le torrette girano dove si spara, le tue e quelle degli altri (modelli in Blender) | provata | Mitragliere | `prova_torrette`; foto `godot-mitragliere/foto/torretta-che-spara-2312.jpg` |
| 23/12 | R21-R22 La campagna fa usare e sbloccare il bombardiere; battaglie dedicate (bombardieri con gregari attaccati da tanti caccia, lui alle armi) | provata | Mitragliere | «Formazione di bombardieri» finita alle armi da iPhone; G4M sbloccato dal rapporto di op7-g1 (23/12) |

## Mondo e terreno
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 23/12 | Terreno vario e irregolare: non solo palme in fila per chilometri; mai su portaerei o piste | provata 23/12 | Isole | `prova_piante_libere`; foto prima e dopo, foto in 10 missioni |
| 17/12 | Erba mai più alta di alberi e aerei, mai sulle navi | provata 23/12 | | `prova_isole` |
| 18/12, 22/12 | Nuvole 3D fatte bene, circa la metà di quante erano la sera del 22 | provata 23/12 | | `prova_nuvole` (tra il 40% e il massimo); foto in 10 missioni |
| 18/12 | Grafica di alto livello | provata 23/12 con foto (il 22/12 gli piace; il giudizio resta suo) | | foto, suo giudizio |

## Aerei e modelli
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 22/12, 23/12 | Modelli e texture degli aerei rifiniti (la richiesta di carlinghe lucide, riflessi e bagliore in virata è annullata) | da provare | Modelli | foto da vicino |
| 23/12 sera | «Ho sbagliato a dirti del bagliore metallico sulle ali, non va bene, toglilo»: via lampi e riflessi metallici da tutti gli aerei, vicini e lontani, hangar compreso; vernice naturale | da provare: tolti, il tetto contro le ali bianche resta | Modelli | `prova_niente_bagliori_metallici_sugli_aerei`; foto |
| 17/12 | Solo navi e portaerei d'epoca, ogni nave il suo modello | in corso: epoca provata 23/12; otto classi ora riconoscibili (torri, fumaioli, alberi), da provare; restano il «445» sui caccia classe Fletcher e Porter, Aoba e Takao ancora vicine al modello di partenza | Modelli | `prova_navi`, `prova_navi_diverse` |
| 16/12 | Aggiungere gli aerei della sua cartella | in corso: in hangar 28 aerei, ci sono tutti quelli di guerra; il B-17 (23/12, modello CC0 di mgg8, senza la torretta sotto il muso) è montato e pilotabile, da pubblicare; Shinden e T-28 non hanno combattuto | Modelli | elenco cartella contro hangar; `prove/modelli/prova_b17.gd` |
| 16/12 | Bombe e razzi allineati sotto le ali; proporzioni pilota e aereo | provata 23/12 | | foto in hangar |
| 23/12 | Visuali interne delle cabine molto grezze: migliorarle per tutti gli aerei (22:40) | da provare (manca Safari e iPhone vero) | Cabine | `prova_abitacolo`; foto `foto_visuali --solo=cabina,cabina-giu` |
| 18/12 | Cabine senza buchi né vuoti sotto la cloche | provata 23/12 (foto col profilo web, corretti i pavimenti di D3A e TBD); restano brutte le mani nell'F4F e spoglie le cabine dei bimotori | Modelli | `prova_visuali`, `prova_sotto_il_cruscotto_niente_cielo` |
| 16/12, 22/12 | Pilota e persone più umani (mani, viso, texture), anche chi spiega le missioni | da provare | Personaggi | `prova_personaggi`; foto |
| 18/12 | Aerei puliti nel menu; si pilotano anche i bombardieri | provata | Mitragliere | foto hangar di B-25, G3M, G4M, PB4Y; op1-g2 vinta pilotando il G3M (23/12) |

## Effetti
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 16/12 | Esplosioni, fumo, acqua realistici, «AAA» da Call of Duty, senza cubetti | da provare: 25/12 guardati nella Battaglia aperta, colonna d'acqua meno bianca, fumo della contraerea che si dirada attraversandolo, lo scoppio fresco non sparisce più vicino alle navi (da unire); rifatti scoppi di bomba e siluro (online), spruzzi senza cubetti e fumo degli incendi (online) | Effetti | `prova_effetti` (`prova_la_contraerea_non_ruba_il_posto_a_uno_scoppio`); foto |
| 23/12 22:40 | Spari (suoi e nemici) come nel vecchio gioco, non «stuzzichini da denti arancioni», più accattivanti | superata dalla riga sotto (23/12 23:14) | Effetti | `prova_effetti`; foto vecchio, oggi, nuovo; suo giudizio |
| 23/12 22:40 | Sotto la contraerea delle navi lo schermo vibra chiaramente e si vede chi spara (mitragliatrici e cannoncini) | da provare: tremito più forte e lampi sulle torrette; la quantità di armi è di «Battaglie» | Effetti, Battaglie | `prova_effetti`; volo verso una nave su iPhone |
| 23/12 23:14 | Il tracciante non è il proiettile: una linea breve che sparisce subito, con al più un filo di scia; mai un cono, non s'ingrossa e non si gira verso terra; il colpo va dritto fino a una certa distanza; le mitragliatrici (mie, navi, terra) sparano da più lontano | da provare: disegno fatto (linea breve, dritta, sottile), da unire; portata e traiettoria a «Battaglie» e «Inseguimento» | Effetti, Battaglie, Inseguimento | `prova_effetti`; foto prima e dopo; suo giudizio |
| 23/12 | Lo schermo trema un po' quando ricevo i colpi della contraerea | provata 23/12 (online, in missione vera); colpo diretto reso più netto (online) | Effetti | volo sotto contraerea su iPhone |
| 23/12 | Col bel tempo nuvole solo sullo sfondo, al largo: nessuna dove si gioca. Col brutto tempo lo stesso, con cielo coperto e pioggia (22:40) | da provare | Cielo e tempo (restano vicine solo nelle 7 missioni in cui ci si nasconde: op1-g2, op10-g1, op2-s2, op3-m2, op3-s1, op4-s2, op8-m3) | `prova_nuvole_al_largo` |
| 23/12 | Col brutto tempo, goccioline sulla visuale del giocatore, in cabina e fuori (22:40) | da provare | Cielo e tempo | `prova_nuvole_al_largo` |
| 17/12 | Video iniziale: aerei in movimento; pilota muove testa e bocca, non le mani | da provare (online il 23/12: in primo piano il pilota parla) | Webapp | `prova_presentazione` |
| 23/12 | Spari dell'aereo troppo veloci e grossi, «a triangolone»: non si capisce che succede | da provare: 8 botte al secondo, traccianti sottili e più lenti | Effetti | `prova_effetti`; video prima e dopo, poi iPhone |
| 17/12 | Video: Hellcat o F4U contro un giapponese, mai P-51 né aereo giallo e grigio; spari da gioco vero | provata 23/12 | | `prova_trailer` |
| 22/12 | Video di presentazione, primo impatto forte, peso ridotto | da provare | Menu | tetti di `impacchetta.mjs` |
| 23/12 | Quattro video come riferimento per traccianti, visuali del duello, suoni di guerra e cannoni: via di mezzo tra realtà e gioco | scheda scritta; da applicare | Effetti, Inseguimento, Suoni | [RIFERIMENTI-VIDEO-2312](RIFERIMENTI-VIDEO-2312.md); suo giudizio |
| 24/12 00:48 | Spari ancora più sottili, meno gialli e un po' più rossi, molto meno persistenti anche da lontano, con la prospettiva | approvata sul video il 24/12; da unire e pubblicare | Effetti | video dal gioco accanto alla sua tavola, suo sì |
| 24/12 02:01 | Lo sparo come la sua tavola disegnata (vampata a stella corta, colpi piccoli a punta chiara con alone rosso, scia di fumo leggera, raffiche sfalsate, cannone più grosso); dal vecchio gioco solo ritmo e velocità | approvata sul video il 24/12; da unire e pubblicare | Effetti | `prova_effetti`; video accanto alla tavola |
| 24/12 02:14 | La luce colorata è solo il tracciante: un tratto breve vicino alla canna che sparisce subito, poi resta il proiettile minuscolo che va a segno; in cielo niente righe. Sparano insieme tutte le mitragliatrici vere, ognuna dalla sua canna (aereo suo, nemici, navi con molte armi), anche cannoncini e armi a terra | approvata sul video il 24/12; da unire e pubblicare | Effetti (quante armi sulle navi: Battaglie) | `prova_effetti`; video; suo giudizio |

## Audio
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 23/12 | Sera: il suono dello sparo ancora non gli piace, vuole un «pom pom pom» corposo (può essere uguale per tutti gli aerei), al ritmo della raffica che si vede | superata dalla riga sotto | Suoni (ritmo con Effetti) | `prova_gli_spari_fanno_pom_pom`; ascolto prima e dopo |
| 22/12, 23/12 | Musica sempre: video iniziale (dal primo tocco), menu, hangar, briefing, rapporto; in volo segue la partita («non c'è musica», chiesto più volte) | provata | Suoni | `prova_audio_schermate`, `prova-pagina.mjs` (video, dal primo tocco), `prova-web.mjs --giro=suoni`; su un iPhone vero non ascoltata |
| 16/12, 22/12, 23/12 | R09-R11 Il rombo del mio motore si sente; spari seri e più forti, tutti simili con piccole differenze | provata | Suoni | `prova_audio_volo`, `prova_audio_suoni`, `prova_audio_lunga`, `misura.sh`; suo «ci siamo» sullo sparo |
| 23/12 | Sera: sparo a metà fra il «pom» (sembra un tamburo) e il ferro, col rumore metallico: scelto lo sparo 3 con un po’ del «pom» sotto; può essere uguale per tutti gli aerei, al ritmo della raffica | provata | Suoni (ritmo con Effetti) | «ci siamo» (23/12 sera); `prova_gli_spari_sono_colpi_di_ferro` |
| 23/12 | Sera: colpi che piegano (aiuto allo sparo) e avversari che cadono con 2 o 3 colpi: vuole una via di mezzo con prima, quando non cadevano mai | da provare: rimisurato il 25/12 nella Battaglia aperta con la mira e la gittata nuove, col pollice metà di Zero, Kate e Val cade entro 2,7 secondi di colpi a segno (obiettivo circa 3); non serviva ritoccare | Inseguimento | `giocata.mjs` gioca anche la Battaglia aperta: i caccia devono cadere in 1,2-6 secondi a segno (`cade`, `dura`); suo giudizio |
| 23/12 | Sera: da iPhone si scarica troppo (60 MB per giocare, 10 per la campagna, 111 per il volo libero): versione leggera riconosciuta da sola sul telefono, e proposte su come fanno le grandi case | aperta | Alleggerire il gioco su iPhone | MB scaricati per modo |
| 23/12 | R08 Sirene quando arriva un attacco | provata | Suoni | `prova_audio_lunga`, `misura.sh` (sirena a 3 km) |
| 22/12 | Colpo a segno: proiettile nella carlinga, non «tin tin» | provata | Suoni | `prova_i_colpi_non_suonano_come_campanelli`, `prova_audio_lunga` |
| 17/12 | Nessun fischio fisso né suono ripetuto a raffica, soprattutto su iPhone | provata | Suoni | `prova_audio_lunga` (150 s di battaglia), `prova-web.mjs --giro=suoni` (formato iPhone); ascolto lungo su iPhone vero non fatto |
| 22/12 | Voci meno metalliche e artificiali | da provare (voci nuove) | Personaggi | suo ascolto |
| 23/12 | Notte: fra tre prove registrate dai suoi video di riferimento sceglie lo sparo con più schiocco | da provare (col prossimo giro online) | Suoni | `prova_gli_spari_sono_colpi_di_ferro`, `misura.sh`; suo ascolto in gioco |
| 23/12 | Notte: suoni di guerra e cannoni come nei suoi video: cannoni di navi e contraerea migliori, vicini e lontani | da provare (col prossimo giro online) | Suoni | `prova_i_cannoni_lontani_hanno_il_loro_suono`; suo ascolto |

## Schermo e menu
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 23/12 | R12 Appena inquadro un mezzo, segno: avversario rombo (giallo il bersaglio, rosso gli altri), amico quadrato blu; sottile, con barra della salute e senza frecce sopra; uguale sulla mappa; bene le frecce dei nemici fuori schermo; una barra anche per il mio aereo | online, da provare | Interfaccia | `prova_hud_segni`, `prova_carta`; Battaglia aperta su iPhone (foto 25/12): barre sottili, non sopra il mio aereo, lettere A-D anche sulla mappa |
| 23/12 | Mappa di volo con le isole e qualche dettaglio del terreno | online, da provare | Interfaccia | `prova_carta`; Battaglia aperta su iPhone in piedi e di lato con atolli e isolette (foto 25/12) |
| 22/12 | iPhone e tablet: pochi pulsanti (Call of Duty Mobile); carrello, rallentamento e atterraggio automatici | provata (prove e foto iPhone e iPad; manca apparecchio vero) | Visuali | `prova_hud`, `prova_a_dito`, `prova_piste` |
| 22/12 | Strumenti piccoli a semicerchio sulla mappa, che si ingrandiscono al tocco | provata (tocco finto in tutti i formati e foto) | Visuali | `prova_comandi` (la carta si ingrandisce), `prova_hud` |
| 18/12, 22/12 | Niente scritte sopra il volo: tutto via radio, testo piccolo di lato | provata 23/12 | | `prova_radio` |
| 22/12 | Menu «wow»: l'impostazione va bene, la grafica va molto migliorata | online e approvato da lui il 23/12 | Menu | `prova_menu_schermate`; restano le misure su iPhone vero |
| 22/12 | Gioco in Godot giocabile come web app su tornil.it, con l'icona che apre il nuovo | provata 23/12 | | dal Portale |
| 22/12 | Bene su iPhone e tablet veri (G6 comprende Android) | da provare su apparecchi veri | | apparecchi veri |
| 22/12 | Tastiera e controller PlayStation | provata (tasti e controller finti; mai controller vero) | Visuali | `prova_comandi`, `prova_comandi_tasti`, `prova_foto` |
| 24/12 00:53 | «Sti rombi gialli metti tutto rosso»: nemico con rombi e barra della salute rossi, mai verde; amico blu, così non si confonde (supera il rombo giallo di R12) | da provare (col giro del 24/12) | Visuali | `prova_hud_segni`, `prova_hud`; foto iPhone |
| 24/12 12:52 | Rombi dei nemici e quadrati degli amici più sottili e più sfocati, sempre della stessa misura vicino o lontano: si deve vedere l'aereo, non solo il rombo (banco di prova: Battaglia aperta di Midway) | online, da provare | Visuali | `prova_hud_segni`; foto iPhone |
| 24/12 12:52 | Da lontano si deve vedere l'aereo avversario: oltre 300 m il modello si disegna più grande (caccia fino a 1,9 volte) e più scuro contro il cielo, solo nel disegno (colpi a segno invariati) | online, da provare | Visuali | `prove/modelli/prova_lontani` |

## Campagna e battaglie
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 22/12, 23/12 | In ogni partita tante navi, aerei, carri ed esplosioni, movimento e caos (più del vecchio gioco); agenti autonomi, nessuno sfondo finto, ogni mezzo attivo si distrugge | provata 23/12 (censimento, sei missioni rinforzate, foto); aspetta il suo giudizio | Battaglie | `prova_niente_finto`, `prova_agenti`, `prova_folla`; suo giudizio |
| 23/12 | Pochi mezzi veri anche in «L'occhio sopra la flotta» e «Bombe al buio» (scelta su scheda) | provata 23/12 (le due missioni giocate, foto iPhone) | Battaglie | le due missioni giocate |
| 22/12, 23/12 | R01-R06 «Battaglia aperta» (era «infinita») a Midway: scenario fisso che si rigenera all'infinito, da cambiare ogni anno o per le occasioni (Natale), con tutto insieme; flotte come le vere e lontane; ondate di bombardieri e siluranti dalle due parti; luci solo al crepuscolo, all'alba e di notte | provata 23/12 | Midway | giocata coi pollici su iPhone dritto e di lato dalle due parti (150 s ciascuna, nessun momento vuoto, 28 navi, ondate dai ponti e dalle piste) e nel motore di Safari; `prova_atollo`, `prova_atollo_vuoti`; di giorno a Midway luci spente, al tramonto e di notte a Natale accese |
| 24/12 | La battaglia aperta è la riproduzione da giocare della scena finale di «Midway» (2019): scenario già in piena battaglia, giocatore libero, obiettivi facoltativi da scegliere volando (lettere A-D, come in una partita a conquista ma con gli aerei), che si rigenera all'infinito senza che se ne accorga. Con gli ingredienti che ci sono, niente sistemi nuovi. È anche il banco di prova della giocabilità | online dal 24/12 (regole 44), da provare; dal 25/12 (regole 52) un obiettivo compiuto dagli altri senza chi gioca non dà «Fatto!», punti né stelle | Rendere Midway come nel film | `prova_comincia_in_piena_battaglia`, `prova_obiettivi_facoltativi`, `prova_il_menu_propone_il_dauntless`, `prova_le_lettere_degli_obiettivi`, `prova_la_colonna_segue_la_nave`, `prova_va_avanti_da_sola`, `prova_l_obiettivo_degli_altri_non_e_mio` |
| 23/12 | R07 Come Age of Empires: schieriamo noi, ognuno agisce secondo il suo compito | provata 23/12 | Midway | `prova_atollo` (ogni gruppo parte da un posto vero e fa il compito scritto nei dati), `prova_battaglia`; otto minuti di fila per parte (con lo scenario di Natale) |
| 22/12, 23/12 | Lo scenario cambia per le occasioni: Natale adesso, acceso e spento per data (8 dicembre - 6 gennaio), tutto nei dati | provata 23/12, online con l'unione | Midway | `prova_natale_si_accende_e_si_spegne`, `prova_la_posta_arriva_sulla_pista`, `prova_addobbi_solo_a_natale_e_solo_col_buio`; giocata coi pollici su iPhone; foto; file `godot/dati/modi/natale.json` |
| 22/12 | Obiettivo chiaro prima di partire, tappe in volo, tutto facilitato e guidato | da provare | Guida | `prova_guida` |
| 23/12 | Alla partenza di ogni missione un taccuino con gli obiettivi come caselle da spuntare | da provare | Guida | `prova_guida`; foto |
| 16/12, 17/12, 22/12 | Scuola di volo giocosa, in un volo solo di 1-2 minuti: «gira a sinistra» con la freccia, segni 3D da rosso a verde, frecce in profondità davanti all'aereo senza coprirlo | da provare | Guida | `prova_scuola`, `prova_segni_scuola` |
| 16/12 | Armamento in hangar e aiuto a schermo per razzi e bombe | provata 23/12 | | tasto di sgancio col conteggio |

## Progressione
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 18/12 | Hangar = scena 3D vera, come un garage, mai menu piatto; in battaglia libera si sceglie il carico | provata 23/12 | | `prova_hangar` |
| 16/12 | Scelta del pilota; munizioni con o senza traccianti | da provare | Officina | `prova_officina` |
| 23/12 | R13-R14 Officina stile Need for Speed: con i punti si cambia aereo, munizioni, bombe, razzi, benzina migliori | da provare | Officina | `prova_officina`, con e senza |
| 23/12 | R15-R16 Legame pilota-aereo: nome e scritte sue sull'aereo, casco, tutto salvato | da provare | Officina | `prova_salvataggio`; foto |
| 23/12 | R17 Aerei con un prezzo, sbloccati solo in campagna e poi usabili nelle battaglie | da provare | Officina | `prova_carriera` |

## Studio
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 23/12 | R23-R24 Laboratorio semplice tipo SimCity con barra strumenti per aggiungere e piazzare oggetti (flotte, aeroporti, aerei): prima strumento nostro, poi entra lui a cambiare | provata (23/12: prove dello studio, giro col dito in quattro formati, accesso 36/36 nella prova del sito); iPhone vero [DA VERIFICARE]; da unire: correzioni del giro | Studio | schiera, salva, gioca |
| 23/12 | Il gioco non dipende dall'IA: nello studio crea senza prompt campagne, capitoli, missioni e partite (mappa, ora, nemici, testi), risparmiando token | provata (23/12: campagna, capitolo e missione da zero, mezzi, testi, radio, filmato, gioco e pubblicazione nei formati iPhone e iPad; online); manca il giudizio suo | Studio | una missione nuova fatta solo lì |
| 23/12 | Lo studio sta dentro il gioco, visibile solo a lui; avvisarlo col link appena può entrare | provata (tasto nel menu e «Le tue missioni» in `prova_studio`; un giocatore qualsiasi trova 404); manca il giudizio suo | Studio | accesso suo sì, altro giocatore no |

## Progetto e gate
| Data | Che cosa vuole | Stato | Chi | Si prova |
|---|---|---|---|---|
| 24/12 09:33 | Gioco in pausa (solo il tasto del freno e il risparmio di token). Spari come nel vecchio gioco three.js: sottili, giallini, poco luminosi, meno «fumetto»; effetti seri; realistico da vedere ma immediato e semplice da giocare | aperta (in pausa) | Coordinatore | suo giudizio |
| 24/12 09:52 | Modifica direttamente nel gioco, senza video prima, e avvisarlo quando è fatta: spari sottili giallo chiaro di aerei, contraerea, navi e armi a terra (la sua tavola e il «più rossi» sono annullati) | annullata il 24/12 12:52: provata online, le linee gialle non gli piacciono | Rifare aspetto e suono dello sparo | riga del 24/12 12:52 |
| 24/12 12:52 | Via le linee gialle: rimettere la prima versione che gli piaceva (22/12, 14:22), la scia d'aria e di fumo del proiettile, «più fumo e movimento d'aria che flash», vampa più delicata; uguale per aereo, navi, mitragliatrici e cannoncini a terra. Suono che dà gusto: il sibilo. Si prova nella Battaglia aperta di Midway | da unire, poi da provare | Rifare aspetto e suono dello sparo | `prova_lo_sparo_e_aria_e_fumo_non_una_linea_gialla`, `prova_il_proiettile_sibila`, scene `spari-finiti` e `spari-alba`; suo giudizio |
| 24/12 09:52 | Colpi a segno contati su ciò che si vede sullo schermo: se il colpo passa sopra o appena accanto è preso (l'aiuto al tiro è tornato alle 12:52, minimo) | online, da provare | Rifare spari e colpi a segno | `prova_a_schermo` (margine in `dati/volo/tiro.json`, `margine_m`) |
| 24/12 09:52 | Vibrazione della contraerea leggera: fa capire che sparano e non rovina la mira | online, da provare | Rifare spari e colpi a segno | `prova_la_contraerea_fa_tremare_lo_schermo` |
| 24/12 09:52 | Navi e armi a terra attive per tempo, a distanze fisse per tipo di arma e uguali in tutte le missioni | online, da provare | Rifare spari e colpi a segno | `prova_a_tiro` |
| 22/12 | Direttiva 2.0, gate G0-G9, con il gioco portato su Godot | in corso (G4) | Integratore | [PIANO-GATE](PIANO-GATE.md) |
| 22/12 | G6 solo web app; G7 rimandato ma progetto predisposto per Mac, Windows e Steam | in corso | vedi PIANO-GATE | |
| 17/12 | Agenti fissi con un nome e un'area | in corso (dal 22/12 su Godot) | `.claude/agents/` | `controlla-claude-md` |
| 18/12 | Rimettere una per una, fatte bene, le funzioni tolte | da provare | Recupero | confronto col vecchio |
| 22/12 | Guida di metodo per un altro gioco 3D | provata (consegnata: `guida-gioco-3d/`) | | |
| 22/12, 23/12 | Compattare memoria, contesto e istruzioni sparse; nessuna richiesta persa | in corso | Riordino | questo registro |
| 23/12 | Vecchio gioco web: togliere i 23 mp3 Pixabay e il modello M71 e usare materiale libero (scheda, 20:49) | da provare (col giro del 24/12) | Licenze | `controlla-licenze`, `prova-dispositivi` |
| 24/12 | Esperienza e sensazione di gioco come il vecchio gioco three.js, solo per la giocabilità. Manovre evasive di una volta (doppio tocco, E, tasto destro, X del controller: tonneau, Immelmann, scarto). Stick e virate erano già identici. Distanza e posto dell'aereo nella visuale e distanza del primo nemico nel duello riportati ai valori di allora; altezza dell'aereo nello schermo da decidere con lui; Zero, colpi e ondate successive lasciati ai valori di Godot (coi vecchi il duello si sbilanciava) | da provare (col giro del 24/12) | Giocare su tornil (comandi, visuale, duello), Dogfight (campo visivo, tiro) | `prova_battaglia`, `prova_comandi`, `prova_scuola`, `prova_regia`, `prova_ripresa` |
| 24/12 | Sul telefono il tasto del freno, come nel gioco web (scheda: «Solo il freno») | online, da provare | Giocare al nuovo gioco su tornil.it | `prova_freno_col_dito`, `prova_col_tocco_pochi_pulsanti` |
| 23/12 | Da iPhone si scarica troppo (60 MB per partire, 111 per la battaglia aperta): rilevare telefono e rete lenta e dare una versione più leggera. Scelto «tutte e due»: immagini ridotte per tutto tranne il proprio aereo, e si parte coi modelli semplici mentre quelli pieni arrivano | peso online col giro 44c64d47, apertura da unire; poi da provare su iPhone vero | Peso | tetti di `impacchetta.mjs`; `prova-pagina`; `prova_pacchetti`; `prova-missioni` anche «@telefono». Battaglia aperta: al decollo 19 MB oltre ai 29 del volo (scendono nel menu), in tutto 93 invece di 126; l'etichetta «circa 82» era stata detta prima di misurare. Apertura (23/12 sera): su Safari 21,4 MB prima, 19,1 dopo (video HEVC); il volto del pilota scende in volo nelle battaglie libere (−4,9 MB al decollo). G9 (15 s) si raggiunge solo da circa 15 Mbit in su: il resto è motore e gioco base |
| 24/12 | Di notte troppe luci abbaglianti: proiettori accesi solo ad attacco iniziato, pochissimi (uno per zona, isola o gruppo navale), leggeri e sfumati; foto prima e dopo | da provare (col giro del 24/12) | Build e collaudi | `prova_notte_pioggia` |
| 24/12 12:52 | Contraerea: più scoppi quando più navi e postazioni ti sparano; da lontano una cortina di scoppi sopra le navi, dove sono gli aerei (prova: battaglia aperta) | da provare | Provare e rifinire le battaglie | `prova_cortina`, `prova_piu_navi_piu_scoppi` |
| 24/12 12:52 | L'aiuto al tiro torna, ma un minimo e meno di com'era: i colpi si raddrizzano appena verso il nemico nel cerchio (supera «niente aiuto, mai» delle 00:56); più avanti va affinato | online, da provare | Inseguimento e mira | `prova_a_dito`, `prova_a_schermo`; suo giudizio |
| 25/12 13:37 | Spari delle navi troppo complessi, con tutto quel fumo non si vede più nulla: molto più sottili e semplici, senza fumo. Quelli del suo aereo vanno bene, la scia di fumo solo un po' più leggera | online, da provare; i colpi (e il vapore degli aerei) accanto alla camera non diventano più raggi lunghi mezzo schermo: da unire | Spari | `prova_lo_sparo_e_aria_e_fumo_non_una_linea_gialla`, scene `nave-spara` e `nave-passa`; suo giudizio |
| 25/12 13:37 | Il sibilo dei colpi è troppo: toglierlo | online, da provare | Spari | `prova_nessun_sibilo_sui_colpi`; suo giudizio |
| 25/12 13:37 | Contraerea: lo schermo vibra ancora troppo, più moderata; la grafica va bene. Nella battaglia aperta lo seguiva anche da molto lontano dalle navi: assicurare distanze precise (forse cannoni a terra) | online, da provare | Provare e rifinire le battaglie | `prova_sotto_tiro_scosse_rade`, `prova_piu_vicino_piu_fuoco`; poi suo giudizio su iPhone |
| 25/12 13:37 | Simboli dell'HUD su nemici e amici ancora troppo evidenziati: più fini e più trasparenti, si deve vedere l'aereo lontano | online, da provare | Simboli dell'HUD | `prova_hud_segni`; suo giudizio |
| 25/12 13:59 | Regola: il banco di prova è la Battaglia aperta. Ogni modifica che chiede la deve poter provare lì, su computer, tablet e iPhone; le campagne si completano quando dice lui | in corso | Tutti | suo giudizio |
| 25/12 13:37 | Mira: «va bene, puoi farla ancora più leggera, poco ancora». Aiuto al tiro da 0,7 e 3,5 gradi a 0,6 e 3 gradi | online, da provare | Mira | `prova_l_aiuto_e_un_minimo`; numeri in `dati/volo/tiro.json` (`aiuto`); provata nella Battaglia aperta; suo giudizio |
| 25/12 14:13 | Visuale da dietro: il suo aereo leggermente più in basso nel quadro, per vedere di più davanti | online, da provare | Inseguimento e mira | `prova_i_colpi_vanno_al_centro_staccati_dalla_coda`; foto nella Battaglia aperta su computer, iPad e iPhone; suo giudizio |
| 25/12 14:13 | I colpi arrivano all'altezza del timone di coda: devono andare al centro del quadro, staccati dalla sagoma | online, da provare | Inseguimento e mira | `prova_i_colpi_vanno_al_centro_staccati_dalla_coda` per tutti gli aerei; suo giudizio |
| 25/12 14:13 | Grandangolo leggermente più ampio, ragionando in millimetri («24, prova, non lo so»). Misurato sull'altezza del fotogramma 24x36: da 15,4 a 14,3 mm (76 e 80 gradi in verticale); 24 mm sarebbero 53 gradi, cioè più stretto. Il cursore resta, 76-86 gradi | online, da provare | Inseguimento e mira | `prova_il_grandangolo_scelto_si_sposta`; suo giudizio |
| 25/12 14:13 | Gittata dei proiettili leggermente più lunga per tutti gli aerei: +15%, anche per i nemici, che aprono il fuoco da più lontano in proporzione | online, da provare | Inseguimento e mira | `gittata` in `dati/volo/tiro.json`; prove delle missioni; suo giudizio |
| 25/12 14:25 | Navi e tutti gli altri oggetti devono avere la barra della salute (controllare cosa manca) | online, da provare | Simboli dell'HUD | `prova_hud_segni` (barra su tutto); suo giudizio |
| 25/12 14:25 | Il tiro di navi, mitragliatrici e cannoncini di terra verso l'aereo un po' più impreciso, meno computerizzato, più umano e vario (prova: battaglia aperta) | online, da provare: chi mira a lui sbaglia anticipo e alzo, poi corregge, con ritmo irregolare (regole 47) | Provare e rifinire le battaglie | `prova_tiro_umano`; poi suo giudizio |
| 25/12 13:37 | Installare Spec Kit (github/spec-kit) e usarlo da solo, senza comandi suoi, solo per funzioni grandi e nuove, mai per i ritocchi (scelta su scheda) | online | Installare Spec Kit | file in `.specify/` e `.claude/skills/speckit-*`; `controlla-claude-md` |
| 25/12 13:13 | Battaglia aperta: isolette, vulcani e cose intorno a Midway, per più visuale e gioco, senza appesantire; basi avversarie su isolette vicine | online, da provare | Isole | mondo/prova_midway_isole, foto |
| 25/12 14:13 | Battaglia aperta: varietà di missioni diverse e concorrenti, un po' tutti i tipi di aerei delle due parti, navi, mezzi da sbarco, basi avversarie sulle isolette vicino a Midway | in corso: tipi di aerei a rotazione, ricognitori, bombardieri pesanti e trasporto pronti; basi su tre isolette pronte (due giapponesi, una americana, sbarco a sud); da pubblicare | Missioni diverse a Midway | `prova_atollo`; suo giudizio |
| 25/12 13:13 | Più cose nella Battaglia aperta (isole, basi, mezzi) ma senza appesantire: sul telefono deve restare fluida | online: calcolo alleggerito (aerei fuori dal quadro, suoni, cruscotto del telefono); online anche meno dati in volo e suoni più leggeri; poi il suo iPhone | Rendere fluida la battaglia su iPhone | `prove/mondo/processore.tscn` con `--missione=atollo --telefono=1`; poi il suo iPhone |
| 25/12 22:05 | Battaglia aperta: le navi un po' più vicine | in corso, regole 55 (letta così: più vicine a chi gioca e fra loro; flotte nemiche da 15 a 12 km, l'ondata di Val parte un po' più avanti, portaerei di Nagumo più strette) | Rendere Midway come nel film | `prova_lo_schieramento_e_quello_di_midway`, `prova_va_avanti_da_sola`; suo giudizio |
| 25/12 22:05 | Battaglia aperta: isola avversaria un po' più grande, qualche isoletta nello sfondo più vicino (dove c'è il limite), limite anche alla quota (quanto sale al massimo un aereo a elica della 2ª guerra?) | in corso | Isole | mondo/prova_midway_isole, foto |
| 25/12 18:34 | Il caricamento si blocca (poca rete, dal Mac; succede altre volte): alleggerire questa fase e non farla più fermare | online, da provare: blocco tolto (scadenza sul silenzio, riprova, pezzi piccoli); dopo un aggiornamento si riscarica solo ciò che è cambiato; meno MB prima del decollo (frasi dei briefing solo in campagna, nuvole e paracaduti più leggeri), da provare su iPhone | Alleggerire il caricamento | `strumenti/web/prova-pagina.mjs` (linea muta, motore che non arriva); suo giudizio |
