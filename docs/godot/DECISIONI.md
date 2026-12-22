# Registro delle decisioni

## Prese da Davide

| Data | Decisione | Conseguenza |
|---|---|---|
| 21/12 | Il gioco passa a Godot, con gate da G0 a G9 | il gioco web resta online, congelato |
| 22/12 | Campagna dal **1941 al 1945** | aerei e navi compaiono alla data giusta |
| 22/12 | Modelli **Meshy, rifiniti in Blender** | mai modelli costruiti in codice |
| 22/12 | Il repository **resta pubblico** | entrano solo risorse che si possono ripubblicare: niente brani Pixabay, niente modelli Sketchfab senza permesso |
| 22/12 | Account Apple a pagamento: **mai per ora** | su iPhone si installa dal Mac, ogni 7 giorni; niente TestFlight |
| 22/12 | Avanti da un gate all'altro senza chiedere, «per bene» | ogni gate si chiude solo se verificato |
| fino al 18/12 | Dogfight pulito, niente cartelli in volo, hangar 3D, proporzioni vere | valgono anche in Godot |

## Prese nel progetto, si possono cambiare

| Decisione | Perché | Si rivede |
|---|---|---|
| Scelte di architettura A1-A11 | [G1-ARCHITETTURA](G1-ARCHITETTURA.md), capitolo 2 | A2, solo se la misura su iPhone lo impone |
| G2 è la missione `op3-m1` «Sopra l'atollo», Midway, 4 giugno 1942 | ha insieme isola, mare, volo, combattimento e radio | no |
| Il primo aereo della catena è l'F4U, ma in missione si vola con l'F4F | l'F4U ha già l'originale migliore; a Midway nel 1942 non c'era | no |
| ~~Nessuna versione Godot per browser~~ superata il 22/12 da «Prima la webapp» | verrebbe più povera del gioco di oggi: non è andata così | chiusa |
| Niente multigiocatore nella prima versione | raddoppia lavoro e rischi | dopo G9 |
| Camera da dietro più bassa: orizzonte a due quinti, aereo poco sotto il centro | nel gioco web l'orizzonte stava a un quarto e si vedeva soprattutto mare; così il nemico ha il cielo dietro | quando Davide prova G2 |
| Voce inglese per gli americani e giapponese per i giapponesi, sottotitoli in sette lingue | più credibile, e le voci libere in altre lingue sono poche | quando Davide ascolta |
| Denti e interno della bocca aggiunti in Blender, non da Meshy | Meshy fa solo la superficie esterna; si vedono per istanti | se a Davide non bastano |
| La risoluzione del 3D si adatta da sola in volo per tenere 60 fotogrammi (`comune/risoluzione.gd`); gli strumenti restano sempre nitidi | sul Mac di Davide a schermo intero la battaglia girava a 40-51 e a 20 vicino alle nuvole grandi; a due terzi con MetalFX o FSR2 l'immagine è quasi uguale | quando ci sono i numeri del «dopo» |
| In High rilievo e materiali dei mezzi a 2048, colore a 4096; tutto pieno in Ultra e nell'hangar | memoria video del Mac a 1,2-1,5 GB contro un tetto di 700 MB | insieme alla misura |
| Carrello: ogni aereo col suo tempo, dai manuali dove ci sono | uno solo per tutti era finto; Val e Claude lo avevano fisso | i valori segnati [DA VERIFICARE] nelle schede |
| Una missione si pubblica anche senza voci: `prova_testi_e_voci_uguali` elenca le battute mute e quelle con il testo cambiato, e le registra `strumenti/personaggi/missioni.py` | cinque thread scrivono missioni insieme e le voci arrivano dopo; così nessuna manca di nascosto e nessuno si ferma | no |
| In volo la risoluzione del 3D scende soltanto; quella trovata si ricorda e il volo dopo parte da lì | ogni cambio ferma il gioco 130 ms (Mac, 14 volte su 14) | con la misura dei cinque modi di ingrandire |
| Una missione con bersagli a terra senza modello resta fuori dal menu (tranne i serbatoi di Midway, che si riconoscono dal fuoco) | un bersaglio invisibile è peggio di una missione che manca | quando arrivano i modelli |
| Il TBF fa le veci del TBD nella missione della picchiata; il Tipo 91 quelle del siluro Mk 13 | si vedono da lontano, e i modelli giusti mancano | scelta dei modelli al mattino |
| Chi resta fuori dall'area più di un minuto dopo il richiamo perde la missione | prima non succedeva niente | no |
| Ingrandimento del 3D: MetalFX semplice su Apple, FSR 1 altrove, sopra il TAA del motore | cinque modi misurati sul Mac: i modi «nel tempo» costano 3-4 ms in più e MetalFX nel tempo ferma il gioco 115 ms a ogni cambio | se in movimento sfarfalla |
| Il B-25 fa le veci del B-26 nella missione dei siluranti di Midway | stesso ruolo e stessa mole, i quattro B-26 passano lontani | quando arriva il B-26 |
| Musica: brani nuovi con licenza che permette di ripubblicarli | il repository è pubblico | G4 |
| **Prima la webapp**: il gioco nuovo si fa per il browser su tornil.it, le app dopo (Davide, 22/12 09:24-09:26) | parole sue: «per ora concentrati solo sulla web app», «ti dirò io quando fare le altre applicazioni» | la riapre Davide |
| Nel browser il gioco si scarica a pacchetti: partenza, mappa, mezzi e voci della missione scelta | intero pesa circa 800 MB, una missione molto meno; un aereo o una mappa già presi non si riscaricano | coi limiti misurati su iPhone |
| Nel browser: filtro delle texture a 2 livelli, niente ombre del sole, colori rifatti per somigliare al Mac | sono le tre cose che costano di più su un telefono e si notano di meno in volo | coi limiti misurati su iPhone |
| Un aereo con meno armi del solito si dichiara con `versione` nella scheda dell'aereo (il B-25 di Doolittle), non elencando torrette mute nella missione | erano due modi per la stessa cosa, e il secondo non toglieva la canna dal modello | no |
| Si pubblica sul web a giri piccoli e frequenti: una prova completa per giro, le correzioni ai giochi già online prima delle missioni nuove | chiesto da Davide il 22/12 alle 10:48 | no |
| Classifica dei punti di carriera accesa e «amichevole» (scelta di Davide sulla scheda, 22/12 11:12) | i punti li manda il gioco: un baro può falsarli, quindi non dà premi | se serve una classifica vera, i conti li fa il server |
| Radio scritta (sottotitoli) accesa dalla prima partita, anche per chi ha già giocato (scelta di Davide sulla scheda, 22/12 11:48) | in volo sono al massimo due righe, solo mentre la radio parla | si spegne dalle opzioni |
| Senza BOOST né freno il motore tiene da solo la distanza da chi si ha davanti (volo arcade) | giocando col pollice: BOOST e FIRE li preme lo stesso dito, e un Wildcat a crociera non raggiungeva i bombardieri | col volo realistico la manetta resta di chi gioca |
| Col volo semplice, su facile e medio, chi gioca non muore di colpo: una parte che cede resta appesa 3 secondi, la fiamma si spegne picchiando, un serbatoio bucato rallenta e non ferma, sfiorare un compagno è una botta (regole 15) | giocando ogni missione coi pollici: si moriva sani in 2-8 secondi senza un avviso, e il motore si fermava un minuto e mezzo dopo un colpo | su difficile e col volo realistico no |
| Le case vere di Tokyo e Kanoya viaggiano in un pacchetto loro (`citta-tokyo`, 0,75 MB) | le usano due mappe | no |
| Dopo il salto di `op4-m3` si segna la Hornet, poi la Enterprise quando la prima chiama | è la storia: si torna a casa e casa brucia | no |
| Nel browser la pagina dà a Godot programmi vuoti al posto dei quattro per materiale che prepara e non usa mai (`strumenti/web/programmi.js`) | 104 su 186: due terzi di ciò che il telefono compila prima del menu | a ogni versione nuova di Godot si rileggono le due funzioni scritte in testa al file |
| Nel browser i valori «flat» degli shader si leggono dal primo vertice | è come lavorano le schede Apple; su iOS 18 fino al 18.4 evita di perdere la grafica (WebKit 286297) | no |
| Il G4M fa le veci di G3M e Ki-21 finché non arrivano | bimotori giapponesi della stessa epoca e mole, visti da qualche centinaio di metri | quando arrivano i modelli |

## Da chiedere a Davide

Si raccolgono qui e si chiedono con le schede da toccare, mai con un elenco.

- *(nessuna aperta che fermi il lavoro)*

- 22/12 22:30, undicesimo giro: la battaglia di sfondo (`effetti/sfondo/`) è ammessa in `permessi.json` (scie e polvere sono effetti; i `.res` sono copie ridotte di modelli veri, non forme costruite in codice). Radio da terra 250-3600 Hz, da aereo 220-3800 Hz: senza distorsione, e da terra la banda resta più stretta.
