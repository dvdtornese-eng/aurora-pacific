# op4-s1 · La spiaggia di Tassafaronga

*BEACHHEAD STRIKE. Tassafaronga, Guadalcanal, 15 ottobre 1942. Le 10:30.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Brucia i rifornimenti che hanno sbarcato.** Volare basso lungo la spiaggia e farsi sparare addosso: le mitragliere nascoste dicono sotto quali palme stanno i rifornimenti.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | La fiancata del Dauntless, da vicino. Vernice graffiata dalle schegge. Suono: il motore che perde un colpo e si riprende. |
| 3.4-6.6 | gregario_1 | La prima sezione in V e dietro le montagne di Guadalcanal, verdi fino alle nuvole. Suono: tre motori, nessuno uguale all'altro. |
| 6.6-10.0 | nave_1 | Il primo trasporto all'ancora, da pelo d'acqua: i bighi che girano, la spiaggia di palme subito dietro. Tranquilli come in porto. Suono: argani, qualcuno che dà ordini, risacca. |
| 10.0-12.0 | giocatore | Il giocatore picchia col dito sull'indicatore della benzina. Suono: due colpi secchi sul vetro. |
| 12.0-15.0 | giocatore | Dietro al giocatore: la costa che corre avanti, e in fondo cinque macchie scure ferme sull'acqua. La camera si ferma dove comincia il gioco. Suono: il vento. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | -13300, 12500 | 2900 | 281 | 85 | il giocatore |
| capo | 3 sbd | +170, -60, +10 da giocatore |  |  |  | rotta |
| due | 1 sbd | -35, +55, +6 da giocatore |  |  |  | segui giocatore |
| altri | 3 sbd | -260, -190, +40 da giocatore |  |  |  | segui capo |
| wildcat | 3 f4f | +350, +260, +420 da giocatore |  |  |  | scorta capo |
| zero | 4 a6m | -25600, 10800 | 3900 | 140 | 105 | pattuglia azumasan |
| zero_bassi | 2 a6m | -29700, 6500 | 1900 | 140 | 115 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| sasako | trasporto | -22850, 14350 | 322 | 0 |
| kyushu | trasporto | -23600, 13450 | 312 | 0 |
| azumasan | trasporto | -24350, 12500 | 326 | 0 |
| nankai | trasporto | -25250, 11250 | 318 | 0 |
| sado | trasporto | -26150, 10350 | 324 | 0 |
| samidare | cacciatorpediniere | -20500, 12300 | 320 | 14 |
| harusame | cacciatorpediniere | -22600, 10400 | 140 | 12 |
| murasame | cacciatorpediniere | -25000, 8300 | 320 | 15 |

Finché manca il modello giusto: `f4f` usa `f6f`, `samidare` usa `fubuki`, `harusame` usa `fubuki`, `murasame` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: casse |  |
| 0:01 |  | mitragliere: «All'alba ci hanno provato in tre, a decollare. Due sono ancora nei crateri.» |
| 0:11 |  | capo: «Adesso siamo dodici. I meccanici ci hanno incollati stamattina. Non scuotetevi troppo.» |
| 0:23 |  | mitragliere: «Questa benzina viene dagli aerei morti. L'ho succhiata io, col tubo. Che sapore.» |
| 0:36 |  | due: «Eccoli. Cinque, in pieno giorno. Non si nascondono nemmeno.» |
| 0:48 |  | capo: «E perché dovrebbero? Ci hanno sparato per due notti. Ci credono finiti.» |
| 0:58 |  | mitragliere: «Zero sopra le navi! I nostri Wildcat gli vanno addosso. Tu tira dritto, tira dritto!» |
| 1:15 | comincia la fase picchiata |  |
| 1:15 | punto di ripresa |  |
| 1:15 | nuovo obiettivo: nave |  |
| 1:15 |  | capo: «Noi prendiamo il primo della fila. Tu scegline uno, e non sbagliare. Giù!» |
| 1:24 |  | mitragliere: «I caccia sparano! Scendi ripido, ripidi non ci prendono mai!» |
| 1:56 |  | due: «Il capo ha preso il primo! Volano camion giù dal ponte!» |
| 1:56 | nave colpita sasako (copione) |  |
| 2:07 |  | capo: «Un momento. Quello è l'idrovolante del generale. Chi ha appeso due siluri all'idrovolante del generale?» |
| 2:18 |  | due: «L'ha presa! Con quella vasca da bagno! E adesso scappa con gli Zero in coda!» |
| 2:18 | nave colpita sasako (copione) |  |
| 2:18 | nave colpita sasako (copione) |  |
| 2:19 | il giocatore sgancia su azumasan |  |
| 2:23 | nave colpita azumasan (giocatore) |  |
| 2:23 | obiettivo riuscito: nave |  |
| 2:25 |  | mitragliere: «Andata! Tira su! Adesso, tira su!» |
| 2:28 |  | mitragliere: «Dritta nella stiva! Brucia! Quella non va più da nessuna parte!» |
| 2:33 |  | due: «Guarda la spiaggia. È vuota. Scaricano da stanotte, e sulla sabbia non c'è niente?» |
| 2:41 |  | mitragliere: «Allora sta tutto sotto le palme. Scendi lungo gli alberi. Basso. Diamo un'occhiata.» |
| 2:41 | comincia la fase ricerca |  |
| 2:41 | punto di ripresa |  |
| 2:41 | nuovo obiettivo: trova |  |
| 3:07 |  | mitragliere: «Traccianti! Dagli alberi, vicino alla prima nave!» |
| 3:07 | obiettivo riuscito: trova |  |
| 3:12 |  | mitragliere: «Nessuno mette una mitragliera a difendere una palma. Dove sparano, lì c'è la roba.» |
| 3:12 | comincia la fase caccia |  |
| 3:18 | il giocatore sgancia su casse_1 |  |
| 3:25 |  | mitragliere: «Guarda che roba! Benzina! Una montagna di fusti!» |
| 3:25 | bersaglio perso: casse_1 |  |
| 3:29 | entra zero_bassi |  |
| 3:34 |  | due: «Hanno più benzina loro sotto un albero che noi su tutta l'isola.» |
| 3:41 |  | mitragliere: «Sparano ancora, quindi la roba è ancora lì. Fai il giro e torna.» |
| 3:48 |  | due: «Una mitragliera, dietro la punta! Vedo dei teloni sotto i rami!» |
| 3:59 | il giocatore sgancia su casse_2 |  |
| 4:05 |  | mitragliere: «Due Zero, ci scendono addosso! Tienilo fermo, devo mirare!» |
| 4:06 | bersaglio perso: casse_2 |  |
| 4:11 |  | due: «Due! Scommetto che il fumo lo vedono dal campo!» |
| 4:16 |  | due: «Resta basso, a filo degli alberi! Qui sotto non gli piace!» |
| 4:21 |  | mitragliere: «Ce n'è un altro. Deve esserci. Da dove non ci hanno ancora sparato?» |
| 4:35 |  | mitragliere: «Un altro passaggio e poi a casa davvero. Promettimelo.» |
| 4:54 |  | capo: «Può bastare. Il resto lo fanno gli altri. Torna, finché l'elica gira.» |
| 4:56 | obiettivo riuscito: casse |  |
| 4:56 | esito: vittoria |  |
| 5:01 | comincia la fase silenzio |  |
| 5:01 |  | mitragliere: «Si torna con i vapori. Se il motore si ferma, è colpa del tubo.» |
| 5:09 |  | due: «Le navi bruciano, le casse bruciano. Ma gli uomini sono a terra. Hai visto quanti?» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:55 | 0 | 97% | 0 |
| scarso | vittoria | 5:19 | 0 | 49% | 1 |
| medio | vittoria | 5:14 | 0 | 65% | 2 |
| bravo | vittoria | 4:54 | 0 | 82% | 3 |
| asso | vittoria | 5:32 | 0 | 93% | 3 |
| turista | sconfitta | 6:42 | 0 | 92% | 0 |
| sprecone | sconfitta | 6:20 | 0 | 58% | 0 |
| abbattuto | sconfitta | 3:39 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il 15 ottobre alle 10 erano pronti dodici SBD; l'attacco con caccia, P-39 e un P-400 arrivò sui trasporti verso le 10:30. Qui i P-39 non ci sono. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html) [F33](http://www.combinedfleet.com/Sasako_t.htm)
- `navi`: All'alba dal perimetro si vedevano cinque trasporti che scaricavano davanti a Tassafaronga, a dieci miglia. Li scortavano otto cacciatorpediniere: qui sono tre. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html) [F15](http://www.ibiblio.org/hyperwar/USA/USA-P-Guadalcanal/USA-P-Guadalcanal-1.html) [F33](http://www.combinedfleet.com/Sasako_t.htm)
- `inneschi.crateri`: All'alba gli SBD in grado di volare erano tre. Uno cadde in un cratere rullando, il secondo prese una buca in decollo; il terzo partì. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html)
- `inneschi.a_pezzi`: Mentre quello volava, i meccanici rimisero insieme altri aerei: alle dieci erano dodici. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html)
- `inneschi.tubo`: La benzina fu presa dagli aerei distrutti e dai fusti cercati nella giungla attorno alla pista. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html) [F34](https://www.ibiblio.org/hyperwar/USA/USA-P-Guadalcanal/USA-P-Guadalcanal-6.html)
- `giocatore.carico`: I dodici SBD portavano bombe da 500 e da 1000 libbre, poi mitragliarono i ponti delle navi. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html)
- `gruppi.zero`: Sopra le navi c'erano sempre degli Zero: una fonte dice trenta, una venti. Qui sono quattro, più due. [F12](https://ibiblio.org/hyperwar/AAF/WW/WW-3-4.html) [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html)
- `inneschi.generale`: L'idrovolante personale del generale Geiger, un PBY, attaccò con due siluri appesi alle ali, guidato dal suo aiutante; tornò inseguito dagli Zero. [F10](https://gutenberg.org/cache/epub/48807/pg48807-images.html) [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html)
- `inneschi.generale_a_segno`: Il Sasako Maru fu colpito in quell'attacco, da un SBD o dal PBY, e finì in fiamme sulla spiaggia. Azumasan e Kyushu fecero la stessa fine più tardi, il Sado e il Nankai se ne andarono. [F33](http://www.combinedfleet.com/Sasako_t.htm)
- `inneschi.sono_gia_a_terra`: Scesero fra tremila e quattromila uomini, con l'80 per cento del carico. [F13](https://www.ibiblio.org/hyperwar/USMC/I/USMC-I-VI-7.html)

**Inventato per il gioco:**

- Il pilota e il suo mitragliere sono immaginari.
- I mucchi di casse come bersaglio a sé, e le mitragliere che li tradiscono, sono una nostra composizione.
- I trasporti restano all'ancora mentre bruciano: quelli veri furono portati ad arenarsi.
- P-39 e P-400 non si vedono; dell'idrovolante si sente parlare alla radio.
