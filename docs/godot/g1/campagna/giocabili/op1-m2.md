# op1-m2 · Wake non si arrende

*WAKE HOLDS OUT. Atollo di Wake, 11 dicembre 1941. Verso le 07:00.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op01.md).

**Incendia il trasporto prima che sia troppo lontano.** Attaccare navi con bombe troppo piccole per affondarle: mirare a quello che brucia, poi finire il lavoro con le mitragliatrici.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | gregario_1 | Dall'alto, dietro al capo: sotto i Wildcat l'atollo a ferro di cavallo, lampi di cannone sulla costa, le navi che lasciano scie curve. Suono: quattro motori lontani, vento, i cannoni che arrivano in ritardo. |
| 3.6-7.0 | nave_1 | A pelo d'acqua, il cacciatorpediniere che vira fra le colonne d'acqua. Dopo un secondo e mezzo sparisce dentro un solo scoppio; la camera trema quando arriva l'onda d'urto. Suono: niente per un istante, poi il colpo. |
| 7.0-9.6 | giocatore | Da sotto l'ala: una bomba piccola, dipinta di giallo e legata con un attacco fatto in casa. Dietro, il cielo dell'alba. Suono: il motore vicino, un cigolio di metallo. |
| 9.6-11.8 | gregario_3 | Il Due di profilo: indica in basso con il pollice, poi rovescia l'aereo. Suono: il motore che cambia tono. |
| 11.8-15.0 | giocatore | Dietro al giocatore: davanti e in basso le navi in fuga, piccole, con le scie bianche. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 f4f | -4730, 1880 | 3660 | 206 | 100 | il giocatore |
| capo | 2 f4f | +90, -60, +10 da giocatore |  |  |  | picchiata yubari |
| due | 1 f4f | +30, +70, +4 da giocatore |  |  |  | picchiata kisaragi |
| tre | 1 f4f | -40, +130, +8 da giocatore |  |  |  | picchiata tenryu |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hayate | cacciatorpediniere | -5000, 3500 | 220 | 12 |
| kisaragi | cacciatorpediniere | -10500, 6900 | 220 | 9 |
| tenryu | incrociatore | -8800, 8500 | 220 | 18 |
| trasporto | trasporto | -8300, 9300 | 220 | 18 |
| yubari | incrociatore | -7000, 8700 | 220 | 18 |
| yayoi | cacciatorpediniere | -9300, 11300 | 220 | 18 |
| tatsuta | incrociatore | -10400, 10200 | 220 | 18 |
| mutsuki | cacciatorpediniere | -6100, 10100 | 220 | 18 |
| mochizuki | cacciatorpediniere | -11500, 8200 | 220 | 18 |
| oite | cacciatorpediniere | -7700, 11200 | 220 | 18 |
| kinryumaru | trasporto | -9600, 10300 | 220 | 18 |

Finché manca il modello giusto: `tatsuta` usa `nagara`, `mochizuki` usa `mutsuki`, `oite` usa `mutsuki`, `kinryumaru` usa `trasporto`, `tenryu` usa `nagara`, `kisaragi` usa `mutsuki`, `hayate` usa `mutsuki`, `yayoi` usa `mutsuki`, `kongomaru` usa `trasporto`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase discesa |  |
| 0:00 | nuovo obiettivo: trasporto |  |
| 0:00 |  | terra: «Li abbiamo presi! Girano! Se ne vanno tutti!» |
| 0:05 | nave colpita hayate (copione) |  |
| 0:05 | nave colpita hayate (copione) |  |
| 0:05 | nave colpita hayate (copione) |  |
| 0:05 | nave colpita hayate (copione) |  |
| 0:05 | bersaglio perso: hayate |  |
| 0:06 |  | terra: «È saltata! La batteria ne ha affondata una!» |
| 0:10 |  | capo: «Niente caccia, niente portaerei. Sono venuti da soli.» |
| 0:14 |  | capo: «Sono fuori tiro dei nostri cannoni. Restiamo noi. Giù.» |
| 0:20 |  | capo: «Cento libbre non bucano una corazza. Scegli qualcosa che brucia.» |
| 0:27 |  | capo: «Il trasporto ha fusti di benzina sul ponte. Cinque, è tuo.» |
| 0:47 | comincia la fase attacco |  |
| 0:47 |  | tre: «Eccoli! Sparano con tutto quello che hanno!» |
| 0:54 |  | capo: «Non buttarti in verticale. Scendi piano, sgancia basso, vattene in fretta.» |
| 1:09 | il giocatore sgancia su trasporto |  |
| 1:19 |  | tre: «In acqua, Cinque. Rifai il giro.» |
| 1:20 | il giocatore sgancia su trasporto |  |
| 1:29 |  | tre: «Brucia! Guarda, ha tutto il ponte in fiamme!» |
| 1:29 | nave colpita trasporto (giocatore) |  |
| 1:29 | comincia la fase in_fiamme |  |
| 1:29 | punto di ripresa |  |
| 1:35 |  | tre: «Quell'incrociatore non smette. Ha i siluri sul ponte, allo scoperto.» |
| 1:38 | nave colpita kisaragi (copione) |  |
| 1:41 |  | due: «Presa! Ho preso il cacciatorpediniere! Fuma!» |
| 1:47 |  | capo: «Io sono scarico. Vado a prendere altre bombe. Tu non mollarli, Cinque.» |
| 2:00 |  | due: «Il mio cacciatorpediniere è rimasto indietro. Ti resta qualcosa, Cinque? Finiscilo.» |
| 2:00 | nuovo obiettivo: finisci |  |
| 2:08 |  | due: «Galleggia ancora. Si vede una luce, dentro. Come una stufa.» |
| 2:15 | comincia la fase silenzio |  |
| 2:15 | nave colpita kisaragi (copione) |  |
| 2:15 | nave colpita kisaragi (copione) |  |
| 2:15 | nave colpita kisaragi (copione) |  |
| 2:15 | nave colpita kisaragi (copione) |  |
| 2:15 | bersaglio perso: kisaragi |  |
| 2:15 | nave colpita kisaragi (copione) |  |
| 2:15 | obiettivo riuscito: finisci |  |
| 2:18 |  | due: «Non c'è più. Era lì, e non c'è più.» |
| 2:22 |  | capo: «L'ho vista fin da qui. Chi ha sganciato?» |
| 2:26 |  | due: «Nessuno. Cinque stava arrivando. Non l'ha nemmeno toccata.» |
| 2:32 |  | due: «Hanno preso anche me. Ho il vetro pieno d'olio. Non vedo niente.» |
| 2:32 | comincia la fase rientro |  |
| 2:32 | punto di ripresa |  |
| 2:37 | nuovo obiettivo: porta_due |  |
| 2:38 |  | capo: «Cinque, mettiti davanti a lui e portalo a casa. Piano.» |
| 2:45 |  | due: «Vedo qualcosa di azzurro. Se sei tu, Cinque, non muoverti.» |
| 3:05 |  | due: «Lunedì avevamo dodici aerei. Dodici. Ti ricordi?» |
| 3:10 |  | capo: «Uno per uno.» |
| 3:16 |  | terra: «Vediamo due aerei, bassi. Avanti così.» |
| 3:36 |  | due: «La pressione è a zero. Alla pista non ci arrivo.» |
| 3:42 |  | terra: «Mettilo sulla spiaggia a sud. Sono tutti sassi, ma è nostra.» |
| 3:58 |  | due: «Vedo del bianco. È la risacca?» |
| 4:11 |  | terra: «È la risacca, Due! Dritto davanti a te! Vai giù!» |
| 4:11 | obiettivo riuscito: porta_due |  |
| 4:24 |  | terra: «È giù... Si muove. Sta uscendo!» |
| 4:29 | obiettivo riuscito: trasporto |  |
| 4:29 | esito: vittoria |  |
| 4:29 |  | due: «È da buttare. Prendetele i pezzi. Serviranno alle altre.» |
| 4:29 | comincia la fase casa |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:44 | 0 | 38% | 0 |
| scarso | vittoria | 5:30 | 0 | 5% | 1 |
| medio | vittoria | 4:43 | 0 | 55% | 2 |
| bravo | vittoria | 4:43 | 0 | 68% | 3 |
| asso | vittoria | 4:43 | 0 | 87% | 3 |
| curioso | vittoria | 4:43 | 0 | 73% | 2 |
| frettoloso | vittoria | 3:51 | 0 | 78% | 1 |
| perso | vittoria | 6:04 | 0 | 57% | 2 |
| sprecone | sconfitta | 4:44 | 0 | 52% | 0 |
| abbattuto | sconfitta | 1:55 | 0 | 0% | 0 |

## Che cosa è storico

- `giocatore.pos[1]`: I Wildcat si riunirono a 12.000 piedi (3.660 m) sopra Toki Point, la punta nord-ovest dell'atollo. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `giocatore.carico`: Una bomba da 100 libbre sotto ogni ala. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.soli`: Prima di attaccare le navi controllarono che non ci fossero aerei di portaerei o in arrivo dalle Marshall. [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `navi.hayate`: Il cacciatorpediniere Hayate esplose sotto i colpi della batteria L e affondò con quasi tutto l'equipaggio (un superstite, o nessuno: le fonti non concordano). [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `navi.yayoi`: Lo Yayoi si ritirò colpito a poppa e in fiamme. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `navi.kisaragi.rotta`: Le navi si ritirarono verso sud-ovest: il Kisaragi affondò a circa 30 miglia in quella direzione. Qui è molto più vicino. [F31](https://en.wikipedia.org/wiki/Japanese_destroyer_Kisaragi_(1925))
- `inneschi.due_colpisce`: Una bomba del capitano Elrod colpì il Kisaragi, che si fermò, poi riprese lentamente, in fiamme all'interno. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html)
- `inneschi.scoppia`: Alle 7:31 un altro pilota stava per buttarsi sul cacciatorpediniere quando lo vide saltare in aria in un solo enorme scoppio, prima di attaccarlo. Portava bombe di profondità in più sul ponte. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.brucia`: Il trasporto Kongo Maru prese fuoco: fusti di benzina incendiati dalle bombe e dalle mitragliatrici dei Wildcat. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.siluri_andati`: Il Tenryu fu mitragliato e i suoi siluri furono messi fuori uso. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.a_caricare`: I piloti fecero la spola con l'isola per ricaricare: dieci voli, venti bombe e circa 20.000 colpi in tutto. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.olio`: La contraerea tagliò un tubo dell'aereo di Elrod: dell'olio secondo una fonte, della benzina secondo l'altra. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.sui_sassi`: Elrod arrivò fino all'isola e scese sulla spiaggia sud, fra i massi. L'aereo era perduto e fu usato per i pezzi di ricambio. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `inneschi.erano_dodici`: Il reparto aveva dodici Wildcat l'8 dicembre; la mattina dell'11 ne volavano quattro. [F6](https://ibiblio.org/hyperwar/USMC/USMC-C-Wake.html) [F29](https://ibiblio.org/hyperwar/USMC/Wake/USMC-M-Wake-2.html)
- `punti.pista`: La posizione della pista di oggi, 19,2825 N 166,6367 E, è lo zero della mappa. [F32](https://en.wikipedia.org/wiki/Wake_Island_Airfield)

**Inventato per il gioco:**

- Un quinto Wildcat, quello del giocatore, che non esistette.
- L'olio sul vetro e il volo alla cieca dietro al giocatore: Elrod tornò da solo.
- Distanze e tempi accorciati: le navi furono inseguite per più di un'ora, fino a circa 30 miglia.
- Il limite di distanza oltre il quale si torna a coprire l'isola.
- Le parole alla radio, le mitragliatrici senza limite di colpi.
