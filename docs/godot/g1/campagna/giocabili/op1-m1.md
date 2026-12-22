# op1-m1 · Decollo sotto le bombe

*TAKEOFF UNDER FIRE. Wheeler Field, Oahu, 7 dicembre 1941. Verso le 09:00.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op01.md).

**Salva i caccia rimasti a terra: almeno due file su sei.** Staccarsi da terra in mezzo all'attacco, restare rasoterra finché non c'è velocità, poi mettersi in fila dietro a chi mitraglia il campo.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.0 | nemico_1 | Subito dietro al primo picchiatore, carrello fisso e ruote carenate: davanti a lui il campo, due hangar che bruciano e una colonna di fumo nero. Suono: motore pieno, sirena lontana, una voce che grida alla radio. |
| 3.0-6.4 | giocatore | Di fronte, a filo d'erba: le ruote del P-40 si sono appena staccate da terra, una cassetta di munizioni dimenticata sull'ala scivola e cade. Suono: motore al massimo, il colpo della cassetta sul metallo. |
| 6.4-9.2 | gregario_1 | Il capo decolla nel verso opposto: da dietro la sua coda si vede arrivare di fronte il P-40 del giocatore, i due si incrociano nel fumo. Suono: due motori che si vengono incontro. |
| 9.2-11.8 | nemico_1 | La risposta: il picchiatore di faccia, lento e basso, le armi di prua che lampeggiano; dietro, in fila, tutti gli altri. Suono: raffiche regolari, colpi sull'asfalto. |
| 11.8-15.0 | giocatore | Dalla coda del giocatore la camera scivola dietro e si ferma dove comincia il gioco: pochi metri da terra, l'erba che corre, il fumo davanti. Suono: il vento che cresce insieme alla velocità. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 p40 | 430, -250 | 262 | 240 | 48 | il giocatore |
| capo | 1 p40 | -400, 302 | 262 | 60 | 48 | rotta |
| due | 1 p40 | -150, +45, 0 da giocatore |  |  |  | segui giocatore |
| giro | 9 d3a | -1377, 414 | 300 | 60 | 72 | mitraglia fila_1, fila_2, fila_3, fila_4, fila_5, fila_6 |
| zero | 2 a6m | 900, -2600 | 1900 | 300 | 95 | pattuglia wahiawa |
| solo | 1 d3a | -1066, 16100 | 140 | 90 | 68 | pattuglia ewa |

Finché manca il modello giusto: `p40` usa `f6f`, `d3a` usa `b5n`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase decollo |  |
| 0:00 | nuovo obiettivo: difendi |  |
| 0:00 |  | torre: «Tornano! Stanno tornando! Via dalla pista, via!» |
| 0:07 |  | capo: «Restate rasoterra. Senza velocità non si sale. Non ancora.» |
| 0:16 |  | torre: «Tre, ti abbiamo caricato solo le armi nelle ali! Devi andare vicino!» |
| 0:23 |  | capo: «Due Zero lassù. Non ti hanno visto, Tre. Fa' che resti così.» |
| 0:34 | comincia la fase giro |  |
| 0:34 |  | capo: «Adesso hai velocità. Girano verso destra. Mettiti in fila dietro.» |
| 0:36 | bersaglio perso: fila_1 |  |
| 0:39 |  | due: «Guarda il mitragliere! Spara a terra. Non ti ha nemmeno visto!» |
| 0:43 | cade giro (giocatore) |  |
| 0:45 |  | due: «L'hai preso! Si è acceso come un fiammifero!» |
| 0:48 |  | capo: «Scappano sempre a destra. Non seguirlo in tondo, taglia dentro.» |
| 0:50 | cade giro (capo) |  |
| 1:05 | bersaglio perso: fila_2 |  |
| 1:05 |  | torre: «Un'altra fila di caccia in fumo! Toglieteceli di dosso!» |
| 1:09 | comincia la fase capo_in_pericolo |  |
| 1:09 | punto di ripresa |  |
| 1:09 | nuovo obiettivo: salva_capo |  |
| 1:10 |  | capo: «Ho uno Zero dietro, sopra Wahiawa! Non riesco a scrollarmelo!» |
| 1:19 | cade zero (giocatore) |  |
| 1:19 | obiettivo riuscito: salva_capo |  |
| 1:19 |  | capo: «Si è staccato. Ne ho presa una nel braccio. Volo ancora.» |
| 1:22 | cade giro (due) |  |
| 1:27 | cade giro (giocatore) |  |
| 1:42 | bersaglio perso: fila_3 |  |
| 1:57 | cade giro (giocatore) |  |
| 2:09 |  | torre: «Se ne vanno! Scappano verso il mare!» |
| 2:09 | cade giro (due) |  |
| 2:09 | comincia la fase inseguimento |  |
| 2:09 | punto di ripresa |  |
| 2:09 | obiettivo riuscito: difendi |  |
| 2:14 |  | due: «A sud, Tre. Accompagniamoli alla porta.» |
| 2:22 |  | torre: «Ce n'è uno ancora sopra Ewa. Gira in tondo da solo.» |
| 2:22 | entra solo |  |
| 2:22 | nuovo obiettivo: ultimo |  |
| 2:27 |  | due: «Guarda a sinistra. Guarda il porto.» |
| 2:31 |  | capo: «Non guardare. Vola.» |
| 2:47 |  | due: «Contraerea davanti, ed è la nostra! Sparano a tutto quello che vola!» |
| 2:47 | comincia la fase contraerea_amica |  |
| 2:52 |  | due: «Passaci sotto! Giù, a pelo delle canne da zucchero!» |
| 3:08 |  | due: «Sempre a sud. Vedi il fumo? È Ewa.» |
| 3:43 |  | due: «Siamo passati. Mi fanno più paura i nostri che loro.» |
| 4:10 |  | due: «Eccolo. Il suo mitragliere non si muove nemmeno.» |
| 4:10 | comincia la fase ultimo |  |
| 4:33 | cade solo (giocatore) |  |
| 4:33 | obiettivo riuscito: ultimo |  |
| 4:33 |  | due: «È giù. Proprio sulla spiaggia.» |
| 4:40 |  | torre: «Wheeler a chi è ancora in volo. In quanti siete, lassù?» |
| 4:40 | comincia la fase silenzio |  |
| 4:46 |  | capo: «Tre, Wheeler. Siamo in tre.» |
| 4:51 | esito: vittoria |  |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 2:49 | 0 | 1 su 6 | 100% | 0 |
| scarso | vittoria | 6:10 | 3 | 2 su 6 | 5% | 1 |
| medio | vittoria | 4:59 | 5 | 3 su 6 | 72% | 2 |
| bravo | vittoria | 4:36 | 6 | 4 su 6 | 89% | 3 |
| asso | vittoria | 4:17 | 6 | 4 su 6 | 97% | 3 |
| egoista | vittoria | 4:54 | 5 | 3 su 6 | 51% | 2 |
| timido | sconfitta | 2:44 | 1 | 1 su 6 | 82% | 0 |
| abbattuto | sconfitta | 1:31 | 1 | 4 su 6 | 0% | 0 |

## Che cosa è storico

- `ambiente.suolo_m`: Wheeler Field sta a 837 piedi (255 m) sul mare. [F25](https://pacificwrecks.com/airfield/usa/wheeler/index.html)
- `ambiente.ora`: I due piloti ripartirono da Wheeler verso le nove, mentre il campo veniva mitragliato di nuovo. L'ora esatta non è nelle fonti lette. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf) [F28](https://en.wikipedia.org/wiki/Kenneth_M._Taylor)
- `gruppi.capo.rotta`: Uno decollò lungo il campo, l'altro in direzione opposta, in faccia agli attaccanti. Quale verso della pista non si sa. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf)
- `giocatore.armi_cariche`: La mattina partirono da Haleiwa con le sole armi da .30, quelle nelle ali. Al secondo decollo le avevano ricaricate tutte: qui il terzo pilota, inventato, resta con le ali. [F2](https://www.army.mil/article/14151/two-planes-eight-guns-and-lots-of-zeros) [F24](https://www.airandspaceforces.com/article/valor-pearl-harbor-and-beyond/) [F28](https://en.wikipedia.org/wiki/Kenneth_M._Taylor)
- `gruppi.giro.compito.giro`: Mitragliavano Wheeler in fila, parallelo agli hangar, girando intorno al campo verso destra e quasi a terra. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf)
- `gruppi.giro.compito.quota_m`: Scendevano fino a una ventina di piedi e non salivano mai oltre i 100-200: qui 25 metri, per lasciare spazio a chi insegue. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf)
- `gruppi.giro.quanti`: Il pilota ne stimò una trentina in quel giro; un'altra fonte dice una quindicina. Qui nove. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf) [F2](https://www.army.mil/article/14151/two-planes-eight-guns-and-lots-of-zeros)
- `inneschi.sempre_destra`: Inseguiti, i giapponesi stringevano sempre a destra, perché un compagno potesse sparare attraverso il cerchio. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf)
- `inneschi.non_ti_vede`: Il primo mitragliere di coda sparava a terra e non vide arrivare il P-40. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf)
- `inneschi.aiuto`: Sopra Wahiawa un nemico era in coda al compagno, che fu ferito a un braccio; l'altro P-40 lo abbatté. Zero o picchiatore: le fonti non sono d'accordo. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf) [F24](https://www.airandspaceforces.com/article/valor-pearl-harbor-and-beyond/) [F28](https://en.wikipedia.org/wiki/Kenneth_M._Taylor)
- `bersagli.hangar_1`: Le bombe colpirono gli hangar 1 e 3; gli aerei non danneggiati furono spinti nei ripari. [F22](https://ibiblio.org/hyperwar/AAF/7Dec41/7Dec41-4.html)
- `contraerea.nostra`: La contraerea americana sparò su aerei americani per tutta la mattina e uccise un pilota di P-36. La batteria di questa missione e il suo posto sono inventati. [F22](https://ibiblio.org/hyperwar/AAF/7Dec41/7Dec41-4.html) [F23](https://www.jets-are-for-kids.ch/pdf/curtiss_p36_pearl-harbour1941_FlyPast_2011-12.pdf)
- `gruppi.solo`: Sopra Ewa girava un aereo giapponese da solo, il mitragliere non sparò mai: cadde sulla spiaggia di Barbers Point. [F21](https://aviation.hawaii.gov/wp-content/uploads/2015/03/Lt.-George-Welch.pdf)
- `punti.ewa`: Ewa Field, 21,33 N 158,05 O. [F26](https://img.pacificwrecks.com/airfield/usa/ewa/index.html)
- `punti.haleiwa`: Haleiwa, 21,6044 N 158,1022 O: la pista non fu attaccata. [F22](https://ibiblio.org/hyperwar/AAF/7Dec41/7Dec41-4.html) [F27](https://en.wikipedia.org/wiki/Haleiwa_Fighter_Strip)

**Inventato per il gioco:**

- Il giocatore è un terzo pilota che non esiste, e solo lui resta con le armi nelle ali.
- I due veri decolli e le due zone di combattimento sono raccolti in una missione sola.
- La batteria amica sulla strada di Ewa e il suo posto.
- Le parole alla radio, le munizioni infinite.
