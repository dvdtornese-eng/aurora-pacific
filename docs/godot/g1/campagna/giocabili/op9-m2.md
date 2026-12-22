# op9-m2 · La Musashi nel Sibuyan

*STEEL IN SIBUYAN. Mare di Sibuyan, Filippine, 24 ottobre 1944. Le 13:40.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op09.md).

**Metti a segno un siluro sulla Musashi.** Lanciare a tenaglia con un gregario, da due lati insieme, contro la stessa corazzata.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | nave_1 | La Musashi dal pelo dell'acqua, di prua: la camera è piccola e lei riempie il cielo. Suono: macchine enormi, basse, acqua spaccata. |
| 3.8-6.6 | giocatore | La pancia dell'Avenger col vano del siluro. Suono: il motore pesante, il vento. |
| 6.6-9.6 | gregario_1 | Il Due, da davanti: se ne sta andando dall'altra parte. Dietro di lui i primi scoppi neri. Suono: un motore che si allontana, colpi sordi. |
| 9.6-12.0 | nave_1 | Da dietro le torri, verso prua: i cannoni che sparano in alto e, piccolissimi, gli aerei. Suono: la contraerea tutta insieme. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti la squadra intera, con la più grossa al centro. La camera si ferma dove comincia il gioco. Suono: il vento. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 tbf | 2069, -5543 | 560 | 194 | 88 | il giocatore |
| due | 1 tbf | 3875, -480 | 330 | 201 | 104 | rotta |
| coppia | 2 tbf | 3037, -7542 | 640 | 198 | 90 | silura musashi |
| altri | 2 tbf | 8005, 3361 | 600 | 293 | 90 | silura musashi |
| caccia | 2 f6f | 2283, -3753 | 700 | 211 | 125 | mitraglia musashi |
| bombe | 3 sbd | 3632, -1859 | 3000 | 243 | 86 | picchiata musashi |
| due_b | 1 tbf | -31098, 1902 | 260 | 165 | 92 | silura musashi_b |
| coppia_b | 2 tbf | -35920, 6854 | 330 | 82 | 90 | silura musashi_b |
| bombe_b | 3 sbd | -33108, 4783 | 2700 | 111 | 86 | picchiata musashi_b |
| caccia_b | 2 f6f | -33302, 6519 | 500 | 74 | 125 | mitraglia kiyoshimo |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| musashi | corazzata | 0, 0 | 80 | 20 |
| yamato | corazzata | 2352, 93 | 80 | 20 |
| haguro | incrociatore | -1055, 1506 | 80 | 20 |
| noshiro | incrociatore | 3997, 209 | 80 | 20 |
| shimakaze | cacciatorpediniere | -2421, -487 | 80 | 20 |
| akishimo | cacciatorpediniere | 1037, 1848 | 80 | 20 |
| musashi_b | corazzata | -30000, 6000 | 300 | 6 |
| tone | incrociatore | -27924, 5005 | 300 | 6 |
| kiyoshimo | cacciatorpediniere | -30449, 3778 | 300 | 6 |

Finché manca il modello giusto: `musashi` usa `haruna`, `yamato` usa `haruna`, `haguro` usa `haruna`, `tone` usa `haruna`, `noshiro` usa `nagara`, `shimakaze` usa `fubuki`, `akishimo` usa `fubuki`, `kiyoshimo` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | nuovo obiettivo: siluro |  |
| 0:00 | si inclina musashi_b |  |
| 0:00 |  | capo: «Eccole. Cinque corazzate. La più grossa è già ferita.» |
| 0:05 |  | due: «Quella non è una nave. È un'isola coi cannoni sopra.» |
| 0:11 |  | mitragliere: «Spara coi cannoni grossi! Agli aerei! A noi!» |
| 0:16 |  | due: «Io le vado a destra, tu a sinistra. Tutti e due non può scansarci.» |
| 0:20 | nuovo obiettivo: tenaglia |  |
| 0:28 |  | due: «Guardale la prua. Quando gira verso di me, il fianco è tutto tuo.» |
| 0:40 | mitragliata da caccia musashi |  |
| 0:45 |  | mitragliere: «Fermo così. Ali pari. Più vicino. Più vicino.» |
| 0:55 | il giocatore sgancia su musashi |  |
| 0:55 | comincia la fase prima_uscita |  |
| 0:55 | comincia la fase dal_lato_giusto |  |
| 0:55 |  | mitragliere: «Corre! Dritto come un righello! Portaci via!» |
| 0:55 | mitragliata da caccia musashi |  |
| 0:58 | nave colpita musashi (bombe) |  |
| 1:04 |  | capo: «Adesso ci pensano i bombardieri, da sopra. Avenger, bassi, e via.» |
| 1:10 | mitragliata da caccia musashi |  |
| 1:21 |  | mitragliere: «Venticinque secondi. Corre ancora. Dai. Dai.» |
| 1:25 | mitragliata da caccia musashi |  |
| 1:31 |  | due: «Il mio è dentro! A destra, sotto la plancia!» |
| 1:31 | nave colpita musashi (due) |  |
| 1:40 | mitragliata da caccia musashi |  |
| 1:52 |  | mitragliere: «Niente. Ha girato, e le è passato accanto.» |
| 1:55 | mitragliata da caccia musashi |  |
| 1:57 | salto: op9-m2.scritta.due_ore |  |
| 1:57 | si carica (siluro_mk13): giocatore |  |
| 1:57 | nave colpita musashi_b (copione) |  |
| 1:57 | nave colpita musashi_b (copione) |  |
| 1:57 | nave colpita musashi_b (copione) |  |
| 1:57 | entra due_b |  |
| 1:57 | entra coppia_b |  |
| 1:57 | entra bombe_b |  |
| 1:57 | entra caccia_b |  |
| 1:57 | comincia la fase seconda |  |
| 2:02 |  | capo: «È la stessa nave. Le altre non l'hanno aspettata.» |
| 2:02 | punto di ripresa |  |
| 2:07 |  | mitragliere: «Guardi la prua. Il mare le sale in coperta.» |
| 2:10 | mitragliata da caccia musashi |  |
| 2:12 |  | due: «Come prima. Io sono già alla sua destra.» |
| 2:13 | nave colpita musashi (coppia) |  |
| 2:16 | nave colpita musashi (altri) |  |
| 2:17 |  | due: «Quasi non governa più. Dio, è troppo facile.» |
| 2:25 | mitragliata da caccia musashi |  |
| 2:32 |  | mitragliere: «È andato.» |
| 2:32 | il giocatore sgancia su musashi_b |  |
| 2:32 | comincia la fase seconda_uscita |  |
| 2:32 | comincia la fase dal_lato_giusto |  |
| 2:40 | mitragliata da caccia musashi |  |
| 2:41 |  | mitragliere: «Non ci spara quasi più nessuno.» |
| 2:41 | mitragliata da caccia_b kiyoshimo |  |
| 2:44 | nave colpita musashi_b (bombe_b) |  |
| 2:55 | mitragliata da caccia musashi |  |
| 2:56 |  | due: «Quanti ne avrà presi? Dieci? E sta ancora a galla.» |
| 2:56 | mitragliata da caccia_b kiyoshimo |  |
| 3:10 | mitragliata da caccia musashi |  |
| 3:11 | mitragliata da caccia_b kiyoshimo |  |
| 3:21 |  | mitragliere: «Preso. Non ha nemmeno provato a girare.» |
| 3:21 | nave colpita musashi_b (giocatore) |  |
| 3:21 | si inclina musashi_b |  |
| 3:25 | mitragliata da caccia musashi |  |
| 3:26 | mitragliata da caccia_b kiyoshimo |  |
| 3:26 |  | capo: «Basta così. Avenger, si torna a casa.» |
| 3:27 | nave colpita musashi_b (due_b) |  |
| 3:27 | comincia la fase tenaglia |  |
| 3:27 | obiettivo riuscito: tenaglia |  |
| 3:30 |  | due: «Il mio ha preso.» |
| 3:31 | comincia la fase finita |  |
| 3:32 | obiettivo riuscito: siluro |  |
| 3:32 | esito: vittoria |  |
| 3:33 |  | mitragliere: «Capo? Non spara più.» |
| 3:40 | mitragliata da caccia musashi |  |
| 3:41 | mitragliata da caccia_b kiyoshimo |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:09 | 0 | 90% | 0 |
| scarso | sconfitta | 3:44 | 0 | 60% | 0 |
| medio | vittoria | 3:45 | 0 | 72% | 2 |
| bravo | vittoria | 3:42 | 0 | 83% | 3 |
| accodato | vittoria | 4:14 | 0 | 74% | 1 |
| indeciso | vittoria | 5:10 | 0 | 75% | 2 |
| sazio | vittoria | 4:42 | 0 | 79% | 2 |
| abbattuto | sconfitta | 2:22 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il terzo attacco alla Musashi durò dalle 13:31 alle 13:55; gli ultimi cominciarono verso le 15:15. [F25](http://www.combinedfleet.com/musashi.htm)
- `gruppi`: Due Hellcat della Essex mitragliarono per primi, poi gli Helldiver del VB-15, poi sei Avenger a coppie da lati opposti: quattro siluri a segno, due per fianco. [F25](http://www.combinedfleet.com/musashi.htm)
- `navi.musashi.nodi`: Dalle 13:12 la squadra andava a 22 nodi per aspettare la Musashi, già colpita. [F25](http://www.combinedfleet.com/musashi.htm)
- `inneschi.cannoni_grossi`: La Musashi sparò contro gli aerei anche con i cannoni più grossi, con proiettili speciali per la contraerea. [F25](http://www.combinedfleet.com/musashi.htm)
- `inneschi.prima_di_tutto`: Dopo il terzo attacco la prua era scesa di quattro metri e la nave restò indietro; all'ultimo attacco andava a sei nodi con la prua bassa sull'acqua. [F25](http://www.combinedfleet.com/musashi.htm)
- `navi.tone`: Alle 15:35 la Tone e il Kiyoshimo ebbero l'ordine di restare con la Musashi. [F26](http://www.combinedfleet.com/kiyosh_t.htm)
- `regole.attaccanti_sul_giocatore_max`: Sopra la squadra giapponese non arrivò quasi nessun caccia a difenderla. [F27](https://www.usni.org/magazines/naval-history/2024/october/sound-and-fury-over-sibuyan-sea)

**Inventato per il gioco:**

- La corsa del giocatore e la sua posizione nell'ondata, il gregario, il mitragliere e le parole
- Il secondo volo: gli ultimi attacchi del pomeriggio furono soprattutto di altre portaerei, e nessun equipaggio della Essex risulta sulla Musashi due volte [da verificare]
- Le due ore fra una corsa e l'altra passano in un taglio; nella realtà gli attacchi durarono dalla mattina alle 15:30 passate
- La posizione delle altre navi attorno alla Musashi, e quali aerei arrivano insieme al giocatore alla seconda corsa
- Il contributo del giocatore non decide da solo l'affondamento: in scena la nave non affonda
