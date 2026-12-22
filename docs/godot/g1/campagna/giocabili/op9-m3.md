# op9-m3 · Capo Engaño

*THE LAST CARRIERS. Mare delle Filippine, al largo di Capo Engaño, 25 ottobre 1944. Le 8:20 del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Metti una bomba sul ponte della portaerei piccola.** Zittire prima un cacciatorpediniere di scorta con le mitragliatrici, per aprire il varco alla picchiata sulla portaerei e ai siluranti.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | giocatore | Quattro Hellcat con le bombe sotto la pancia, nella luce bassa del mattino. In fondo, piccole, le scie della flotta. Suono: motori regolari, la voce del capo dell'attacco. |
| 3.6-7.0 | nave_1 | La portaerei piccola da vicino: il ponte è lungo, pulito e vuoto. Suono: vento, macchine lontane, nessuna voce. |
| 7.0-10.6 | nave_2 | Il cacciatorpediniere di prua, che taglia l'onda accanto a lei: è quello da far tacere. Suono: la prua nell'acqua, il campanello dei cannoni. |
| 10.6-15.0 | giocatore | Dietro al giocatore: davanti, le navi. La camera si ferma dove comincia il gioco. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | 5300, 14300 | 2800 | 35 | 112 | il giocatore |
| due | 1 f6f | -60, +70, +10 da giocatore |  |  |  | segui giocatore |
| coppia | 2 f6f | -420, -160, +60 da giocatore |  |  |  | segui giocatore |
| avenger | 3 tbf | 7300, 17900 | 400 | 65 | 72 | rotta |
| zero_a | 4 a6m | 8000, 10200 | 3600 | 218 | 112 | attacca giocatore, due, coppia |
| zero_b | 3 a6m | 12900, 11900 | 1700 | 265 | 120 | attacca avenger |
| zero_c | 2 a6m | 13150, 11650 | 2050 | 265 | 120 | attacca giocatore, due |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| zuiho | portaerei | 9000, 9000 | 290 | 24 |
| akizuki | cacciatorpediniere | 8360, 10470 | 290 | 24 |
| zuikaku | portaerei | 11440, 9890 | 290 | 24 |
| oyodo | incrociatore | 7700, 7500 | 290 | 24 |
| wakatsuki | cacciatorpediniere | 13300, 11500 | 290 | 24 |
| ise | corazzata | 12000, 7700 | 290 | 24 |

Finché manca il modello giusto: `akizuki` usa `fubuki`, `oyodo` usa `nagara`, `ise` usa `haruna`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: ponte |  |
| 0:01 |  | coordinatore: «Eccole. Quattro portaerei. Hellcat, la piccola è vostra.» |
| 0:06 |  | due: «E la grande?» |
| 0:09 |  | coordinatore: «La grande tocca agli Avenger. Quella era a Pearl Harbor.» |
| 0:15 |  | due: «Zero, davanti e in alto! Sono quattro!» |
| 0:15 | comincia la fase duello |  |
| 0:21 |  | io: «Le bombe restano attaccate. Senza, siamo venuti per niente.» |
| 0:25 | cade zero_a (giocatore) |  |
| 0:25 |  | due: «Uno giù! Lascialo, ce n'è un altro dietro!» |
| 0:36 |  | io: «Quattro. Per una flotta intera.» |
| 0:39 | cade zero_a (due) |  |
| 0:39 | cade zero_a (giocatore) |  |
| 0:43 |  | coordinatore: «Ci sono proprio sopra. I ponti sono vuoti. Neanche un aereo.» |
| 0:49 | comincia la fase contraerea |  |
| 0:49 | punto di ripresa |  |
| 0:49 | nuovo obiettivo: zittisci |  |
| 0:49 |  | due: «Quel cacciatorpediniere! Spara più di tutti gli altri messi insieme! Prima lui!» |
| 0:55 |  | avenger: «Qui Avenger. Con quello sveglio non si passa. Giriamo in tondo.» |
| 1:11 | il giocatore mitraglia akizuki |  |
| 1:11 |  | io: «Scintille, lungo tutto il fianco. Lui continua a sparare.» |
| 1:16 |  | due: «Ti ha preso di mira! Te l'ho detto, prima il cacciatorpediniere!» |
| 1:20 |  | due: «Metà dei cannoni tace! Girati, ancora una volta!» |
| 1:25 |  | due: «Sta zitto. Ecco la porta!» |
| 1:26 | il giocatore mitraglia akizuki |  |
| 1:26 | punto di ripresa |  |
| 1:26 | comincia la fase picchiata |  |
| 1:26 | obiettivo riuscito: zittisci |  |
| 1:29 |  | coordinatore: «Avenger, adesso! Hellcat, su. E poi giù dritti su di lei.» |
| 1:33 |  | due: «Alto basta. Rovesciati e metti il muso sul ponte.» |
| 1:48 |  | io: «Adesso!» |
| 1:50 |  | io: «È andata.» |
| 1:50 | il giocatore sgancia su zuiho |  |
| 1:54 |  | io: «Su, su, su!» |
| 1:55 | nave colpita zuiho (giocatore) |  |
| 1:55 | comincia la fase copertura |  |
| 1:55 | punto di ripresa |  |
| 1:55 | obiettivo riuscito: ponte |  |
| 1:56 |  | due: «Sul ponte! In pieno!» |
| 1:59 |  | io: «Un buco nel ponte, e non brucia niente. Lassù non c'era niente da bruciare.» |
| 2:08 |  | due: «Il cacciatorpediniere! È saltato in aria! Chi l'ha preso?» |
| 2:08 | nave colpita akizuki (copione) |  |
| 2:08 | nave colpita akizuki (copione) |  |
| 2:08 | nave colpita akizuki (copione) |  |
| 2:08 | bersaglio perso: akizuki |  |
| 2:12 |  | coordinatore: «Nessuno lo sa.» |
| 2:25 |  | avenger: «Siluri in acqua. Usciamo.» |
| 2:30 |  | coordinatore: «Zero, dal sole! Cinque! Vogliono gli Avenger!» |
| 2:30 | entra zero_b |  |
| 2:30 | entra zero_c |  |
| 2:30 | nuovo obiettivo: copri |  |
| 2:50 |  | avenger: «Ce li abbiamo dietro! Hellcat, dove siete?» |
| 3:03 |  | avenger: «Siamo a pelo d'acqua! Più giù di così non si va!» |
| 3:18 |  | due: «Vira più stretto di te! Allontanati in salita e tornagli addosso!» |
| 3:42 |  | avenger: «Se ne vanno! Tornano indietro!» |
| 3:42 | obiettivo riuscito: copri |  |
| 3:46 |  | io: «Indietro dove? I ponti glieli abbiamo appena bucati noi.» |
| 3:51 |  | coordinatore: «Tutti a casa. La prossima ondata sta già arrivando.» |
| 3:51 | comincia la fase casa |  |
| 3:51 | esito: vittoria |  |
| 3:53 | nave colpita zuikaku (copione) |  |
| 3:55 |  | avenger: «Colpita! Abbiamo colpito la grande!» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:54 | 0 | 5% | 0 |
| scarso | vittoria | 4:16 | 2 | 58% | 2 |
| medio | vittoria | 3:59 | 2 | 80% | 3 |
| bravo | vittoria | 3:59 | 3 | 89% | 3 |
| asso | vittoria | 3:59 | 3 | 97% | 3 |
| salta_la_scorta | vittoria | 5:04 | 2 | 5% | 1 |
| sprecone | sconfitta | 3:49 | 2 | 80% | 0 |
| riparatore | vittoria | 4:13 | 6 | 80% | 2 |
| abbandona | vittoria | 3:38 | 2 | 80% | 2 |
| abbattuto | sconfitta | 2:05 | 2 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: La prima ondata della Task Force 38 attaccò le portaerei di Ozawa il 25 ottobre 1944, dalle otto del mattino. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-038/h-038-2.html) [F30](http://www.combinedfleet.com/Zuiho.htm)
- `navi.zuiho`: Alle 08:35 la Zuiho prese una bomba sulla parte dietro del ponte di volo, dopo tre cadute vicino alla poppa: il ponte si gonfiò, ci fu un piccolo incendio e per poco tempo il timone non rispose. [F30](http://www.combinedfleet.com/Zuiho.htm)
- `navi.akizuki`: L'Akizuki era fra le navi che proteggevano Zuikaku e Zuiho: alle 08:42 prese fuoco durante un attacco alla Zuiho, alle 08:50 esplose, e affondò alle 08:56. [F31](https://www.combinedfleet.com/akizuk_t.htm)
- `navi.ise`: Intorno a Zuikaku e Zuiho c'erano la Ise, la Oyodo, l'Akizuki e la Wakatsuki. [F31](https://www.combinedfleet.com/akizuk_t.htm)
- `navi.zuikaku`: Gli aerosiluranti arrivarono dai due lati alle 08:30; alle 08:37 un siluro colpì la Zuikaku dietro, sul fianco sinistro. [F32](http://www.combinedfleet.com/Zuikak.htm)
- `gruppi.zero_a.quanti`: La Zuikaku aveva fatto partire tredici caccia in tutto: qui sono nove. [F32](http://www.combinedfleet.com/Zuikak.htm)
- `inneschi.ponti_vuoti`: I piloti americani si stupirono di non vedere aerei né in volo né sui ponti: una quindicina in tutto difendeva la flotta. [F33](https://www.history.navy.mil/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1944/battle-of-leyte-gulf/calmness-courage-and-efficiency.html)
- `inneschi.alla_oyodo`: Alle 08:48 la Oyodo fu colpita da una bomba, e quel giorno anche da due razzi di Hellcat cacciabombardieri. [F34](http://www.combinedfleet.com/oyodo_t.htm)
- `inneschi.dove_vanno`: Nove caccia giapponesi di pattuglia finirono in mare: la Chitose era affondata, la Chiyoda ferma, la Zuikaku troppo lenta per riprenderli. [F32](http://www.combinedfleet.com/Zuikak.htm)
- `giocatore.carico`: Lo Hellcat poteva portare una bomba da 500 libbre sotto la fusoliera e bombe da 100 sotto le ali; che i caccia del VF-15 lo facessero quel mattino non è documentato. [F35](https://www.history.navy.mil/content/dam/nhhc/research/histories/naval-aviation/naval-aircraft/pdfs/f6f-5.pdf)

**Inventato per il gioco:**

- La picchiata di questo Hellcat contro la Zuiho e il suo carico: una bomba da 500 libbre e due da 100
- Il mitragliamento dell'Akizuki che apre il varco: le fonti non dicono chi la colpì, e nel gioco resta senza risposta
- Posizioni, rotta e contraerea delle navi; i nove Zero e il loro arrivo sugli Avenger in uscita
- Tutte le voci
