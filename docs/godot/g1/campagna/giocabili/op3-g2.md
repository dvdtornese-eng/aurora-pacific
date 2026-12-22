# op3-g2 · Il cielo lasciato scoperto

*THE SKY ABOVE. A nord-ovest di Midway, 4 giugno 1942. Verso le 7:10.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Fai la guardia alle portaerei fino all'ultima ondata: nessuna deve prendere due siluri.** Difendere senza che nessuno ti guidi: sono le nuvole nere dei cannoni di scorta a dire da che parte arrivano. E ogni volta che scendi, il cielo sopra le portaerei resta vuoto.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | nave_1 | La Kaga da prua e dall'alto: ponte lungo e nudo, il disco rosso, la torre piccola. È casa. Suono: turbine, vento sul ponte, un fischietto. |
| 3.4-6.4 | gregario_1 | Il capo di profilo: si batte due dita sulla cuffia, scuote la testa, indica gli occhi e poi il mare. Suono: motore, e dentro il fruscio della radio una sillaba ogni tanto. |
| 6.4-9.6 | nave_5 | Un caccia di scorta, dal pelo dell'acqua, con l'est alle spalle: i cannoni sparano e lontano, bassi, si aprono fiocchi neri. È il segnale. Suono: due colpi secchi, l'eco sull'acqua. |
| 9.6-12.0 | nemico_1 | Il primo silurante, da davanti e da sotto: pancia larga, il portello chiuso, il mare vicinissimo. Dietro di lui, più in là, sagome con due motori. Sopra di loro nessuno. Suono: un motore stellare grosso, basso. |
| 12.0-15.0 | giocatore | Dietro al giocatore: a destra il capo batte le ali e comincia a scendere, in fondo le nuvole nere sul mare. La camera si ferma dove comincia il gioco. Suono: solo il motore, e un respiro. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -600, -300 | 2200 | 90 | 95 | il giocatore |
| capo | 1 a6m | +45, +34, +4 da giocatore |  |  |  | rotta |
| tre | 1 a6m | -35, -50, +6 da giocatore |  |  |  | segui capo |
| altri | 2 a6m | -300, +420, +120 da giocatore |  |  |  | segui capo |
| sei_nuovi | 2 tbf | 8400, -1600 | 200 | 270 | 78 | silura akagi |
| bimotori | 2 b26 | 9000, -800 | 220 | 270 | 82 | silura akagi |
| planata | 5 sbd | 5700, -7000 | 1500 | 278 | 78 | picchiata hiryu |
| da_sud | 3 tbd | -3300, 2900 | 260 | 15 | 62 | silura kaga |
| sul_fianco | 3 tbd | 3240, -300 | 260 | 280 | 62 | silura kaga |
| ultimi | 3 tbd | 800, 700 | 500 | 340 | 60 | silura hiryu |
| scorta | 3 f4f | -300, +200, +700 da ultimi |  | 340 | 90 | scorta ultimi |
| dall_alto | 5 sbd | -7200, 1900 | 4400 | 45 | 88 | picchiata kaga |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| kaga | portaerei | 0, 0 | 300 | 26 |
| akagi | portaerei | 2400, -2200 | 300 | 26 |
| hiryu | portaerei | 900, -6200 | 300 | 26 |
| haruna | corazzata | -3600, 2600 | 300 | 26 |
| scorta_est | cacciatorpediniere | 5600, -900 | 300 | 26 |
| scorta_sud | cacciatorpediniere | 1200, 3000 | 300 | 26 |

Finché manca il modello giusto: `tbd` usa `tbf`, `b26` usa `b25`, `f4f` usa `f6f`, `hagikaze` usa `fubuki`, `maikaze` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase prima_ondata |  |
| 0:00 | nuovo obiettivo: guardia |  |
| 0:00 |  | io: «Eccola, la Kaga. Da quassù casa mia sembra un tagliere.» |
| 0:07 |  | io: «Nuvole nere, a est. La scorta spara. C'è qualcuno laggiù, basso.» |
| 0:07 | fa un segno (ali): capo |  |
| 0:14 |  | capo: «Siluranti! A est! Sul mare! Giù!» |
| 0:32 |  | io: «Due hanno due motori, e un siluro sotto la pancia. E questi che cosa sono?» |
| 0:52 | cade sei_nuovi (giocatore) |  |
| 0:52 |  | tre: «È caduto! Due, l'hai preso!» |
| 0:58 |  | io: «Non hanno caccia. Nemmeno uno. E vengono avanti lo stesso.» |
| 1:02 | cade sei_nuovi (capo) |  |
| 1:22 |  | capo: «Basta! Su! Tutti su!» |
| 1:22 | comincia la fase risalita |  |
| 1:22 | entra planata |  |
| 1:28 |  | io: «Ha ragione. Siamo tutti a pelo d'acqua, e il tetto è aperto.» |
| 1:36 |  | io: «Di nuovo. Nuvole a est, stavolta più alte. Vanno verso la Hiryu.» |
| 1:36 | comincia la fase seconda_ondata |  |
| 1:36 | nuovo obiettivo: bombe |  |
| 1:51 |  | tre: «Due, il motore scotta! Non sale!» |
| 2:08 |  | capo: «Bombardieri! Sulla Hiryu! Scendono adesso!» |
| 2:14 | cade planata (giocatore) |  |
| 2:18 | cade planata (altri) |  |
| 2:44 | cade planata (giocatore) |  |
| 2:52 |  | io: «Sganciano. La Hiryu è sparita dietro l'acqua. Non la vedo più.» |
| 2:59 | comincia la fase tregua |  |
| 3:00 |  | io: «La Hiryu corre ancora, intera. Adesso respira. Respira.» |
| 3:00 | obiettivo riuscito: bombe |  |
| 3:05 | comincia la fase terza_ondata |  |
| 3:05 | entra da_sud |  |
| 3:05 | entra sul_fianco |  |
| 3:05 | punto di ripresa |  |
| 3:05 |  | io: «Nuvole a sud. Bassi, di nuovo. Quelli vanno sulla Kaga. Su casa mia.» |
| 3:13 |  | capo: «Due gruppi! Quelli a sud sono miei! Due, quelli sul fianco! A est!» |
| 3:13 | nuovo obiettivo: fianco |  |
| 3:23 |  | io: «Cento nodi, con quel peso sotto. Aerei vecchi. E di nuovo senza scorta.» |
| 3:41 |  | io: «La Kaga gli mostra la poppa. Così. Falli correre.» |
| 3:54 | cade da_sud (capo) |  |
| 3:54 | cade sul_fianco (giocatore) |  |
| 4:01 |  | tre: «Perché non girano? Due, perché non gira nessuno?» |
| 4:07 |  | io: «Una scia in acqua. Guarda la prua. Guarda la prua…» |
| 4:11 |  | io: «Sparano anche all'indietro. Mai restargli in coda. Di fianco, e via.» |
| 4:24 | cade sul_fianco (giocatore) |  |
| 4:36 | comincia la fase quarta_ondata |  |
| 4:36 | entra ultimi |  |
| 4:36 | entra scorta |  |
| 4:36 | obiettivo fallito: fianco |  |
| 4:41 |  | capo: «Ancora! A sud-est! Hanno i caccia! Tutti con me!» |
| 4:54 |  | io: «Tutti dalla stessa parte. Come i bambini dietro a un pallone.» |
| 4:54 | entra dall_alto |  |
| 5:08 | cade ultimi (giocatore) |  |
| 5:08 |  | io: «Aspetta. Sopra la Kaga… chi è rimasto, sopra la Kaga?» |
| 5:35 | nave colpita kaga (sul_fianco) |  |
| 5:35 | comincia la fase silenzio |  |
| 5:35 |  | io: «No. Una colonna bianca contro la Kaga. Si piega… tiene. Tiene ancora.» |
| 5:37 | comincia la fase allarme |  |
| 5:38 | cade ultimi (giocatore) |  |
| 5:39 | obiettivo riuscito: guardia |  |
| 5:39 | esito: vittoria |  |
| 5:41 |  | altro: «In alto! Guardate in alto! Vengono giù sulla Kaga!» |
| 5:52 | nave colpita kaga (copione) |  |
| 5:52 | nave colpita kaga (copione) |  |
| 5:52 | nave colpita kaga (copione) |  |
| 5:52 | nave colpita kaga (copione) |  |
| 5:56 |  | io: «Una. Due. Tre. Quattro. Da qui non si sente niente.» |
| 6:01 | nave colpita akagi (copione) |  |
| 6:05 |  | io: «Da qualche parte devo atterrare. È rimasto un ponte solo.» |
| 6:08 | cade ultimi (giocatore) |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 5:46 | 0 | 100% | 0 |
| scarso | sconfitta | 5:46 | 4 | 57% | 0 |
| medio | vittoria | 6:12 | 8 | 73% | 2 |
| bravo | vittoria | 5:35 | 12 | 87% | 3 |
| asso | vittoria | 5:16 | 16 | 96% | 3 |
| basso | vittoria | 6:14 | 7 | 78% | 2 |
| in_alto | sconfitta | 5:46 | 0 | 89% | 0 |
| altro_lato | sconfitta | 5:46 | 4 | 79% | 0 |
| abbattuto | sconfitta | 3:54 | 2 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: La Kaga avvista gli attaccanti da 90 gradi alle 07:00; i siluranti da Midway arrivano poco dopo, i Marine verso le 08:00, i TBD dell'Enterprise alle 09:38, quelli della Yorktown verso le 10:10, i picchiatori alle 10:22. Qui sono sei minuti. [F14](https://www.combinedfleet.com/kaga.htm) [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html)
- `contraerea.segnale_est`: Senza radar, con pochi apparecchi radio e poco affidabili, le navi ai bordi della flotta sparavano con i cannoni principali verso chi arrivava: spesso era il solo modo per dire ai caccia dove andare. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F28](https://www.usni.org/magazines/naval-history/1992/june/radar-and-air-battles-midway)
- `giocatore`: In volo contro i primi siluranti c'erano circa trenta Zero di quattro portaerei. Qui cinque, che non atterrano mai: quelli veri avevano sessanta colpi per cannone e dovevano tornare spesso a bordo. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F29](https://www.combinedfleet.com/NWCReviewMidwayArticle.pdf)
- `gruppi.sei_nuovi.quanti`: Sei TBF, al loro primo combattimento, senza scorta. Qui due. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html)
- `gruppi.bimotori.quanti`: Quattro B-26 dell'esercito con un siluro ciascuno, arrivati quasi insieme ai TBF. Qui due. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html)
- `inneschi.mai_in_coda`: I primi due aerei a cadere furono Zero: uno colpito da un TBF, uno da un B-26. Le mitragliatrici da 7,7 facevano poco e per colpire con i cannoni bisognava restare fermi più a lungo, sotto il tiro dei mitraglieri. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html)
- `gruppi.planata`: Sedici SBD dei Marine contro la Hiryu, in planata e non in picchiata perché i piloti avevano poche ore su quell'aereo; sei abbattuti, nessuna bomba a segno. Qui cinque, e una può colpire. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F14](https://www.combinedfleet.com/kaga.htm)
- `inneschi.scotta`: In quel momento c'erano in volo solo nove Zero. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html)
- `gruppi.sul_fianco`: Quattordici TBD dell'Enterprise si divisero per attaccare la Kaga sui due lati. La nave si allontanò, costringendoli a inseguirla, e schivò tutti i siluri; ne caddero nove o dieci. Qui sei. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F14](https://www.combinedfleet.com/kaga.htm)
- `inneschi.cento_nodi`: Con il siluro Mk 13 si sganciava a non più di 100 nodi e 100 piedi. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html)
- `inneschi.nessuno_gira`: I quindici TBD della Hornet, arrivati per primi e senza caccia, furono abbattuti tutti. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html)
- `gruppi.ultimi`: Dodici TBD della Yorktown da sud-est verso Hiryu e Soryu, con sei Wildcat. Qui tre e tre. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F10](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-7.html)
- `inneschi.tutti_la`: La pattuglia si spostò quasi tutta verso sud-est: la copertura si perse di lato, più che in altezza. NHHC la paragona al calcio dei bambini piccoli, tutti dietro alla palla. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F30](https://www.usni.org/magazines/naval-history-magazine/2022/june/timeless-battle-evolving-interpretations)
- `gruppi.dall_alto`: Gli SBD dell'Enterprise arrivarono da sud-ovest, quelli della Yorktown da nord-est. Le navi li segnalarono quando i caccia non facevano più in tempo a salire. [F30](https://www.usni.org/magazines/naval-history-magazine/2022/june/timeless-battle-evolving-interpretations) [F28](https://www.usni.org/magazines/naval-history/1992/june/radar-and-air-battles-midway)
- `inneschi.kaga_brucia`: Quattro bombe a segno e cinque vicine sulla Kaga. [F31](https://www.history.navy.mil/content/dam/nhhc/browse-by-topic/War%20and%20Conflict/WWII/midway_strategic_and_tactical_analysis.pdf)
- `inneschi.akagi_brucia`: Una bomba a segno sull'Akagi, e fu quella decisiva. [F11](https://www.usni.org/magazines/naval-history/2017/june/sinking-carriers) [F13](https://www.combinedfleet.com/Akagi.htm)
- `inneschi.un_ponte`: La Hiryu era l'unica intatta; fu incendiata nel tardo pomeriggio. [F15](https://www.combinedfleet.com/hiryu.htm) [F27](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-9.html) [F30](https://www.usni.org/magazines/naval-history-magazine/2022/june/timeless-battle-evolving-interpretations)

**Inventato per il gioco:**

- Il giocatore, il capo e il Tre sono piloti immaginari e volano tutta la mattina senza atterrare: i veri Zero avevano sessanta colpi per cannone e tornavano spesso a bordo
- Tre ore e un quarto diventano sei minuti; mancano le B-17, i vecchi bombardieri dei Marine e l'attacco dei siluranti della Hornet
- Aerei e navi sono circa la metà o meno di quelli veri; la Soryu c'è ma non si vede
- Il numero di siluri a segno dipende dal gioco; quella mattina nessun siluro d'aereo colpì
- Il Due conta quattro bombe sulla Kaga: è il numero dato dalle fonti, ma nessuno lo sentì così
