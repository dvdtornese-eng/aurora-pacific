# op9-g1 · Venti Zero per l'esca

*GUARD THE DECOY. A est di Capo Engaño, 25 ottobre 1944. Le 7:50 del mattino.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Tieni la Zuikaku in rotta verso nord.** Inseguire male: stare in coda al ricognitore che vi conta senza mai colpirlo, perché l'esca serve solo se lui la racconta.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.6 | nave_1 | La Zuikaku da poppa, il ponte di volo lungo e vuoto. Suono: turbine, vento sul ponte, nessuna voce. |
| 4.6-8.2 | nave_1 | Più in alto: le altre navi intorno, tutte con la prua a nord. Suono: il vento, una campana lontana. |
| 8.2-11.6 | giocatore | Chi vola, da vicino, dietro il tettuccio. Suono: il motore attutito e il respiro. |
| 11.6-15.0 | giocatore | Dalla coda del giocatore la camera si ferma dove comincia il gioco: il Due sull'ala, e il mare verso sud. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | 600, 500 | 1500 | 165 | 92 | il giocatore |
| due | 1 a6m | -70, +80, +8 da giocatore |  |  | 92 | segui giocatore |
| coppia | 3 a6m | -1600, -2400 | 2600 | 0 | 92 | pattuglia nord |
| ricognitore | 1 tbf | -1700, 4700 | 1300 | 71 | 76 | rotta |
| alti | 3 f6f | 2600, 7800 | 3600 | 340 | 120 | attacca coppia, due |
| sud | 2 tbf | 3900, 5150 | 600 | 330 | 64 | silura zuikaku |
| ovest | 2 tbf | -4900, 850 | 600 | 64 | 64 | silura zuikaku |
| sole | 2 tbf | 5900, -3300 | 450 | 253 | 64 | silura zuikaku |
| prua | 2 tbf | -1500, -7800 | 500 | 167 | 64 | silura zuikaku |
| bassi | 2 f6f | 6200, 2500 | 2400 | 300 | 115 | attacca giocatore, due |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| zuikaku | portaerei | 0, 0 | 0 | 20 |
| chitose | portaerei | -2300, -900 | 0 | 20 |
| zuiho | portaerei | 2200, -1400 | 0 | 20 |
| chiyoda | portaerei | -2100, 1900 | 0 | 20 |
| ise | corazzata | 1500, 1700 | 0 | 20 |
| oyodo | incrociatore | -900, -1700 | 0 | 20 |
| akizuki | cacciatorpediniere | 1300, -300 | 0 | 20 |
| hatsuzuki | cacciatorpediniere | -1100, 900 | 0 | 20 |

Finché manca il modello giusto: `zuikaku` usa `shokaku`, `chitose` usa `shoho`, `zuiho` usa `shoho`, `chiyoda` usa `shoho`, `ise` usa `haruna`, `oyodo` usa `nagara`, `akizuki` usa `fubuki`, `hatsuzuki` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase l_esca |  |
| 0:00 | nuovo obiettivo: esca |  |
| 0:01 |  | nave: «Zuikaku a tutti gli aerei. Per due giorni abbiamo trasmesso apposta, per farci trovare.» |
| 0:08 |  | due: «E per due giorni non ci ha ascoltati nessuno.» |
| 0:13 |  | nave: «Adesso uno è venuto: un Avenger, a sud. Non abbattetelo: deve contarci.» |
| 0:13 | comincia la fase il_ricognitore |  |
| 0:20 |  | due: «Se lo lasciamo guardare e basta, capisce che è una trappola.» |
| 0:25 | nuovo obiettivo: male |  |
| 0:25 |  | nave: «Allora inseguitelo. Male.» |
| 0:31 |  | due: «Così, dietro di lui. Adesso spara alle nuvole.» |
| 0:37 |  | due: «Il suo mitragliere però non spara alle nuvole!» |
| 0:43 |  | due: «Adesso ci crede. Lascialo scappare.» |
| 0:48 | obiettivo riuscito: male |  |
| 0:48 |  | nave: «Sta trasmettendo. Quattro portaerei, dice, rotta a nord.» |
| 0:55 |  | due: «Ha contato giusto. Bravo.» |
| 0:59 |  | io: «È la prima volta che spero che uno di loro arrivi a casa.» |
| 1:05 | punto di ripresa |  |
| 1:05 | comincia la fase tutti |  |
| 1:05 |  | nave: «Arrivano. Tutti.» |
| 1:10 |  | due: «Tutti quanti?» |
| 1:13 | entra sud |  |
| 1:13 | entra alti |  |
| 1:13 |  | nave: «Tutti. È quello che volevamo.» |
| 1:20 |  | due: «Siluranti, bassi, da sud-est! Di fianco: da dietro mordono!» |
| 1:41 |  | nave: «Altri due, da ovest! Da quella parte non c'è nessuno!» |
| 1:41 | entra ovest |  |
| 1:46 | cade sud (giocatore) |  |
| 1:57 |  | due: «La Chitose brucia. I picchiatori non li ha fermati nessuno.» |
| 1:57 | nave colpita chitose (copione) |  |
| 1:57 | nave colpita chitose (copione) |  |
| 1:57 | nave colpita chitose (copione) |  |
| 1:57 | nave colpita chitose (copione) |  |
| 2:03 |  | due: «Due in meno! Resta basso, resta con loro!» |
| 2:03 | cade sud (giocatore) |  |
| 2:21 |  | nave: «Se vedete dei nostri in acqua, ditecelo. Finché possiamo rispondere.» |
| 2:39 | cade ovest (giocatore) |  |
| 2:52 |  | nave: «Siluri in mare, due. Ci giriamo contro.» |
| 3:14 |  | due: «Guardala. Vira come se avesse tutto il giorno.» |
| 3:41 |  | nave: «Zuikaku a tutti gli aerei. La trasmittente non…» |
| 3:47 |  | due: «Zuikaku? Zuikaku, rispondete.» |
| 3:47 | punto di ripresa |  |
| 3:47 | comincia la fase silenzio |  |
| 3:51 |  | due: «L'hanno presa! Non l'ha detto nessuno. L'ho visto io.» |
| 3:51 | nave colpita zuikaku (ovest) |  |
| 3:52 | entra sole |  |
| 3:54 | riconosciuto ricognitore |  |
| 3:55 |  | io: «Va ancora a nord. Ma da adesso non ci dice più niente.» |
| 4:01 |  | due: «Tu guarda a est, io a ovest. Non ci avverte più nessuno.» |
| 4:15 |  | due: «Eccoli! Sotto il sole, bassi! Due!» |
| 4:15 | riconosciuto sole |  |
| 4:26 |  | due: «E altri due da davanti! Con i caccia!» |
| 4:26 | entra prua |  |
| 4:26 | entra bassi |  |
| 4:42 | cade sole (giocatore) |  |
| 4:50 |  | due: «Non risponde nessuno, ma sparano ancora. In casa c'è qualcuno.» |
| 4:59 | cade sole (giocatore) |  |
| 5:16 |  | io: «Ogni tanto guardo la scia. Finché c'è quella, è viva.» |
| 5:16 | cade prua (giocatore) |  |
| 5:36 |  | due: «Siluri in mare, e niente da colpire. Conta con me.» |
| 6:13 | comincia la fase nessun_ponte |  |
| 6:13 |  | due: «Ho benzina per Luzon. Adesso. Fra due minuti, no.» |
| 6:18 | nuovo obiettivo: scelta |  |
| 6:18 |  | io: «E qui non c'è più un ponte per nessuno.» |
| 6:22 | nave colpita zuikaku (prua) |  |
| 6:22 |  | due: «L'hanno presa ancora! Rallenta!» |
| 6:36 | fa un segno (ali): due |  |
| 6:36 | comincia la fase scelto |  |
| 6:36 | obiettivo riuscito: scelta |  |
| 6:36 |  | due: «Allora resto anch'io. Scegliamoci un cacciatorpediniere con la faccia buona.» |
| 6:37 | obiettivo riuscito: esca |  |
| 6:37 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:44 | 0 | 100% | 0 |
| se_ne_va | sconfitta | 6:44 | 0 | 100% | 0 |
| medio | vittoria | 6:48 | 6 | 100% | 2 |
| bravo | vittoria | 5:06 | 8 | 100% | 3 |
| asso | vittoria | 5:00 | 8 | 100% | 3 |
| gli_spara | vittoria | 6:36 | 7 | 100% | 1 |
| lo_lascia_stare | vittoria | 7:12 | 6 | 100% | 1 |
| abbattuto | sconfitta | 2:10 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.data`: Il 25 ottobre 1944 l'attacco alle portaerei di Ozawa cominciò verso le 08:00. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-038/h-038-2.html)
- `gruppi.ricognitore`: La mattina del 25 Ozawa vide con i suoi occhi gli aerei che cercavano la flotta, e capì di essere stato trovato. [F13](https://ibiblio.org/hyperwar/AAF/USSBS/IJO/IJO-55.html)
- `navi`: Con la Zuikaku c'erano tre portaerei leggere: Chitose, Chiyoda e Zuiho. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-038/h-038-2.html)
- `inneschi.muta`: Dopo il primo attacco, con un siluro a segno e il timone danneggiato, la trasmittente della Zuikaku non funzionava più. [F14](https://ibiblio.org/hyperwar/AAF/USSBS/IJO/IJO-36.html)

**Inventato per il gioco:**

- Il pilota, il suo Due e le parole alla radio
- Che i caccia dovessero lasciar vivere un ricognitore, e l'ordine di inseguirlo male
- Da che parte arrivano i siluranti e quanti sono; la scelta finale fra Luzon e le navi
