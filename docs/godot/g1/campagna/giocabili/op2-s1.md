# op2-s1 · Due portaerei, forse

*BLIND SEARCH. A nord delle Louisiade, Mar dei Coralli, 7 maggio 1942. Ore 8:15.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op02.md).

**Porta il rapporto alla Yorktown.** Portare il rapporto a mano: passare bassi e lenti sul ponte della propria portaerei e farci cadere il foglio.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.0 | giocatore | Un aereo piccolo, solo, e tutto il resto è mare. Suono: un motore solo, vento. |
| 4.0-7.4 | giocatore | Dalla coda: il mitragliere seduto all'indietro, annoiato. Suono: il vento sul tettuccio aperto. |
| 7.4-10.4 | giocatore | Il pilota cerca con gli occhi, da una parte e dall'altra. Suono: il motore da vicino. |
| 10.4-14.0 | giocatore | Dietro al giocatore: l'orizzonte vuoto, e a sinistra quattro righe bianche sottili sull'acqua. Suono: una nota tenuta, bassa. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 6200, 2200 | 560 | 310 | 82 | il giocatore |
| idro | 1 b5n | 5600, 900 | 420 | 230 | 80 | rotta |
| bombardieri | 6 sbd | 9600, 9900 | 1150 | 322 | 78 | rotta |
| siluranti | 3 tbd | 10200, 10200 | 850 | 322 | 78 | rotta |
| caccia | 3 f4f | 9200, 10300 | 1500 | 322 | 78 | rotta |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| aoba | incrociatore | 0, 0 | 140 | 19 |
| kako | incrociatore | -707, -843 | 140 | 19 |
| tenryu | incrociatore | -1992, 1672 | 140 | 19 |
| tatsuta | incrociatore | -2699, 829 | 140 | 19 |
| yorktown | portaerei | 9500, 11300 | 140 | 10 |
| portland | incrociatore | 10700, 10900 | 140 | 10 |

Finché manca il modello giusto: `tbd` usa `tbf`, `f4f` usa `f6f`, `aoba` usa `mogami`, `kako` usa `mogami`, `tenryu` usa `nagara`, `portland` usa `minneapolis`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase ricerca |  |
| 0:00 | nuovo obiettivo: rapporto |  |
| 0:02 |  | mitragliere: «Due ore d'acqua, signore. Ho cominciato a contare le onde.» |
| 0:09 |  | io: «Conta le navi, piuttosto. E niente radio finché non ne troviamo.» |
| 0:16 |  | io: «Là. Scie, a sinistra. Grosse.» |
| 0:20 |  | mitragliere: «Portaerei?» |
| 0:23 | comincia la fase conta |  |
| 0:23 | nuovo obiettivo: conta |  |
| 0:23 |  | io: «Da qui non si capisce. Andiamo vicino, una nave alla volta.» |
| 0:28 |  | mitragliere: «Ci fanno segnali con una luce. Vogliono sapere chi siamo.» |
| 0:34 |  | io: «Lasciamoli nel dubbio.» |
| 0:39 |  | mitragliere: «Adesso lo sanno! Sparano!» |
| 0:56 |  | mitragliere: «Incrociatore pesante. Cannoni grossi, davanti e dietro.» |
| 1:05 |  | io: «Non sono tutte. Tieniti, faccio il giro.» |
| 1:10 |  | mitragliere: «Un altro pesante, uguale a quello.» |
| 1:20 |  | mitragliere: «Benzina per un altro minuto qui, signore. Non di più.» |
| 1:26 |  | mitragliere: «Incrociatore leggero. Vedo gli uomini che corrono sul ponte.» |
| 1:31 | comincia la fase rapporto |  |
| 1:31 | obiettivo riuscito: conta |  |
| 1:31 |  | mitragliere: «Questo è più piccolo. Incrociatore leggero.» |
| 1:34 |  | mitragliere: «Due pesanti, due leggeri. Nemmeno un ponte piatto.» |
| 1:38 |  | io: «Mettilo in codice e trasmetti. Si torna a casa.» |
| 1:42 | punto di ripresa |  |
| 1:43 |  | mitragliere: «Il cifrario è nuovo. Riga, colonna... ecco. Trasmesso.» |
| 1:50 |  | nave: «Messaggio ricevuto, ricognitore. Ottimo lavoro! Davvero ottimo!» |
| 1:55 |  | mitragliere: «Sembrano molto contenti. Per qualche incrociatore?» |
| 2:00 |  | mitragliere: «Aereo davanti a noi, basso! Un motore, e non è dei nostri!» |
| 2:00 | entra idro |  |
| 2:00 | comincia la fase idro |  |
| 2:05 |  | io: «Fa il nostro mestiere, per gli altri. Se trova le nostre navi, parla.» |
| 2:05 | nuovo obiettivo: idro |  |
| 2:14 | entra bombardieri |  |
| 2:14 | entra siluranti |  |
| 2:14 | entra caccia |  |
| 2:14 | comincia la fase stormo |  |
| 2:20 |  | io: «Non ci ha visti. Guarda in basso, come facevamo noi.» |
| 2:54 |  | mitragliere: «Guardi su! È il gruppo aereo al completo. Il nostro e quello della Lexington!» |
| 3:00 |  | io: «Tutto questo per quattro incrociatori?» |
| 3:16 |  | mitragliere: «Altre due miglia. Mi sembra già di sentire il caffè.» |
| 3:22 |  | io: «Eccola. Radio spenta. Il foglio lo buttiamo sul ponte.» |
| 3:22 | comincia la fase consegna |  |
| 3:22 | punto di ripresa |  |
| 3:31 |  | mitragliere: «Le nostre navi sono lì, signore. Tra poco le vede.» |
| 3:46 |  | mitragliere: «Basso e lento sul ponte, signore. A lanciare ci penso io.» |
| 3:57 |  | mitragliere: «Apra i freni, signore. Se andiamo troppo veloci gli arrivano coriandoli.» |
| 4:11 |  | mitragliere: «Torna indietro. Le ha viste, signore. Sta parlando alla radio.» |
| 4:12 | obiettivo fallito: idro |  |
| 4:17 |  | mitragliere: «Troppo veloci! Finisce in mare. Rifacciamo il giro!» |
| 4:21 | comincia la fase domanda |  |
| 4:22 |  | mitragliere: «Foglio lanciato! Un marinaio l'ha preso! Corre!» |
| 4:28 |  | nave: «Ricognitore, abbiamo il foglio. Dice incrociatori. Le due portaerei dove sono?» |
| 4:34 |  | io: «Quali portaerei?» |
| 4:38 |  | nave: «Le due che hai segnalato. Novanta aerei sono appena partiti per affondarle.» |
| 4:44 |  | mitragliere: «Il cifrario, signore. È spostato di una riga.» |
| 4:45 | obiettivo riuscito: rapporto |  |
| 4:45 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:18 | 0 | 100% | 0 |
| scarso | vittoria | 4:50 | 0 | 51% | 1 |
| medio | vittoria | 4:52 | 0 | 79% | 2 |
| bravo | vittoria | 5:14 | 1 | 87% | 3 |
| abbattuto | sconfitta | 0:58 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Alle 8:15 (8:45 nel racconto ufficiale) un ricognitore della Yorktown segnalò due portaerei e quattro incrociatori pesanti a 10°03' S, 152°27' E, rotta 140, da 18 a 20 nodi. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F30](http://ibiblio.org/hyperwar/USN/CoralSeaAAR/CoralSeaAAR20.pdf)
- `ambiente.livello`: Il brutto tempo era sulle portaerei americane; più a nord, dove stava il nemico, cielo aperto e visibilità di venti miglia e più. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html)
- `navi`: Il pilota aveva visto due incrociatori pesanti e due leggeri. Le fonti non concordano sul conto: altre dicono due pesanti e due cacciatorpediniere, o quattro leggeri e due cacciatorpediniere. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho) [F30](http://ibiblio.org/hyperwar/USN/CoralSeaAAR/CoralSeaAAR20.pdf)
- `inneschi.lampeggia`: A un altro ricognitore della Yorktown, quella mattina, due incrociatori fecero segnali con il proiettore per farsi riconoscere. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F30](http://ibiblio.org/hyperwar/USN/CoralSeaAAR/CoralSeaAAR20.pdf)
- `gruppi.idro`: Due ricognitori della Yorktown abbatterono ciascuno un idrovolante giapponese a due galleggianti. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html)
- `gruppi.bombardieri`: Partirono novantatré aerei: cinquanta dalla Lexington e quarantatré dalla Yorktown. L'errore si scoprì al ritorno dei ricognitori, e l'attacco non fu richiamato. [F8](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-005/h-005-3.html) [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html)
- `inneschi.consegnato`: Il pilota lasciò cadere un messaggio sul ponte della Yorktown. Quando gli chiesero delle due portaerei rispose in sostanza: «Quali portaerei?». [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)
- `inneschi.codice`: Il dispositivo per il codice era disposto male e cifrò la cosa sbagliata; poi quel sistema fu abbandonato. [F11](https://ibiblio.org/hyperwar/USN/USN-CN-Coral/USN-CN-Coral-3.html) [F17](https://www.usni.org/magazines/naval-history-magazine/2006/april/sinking-shoho)

**Inventato per il gioco:**

- Il giocatore e il mitragliere sono immaginari, e così le loro parole
- Il ricognitore nemico che punta sulle portaerei proprio in quel momento
- Le distanze sono compresse: il volo vero fra le navi e la Yorktown durò più di un'ora
- Il gruppo d'attacco è ridotto a dodici aerei
