# op4-m4 · La notte non li salverà

*SINK THE CONVOY. A nord-ovest di Guadalcanal, 14 novembre 1942. Fino al buio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Ferma i trasporti: non più di quattro devono proseguire.** Due uscite nella stessa missione: siluro, atterraggio vero a Henderson, mezzo carico di bombe a motore acceso, e di nuovo in volo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_3 | Un trasporto carico, dal pelo dell'acqua, con la luce d'oro sulla fiancata. Dietro di lui un altro, e un altro ancora. Suono: macchine lente, acqua, un brusio di voci: a bordo c'è tanta gente. |
| 3.6-6.8 | giocatore | La pancia dell'Avenger, dal basso: il vano del siluro, l'olio che ha rigato la lamiera. Suono: il motore pesante, il vento nel vano. |
| 6.8-10.0 | gregario_1 | I tre siluranti da davanti, col sole basso dietro: tre sagome nere. Suono: tre motori, la radio che gracchia. |
| 10.0-12.0 | giocatore | Il giocatore, di tre quarti: dietro di lui la torretta gira da una parte all'altra. Suono: il motorino della torretta. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti, due file di navi che tagliano la rotta. La camera si ferma dove comincia il gioco. Suono: il vento. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 tbf | -14220, 14019 | 480 | 40 | 85 | il giocatore |
| due | 1 tbf | -32, +60, +5 da giocatore |  |  |  | segui giocatore |
| tre | 1 tbf | -70, +120, +9 da giocatore |  |  |  | segui giocatore |
| marines | 3 sbd | -11185, 13824 | 3300 | 10 | 80 | picchiata sado |
| wildcat | 3 f4f | -200, +250, +350 da marines |  | 10 | 92 | attacca zero |
| zero | 3 a6m | -9436, 7851 | 2600 | 130 | 105 | pattuglia hirokawa |
| zero_bassi | 2 a6m | -12347, 5408 | 1100 | 100 | 112 | attacca giocatore, due, tre |
| due_ancora | 1 tbf | -9300, 15300 | 320 | 90 | 85 | pattuglia lunga |
| marines_ancora | 2 sbd | -10600, 14700 | 900 | 90 | 82 | pattuglia lunga |
| wildcat_ancora | 2 f4f | -200, +200, +300 da marines_ancora |  | 90 | 90 | scorta marines_ancora |
| zero_ultimi | 2 a6m | -16500, 4200 | 2600 | 120 | 108 | attacca marines_ancora, giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| canberra | trasporto | -9942, 9776 | 130 | 11 |
| nagara | trasporto | -10363, 9423 | 130 | 11 |
| brisbane | trasporto | -10784, 9069 | 130 | 11 |
| nako | trasporto | -11206, 8716 | 130 | 11 |
| sado | trasporto | -9479, 9381 | 130 | 11 |
| hirokawa | trasporto | -9901, 9027 | 130 | 11 |
| kinugawa | trasporto | -10322, 8674 | 130 | 11 |
| yamaura | trasporto | -10743, 8320 | 130 | 11 |
| yamatsuki | trasporto | -11165, 7967 | 130 | 11 |
| hayashio | cacciatorpediniere | -8727, 10273 | 130 | 11 |
| naganami | cacciatorpediniere | -10087, 10960 | 130 | 11 |

Finché manca il modello giusto: `hayashio` usa `fubuki`, `naganami` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: convoglio |  |
| 0:01 |  | mitragliere: «Conto nove trasporti, capo. Laggiù c'è seduto un esercito.» |
| 0:09 |  | due: «Ieri una corazzata, oggi questi. Quando si dorme?» |
| 0:15 |  | mitragliere: «Il cacciatorpediniere ci ha visti! Eccoli che sparano!» |
| 0:19 |  | tre: «La prima è mia, la seconda del Due. La terza è tua, capo.» |
| 0:24 | comincia la fase corsa |  |
| 0:24 |  | due: «Giù, sull'acqua! Trenta metri, piano e dritti, se no il siluro si rompe!» |
| 0:30 |  | mitragliere: «Ho acqua di mare sul vetro. Più basso di così no, capo.» |
| 0:35 |  | mitragliere: «I Dauntless scendono dall'altra parte. Così un po' di cannoni guardano in su.» |
| 0:50 |  | mitragliere: «Aspetta. Più vicino. Mira davanti alla prua. Più vicino.» |
| 1:00 | il giocatore sgancia su brisbane |  |
| 1:00 | comincia la fase uscita |  |
| 1:00 |  | mitragliere: «È andato! Corre! Adesso portaci via!» |
| 1:09 | entra zero_bassi |  |
| 1:09 |  | mitragliere: «Zero! Due, ci vengono addosso! Resta basso, resta basso!» |
| 1:13 | nave colpita sado (marines) |  |
| 1:13 | nave colpita sado (copione) |  |
| 1:13 | nave colpita sado (copione) |  |
| 1:20 |  | mitragliere: «Dall'altra parte una si è fermata. Brucia da un capo all'altro.» |
| 1:42 |  | due: «Casa è lì, dietro la spiaggia. È il bello di questo lavoro.» |
| 1:42 | comincia la fase ritorno |  |
| 1:42 | punto di ripresa |  |
| 1:44 | nuovo obiettivo: riarma |  |
| 1:52 |  | mitragliere: «Presa! In pieno! Capo, si piega in due!» |
| 1:53 | nave colpita brisbane (giocatore) |  |
| 1:53 | bersaglio perso: brisbane |  |
| 1:56 | salto: op4-m4.scritta.campo |  |
| 1:58 |  | due: «Anche il mio. Si corica. Va bene. Andiamo a casa.» |
| 1:58 | nave colpita nagara (due) |  |
| 1:58 | bersaglio perso: nagara |  |
| 1:58 | nave colpita nagara (copione) |  |
| 1:58 | nave colpita nagara (copione) |  |
| 1:59 | nave colpita canberra (tre) |  |
| 1:59 | bersaglio perso: canberra |  |
| 1:59 | nave colpita canberra (copione) |  |
| 1:59 | nave colpita canberra (copione) |  |
| 2:03 |  | tre: «Il mio ha preso! Avete visto? La prima, dritto a prua!» |
| 2:15 |  | mitragliere: «Tornano indietro. Hanno le loro navi a cui badare.» |
| 2:23 |  | campo: «Avenger, qui Henderson. La pista è libera, sei il primo. Le bombe aspettano.» |
| 2:28 |  | mitragliere: «Le ruote, capo! Le ruote!» |
| 2:34 |  | campo: «Gira da ovest, sopra il fiume. Ruote e freni, piano.» |
| 2:40 |  | mitragliere: «Siamo ancora senza ruote!» |
| 2:46 |  | mitragliere: «Da qui vedo le nostre tende. Qualcuno ha messo su il caffè.» |
| 2:51 |  | mitragliere: «Le ruote, capo! Le ruote!» |
| 2:52 | il giocatore atterra su henderson |  |
| 2:52 | comincia la fase armieri |  |
| 2:52 | punto di ripresa |  |
| 2:54 |  | armiere: «Non spegnere! Resta su! Le bombe, qui! Muoversi!» |
| 2:59 |  | mitragliere: «Questa è terra. Ciao, terra. Frena, capo.» |
| 3:03 |  | armiere: «Ho otto Avenger. Tre possono ripartire. Uno sei tu.» |
| 3:08 |  | armiere: «Una grossa e due piccole. Mezzo carico! Per il resto ci vuole troppo!» |
| 3:15 |  | tre: «Per il mio aereo non c'è più niente. Vai, capo. Sganciane una per me.» |
| 3:19 | si carica (bombe_500_100_100): giocatore |  |
| 3:19 | punto di ripresa |  |
| 3:19 | comincia la fase seconda |  |
| 3:19 | entra due_ancora |  |
| 3:19 | entra marines_ancora |  |
| 3:19 | entra wildcat_ancora |  |
| 3:19 | obiettivo riuscito: riarma |  |
| 3:20 |  | armiere: «Fatto! Vai! Vai, finché c'è luce!» |
| 3:22 | il giocatore decolla da henderson |  |
| 3:22 | comincia la fase di_nuovo |  |
| 3:24 |  | due: «Il Due è dietro. Stessa strada di prima. Solo che adesso lo sanno.» |
| 3:29 | salto: op4-m4.scritta.navi |  |
| 3:34 |  | mitragliere: «Guardali. Le prendono da stamattina, e non sono ancora tornati indietro.» |
| 3:42 |  | due: «Io prendo la prima di sinistra. Tu scegli la tua. Via!» |
| 3:42 | comincia la fase attacco |  |
| 3:42 | entra zero_ultimi |  |
| 3:47 | nuovo obiettivo: in_moto |  |
| 3:47 |  | mitragliere: «Quel fumo è la nave ferma. Lasciala stare. A noi servono quelle che vanno.» |
| 4:00 |  | due: «C'è gente in acqua. Per tutta la strada che hanno fatto.» |
| 4:05 |  | mitragliere: «Zero, ma solo due. Stanno finendo gli aerei anche loro.» |
| 4:10 |  | mitragliere: «Non guardare giù, capo. Tu vola. Guardo io.» |
| 4:14 | il giocatore sgancia su nako |  |
| 4:15 |  | mitragliere: «Bomba andata!» |
| 4:16 |  | due: «I Dauntless scendono adesso. Guarda quella in fondo.» |
| 4:18 | nave colpita nako (giocatore) |  |
| 4:18 | bersaglio perso: nako |  |
| 4:18 | nave colpita nako (giocatore) |  |
| 4:18 | comincia la fase silenzio |  |
| 4:18 | obiettivo riuscito: convoglio |  |
| 4:18 | esito: vittoria |  |
| 4:19 | obiettivo riuscito: in_moto |  |
| 4:21 |  | mitragliere: «Sul ponte! Dritta sul ponte! Brucia!» |
| 4:26 |  | mitragliere: «Quattro. Ne restano quattro. Dritte avanti, come se noi non ci fossimo.» |
| 4:31 |  | due: «Aspettano il buio. Credono che li salverà.» |
| 4:39 |  | mitragliere: «Capo? Quanta gente ci sta, su una nave così?» |
| 4:40 | comincia la fase attacco |  |
| 4:45 |  | mitragliere: «L'hanno presa i Marines! Ne va giù un'altra!» |
| 4:45 | nave colpita yamaura (copione) |  |
| 4:45 | bersaglio perso: yamaura |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 10:18 | 0 | 86% | 0 |
| scarso | vittoria | 8:39 | 0 | 5% | 1 |
| medio | vittoria | 4:48 | 0 | 57% | 3 |
| bravo | vittoria | 4:44 | 0 | 75% | 3 |
| testardo | vittoria | 5:20 | 0 | 40% | 2 |
| lento | sconfitta | 13:12 | 0 | 33% | 0 |
| frettoloso | sconfitta | 10:23 | 0 | 24% | 0 |
| indeciso | vittoria | 8:58 | 0 | 53% | 2 |
| tardivo | vittoria | 10:43 | 0 | 57% | 3 |
| vagabondo | sconfitta | 6:53 | 0 | 84% | 0 |
| abbattuto | sconfitta | 3:56 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il primo attacco grosso fu alle 12:50, gli ultimi verso le 17:30, col tramonto poco dopo le 18. Il gioco ha una luce sola: quella del tardo pomeriggio. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html) [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `navi`: Undici trasporti a undici nodi, con undici o dodici cacciatorpediniere. Alle 12:50 affondarono Canberra e Nagara Maru e fu fermato il Sado; più tardi Brisbane, Shinanogawa, Arizona e Nako. Proseguirono Hirokawa, Kinugawa, Yamaura e Yamatsuki. Qui i trasporti sono nove, i cacciatorpediniere due, e il convoglio è molto più vicino al campo di quanto fosse. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal) [F36](https://www.combinedfleet.com/Shinanogawa_t.htm) [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `giocatore`: Alle 12:20 decollarono da Guadalcanal sette siluranti della VT-10, con diciotto SBD dei Marines e dodici Wildcat; misero a segno tre siluri. Qui i siluranti sono tre. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html)
- `gruppi.zero`: Sopra il convoglio, alle 12:50, c'erano circa sei Zero. Qui sono tre, più due. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.hiei`: Il giorno prima gli aerei di Henderson, TBF compresi, avevano attaccato fino a sera la corazzata Hiei, già danneggiata nella notte. [F4](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-1.html) [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.tre_su_otto`: Riarmare richiedeva troppo tempo: una volta poterono ripartire solo tre aerei su otto della VT-10. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.mezzo_carico`: Due di quei tre erano caricati solo in parte. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.in_acqua`: I cacciatorpediniere raccolsero circa cinquemila uomini, i morti furono circa quattrocento. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html)
- `inneschi.marines_a_segno`: Verso le 15:30 otto SBD con dodici Wildcat colpirono insieme due trasporti, poi abbandonati. Gli SBD affondarono la maggior parte del convoglio. [F36](https://www.combinedfleet.com/Shinanogawa_t.htm) [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal)
- `inneschi.quattro`: Quattro trasporti proseguirono nella notte e si arenarono verso le quattro del mattino. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal) [F36](https://www.combinedfleet.com/Shinanogawa_t.htm) [F5](https://ibiblio.org/hyperwar/AAF/IV/AAF-IV-2.html)

**Inventato per il gioco:**

- L'equipaggio, i gregari e le voci a terra sono immaginari.
- Il giocatore fa due o tre uscite di seguito con una sosta di mezzo minuto: quel giorno riarmare richiedeva molto di più.
- Il convoglio è a dieci chilometri dal campo: alle 12:50 era lontano molte volte tanto.
- Il numero di navi in scena è ridotto, e affonda qualunque nave il giocatore colpisca, anche quelle che quel giorno proseguirono.
