# Piano dei gate

Stati: ✅ verificato · 🟡 fatto, da verificare · ⏳ in corso · ⬜ da fare. Una riga diventa verde solo con la prova scritta accanto.

## G1, architettura ✅ superato il 22/12/2026

**Si supera quando** il progetto si apre e passa i controlli, e un aereo dagli originali arriva in Godot con parti mobili.

| Voce | Stato | Prova |
|---|---|---|
| Progetto Godot 4.8 con cartelle, proprietari e contratti | ✅ | `godot/strumenti/prova.sh`: 65 script e 11 shader compilati, 60 prove, oltre 23.000 controlli, 0 falliti (22/12) |
| Il gioco web non cambia | ✅ | `npm run build` verde dopo la modifica (22/12) |
| Architettura | ✅ | [G1-ARCHITETTURA](G1-ARCHITETTURA.md) |
| Game Design Document | ✅ | [GAME-DESIGN](GAME-DESIGN.md), [campagna](g1/campagna/GDD-CAMPAGNA.md) con controllo automatico delle date e delle fonti |
| Art Bible | ✅ | [ART-BIBLE](ART-BIBLE.md) |
| Camere e filmati sulla partita vera | ✅ | `prova_regia.gd`: aereo intero su sei schermi, orizzonte dritto in virata, origine che si sposta senza scatti; foto guardate |
| Personaggi che parlano | 🟡 | [VOLTI-PARLANTI](g1/personaggi/VOLTI-PARLANTI.md): bocca a tempo entro 5 ms, foto guardate; mancano iPhone vero e ascolto |
| Un aereo dagli originali in Godot, con parti mobili | ✅ | F6F Hellcat: dall'originale di Meshy (801.824 triangoli) a 54.224 da vicino e 2.598 da lontano; elica, alettoni, equilibratore, timone, flap, carrello e portelli si muovono dal verso giusto, lunghezza 10,28 m contro 10,24 storici; `prova_aerei.gd` 8 prove; foto guardate sui due renderer. Percorso: [PIPELINE-MODELLI](PIPELINE-MODELLI.md) |
| Volo e IA progettati | 🟡 | sul ramo del thread: volo arcade identico al gioco web, volo fisico, armi, danni e IA; 69 prove su 72 passano, restano due formazioni in virata |
| Missioni | ✅ | formato versione 2, `op3-m1`, `op3-m2`, `op3-m3` provate a secco con giocatori finti; 40 guasti messi apposta, 40 trovati |
| Mare, cielo, nuvole | 🟡 | sui due renderer, origine che si sposta senza differenze; le nuvole vanno migliorate |
| Piano piattaforme | ✅ | [PIANO-PIATTAFORME](PIANO-PIATTAFORME.md) |
| Controlli automatici nel cloud a ogni modifica | ✅ | «Prove Godot» verde su main a ogni commit; 15 guasti di struttura messi apposta, 15 trovati |

**Problemi aperti di G1**, nessuno blocca G2: apertura su iPhone e Android veri non ancora fatta; le voci non le ha ascoltate nessuno; dietro alla gamba del carrello dell'F6F resta una fessura scura quando è chiuso; l'F6F porta le insegne del 1943, per Midway serve la livrea del 1942.

## Prima di tutto: la webapp (Davide, 22/12 ore 09:26)

«per ora concentrati solo sulla web app», «ti dirò io quando fare le altre applicazioni». Il gioco Godot deve girare nel browser su tornil.it, soprattutto da iPhone. Le app per Mac, iPhone e Android restano ferme dove sono; il gioco web di oggi resta online finché quello nuovo non è all'altezza.

| Pezzo | Chi | Stato |
|---|---|---|
| Esportazione per il browser, senza thread | build | ✅ menu, hangar, apertura e volo di op3-m1 visti in Chromium a 844x390, senza errori |
| Colori, mare, cielo e nuvole col renderer del browser | mondo | 🟡 colori corretti; mancano le misure di velocità |
| Gioco diviso in pacchetti, schermata di scaricamento con «riprova» | integratore | 🟡 regola, taglio e prove fatti; da provare dentro la pagina |
| Pagina su tornil.it, accesso, scarico a pezzi, pubblicazione | «Giocare al nuovo gioco su tornil.it» | in corso |
| Tocco, tacca, audio, controller, account nel browser | interfaccia | in corso |
| Peso e memoria | tutti | partenza 109 MB contro un tetto di 70, vedi CONTRATTI sezione 11 |

**Si supera quando** Davide gioca `op3-m1` dall'iPhone su tornil.it dal menu al rapporto finale, con i numeri scritti qui: tempo della prima apertura e delle successive, memoria, fotogrammi al secondo (almeno 30), nessuna ricarica della pagina in 15 minuti. **Prove:** Chromium nel cloud, WebKit nei formati iPhone e iPad su GitHub, poi l'iPhone vero.

## G2, fetta giocabile (in corso)

**Missione `op3-m1` «Sopra l'atollo»**, Midway, 4 giugno 1942: cinque minuti, F4F contro Kate e Zero, difesa dell'atollo.

| Pezzo | Area | È pronto quando |
|---|---|---|
| F4F volabile, arcade e realistico | volo-ia, modelli | stessi numeri del gioco web per l'arcade; superfici che si muovono |
| Kate, Zero, gregario | volo-ia, modelli | la partita automatica si vince e si perde a seconda dell'abilità |
| Atollo di Midway, mare, cielo, nuvole | mondo | cinque inquadrature dell'Art Bible approvate |
| Colpi, danni, esplosioni, contraerea | effetti, volo-ia | ogni evento del nucleo ha il suo effetto e il suo suono |
| Motori, armi, radio, musica | interfaccia | nessun suono che manca o si taglia; ascoltato |
| Strumenti a schermo, tocco, tastiera, controller | interfaccia | si gioca in piedi e di lato, su tutti i formati |
| Sequenza di apertura, 10-15 secondi | regia, campagna | si salta con un tocco, finisce nel gioco senza stacco |
| Build | build | aperta su iPhone vero e su Mac; fps, memoria e calore misurati per 30 minuti |

**A che punto è (22/12, ore 09:55)**

| Pezzo | Stato | Prova |
|---|---|---|
| Battaglia della missione | ✅ | giocata nove volte dal pilota finto a difficoltà media: mira pulita 3 vittorie su 3, media 2 su 3, scarsa 1 su 3; a mani ferme si perde; cinque minuti, circa 1 ms a passo |
| Kate, Zero, Dauntless, F6F al posto dell'F4F | ✅ | dagli originali di Meshy; foto guardate; F6F con la livrea dei Marines di Midway; l'F4F vero non c'è ancora |
| Atollo di Midway, mare, cielo, nuvole | 🟡 | sole all'altezza e nella direzione vere (scarto sotto 0,6 gradi); foto guardate; nuvole del telefono rifatte, tre volte più leggere: foto guardate a mezzogiorno e all'alba |
| Colpi, danni, esplosioni, contraerea | ✅ | foto dalla partita vera: aerei che perdono pezzi e bruciano, navi che bruciano e affondano, schiuma, terra bruciata |
| Comandi, strumenti, pausa, ordini ai gregari | ✅ | prove automatiche; carrello e ordini agiscono davvero e i gregari rispondono alla radio; gli strumenti ora costano **1 chiamata di disegno, 9 quando la radio scrive** (prima 260-740, il tetto è 60), contate in una finestra vera nei cinque formati; foto dal telefono guardata |
| Audio | 🟡 | nessun suono mancante nelle prove; non ascoltato da nessuno |
| Filmato d'apertura | ✅ | si salta con un tocco, senza strumenti a schermo, finisce nella camera di gioco |
| Punto di ripresa, difficoltà, volti nel briefing | ✅ | prove automatiche e filmato guardato |
| Mac | 🟡 | M3 Pro, 2880x1800, High, 16 minuti di battaglie: **58-63 fps in ogni minuto** (0e327c5; prima 40-51 con cali a 20). Lo scatto di 115-130 ms a ogni cambio di risoluzione veniva da MetalFX «nel tempo»: misurati cinque modi, ora si usa MetalFX semplice (FSR 1 dove non c'è), che costa anche 4 ms in meno, **da rimisurare per 16 minuti**. Nel momento più pieno (0:55) la scheda chiedeva ancora 20-26 ms: le nuvole ora leggono 7-14 milioni di campioni invece di 50-149, **da rimisurare**. Memoria video 1,4 GB, primo avvio 8-9 s: rossi. A schermo Retina le tele dello schermo sono 439 MB, modelli e texture 214: tolti 32 MB di ombre dei fari che in volo non esistono, e gli aerei già visti si liberano cambiando schermata. Il volo si carica durante il briefing (`avvio/scorta.gd`): qui, senza scheda grafica, da «Vola» al volo 2,6 s invece di 5,8, **da rimisurare sul Mac** |
| iPhone e iPad | 🟡 | nei simulatori (iPhone 17 e iPad, iOS 26.5) si apre, vola e combatte senza errori, 169-173 MB di memoria video su 320; **mai su un iPhone vero** |

**Le altre missioni** (la regola è in `avvio/ambiente.gd`, l'elenco lo stampa `prova_ambiente`: una missione entra nel menu da sola quando non le manca più niente)

| Missione | Nel menu | Manca |
|---|---|---|
| `op1-m1` «Decollo sotto le bombe», Oahu | ✅ foto da telefono e iPad; 7 vinte su 8 a mano media, 0 a mani ferme | il P-40 (vola l'F6F) e il Val (vola il B5N) |
| `op1-m2` Wake | ✅ foto dal telefono; 4 su 4 | l'F4F |
| `op1-m3` Roi | ✅ foto dal telefono; 4 su 4 | l'A5M |
| `op2-m3` «La Shoho», Mar dei Coralli | ✅ foto dal telefono; 8 su 8 | la Shoho e gli incrociatori (Soryu e Fubuki al loro posto) |
| `op3-m2` siluranti di Midway | ✅ B-25 al posto del B-26 | il B-26 vero |
| `op3-m3` «Dieci e ventidue», picchiata sulle portaerei | ✅ giocata dal menu al rapporto finale sul telefono | |
| `op3-m4` «Difendere la Yorktown» | ✅ 7 su 8 | F4F, Val, incrociatore americano |
| `op1-s1` «Musica da Honolulu», Oahu | ✅ foto dal telefono; 4 su 4 | |
| `op2-m4` «Difendete la Lady Lex» | ✅ 7 su 8 | la Lexington e i Val veri |
| `op3-g2` «Il cielo lasciato scoperto», dalla parte degli Zero | ✅ foto dall'iPad; 8 su 8 a mano media, 0 a mani ferme | TBD, B-26 e F4F veri |
| `op4-m1` «Picchiata sulla Enterprise», Salomone orientali | ✅ foto dal telefono; 7 su 8, 0 a mani ferme | il Val e una corazzata americana |
| `op8-m1` «Spazzare il cielo», Saipan | ✅ foto dal telefono; 8 su 8, 0 a mani ferme |  |
| `op8-m2` «Il giorno del tiro al bersaglio», mare delle Filippine | ✅ foto dall'iPad; 6 su 8 | |
| `op3-s1` «La quarta portaerei», ricognizione | ✅ foto dal telefono; 8 su 8, 0 a mani ferme | incrociatori giapponesi |
| `op3-g1` «Scorta su Midway», dalla parte degli Zero: la guida perde carburante | ✅ 8 su 8 a bravura 0,5, 0 a mani ferme |  |
| `op4-s2` «Occhi sulla Slot», Guadalcanal, ricognizione | ✅ 8 su 8, 0 a mani ferme | navi giapponesi vere |
| `op8-g1` «La prima ondata», dalla parte degli Zero | ✅ 7 su 8, 0 a mani ferme | il B6N (vola il B5N) |
| `op7-m1` «Ombre nel tramonto», Tarawa | ✅ 7 su 8 | portaerei Independence ed Essex vere |
| `op6-g2` «Il cielo di Rabaul», dalla parte degli Zero | ✅ 8 su 8, 0 a mani ferme | navi Shigure e Haguro |
| `op7-m4` «Grandine su Truk» | | idrovolante OS2U; 7 su 8 |
| `op1-m4` Bougainville | ✅ 6 su 8 | la Lexington vera |
| `op1-s2` | ✅ col G3M vero, 7 su 8 | testi del rapporto finale |
| `op1-g1` Luzon | ✅ coi G3M, Ki-21 e P-40E veri, 7 su 8 | volo e armi del P-40 sono ancora del modello B |
| `op7-m3`, Atto 2 | ✅ |  |
| `op3-s2` «Gli incrociatori in fuga» | ✅ 8 su 8, 0 a mani ferme | incrociatori Mogami |
| `op9-g2` «Cielo sopra Luzon» | ✅ 6 su 8, 0 a mani ferme |  |
| `op2-g1` «Ultima pattuglia sulla Shoho», `op2-g2` «La scorta del mattino», dalla parte degli Zero | ✅ 7 e 8 su 8, 0 a mani ferme |  |
| `op2-m2` «La rada di Tulagi», `op2-s1` «Due portaerei, forse» | ✅ 7 e 8 su 8, 0 a mani ferme |  |
| `op4-s1` «La spiaggia di Tassafaronga», `op4-g2` «Fino al tramonto» | ✅ 6 su 8, 0 a mani ferme |  |
| `op10-m4` «Il picchetto numero 15», Okinawa | ✅ 8 su 8, 0 a mani ferme | il Val vero |
| `op10-g1` «Cielo di Chiba», dalla parte giapponese | ✅ 8 su 8, 0 a mani ferme |  |
| `op4-m4` «La notte non li salverà»: siluro, atterraggio a Henderson, bombe sul convoglio | ✅ 6 su 8, 0 a mani ferme |  |
| `op7-g2` «Sveglia a Truk», dalla parte giapponese: cinque decolli sotto gli Hellcat | ✅ 8 su 8, 0 a mani ferme |  |
| `op1-g2` «Mezzogiorno su Wake», in formazione dietro al capo | ✅ 7 su 8, 0 a mani ferme | il Wildcat (vola l'Hellcat) |
| `op10-s2` «Le piste di Kanoya» | ✅ 8 su 8, 0 a mani ferme |  |
| `op10-g2` «Fino alle dieci»: la scorta alla Yamato | ✅ 8 su 8, 0 a mani ferme | Yamato e Yahagi con ripiego; voci da registrare |
| `op2-m1` «Partenza prima del previsto»: il B-25 di Doolittle dal ponte della Hornet | ✅ 8 su 8, 0 a mani ferme | |
| `op4-m2` «Cactus, ora di pranzo»: i Betty di mezzogiorno su Henderson | ✅ 8 su 8, 0 a mani ferme | voci da registrare |
| `op4-m3` «Santa Cruz: colpire il ponte»: picchiata sulla Shokaku, poi si apponta sulla Enterprise | ✅ 7 su 8, 0 a mani ferme | Shokaku, Enterprise e Hornet vere (Soryu e Yorktown al loro posto); voci da registrare |
| `op4-g1` «La rotta lunga»: il bombardiere ferito che resta indietro | ✅ 8 su 8, 0 a mani ferme | voci da registrare |
| `op5-m1` «Fulmini sopra Buna»: il P-38 e il primo tuffo | ✅ 8 su 8, 0 a mani ferme | voci da registrare; il D3A in volo ha un ripiego |
| `op5-m3` «Il Mare di Bismarck»: la bomba che rimbalza nel fianco della nave | ✅ 8 su 8, 0 a mani ferme | voci da registrare; B-17 con ripiego |
| `op6-m2` «18 aprile»: il volo più lungo, sotto i venti metri | ✅ 8 su 8, 0 a mani ferme | voci da registrare |
| `op6-s2` «Ombrello su Torokina»: chi lascia la quota per la spiaggia | ✅ 8 su 8, 0 a mani ferme | voci da registrare; il D3A ha un ripiego |
| `op6-s1` «Le batterie di Bibilo Hill»: scegliere il fumo che nasce per ultimo | ✅ 8 su 8, 0 a mani ferme | voci da registrare |
| `op9-s1` «Il campo di Tacloban»: il P-38 e la pista di fango | ✅ 8 su 8, 0 a mani ferme | voci da registrare |
| `op9-s2` «Guardia sul golfo»: si contano gli amici che rientrano | ✅ 7 su 8, 0 a mani ferme | voci da registrare |
| `op9-m1` «L'incursione da Luzon»: aspettare sopra il cerchio finché si rompe | ✅ 8 su 8, 0 a mani ferme | voci da registrare |
| `op9-g1` «Venti Zero per l'esca»: Capo Engaño dalla parte giapponese | ✅ 7 su 8, 0 a mani ferme | voci da registrare |
| `op2-s2` «L'occhio sopra la flotta» | ✅ 8 su 8, 0 a mani ferme | l'idrovolante H6K (vola il G4M) |

**Si supera quando** tutto questo gira nel browser dell'iPhone di Davide con i numeri scritti sopra, e Davide l'ha provata. L'app sul Mac e sull'iPhone conta di nuovo quando Davide lo dice. Le parti che non hanno bisogno di Davide vanno avanti comunque.

## G3, grafica dell'Atto 1 (le parti che non aspettano G2 sono già in corso)

**Obiettivo:** le 32 missioni delle operazioni 1-4 si vedono con mezzi, luoghi e tempo giusti, su telefono e Mac, dentro i tetti di `profili/`.

| Attività | Area | Prova | Si accetta quando |
|---|---|---|---|
| Aerei che si pilotano: F4F, SBD, TBF, P-40, B-25, A6M (F4U e F6F per il resto) | aerei | foto da vicino, in cabina e a 300 m; triangoli e memoria | originale Meshy o gratuito con licenza, superfici e carrello che si muovono, cabina sua |
| Aerei che si incontrano: D3A, G4M, TBD, B-26, G3M, Ki-21, A5M | aerei | come sopra, senza cabina | nessun ripiego con un aereo che nel mese della missione non volava |
| Navi: incrociatori pesanti e leggeri, trasporto, portaerei Lexington, sommergibile | modelli | foto da vicino, da lontano, mentre affondano | niente ripieghi visibili sotto i 2 km |
| Basi: aerei fermi, hangar, depositi, radio | modelli | foto di Oahu, Roi, Midway, Wake | `AmbienteMissione.manca()` vuoto per le operazioni 1-4 |
| Mappe: Luzon, Guadalcanal con Tulagi | isole | foto alle ore delle missioni | posizione e quote da dati pubblici con licenza |
| Nuvole, alba e tramonto, notte, rovesci | mondo, effetti | foto e misura sul Mac | op3-m1 a 0:55 sotto 16,7 ms; niente nuvole nere né «di cartone» sul telefono |
| Cinque inquadrature dell'Art Bible per ogni luogo | mondo | foglio di foto | guardate e scritte in `docs/godot/` |

**Problemi noti:** crediti Meshy 324, senza acquisti (circa dieci modelli): prima la raccolta gratuita, poi i ripieghi che non mentono sull'epoca.

## G4, la campagna si gioca (missioni già in corso in tre thread)

**Obiettivo:** 80 missioni, dal primo giorno all'ultima rotta, con tre modi di volare e una carriera che ricorda.

| Attività | Area | Prova | Si accetta quando |
|---|---|---|---|
| Missioni: 54 su 80 scritte, 53 nel menu | campagna (Atto 1), Atto 2, Atto 3, Mar dei Coralli | a secco, otto semi nel motore vero, dal menu al rapporto finale | ogni missione: almeno 6 vittorie su 8 a mano media, zero a mani ferme, un gesto che le altre non hanno |
| Volo arcade, realistico e su misura | volo-ia | contro i dati storici di ogni aereo | la scelta cambia davvero stallo, coppia e danni, e si spiega in una riga |
| Danni completi | volo-ia, effetti | ogni parte si rompe, si vede e si sente nei comandi | motore, ali, code, comandi, serbatoi, pilota |
| Partenza e ritorno: pista e ponte che si muove | volo-ia, modelli | decollo e appontaggio in due missioni | mancare i cavi non è la fine |
| Dodici tipi di missione (`tipo` e `tipo2` in `campagna.json`) | campagna, motore | una missione provata per tipo | ogni tipo ha almeno una missione giocata nel motore vero |
| Carriera: gradi, aerei che si aprono, compagni che restano o cadono | interfaccia, personaggi | prova che salva, chiude e riapre | nessun progresso perso cambiando versione |
| Voci, volti, filmati d'apertura delle missioni nuove | personaggi | nessuna battuta muta | come `op3-m1` |
| Mappe: Guadalcanal, Luzon, Truk, Saipan e Tinian fatte, foto guardate da chi le ha fatte; anche Rabaul, Buin, Torokina e cinque luoghi della Nuova Guinea; restano Tokyo, Leyte, Iwo Jima, Tarawa, Kyushu | isole | foto | come in G3 |

## Dopo

| Gate | Contenuto | Criterio |
|---|---|---|
| G5 | account, salvataggi, classifiche con replay | prove di errore, sessione scaduta e cambio account |
| G6 | iPhone, iPad, Android | provate su dispositivi veri |
| G7 | Mac, Windows, controller, Steam | build aperte, pagina Steam pronta |
| G8 | collaudo di funzioni, grafica, prestazioni, stabilità | rapporto senza difetti gravi |
| G9 | licenze, audio e modelli definitivi, trailer di 15 secondi | versione candidata |
