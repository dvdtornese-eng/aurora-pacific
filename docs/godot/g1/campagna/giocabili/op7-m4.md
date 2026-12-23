# op7-m4 · Grandine su Truk

*OPERATION HAILSTONE. Laguna di Truk, 17 febbraio 1944. Il sole è appena sorto.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op07.md).

**Tieni lontano il nemico finché l'idrovolante ha raccolto il pilota.** Scendere dal combattimento e mitragliare un cacciatorpediniere finché vira, poi restare basso in mezzo fra gli Zero e l'idrovolante che raccoglie un uomo dall'acqua.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | gregario_1 | Dietro agli Hellcat, in alto: le ali blu prendono il primo sole, e sotto c'è tutta la laguna, le isole verdi e scure e l'anello bianco della barriera. Suono: vento e motori regolari, nessuna voce per un secondo. |
| 3.8-7.0 | nave_2 | Laggiù, sull'acqua liscia: un idrovolante solo, piccolo, che naviga piano. L'onda batte sul galleggiante. Non si sa ancora perché conta. Suono: un motore solo, tranquillo, acqua contro il metallo. |
| 7.0-9.8 | nemico_1 | Davanti agli Zero che salgono, col muso in su e il sole in faccia. Suono: motori tirati al massimo, più acuti. |
| 9.8-11.8 | giocatore | Il giocatore di profilo: guarda giù a sinistra, li ha visti. Suono: il motore vicino, un respiro. |
| 11.8-15.0 | giocatore | Dietro al giocatore: davanti la laguna intera, e quattro puntini che salgono. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f6f | 16500, 6500 | 4000 | 225 | 120 | il giocatore |
| capo | 1 f6f | +40, -32, +4 da giocatore |  |  |  | rotta |
| altri | 2 f6f | -90, +130, +20 da giocatore |  |  |  | segui capo |
| nove | 1 f6f | 16400, 9100 | 900 | 210 | 95 | rotta |
| zero_a | 4 a6m | 11600, 10300 | 2700 | 40 | 100 | attacca giocatore, altri, capo |
| zero_b | 4 a6m | 5200, 18600 | 300 | 90 | 100 | mitraglia kingfisher |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| fumizuki | cacciatorpediniere | 14930, 12565 | 215 | 34 |
| kingfisher | idrovolante | 10598, 21119 | 14 | 25 |
| aikoku | trasporto | 13400, 7700 | 330 | 0 |
| mercantile | trasporto | 12700, 8900 | 300 | 0 |

Finché manca il modello giusto: `fumizuki` usa `mutsuki`, `aikokumaru` usa `trasporto`, `mercantile` usa `trasporto`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase alto_sulla_laguna |  |
| 0:00 | nuovo obiettivo: pilota |  |
| 0:00 |  | capo: «E così quella è Truk. Sono due anni che ne sento parlare.» |
| 0:06 |  | tre: «Sembra una cartolina.» |
| 0:09 |  | capo: «Le cartoline non sparano. Quattro Zero, salgono da Eten.» |
| 0:16 |  | capo: «La quota ce l'abbiamo noi. Due, giù dritto e passagli in mezzo.» |
| 0:16 | comincia la fase caccia |  |
| 0:29 | cade zero_a (giocatore) |  |
| 0:29 |  | capo: «E uno. Tieni la velocità. Non virare con loro.» |
| 0:46 | cade zero_a (giocatore) |  |
| 0:46 |  | tre: «Uno è in pigiama! Lo giuro, si è buttato in pigiama!» |
| 0:56 | cade zero_a (altri) |  |
| 1:03 | cade zero_a (giocatore) |  |
| 1:24 |  | nove: «Qui il Nove. La contraerea mi ha preso l'olio. Non vedo più fuori.» |
| 1:30 |  | capo: «Nove, via dalle isole. Vai in mezzo alla laguna, a sud di Uman.» |
| 1:36 |  | nove: «Non ne ha più. Io salto. Non perdetemi di vista.» |
| 1:38 | cade nove (copione) |  |
| 1:43 |  | capo: «È in acqua. E l'ha visto anche quel cacciatorpediniere. Va a prenderlo.» |
| 1:44 | comincia la fase uomo_in_mare |  |
| 1:44 | punto di ripresa |  |
| 1:44 | nuovo obiettivo: nave |  |
| 1:50 |  | capo: «Due, lascia stare gli Zero. Mitraglia quella nave finché vira.» |
| 2:28 |  | tre: «Li hai presi sulla plancia! Ancora, Due, ancora!» |
| 2:28 | il giocatore mitraglia fumizuki |  |
| 2:44 |  | kingfisher: «Hellcat, qui Kingfisher. Sono in acqua, a sud di lui. Arrivo navigando.» |
| 2:45 | il giocatore mitraglia fumizuki |  |
| 2:45 | obiettivo riuscito: nave |  |
| 2:49 |  | capo: «Vira! Guardala. Sta virando!» |
| 3:02 | il giocatore mitraglia fumizuki |  |
| 3:05 |  | capo: «Zero da ovest, a pelo d'acqua! Vogliono il Kingfisher!» |
| 3:05 | comincia la fase da_ovest |  |
| 3:05 | punto di ripresa |  |
| 3:05 | entra zero_b |  |
| 3:05 | nuovo obiettivo: copri |  |
| 3:12 |  | kingfisher: «Io ho due cerbottane e non posso scansarmi. Fate pure con calma.» |
| 3:37 |  | kingfisher: «Io sono ancora qui. Lui è ancora là. Qualcuno continui a parlarmi.» |
| 3:47 |  | capo: «Bene. Adesso è te che vogliono. Continua così.» |
| 3:47 | cade zero_b (giocatore) |  |
| 4:04 | cade zero_b (giocatore) |  |
| 4:07 |  | capo: «Tornano da lui! Scendi, Due, mettiti in mezzo!» |
| 4:17 |  | kingfisher: «Lo vedo. Mi fa segno. Tieni duro, figliolo, tieni duro.» |
| 4:21 | cade zero_b (giocatore) |  |
| 4:38 | cade zero_b (giocatore) |  |
| 4:38 | obiettivo riuscito: copri |  |
| 5:03 | obiettivo riuscito: pilota |  |
| 5:03 | esito: vittoria |  |
| 5:03 | comincia la fase a_bordo |  |
| 5:04 |  | kingfisher: «È a bordo! Dietro c'è un posto solo. Sta in braccio al marconista.» |
| 5:10 |  | kingfisher: «Ho benzina per tornare e non una goccia di più. Grazie, Hellcat.» |
| 5:16 | nave colpita aikoku (copione) |  |
| 5:16 | nave colpita aikoku (copione) |  |
| 5:16 | bersaglio perso: aikoku |  |
| 5:16 | nave colpita aikoku (copione) |  |
| 5:16 | nave colpita aikoku (copione) |  |
| 5:19 |  | capo: «Guarda a nord. Quella era una nave. Una nave intera.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:37 | 0 | 100% | 0 |
| scarso | vittoria | 5:25 | 7 | 19% | 2 |
| medio | vittoria | 5:25 | 7 | 62% | 3 |
| bravo | vittoria | 5:25 | 7 | 86% | 3 |
| asso | vittoria | 5:25 | 8 | 96% | 3 |
| testardo | sconfitta | 4:37 | 3 | 100% | 0 |
| distratto | sconfitta | 4:56 | 3 | 77% | 0 |
| abbattuto | sconfitta | 2:42 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: 17 febbraio 1944: la Task Force 58 manda per primi i caccia, 72 Hellcat, a prendere il cielo sopra Truk. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html) [F9](https://www.usni.org/magazines/naval-history-magazine/2014/january/two-birds-one-hailstone)
- `ambiente.ora`: I primi arrivarono sopra l'atollo alle 08:05 delle navi, a 13.000 piedi, con il sole non ancora sorto. Qui mezz'ora dopo, con il sole appena alto. [F10](https://www.usni.org/magazines/proceedings/1977/march/hellcats-over-truk)
- `gruppi.zero_a`: Si alzarono circa 80-90 caccia; più di 30 furono abbattuti, con 4 Hellcat persi. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html) [F9](https://www.usni.org/magazines/naval-history-magazine/2014/january/two-birds-one-hailstone)
- `inneschi.pigiama`: Alcuni piloti giurarono di aver visto giapponesi lanciarsi con il paracadute in pigiami colorati. [F10](https://www.usni.org/magazines/proceedings/1977/march/hellcats-over-truk)
- `gruppi.nove`: Un Hellcat della VF-9 (Essex), colpito dalla contraerea nel radiatore dell'olio, finì nella laguna; il pilota restò in acqua con il solo giubbotto, per circa due ore. [F17](https://www.history.navy.mil/content/history/nhhc/research/histories/ship-histories/danfs/b/baltimore-v.html) [F18](https://navylog.navymemorial.org/blair-george-6)
- `navi.fumizuki`: Un cacciatorpediniere giapponese, il Fumizuki, andò verso il pilota in acqua e gli sparò; gli Hellcat lo mitragliarono finché virò. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html) [F18](https://navylog.navymemorial.org/blair-george-6) [F19](https://www.usni.org/magazines/proceedings/1986/april-supplement/eyes-battle-fleet)
- `navi.kingfisher`: Lo raccolse un OS2U-3 Kingfisher dell'incrociatore Baltimore, che ammarò dentro la laguna coperto dagli Hellcat; il radiotelegrafista scese sul galleggiante e lo tirò a bordo. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html) [F17](https://www.history.navy.mil/content/history/nhhc/research/histories/ship-histories/danfs/b/baltimore-v.html) [F18](https://navylog.navymemorial.org/blair-george-6)
- `inneschi.in_braccio`: Sul sedile di dietro erano in due: il pilota salvato stava in braccio al radiotelegrafista. [F18](https://navylog.navymemorial.org/blair-george-6)
- `inneschi.benzina`: Quando la gru lo riprese a bordo, al Kingfisher restava circa mezzo litro di benzina. [F18](https://navylog.navymemorial.org/blair-george-6)
- `navi.aikoku`: La Aikoku Maru esplose in laguna; morì anche l'equipaggio dell'Avenger che l'aveva colpita. [F7](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-026/H-026-3.html)

**Inventato per il gioco:**

- Il giocatore, il suo capo, i compagni, il Nove, il pilota dell'idrovolante così come parla e tutte le parole alla radio. Il salvataggio è vero, gli uomini della missione no.
- Che sia la divisione del giocatore a far virare il cacciatorpediniere: quel giorno furono altri Hellcat.
- Gli Zero bassi che attaccano il Kingfisher: le fonti dicono solo che due Hellcat lo coprivano.
- Tutto in cinque minuti: quel giorno passarono circa due ore, il cacciatorpediniere tornò indietro più volte e il Kingfisher arrivò in volo, qui naviga già sull'acqua.
- Il punto esatto dove cade, a sud di Uman: le fonti dicono a meno di 6.000 iarde da Dublon, qui sono di più.
- Che la Aikoku Maru esploda proprio in quel momento, vista da lontano.
